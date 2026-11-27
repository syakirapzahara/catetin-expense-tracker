import { describe, it, expect } from "vitest";
import {
  Transaction,
  CategoryKey,
  CategoryRule,
  categorize,
  learnRule,
  normalizeMerchant,
  spendingByCategory,
  UNCATEGORIZED,
} from "../src";

function tx(p: Partial<Transaction> & { id: string }): Transaction {
  return {
    id: p.id,
    accountId: p.accountId ?? "gopay",
    amount: p.amount ?? 50_000,
    currency: "IDR",
    direction: p.direction ?? "out",
    merchantRaw: p.merchantRaw ?? "",
    occurredAt: p.occurredAt ?? 0,
    type: p.type ?? "expense",
    confidence: p.confidence ?? 0.5,
    needsReview: p.needsReview ?? false,
  };
}

describe("categorize: keyword map", () => {
  it("maps GoFood to food", () => {
    const g = categorize("GOFOOD JAKARTA PUSAT");
    expect(g.category).toBe("food");
    expect(g.source).toBe("keyword");
  });

  it("maps Indomaret to groceries", () => {
    expect(categorize("INDOMARET 123").category).toBe("groceries");
  });

  it("maps Shopee to shopping", () => {
    expect(categorize("SHOPEE PAYMENT").category).toBe("shopping");
  });

  it("prefers the specific key: ShopeeFood -> food, not shopping", () => {
    expect(categorize("SHOPEEFOOD ORDER").category).toBe("food");
  });

  it("maps PLN to bills", () => {
    expect(categorize("PLN TOKEN").category).toBe("bills");
  });

  it("maps Netflix to entertainment", () => {
    expect(categorize("NETFLIX.COM").category).toBe("entertainment");
  });
});

describe("categorize: unknown + user rules", () => {
  it("returns uncategorized with low confidence when nothing matches", () => {
    const g = categorize("Trf ke BUDI");
    expect(g.category).toBe(UNCATEGORIZED);
    expect(g.source).toBe("none");
    expect(g.confidence).toBeLessThan(0.5);
  });

  it("user rule overrides and matches by substring", () => {
    const rules: CategoryRule[] = [{ keyword: "budi", category: "transfer" }];
    const g = categorize("Trf ke BUDI", rules);
    expect(g.category).toBe("transfer");
    expect(g.source).toBe("user-rule");
    expect(g.confidence).toBeGreaterThan(0.9);
  });

  it("user rule beats the keyword map", () => {
    // User insists Shopee charges are "bills" for them.
    const rules: CategoryRule[] = [{ keyword: "shopee", category: "bills" }];
    expect(categorize("SHOPEE PAYMENT", rules).category).toBe("bills");
  });

  it("empty merchant -> uncategorized, confidence 0", () => {
    const g = categorize("   ");
    expect(g.category).toBe(UNCATEGORIZED);
    expect(g.confidence).toBe(0);
  });
});

describe("learnRule", () => {
  it("adds a new rule from a correction", () => {
    const r1 = learnRule([], "Warung Bu Sri", "food");
    expect(r1).toHaveLength(1);
    expect(categorize("WARUNG BU SRI", r1).category).toBe("food");
  });

  it("newest correction overrides an older one for the same merchant", () => {
    let rules = learnRule([], "Kopi Kenangan", "food");
    rules = learnRule(rules, "Kopi Kenangan", "entertainment");
    expect(rules).toHaveLength(1); // not duplicated
    expect(categorize("KOPI KENANGAN", rules).category).toBe("entertainment");
  });
});

describe("normalizeMerchant", () => {
  it("lowercases and collapses whitespace", () => {
    expect(normalizeMerchant("  GO   FOOD  ")).toBe("go food");
  });
});

describe("spendingByCategory", () => {
  const catOf = (t: Transaction): CategoryKey => categorize(t.merchantRaw).category;

  it("groups out-expenses by category and computes fractions", () => {
    const txs = [
      tx({ id: "1", merchantRaw: "GOFOOD", amount: 60_000 }),
      tx({ id: "2", merchantRaw: "GRABFOOD", amount: 40_000 }),
      tx({ id: "3", merchantRaw: "SHOPEE", amount: 100_000 }),
    ];
    const got = spendingByCategory(txs, catOf);
    const food = got.find((g) => g.category === "food")!;
    const shopping = got.find((g) => g.category === "shopping")!;
    expect(food.total).toBe(100_000); // 60k + 40k
    expect(shopping.total).toBe(100_000);
    expect(food.fraction).toBeCloseTo(0.5, 5);
    // biggest/tied first; both 100k so order is stable by sort
    expect(got[0].total).toBe(100_000);
  });

  it("excludes transfers and income from the donut", () => {
    const txs = [
      tx({ id: "buy", merchantRaw: "GOFOOD", amount: 50_000, type: "expense", direction: "out" }),
      tx({ id: "tp", merchantRaw: "TOP UP GOPAY", amount: 100_000, type: "transfer", direction: "out" }),
      tx({ id: "sal", merchantRaw: "GAJI", amount: 1_000_000, type: "income", direction: "in" }),
    ];
    const got = spendingByCategory(txs, catOf);
    const total = got.reduce((s, g) => s + g.total, 0);
    expect(total).toBe(50_000); // only the expense
  });

  it("buckets unknown merchants as uncategorized (the review slice)", () => {
    const txs = [
      tx({ id: "known", merchantRaw: "GOFOOD", amount: 50_000 }),
      tx({ id: "unknown", merchantRaw: "Trf ke BUDI", amount: 50_000 }),
    ];
    const got = spendingByCategory(txs, catOf);
    const review = got.find((g) => g.category === UNCATEGORIZED)!;
    expect(review.total).toBe(50_000);
    expect(review.fraction).toBeCloseTo(0.5, 5);
  });
});
