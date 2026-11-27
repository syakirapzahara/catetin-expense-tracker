// Transfer matching: Catetin's signature feature.
//
// Problem: a top-up from bank to e-wallet, then a purchase from that wallet, must
// count as ONE expense, not two. Bank says "out Rp100k", wallet says "in Rp100k" —
// the same money. Counting both inflates spending.
//
// Approach: find pairs of transactions that are really two sides of ONE internal
// transfer between the user's own wallets:
//   - opposite direction (one out, one in)
//   - (near) equal amount, within a tolerance that absorbs admin fees
//   - close in time (a bounded window; notifications can arrive late)
//   - both belong to OWN wallets
//
// The function is pure: same input -> same output. That makes it trivial to unit test.

import {
  Account,
  Transaction,
  TransferMatchConfig,
  DEFAULT_TRANSFER_CONFIG,
} from "./types";

export interface TransferMatchResult {
  /** The transactions after matching, with transfer pairs marked. */
  transactions: Transaction[];
  /** The transferGroupIds that were created this run. */
  matchedGroupIds: string[];
  /** Ids of transactions that look like a transfer but could not be paired. */
  unresolvedTransferIds: string[];
}

/** The amount tolerance to use for a given amount (larger of abs / fractional). */
export function amountTolerance(
  amount: number,
  config: TransferMatchConfig
): number {
  return Math.max(config.amountToleranceAbs, amount * config.amountToleranceFrac);
}

/** True if the two transactions could be two sides of one transfer. */
export function isCandidatePair(
  a: Transaction,
  b: Transaction,
  accounts: Map<string, Account>,
  config: TransferMatchConfig
): boolean {
  if (a.id === b.id) return false;
  // Must be opposite directions (one out, one in).
  if (a.direction === b.direction) return false;
  // Both must be the user's own wallets.
  const accA = accounts.get(a.accountId);
  const accB = accounts.get(b.accountId);
  if (!accA?.isOwnWallet || !accB?.isOwnWallet) return false;
  // Must not be the same wallet moving to itself.
  if (a.accountId === b.accountId) return false;
  // Amounts must be close (absorb admin fees).
  const tol = Math.max(
    amountTolerance(a.amount, config),
    amountTolerance(b.amount, config)
  );
  if (Math.abs(a.amount - b.amount) > tol) return false;
  // Times must be within the window.
  if (Math.abs(a.occurredAt - b.occurredAt) > config.timeWindowMs) return false;
  return true;
}

/**
 * Score a candidate pair so we can pick the BEST match when several qualify.
 * Lower score = better. Time closeness matters most, then amount closeness.
 */
function pairScore(a: Transaction, b: Transaction): number {
  const timeDelta = Math.abs(a.occurredAt - b.occurredAt);
  const amountDelta = Math.abs(a.amount - b.amount);
  // Weight time heavily; amount breaks ties.
  return timeDelta * 1000 + amountDelta;
}

/**
 * Match transfers within a batch of transactions.
 *
 * Returns a NEW array (input is not mutated). Paired transactions get:
 *   type = "transfer", a shared transferGroupId, needsReview = false.
 *
 * Transactions that look like an own-wallet move but find no partner are returned
 * untouched and listed in `unresolvedTransferIds` (the app can ask the user).
 */
export function matchTransfers(
  input: Transaction[],
  accountsList: Account[],
  config: TransferMatchConfig = DEFAULT_TRANSFER_CONFIG
): TransferMatchResult {
  const accounts = new Map(accountsList.map((a) => [a.id, a]));
  // Work on copies so the function stays pure.
  const txs = input.map((t) => ({ ...t }));
  const used = new Set<string>();
  const matchedGroupIds: string[] = [];

  // Sort by time so earlier events are paired first (stable, deterministic).
  const order = [...txs].sort((a, b) => a.occurredAt - b.occurredAt);

  for (const t of order) {
    if (used.has(t.id)) continue;
    const acc = accounts.get(t.accountId);
    if (!acc?.isOwnWallet) continue; // only own-wallet moves can be transfers

    // Gather all still-free candidates, then pick the best by score.
    let best: Transaction | undefined;
    let bestScore = Number.POSITIVE_INFINITY;
    for (const other of order) {
      if (used.has(other.id) || other.id === t.id) continue;
      if (!isCandidatePair(t, other, accounts, config)) continue;
      const s = pairScore(t, other);
      if (s < bestScore) {
        bestScore = s;
        best = other;
      }
    }

    if (best) {
      const groupId = `tg_${t.id}_${best.id}`;
      for (const side of [t, best]) {
        side.type = "transfer";
        side.transferGroupId = groupId;
        side.needsReview = false;
        side.confidence = 0.95;
      }
      used.add(t.id);
      used.add(best.id);
      matchedGroupIds.push(groupId);
    }
  }

  // Anything that looks like an own-wallet move but stayed unmatched is unresolved.
  const unresolvedTransferIds = txs
    .filter((t) => {
      const acc = accounts.get(t.accountId);
      return acc?.isOwnWallet && !t.transferGroupId && looksLikeTopUp(t);
    })
    .map((t) => t.id);

  return { transactions: txs, matchedGroupIds, unresolvedTransferIds };
}

/** Heuristic: does the raw text hint at a top-up / transfer? */
export function looksLikeTopUp(t: Transaction): boolean {
  const s = t.merchantRaw.toLowerCase();
  return (
    s.includes("top up") ||
    s.includes("topup") ||
    s.includes("top-up") ||
    s.includes("isi saldo") ||
    s.includes("transfer") ||
    s.includes("ke gopay") ||
    s.includes("ke ovo") ||
    s.includes("ke dana")
  );
}

// NOTE: totalSpending lives in ledger.ts (the single source of truth for totals).
