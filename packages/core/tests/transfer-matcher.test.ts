import { describe, it, expect } from "vitest";
import {
  Account,
  Transaction,
  matchTransfers,
  totalSpending,
  isCandidatePair,
  DEFAULT_TRANSFER_CONFIG,
} from "../src";

// --- test helpers -----------------------------------------------------------

const accounts: Account[] = [
  { id: "bca", name: "BCA", isOwnWallet: true },
  { id: "gopay", name: "GoPay", isOwnWallet: true },
  { id: "ovo", name: "OVO", isOwnWallet: true },
  { id: "merchant", name: "External", isOwnWallet: false },
];

let seq = 0;
function tx(partial: Partial<Transaction>): Transaction {
  seq += 1;
  return {
    id: partial.id ?? `t${seq}`,
    accountId: partial.accountId ?? "bca",
    amount: partial.amount ?? 100_000,
    currency: "IDR",
    direction: partial.direction ?? "out",
    merchantRaw: partial.merchantRaw ?? "",
    occurredAt: partial.occurredAt ?? Date.parse("2026-11-01T10:00:00Z"),
    type: partial.type ?? "expense",
    transferGroupId: partial.transferGroupId,
    confidence: partial.confidence ?? 0.5,
    needsReview: partial.needsReview ?? false,
  };
}

const T0 = Date.parse("2026-11-01T10:00:00Z");
const min = (n: number) => T0 + n * 60_000;

// --- the core story ---------------------------------------------------------

describe("transfer matching (no double counting)", () => {
  it("pairs a bank→wallet top-up and marks both as transfer", () => {
    const txs = [
      tx({ id: "out", accountId: "bca", direction: "out", amount: 100_000, occurredAt: min(0), merchantRaw: "Top Up GoPay" }),
      tx({ id: "in", accountId: "gopay", direction: "in", amount: 100_000, occurredAt: min(1), merchantRaw: "Saldo masuk" }),
    ];
    const res = matchTransfers(txs, accounts);
    const out = res.transactions.find((t) => t.id === "out")!;
    const inn = res.transactions.find((t) => t.id === "in")!;

    expect(out.type).toBe("transfer");
    expect(inn.type).toBe("transfer");
    expect(out.transferGroupId).toBeDefined();
    expect(out.transferGroupId).toBe(inn.transferGroupId);
    expect(res.matchedGroupIds).toHaveLength(1);
  });

  it("does NOT double count: top-up + purchase = only the purchase", () => {
    const txs = [
      // Top up 100k from bank into GoPay (two sides).
      tx({ id: "tb", accountId: "bca", direction: "out", amount: 100_000, occurredAt: min(0), merchantRaw: "Top Up GoPay" }),
      tx({ id: "tg", accountId: "gopay", direction: "in", amount: 100_000, occurredAt: min(1) }),
      // Real purchase: GoFood 50k from GoPay.
      tx({ id: "buy", accountId: "gopay", direction: "out", amount: 50_000, occurredAt: min(30), merchantRaw: "GoFood", type: "expense" }),
    ];
    const res = matchTransfers(txs, accounts);
    // Only the 50k purchase counts, NOT 150k.
    expect(totalSpending(res.transactions)).toBe(50_000);
  });

  it("absorbs an admin fee within tolerance (100,000 vs 100,500)", () => {
    const txs = [
      tx({ id: "out", accountId: "bca", direction: "out", amount: 100_500, occurredAt: min(0) }),
      tx({ id: "in", accountId: "gopay", direction: "in", amount: 100_000, occurredAt: min(1) }),
    ];
    const res = matchTransfers(txs, accounts);
    expect(res.matchedGroupIds).toHaveLength(1);
  });

  it("does NOT match when amounts differ beyond tolerance", () => {
    const txs = [
      tx({ id: "out", accountId: "bca", direction: "out", amount: 100_000, occurredAt: min(0) }),
      tx({ id: "in", accountId: "gopay", direction: "in", amount: 70_000, occurredAt: min(1) }),
    ];
    const res = matchTransfers(txs, accounts);
    expect(res.matchedGroupIds).toHaveLength(0);
  });

  it("does NOT match when outside the time window", () => {
    const txs = [
      tx({ id: "out", accountId: "bca", direction: "out", amount: 100_000, occurredAt: min(0) }),
      tx({ id: "in", accountId: "gopay", direction: "in", amount: 100_000, occurredAt: min(30) }),
    ];
    const res = matchTransfers(txs, accounts);
    expect(res.matchedGroupIds).toHaveLength(0);
  });

  it("does NOT treat a spend to an external merchant as a transfer", () => {
    const txs = [
      tx({ id: "out", accountId: "gopay", direction: "out", amount: 100_000, occurredAt: min(0), merchantRaw: "GoFood" }),
      tx({ id: "in", accountId: "merchant", direction: "in", amount: 100_000, occurredAt: min(1) }),
    ];
    const res = matchTransfers(txs, accounts);
    expect(res.matchedGroupIds).toHaveLength(0);
    expect(totalSpending(res.transactions)).toBe(100_000);
  });

  it("picks the closest match when two candidates qualify", () => {
    const txs = [
      tx({ id: "out", accountId: "bca", direction: "out", amount: 100_000, occurredAt: min(0) }),
      tx({ id: "in_far", accountId: "gopay", direction: "in", amount: 100_000, occurredAt: min(9) }),
      tx({ id: "in_near", accountId: "ovo", direction: "in", amount: 100_000, occurredAt: min(1) }),
    ];
    const res = matchTransfers(txs, accounts);
    const out = res.transactions.find((t) => t.id === "out")!;
    const near = res.transactions.find((t) => t.id === "in_near")!;
    expect(out.transferGroupId).toBe(near.transferGroupId);
    expect(res.matchedGroupIds).toHaveLength(1);
  });

  it("flags an unpaired top-up as unresolved for user review", () => {
    const txs = [
      tx({ id: "lonely", accountId: "bca", direction: "out", amount: 100_000, occurredAt: min(0), merchantRaw: "Top Up GoPay" }),
    ];
    const res = matchTransfers(txs, accounts);
    expect(res.unresolvedTransferIds).toContain("lonely");
  });
});

describe("isCandidatePair", () => {
  it("rejects same-direction pairs", () => {
    const a = tx({ accountId: "bca", direction: "out", occurredAt: min(0) });
    const b = tx({ accountId: "gopay", direction: "out", occurredAt: min(1) });
    const acc = new Map(accounts.map((x) => [x.id, x]));
    expect(isCandidatePair(a, b, acc, DEFAULT_TRANSFER_CONFIG)).toBe(false);
  });
});
