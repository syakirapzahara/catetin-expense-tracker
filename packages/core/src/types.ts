// Core domain types for Catetin.
// Framework-free so this logic can be unit-tested on a laptop with no device/server.

/** Which way the money moved for a single transaction. */
export type Direction = "in" | "out";

/**
 * What kind of money event this is.
 * - expense : money actually spent on something (counts toward spending)
 * - income  : money received (salary, refund)
 * - transfer: money moved between the user's OWN wallets (does NOT count as spending)
 */
export type TxType = "expense" | "income" | "transfer";

/** A wallet/account the user owns (bank account, e-wallet, cash). */
export interface Account {
  id: string;
  name: string; // e.g. "BCA", "GoPay", "OVO", "Cash"
  /** True if this is one of the user's own wallets (used for transfer detection). */
  isOwnWallet: boolean;
}

/** A single money event, parsed from a notification or entered manually. */
export interface Transaction {
  id: string;
  accountId: string;
  /** Amount in the smallest currency unit as a positive number (e.g. rupiah). */
  amount: number;
  currency: string; // e.g. "IDR"
  direction: Direction;
  /** Raw merchant/counterparty text from the notification, before categorizing. */
  merchantRaw: string;
  /** Epoch milliseconds the transaction occurred. */
  occurredAt: number;
  type: TxType;
  /** Links the two sides of a matched transfer. Same id on both rows. */
  transferGroupId?: string;
  /** 0..1 how sure the system is about type/category. */
  confidence: number;
  /** True when the system could not decide and needs the user to confirm. */
  needsReview: boolean;
}

/** Tunables for transfer matching. Kept explicit so they are testable. */
export interface TransferMatchConfig {
  /** How far apart in time two sides may be and still match (milliseconds). */
  timeWindowMs: number;
  /** Absolute amount tolerance to absorb admin fees (same currency unit). */
  amountToleranceAbs: number;
  /** Fractional amount tolerance (e.g. 0.01 = 1%). The larger of abs/frac is used. */
  amountToleranceFrac: number;
}

export const DEFAULT_TRANSFER_CONFIG: TransferMatchConfig = {
  timeWindowMs: 10 * 60 * 1000, // 10 minutes
  amountToleranceAbs: 2500, // ~admin fee in IDR
  amountToleranceFrac: 0.01, // 1%
};
