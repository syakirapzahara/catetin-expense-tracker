import { describe, it, expect } from "vitest";
import {
  Transaction,
  addTransaction,
  editTransaction,
  deleteTransaction,
  listInRange,
  totalSpending,
  totalIncome,
  netBalance,
  NewTransactionInput,
} from "../src";

const T0 = Date.parse("2026-11-01T10:00:00Z");
const day = (n: number) => T0 + n * 24 * 60 * 60 * 1000;

function input(p: Partial<NewTransactionInput> & { id: string }): NewTransactionInput {
  return {
    id: p.id,
    accountId: p.accountId ?? "gopay",
    amount: p.amount ?? 50_000,
    currency: "IDR",
    direction: p.direction ?? "out",
    merchantRaw: p.merchantRaw ?? "GoFood",
    occurredAt: p.occurredAt ?? day(0),
    type: p.type,
    confidence: p.confidence,
    needsReview: p.needsReview,
  };
}

describe("ledger: add", () => {
  it("adds a transaction and returns a new list", () => {
    const l0: Transaction[] = [];
    const l1 = addTransaction(l0, input({ id: "a" }));
    expect(l0).toHaveLength(0); // original untouched (pure)
    expect(l1).toHaveLength(1);
    expect(l1[0].id).toBe("a");
    expect(l1[0].type).toBe("expense"); // default
  });

  it("rejects a non-positive amount", () => {
    expect(() => addTransaction([], input({ id: "a", amount: 0 }))).toThrow();
    expect(() => addTransaction([], input({ id: "a", amount: -5 }))).toThrow();
  });

  it("rejects a duplicate id", () => {
    const l1 = addTransaction([], input({ id: "a" }));
    expect(() => addTransaction(l1, input({ id: "a" }))).toThrow(/duplicate/);
  });
});

describe("ledger: edit", () => {
  it("edits the category/type of one transaction", () => {
    const l1 = addTransaction([], input({ id: "a", type: "expense" }));
    const l2 = editTransaction(l1, "a", { type: "transfer", needsReview: false });
    expect(l2[0].type).toBe("transfer");
    expect(l1[0].type).toBe("expense"); // original untouched
  });

  it("throws editing a missing id", () => {
    expect(() => editTransaction([], "nope", { amount: 1 })).toThrow(/not found/);
  });

  it("rejects editing to a non-positive amount", () => {
    const l1 = addTransaction([], input({ id: "a" }));
    expect(() => editTransaction(l1, "a", { amount: 0 })).toThrow();
  });
});

describe("ledger: delete", () => {
  it("deletes by id", () => {
    const l1 = addTransaction([], input({ id: "a" }));
    const l2 = deleteTransaction(l1, "a");
    expect(l2).toHaveLength(0);
    expect(l1).toHaveLength(1); // original untouched
  });

  it("throws deleting a missing id", () => {
    expect(() => deleteTransaction([], "nope")).toThrow(/not found/);
  });
});

describe("ledger: listInRange", () => {
  it("returns only rows in [start,end) sorted newest first", () => {
    let l: Transaction[] = [];
    l = addTransaction(l, input({ id: "d0", occurredAt: day(0) }));
    l = addTransaction(l, input({ id: "d2", occurredAt: day(2) }));
    l = addTransaction(l, input({ id: "d5", occurredAt: day(5) }));
    const got = listInRange(l, day(0), day(3)); // includes d0, d2; excludes d5
    expect(got.map((t) => t.id)).toEqual(["d2", "d0"]);
  });
});

describe("ledger: totals", () => {
  it("totalSpending counts only out-expenses", () => {
    let l: Transaction[] = [];
    l = addTransaction(l, input({ id: "buy", amount: 50_000, type: "expense", direction: "out" }));
    l = addTransaction(l, input({ id: "topup", amount: 100_000, type: "transfer", direction: "out" }));
    l = addTransaction(l, input({ id: "salary", amount: 1_000_000, type: "income", direction: "in" }));
    expect(totalSpending(l)).toBe(50_000); // transfer + income excluded
  });

  it("totalIncome counts only in-income", () => {
    let l: Transaction[] = [];
    l = addTransaction(l, input({ id: "salary", amount: 1_000_000, type: "income", direction: "in" }));
    l = addTransaction(l, input({ id: "buy", amount: 50_000, type: "expense", direction: "out" }));
    expect(totalIncome(l)).toBe(1_000_000);
  });

  it("netBalance = income - spending, transfers ignored", () => {
    let l: Transaction[] = [];
    l = addTransaction(l, input({ id: "salary", amount: 1_000_000, type: "income", direction: "in" }));
    l = addTransaction(l, input({ id: "buy", amount: 50_000, type: "expense", direction: "out" }));
    l = addTransaction(l, input({ id: "topup", amount: 300_000, type: "transfer", direction: "out" }));
    expect(netBalance(l)).toBe(950_000);
  });
});
