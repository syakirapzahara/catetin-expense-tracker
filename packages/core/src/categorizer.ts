// Categorizer: step 2 of Catetin.
//
// Turns a short, messy merchant string ("GOFOOD JAKARTA", "Trf ke BUDI") into a
// category, and groups spending by category so the UI can draw a donut chart.
//
// Design: layered and explainable. First match wins.
//   1. User rules   — mappings the user taught before (highest priority).
//   2. Keyword map  — built-in defaults for common Indonesian merchants.
//   3. No match     — return the "needs review" category with low confidence,
//                     so the UI can ask the user (who then creates a rule).
//
// Pure functions: no framework, no I/O. Trivial to unit test on a laptop.

import { Transaction } from "./types";

/** A stable category key. UI maps these to a label, icon, and color. */
export type CategoryKey =
  | "food"
  | "transport"
  | "shopping"
  | "bills"
  | "groceries"
  | "entertainment"
  | "health"
  | "transfer"
  | "income"
  | "uncategorized";

/** Special key used when the system cannot decide. UI shows the review slice. */
export const UNCATEGORIZED: CategoryKey = "uncategorized";

/** A user-taught mapping: if merchant text contains `keyword`, use `category`. */
export interface CategoryRule {
  keyword: string; // matched case-insensitively as a substring
  category: CategoryKey;
}

/** Result of categorizing one transaction. */
export interface CategoryGuess {
  category: CategoryKey;
  confidence: number; // 0..1
  /** Where the decision came from — useful for explaining and debugging. */
  source: "user-rule" | "keyword" | "none";
}

/**
 * Built-in keyword → category map for common Indonesian merchants.
 * Keys are lowercase; matching is substring, case-insensitive.
 * Order matters: more specific keys (e.g. "shopeefood") come before generic ("shopee").
 */
export const DEFAULT_KEYWORDS: Array<[string, CategoryKey]> = [
  // Food (check food-specific before the generic brand)
  ["gofood", "food"],
  ["grabfood", "food"],
  ["shopeefood", "food"],
  ["mcd", "food"],
  ["kfc", "food"],
  ["starbucks", "food"],
  // Transport
  ["gojek", "transport"],
  ["grab", "transport"],
  ["gocar", "transport"],
  ["mrt", "transport"],
  ["transjakarta", "transport"],
  ["pertamina", "transport"],
  ["spbu", "transport"],
  // Shopping / marketplaces
  ["shopee", "shopping"],
  ["tokopedia", "shopping"],
  ["lazada", "shopping"],
  ["tiktok shop", "shopping"],
  // Groceries / convenience
  ["indomaret", "groceries"],
  ["alfamart", "groceries"],
  ["superindo", "groceries"],
  ["hypermart", "groceries"],
  // Bills / utilities
  ["pln", "bills"],
  ["token listrik", "bills"],
  ["indihome", "bills"],
  ["pdam", "bills"],
  ["bpjs", "bills"],
  ["telkomsel", "bills"],
  // Entertainment / subscriptions
  ["netflix", "entertainment"],
  ["spotify", "entertainment"],
  ["youtube", "entertainment"],
  ["disney", "entertainment"],
  ["steam", "entertainment"],
  // Health
  ["apotek", "health"],
  ["kimia farma", "health"],
  ["halodoc", "health"],
  // Transfers / top-ups
  ["top up", "transfer"],
  ["topup", "transfer"],
  ["isi saldo", "transfer"],
];

/** Normalize merchant text for matching: lowercase, collapse whitespace. */
export function normalizeMerchant(raw: string): string {
  return raw.toLowerCase().replace(/\s+/g, " ").trim();
}

/**
 * Guess a category for a raw merchant string.
 * User rules win over built-in keywords; no match -> uncategorized.
 */
export function categorize(
  merchantRaw: string,
  userRules: CategoryRule[] = []
): CategoryGuess {
  const text = normalizeMerchant(merchantRaw);
  if (text.length === 0) {
    return { category: UNCATEGORIZED, confidence: 0, source: "none" };
  }

  // 1. User rules first (highest priority, most specific to this user).
  for (const rule of userRules) {
    const kw = normalizeMerchant(rule.keyword);
    if (kw.length > 0 && text.includes(kw)) {
      return { category: rule.category, confidence: 0.98, source: "user-rule" };
    }
  }

  // 2. Built-in keyword map (first match wins; list is ordered specific->generic).
  for (const [kw, category] of DEFAULT_KEYWORDS) {
    if (text.includes(kw)) {
      return { category, confidence: 0.8, source: "keyword" };
    }
  }

  // 3. Nothing matched — ask the user.
  return { category: UNCATEGORIZED, confidence: 0.2, source: "none" };
}

/**
 * Learn from a user's correction: add (or move to front) a rule mapping the
 * merchant's most telling token to the chosen category. Returns a NEW rule list.
 * Newest rule goes first so later corrections override older ones.
 */
export function learnRule(
  userRules: CategoryRule[],
  merchantRaw: string,
  category: CategoryKey
): CategoryRule[] {
  const keyword = normalizeMerchant(merchantRaw);
  if (keyword.length === 0) return userRules;
  // Drop any existing rule for the same keyword, then prepend the new one.
  const without = userRules.filter(
    (r) => normalizeMerchant(r.keyword) !== keyword
  );
  return [{ keyword, category }, ...without];
}

/** One slice of the donut chart: a category and its total spending. */
export interface CategoryTotal {
  category: CategoryKey;
  total: number;
  /** Fraction of all spending, 0..1. Useful for the donut and labels. */
  fraction: number;
}

/**
 * Group spending by category for the donut chart.
 * Only counts out-expenses (transfers and income excluded).
 * Transactions with no category_id are bucketed as "uncategorized" so the UI can
 * render the grey "needs review" slice.
 */
export function spendingByCategory(
  txs: Transaction[],
  categoryOf: (t: Transaction) => CategoryKey
): CategoryTotal[] {
  const sums = new Map<CategoryKey, number>();
  let grand = 0;
  for (const t of txs) {
    if (t.type !== "expense" || t.direction !== "out") continue;
    const key = categoryOf(t);
    sums.set(key, (sums.get(key) ?? 0) + t.amount);
    grand += t.amount;
  }
  const out: CategoryTotal[] = [];
  for (const [category, total] of sums) {
    out.push({ category, total, fraction: grand === 0 ? 0 : total / grand });
  }
  // Biggest slice first; uncategorized sorts by its real size too.
  out.sort((a, b) => b.total - a.total);
  return out;
}
