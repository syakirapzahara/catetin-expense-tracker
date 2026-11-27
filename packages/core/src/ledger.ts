// Transaction ledger: the foundation of Catetin.
//
// This is step 1 — the feature the whole app stands on. Before you can match
// transfers, detect subscriptions, or draw a donut chart, you need a correct
// place to add, list, edit, and delete transactions, and to total them honestly.
//
// Pure functions over an immutable list: every operation returns a NEW array,
// so the ledger is trivial to unit test and safe to use in UI state.

import { Transaction, TxType, Direction } from "./types";

/** Fields needed to create a transaction; the ledger fills in the rest. */
export interface NewTransactionInput {
  id: string;
  accountId: string;
  amount: number; // positive, smallest currency unit
  currency: string;
  direction: Direction;
  merchantRaw: string;
  occurredAt: number; // epoch ms
  type?: TxType; // defaults to "expense"
  confidence?: number;
  needsReview?: boolean;
}

/** Add a transaction. Returns a new list. Throws on invalid input. */
export function addTransaction(
  ledger: Transaction[],
  input: NewTransactionInput
): Transaction[] {
  if (input.amount <= 0) {
    throw new Error("amount must be positive");
  }
  if (ledger.some((t) => t.id === input.id)) {
    throw new Error(`duplicate transaction id: ${input.id}`);
  }
  const tx: Transaction = {
    id: input.id,
    accountId: input.accountId,
    amount: input.amount,
    currency: input.currency,
    direction: input.direction,
    merchantRaw: input.merchantRaw,
    occurredAt: input.occurredAt,
    type: input.type ?? "expense",
    confidence: input.confidence ?? 0.5,
    needsReview: input.needsReview ?? false,
  };
  return [...ledger, tx];
}

/** Edit allowed fields of one transaction by id. Returns a new list. */
export function editTransaction(
  ledger: Transaction[],
  id: string,
  patch: Partial<
    Pick<
      Transaction,
      "amount" | "merchantRaw" | "type" | "confidence" | "needsReview"
    >
  >
): Transaction[] {
  let found = false;
  const next = ledger.map((t) => {
    if (t.id !== id) return t;
    found = true;
    if (patch.amount !== undefined && patch.amount <= 0) {
      throw new Error("amount must be positive");
    }
    return { ...t, ...patch };
  });
  if (!found) throw new Error(`transaction not found: ${id}`);
  return next;
}

/** Delete a transaction by id. Returns a new list. */
export function deleteTransaction(
  ledger: Transaction[],
  id: string
): Transaction[] {
  const next = ledger.filter((t) => t.id !== id);
  if (next.length === ledger.length) {
    throw new Error(`transaction not found: ${id}`);
  }
  return next;
}

/** All transactions whose occurredAt falls in [startMs, endMs). Sorted newest first. */
export function listInRange(
  ledger: Transaction[],
  startMs: number,
  endMs: number
): Transaction[] {
  return ledger
    .filter((t) => t.occurredAt >= startMs && t.occurredAt < endMs)
    .sort((a, b) => b.occurredAt - a.occurredAt);
}

/** Total real spending: expenses going out, excluding transfers and income. */
export function totalSpending(ledger: Transaction[]): number {
  return ledger
    .filter((t) => t.type === "expense" && t.direction === "out")
    .reduce((sum, t) => sum + t.amount, 0);
}

/** Total income: money in that is not a transfer. */
export function totalIncome(ledger: Transaction[]): number {
  return ledger
    .filter((t) => t.type === "income" && t.direction === "in")
    .reduce((sum, t) => sum + t.amount, 0);
}

/** Net = income - spending. Transfers never affect it. */
export function netBalance(ledger: Transaction[]): number {
  return totalIncome(ledger) - totalSpending(ledger);
}
