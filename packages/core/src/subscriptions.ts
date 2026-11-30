// Subscription detection: step 6 of Catetin.
//
// Finds charges that repeat on a schedule (Netflix monthly, Spotify monthly)
// among all transactions, and predicts the next due date — without the user
// tagging anything.
//
// Core idea: group by a normalized merchant, then look for a regular GAP between
// charge dates together with a stable amount. A stable gap + stable amount =
// a subscription.
//
// Why median (not mean) for the gap: one odd gap — a skipped month, a free trial,
// a late charge — must not drag the estimate. Median + MAD (median absolute
// deviation) is robust to such outliers.
//
// Pure functions, no I/O. Runs fine as a background job on the server later.

import { Transaction } from "./types";
import { normalizeMerchant } from "./categorizer";

export type SubscriptionPeriod =
  | "weekly"
  | "monthly"
  | "quarterly"
  | "yearly"
  | "variable-bill";

export interface Subscription {
  merchant: string; // normalized merchant key
  period: SubscriptionPeriod;
  /** Median days between charges. */
  periodDays: number;
  /** Representative (median) amount. */
  amount: number;
  /** Epoch ms of the most recent charge seen. */
  lastSeen: number;
  /** Predicted epoch ms of the next charge. */
  nextDue: number;
  /** How many charges supported this detection. */
  occurrences: number;
  /** 0..1 — higher when gaps are tight, amount stable, and more occurrences. */
  confidence: number;
}

export interface SubscriptionConfig {
  /** Need at least this many charges to call something a subscription. */
  minOccurrences: number;
  /** Max |gap - cycle| in days to accept a named cycle. */
  gapToleranceDays: number;
  /** Allowed amount spread (coefficient of variation) before it's "variable". */
  maxAmountCV: number;
}

export const DEFAULT_SUBSCRIPTION_CONFIG: SubscriptionConfig = {
  minOccurrences: 3,
  gapToleranceDays: 4,
  maxAmountCV: 0.15, // 15% spread still counts as a fixed subscription
};

const DAY_MS = 24 * 60 * 60 * 1000;

// --- small robust-statistics helpers ---------------------------------------

export function median(xs: number[]): number {
  if (xs.length === 0) return 0;
  const s = [...xs].sort((a, b) => a - b);
  const mid = Math.floor(s.length / 2);
  return s.length % 2 ? s[mid] : (s[mid - 1] + s[mid]) / 2;
}

/** Median absolute deviation: median(|x - median(x)|). Robust spread measure. */
export function mad(xs: number[]): number {
  if (xs.length === 0) return 0;
  const m = median(xs);
  return median(xs.map((x) => Math.abs(x - m)));
}

/** Coefficient of variation = stddev / mean. Used for amount stability. */
export function coefficientOfVariation(xs: number[]): number {
  if (xs.length === 0) return 0;
  const mean = xs.reduce((a, b) => a + b, 0) / xs.length;
  if (mean === 0) return 0;
  const variance =
    xs.reduce((a, b) => a + (b - mean) * (b - mean), 0) / xs.length;
  return Math.sqrt(variance) / mean;
}

/** Map a median gap in days to a named cycle, or null if it fits none. */
export function classifyPeriod(
  gapDays: number,
  tol: number
): Exclude<SubscriptionPeriod, "variable-bill"> | null {
  const near = (target: number) => Math.abs(gapDays - target) <= tol;
  if (near(7)) return "weekly";
  if (gapDays >= 28 - tol && gapDays <= 31 + tol) return "monthly";
  if (near(90)) return "quarterly";
  if (near(365)) return "yearly";
  return null;
}

/**
 * Detect subscriptions across a batch of transactions.
 * Only looks at out-expenses (transfers and income are never subscriptions).
 */
export function detectSubscriptions(
  txs: Transaction[],
  config: SubscriptionConfig = DEFAULT_SUBSCRIPTION_CONFIG,
  now: number = Date.now()
): Subscription[] {
  // 1. Group out-expenses by normalized merchant.
  const groups = new Map<string, Transaction[]>();
  for (const t of txs) {
    if (t.type !== "expense" || t.direction !== "out") continue;
    const key = normalizeMerchant(t.merchantRaw);
    if (key.length === 0) continue;
    const arr = groups.get(key) ?? [];
    arr.push(t);
    groups.set(key, arr);
  }

  const results: Subscription[] = [];

  for (const [merchant, list] of groups) {
    if (list.length < config.minOccurrences) continue;

    // 2. Sort by time, compute gaps in days.
    const sorted = [...list].sort((a, b) => a.occurredAt - b.occurredAt);
    const gaps: number[] = [];
    for (let i = 1; i < sorted.length; i++) {
      gaps.push((sorted[i].occurredAt - sorted[i - 1].occurredAt) / DAY_MS);
    }
    if (gaps.length === 0) continue;

    // 3. Robust period estimate.
    const medGap = median(gaps);
    const gapSpread = mad(gaps);
    const amounts = sorted.map((t) => t.amount);
    const amountCV = coefficientOfVariation(amounts);

    // 4. Classify. A regular gap with a WILD amount = a variable recurring bill.
    const named = classifyPeriod(medGap, config.gapToleranceDays);
    let period: SubscriptionPeriod | null = named;
    if (named && amountCV > config.maxAmountCV) {
      period = "variable-bill"; // e.g. electricity: regular date, changing amount
    }
    if (!period) continue; // irregular gap -> not a subscription

    const lastSeen = sorted[sorted.length - 1].occurredAt;
    const nextDue = lastSeen + medGap * DAY_MS;

    // 5. Confidence: more occurrences, tighter gaps, stabler amount => higher.
    const gapTightness = medGap === 0 ? 0 : 1 - Math.min(1, gapSpread / medGap);
    const amountStability = 1 - Math.min(1, amountCV);
    const countBoost = Math.min(1, sorted.length / 6); // saturates at 6 charges
    const confidence = Number(
      (0.4 * gapTightness + 0.3 * amountStability + 0.3 * countBoost).toFixed(3)
    );

    results.push({
      merchant,
      period,
      periodDays: Math.round(medGap),
      amount: median(amounts),
      lastSeen,
      nextDue,
      occurrences: sorted.length,
      confidence,
    });
  }

  // Soonest due first (most useful for reminders).
  results.sort((a, b) => a.nextDue - b.nextDue);
  return results;
}

/** Subscriptions whose next charge falls within `days` of `now`. */
export function dueWithin(
  subs: Subscription[],
  days: number,
  now: number = Date.now()
): Subscription[] {
  const horizon = now + days * DAY_MS;
  return subs.filter((s) => s.nextDue >= now && s.nextDue <= horizon);
}
