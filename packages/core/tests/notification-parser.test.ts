import { describe, it, expect } from "vitest";
import {
  parseRupiah,
  detectDirection,
  extractMerchant,
  parseNotification,
} from "../src";

describe("parseRupiah", () => {
  it("parses Rp with thousands dots", () => {
    expect(parseRupiah("Pembayaran GoFood Rp45.000 berhasil")).toBe(45_000);
  });

  it("parses with a space after Rp", () => {
    expect(parseRupiah("Transaksi Rp 1.250.500 sukses")).toBe(1_250_500);
  });

  it("parses IDR with comma thousands then drops decimals", () => {
    // "45.000,00" -> comma is decimal -> 45000
    expect(parseRupiah("Total 45.000,00")).toBe(45_000);
  });

  it("parses a big grouped number without Rp prefix", () => {
    expect(parseRupiah("Belanja 1.000.000 di toko")).toBe(1_000_000);
  });

  it("returns null when there is no amount", () => {
    expect(parseRupiah("Promo spesial untukmu hari ini")).toBeNull();
  });
});

describe("detectDirection", () => {
  it("detects money in", () => {
    expect(detectDirection("saldo masuk rp100.000")).toBe("in");
    expect(detectDirection("refund diterima")).toBe("in");
  });

  it("detects money out", () => {
    expect(detectDirection("pembayaran berhasil")).toBe("out");
    expect(detectDirection("transaksi terdebet")).toBe("out");
  });

  it("defaults to out when unknown", () => {
    expect(detectDirection("notifikasi tanpa kata kunci")).toBe("out");
  });
});

describe("extractMerchant", () => {
  it("picks the name after 'ke'", () => {
    expect(extractMerchant("Transfer ke BUDI berhasil")).toBe("BUDI");
  });

  it("picks the name after 'di'", () => {
    expect(extractMerchant("Pembayaran di INDOMARET")).toBe("INDOMARET");
  });

  it("falls back to an uppercase run", () => {
    expect(extractMerchant("Trx SHOPEE Rp50.000")).toBe("SHOPEE");
  });
});

describe("parseNotification: real-world strings", () => {
  it("parses a GoFood spend", () => {
    const p = parseNotification("Pembayaran GoFood Rp45.000 berhasil")!;
    expect(p).not.toBeNull();
    expect(p.amount).toBe(45_000);
    expect(p.direction).toBe("out");
    expect(p.merchantRaw.toLowerCase()).toContain("gofood");
    expect(p.confidence).toBeGreaterThan(0.5);
  });

  it("parses a bank Shopee debit (merchant only, not the item)", () => {
    const p = parseNotification("Transaksi Rp250.000 ke SHOPEE berhasil")!;
    expect(p.amount).toBe(250_000);
    expect(p.direction).toBe("out");
    expect(p.merchantRaw).toContain("SHOPEE");
  });

  it("flags a top-up as a transfer", () => {
    const p = parseNotification("Top Up GoPay Rp100.000 berhasil")!;
    expect(p.amount).toBe(100_000);
    expect(p.looksLikeTransfer).toBe(true);
  });

  it("parses incoming money as direction in", () => {
    const p = parseNotification("Saldo masuk Rp100.000 ke GoPay")!;
    expect(p.direction).toBe("in");
    expect(p.amount).toBe(100_000);
  });

  it("returns null when no amount is present (app will ask the user)", () => {
    expect(parseNotification("Jangan lewatkan promo hari ini")).toBeNull();
  });

  it("low confidence when amount found but no clear merchant", () => {
    const p = parseNotification("Rp30.000")!;
    expect(p.amount).toBe(30_000);
    expect(p.confidence).toBeLessThan(0.7);
  });
});
