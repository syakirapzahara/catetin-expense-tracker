import { describe, it, expect } from "vitest";
import {
  Transaction,
  detectSubscriptions,
  dueWithin,
  median,
  mad,
  coefficientOfVariation,
  classifyPeriod,
} from "../src";

const T0 = Date.parse("2026-06-01T00:00:00Z");
const DAY = 24 * 60 * 60 * 1000;
const day = (n: number) => T0 + n * DAY;

let seq = 0;
function charge(merchant: string, dayN: number, amount: number): Transaction {
  seq += 1;
  return {
    id: `c${seq}`,
    accountId: "gopay",
    amount,
    currency: "IDR",
    direction: "out",
    merchantRaw: merchant,
    occurredAt: day(dayN),
    type: "expense",
    confidence: 0.8,
    needsReview: false,
  };
}

// --- robust stats -----------------------------------------------------------

describe("robust statistics", () => {
  it("median handles odd and even lengths", () => {
    expect(median([3, 1, 2])).toBe(2);
    expect(median([4, 1, 2, 3])).toBe(2.5);
  });

  it("mad is robust to an outlier", () => {
    // gaps mostly 30, one wild 200 — median/mad barely move
    expect(median([30, 30, 31, 29, 200])).toBe(30);
    expect(mad([30, 30, 31, 29, 200])).toBeLessThanOrEqual(1);
  });

  it("coefficientOfVariation is ~0 for stable amounts", () => {
    expect(coefficientOfVariation([49000, 49000, 49000])).toBeCloseTo(0, 5);
  });

  it("classifyPeriod maps gaps to cycles", () => {
    expect(classifyPeriod(7, 4)).toBe("weekly");
    expect(classifyPeriod(30, 4)).toBe("monthly");
    expect(classifyPeriod(31, 4)).toBe("monthly");
    expect(classifyPeriod(90, 4)).toBe("quarterly");
    expect(classifyPeriod(365, 4)).toBe("yearly");
    expect(classifyPeriod(45, 4)).toBeNull(); // irregular
  });
});

// --- detection --------------------------------------------------------------

describe("detectSubscriptions", () => {
  it("detects a monthly subscription with a stable amount", () => {
    const txs = [
      charge("Netflix", 0, 54000),
      charge("Netflix", 30, 54000),
      charge("Netflix", 61, 54000),
      charge("Netflix", 91, 54000),
    ];
    const subs = detectSubscriptions(txs, undefined, day(100));
    expect(subs).toHaveLength(1);
    expect(subs[0].merchant).toBe("netflix");
    expect(subs[0].period).toBe("monthly");
    expect(subs[0].occurrences).toBe(4);
    expect(subs[0].confidence).toBeGreaterThan(0.6);
  });

  it("predicts the next due date ~one period after the last charge", () => {
    const txs = [
      charge("Spotify", 0, 54990),
      charge("Spotify", 30, 54990),
      charge("Spotify", 60, 54990),
    ];
    const subs = detectSubscriptions(txs, undefined, day(65));
    const sub = subs[0];
    const expected = day(60) + sub.periodDays * DAY;
    expect(Math.abs(sub.nextDue - expected)).toBeLessThan(DAY); // within a day
  });

  it("ignores merchants with too few charges", () => {
    const txs = [charge("Netflix", 0, 54000), charge("Netflix", 30, 54000)];
    expect(detectSubscriptions(txs, undefined, day(40))).toHaveLength(0);
  });

  it("does NOT flag irregular one-off purchases", () => {
    const txs = [
      charge("GoFood", 0, 40000),
      charge("GoFood", 3, 55000),
      charge("GoFood", 19, 20000),
      charge("GoFood", 20, 90000),
    ];
    // gaps 3,16,1 -> median ~3, not a named cycle -> no subscription
    expect(detectSubscriptions(txs, undefined, day(30))).toHaveLength(0);
  });

  it("classifies a regular-date but varying-amount charge as a variable bill", () => {
    const txs = [
      charge("PLN", 0, 150000),
      charge("PLN", 30, 220000),
      charge("PLN", 60, 180000),
      charge("PLN", 90, 300000),
    ];
    const subs = detectSubscriptions(txs, undefined, day(95));
    expect(subs).toHaveLength(1);
    expect(subs[0].period).toBe("variable-bill");
  });

  it("survives one skipped month (robust to the outlier gap)", () => {
    const txs = [
      charge("Disney", 0, 39000),
      charge("Disney", 30, 39000),
      // skipped ~month here
      charge("Disney", 90, 39000),
      charge("Disney", 120, 39000),
    ];
    // gaps: 30, 60, 30 -> median 30 -> still monthly
    const subs = detectSubscriptions(txs, undefined, day(125));
    expect(subs[0].period).toBe("monthly");
  });
});

describe("dueWithin", () => {
  it("returns subscriptions due inside the horizon", () => {
    const txs = [
      charge("Netflix", 0, 54000),
      charge("Netflix", 30, 54000),
      charge("Netflix", 60, 54000),
    ];
    const now = day(61);
    const subs = detectSubscriptions(txs, undefined, now);
    const soon = dueWithin(subs, 35, now); // next due ~day 90, within 35 days
    expect(soon).toHaveLength(1);
  });
});
