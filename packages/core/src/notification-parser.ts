// Notification parser: step 3 of Catetin.
//
// The Android capture layer hands us the raw TEXT of a payment notification.
// This parser turns that text into a draft transaction: amount, direction,
// merchant, and a rough confidence. The platform-specific part (reading the
// notification) lives in the mobile app; THIS logic is pure and shared, so it
// is unit-tested on a laptop with real-world Indonesian notification strings.
//
// It never guesses silently: if it cannot find an amount, it returns null and
// the app asks the user. If the merchant is unclear, confidence is low and the
// transaction is flagged for review.

import { Direction } from "./types";

/** A draft transaction parsed from a notification, before categorizing. */
export interface ParsedNotification {
  amount: number; // smallest currency unit (rupiah), always positive
  currency: string; // "IDR" for now
  direction: Direction; // "out" for spend/top-up, "in" for money received
  merchantRaw: string; // best-effort merchant/counterparty text
  /** 0..1 — how sure the parse is. Low => the app should ask the user. */
  confidence: number;
  /** True when the text hints this is a top-up / transfer, not a plain spend. */
  looksLikeTransfer: boolean;
}

/** Words that signal money LEAVING the account. */
const OUT_HINTS = [
  "pembayaran",
  "bayar",
  "pembelian",
  "transaksi",
  "terdebet",
  "terdebit",
  "debit",
  "transfer ke",
  "top up",
  "topup",
  "pengeluaran",
  "payment",
  "purchase",
];

/** Words that signal money COMING IN. */
const IN_HINTS = [
  "diterima",
  "masuk",
  "saldo masuk",
  "kredit",
  "refund",
  "cashback",
  "received",
  "gaji",
];

const TRANSFER_HINTS = [
  "top up",
  "topup",
  "top-up",
  "isi saldo",
  "transfer ke",
  "ke gopay",
  "ke ovo",
  "ke dana",
];

/**
 * Parse an Indonesian rupiah amount out of free text.
 * Handles: "Rp45.000", "Rp 45.000", "IDR 45,000", "45.000,00", "Rp1.250.500".
 * Returns the integer rupiah value, or null if no amount is found.
 *
 * Indonesian convention: "." is the THOUSANDS separator, "," is the decimal.
 */
export function parseRupiah(text: string): number | null {
  // Find a number that follows Rp / IDR, or a standalone grouped number.
  const re = /(?:rp|idr)\s*\.?\s*([0-9][0-9.,]*)|(\b[0-9]{1,3}(?:\.[0-9]{3})+(?:,[0-9]{1,2})?\b)/i;
  const m = text.match(re);
  if (!m) return null;
  const raw = (m[1] ?? m[2] ?? "").trim();
  if (raw.length === 0) return null;

  // Strip the decimal part (",xx") — we track whole rupiah.
  let intPart = raw;
  const commaIdx = raw.lastIndexOf(",");
  if (commaIdx !== -1) {
    // Treat comma as decimal separator: keep only the part before it.
    intPart = raw.slice(0, commaIdx);
  }
  // Remove thousands dots and any stray spaces.
  const digits = intPart.replace(/[.\s]/g, "");
  if (!/^[0-9]+$/.test(digits)) return null;
  const value = parseInt(digits, 10);
  return Number.isFinite(value) && value > 0 ? value : null;
}

/** Decide direction from hint words; defaults to "out" (most notifications). */
export function detectDirection(lower: string): Direction {
  for (const h of IN_HINTS) if (lower.includes(h)) return "in";
  for (const h of OUT_HINTS) if (lower.includes(h)) return "out";
  return "out";
}

/**
 * Best-effort merchant extraction. Looks for a known pattern "ke <NAME>",
 * "di <NAME>", or "<NAME> berhasil"; otherwise returns the longest UPPERCASE
 * run (bank notifications often put the merchant in caps). Falls back to "".
 */
export function extractMerchant(text: string): string {
  // "... ke GoPay", "... di INDOMARET", "... ke BUDI"
  const kePattern = text.match(/\b(?:ke|di|at|to)\s+([A-Za-z0-9 .&'-]{2,40})/i);
  if (kePattern) {
    return kePattern[1].replace(/\b(berhasil|sukses|telah)\b.*$/i, "").trim();
  }
  // Longest UPPERCASE token run (merchant often shouted in caps).
  const caps = text.match(/\b([A-Z][A-Z0-9 .&'-]{2,40})\b/);
  if (caps) return caps[1].trim();
  return "";
}

/**
 * Parse a full notification into a draft transaction.
 * Returns null only when no amount can be found (then the app asks the user).
 */
export function parseNotification(
  text: string,
  currency = "IDR"
): ParsedNotification | null {
  const amount = parseRupiah(text);
  if (amount === null) return null;

  const lower = text.toLowerCase();
  const direction = detectDirection(lower);
  const merchantRaw = extractMerchant(text);
  const looksLikeTransfer = TRANSFER_HINTS.some((h) => lower.includes(h));

  // Confidence: amount found is the big win; a merchant adds to it.
  let confidence = 0.5; // amount parsed
  if (merchantRaw.length > 0) confidence += 0.3;
  if (IN_HINTS.some((h) => lower.includes(h)) || OUT_HINTS.some((h) => lower.includes(h)))
    confidence += 0.1;
  confidence = Math.min(1, confidence);

  return { amount, currency, direction, merchantRaw, confidence, looksLikeTransfer };
}
