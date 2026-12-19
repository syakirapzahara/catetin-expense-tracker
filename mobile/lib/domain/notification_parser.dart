import "../models/category_rule.dart";
import "../models/transaction.dart";
import "../models/wallet_account.dart";
import "categorizer.dart";

/// Pure Dart notification parser mirroring `packages/core/src/notification-parser.ts`.
///
/// Turns raw Indonesian bank/e-wallet notification text into a structured
/// [Transaction] draft ready for transfer matching and storage.

int? parseRupiah(String raw) {
  final match = RegExp(
    r"(?:Rp\.?\s*|IDR\s*)(\d{1,3}(?:[.,]\d{3})+|\d+)",
    caseSensitive: false,
  ).firstMatch(raw);
  if (match == null) return null;
  final digits = match.group(1)!.replaceAll(RegExp(r"[.,]"), "");
  final value = int.tryParse(digits);
  return (value != null && value > 0) ? value : null;
}

Direction detectDirection(String raw) {
  final lower = raw.toLowerCase();
  const inflowHints = [
    "diterima",
    "terima",
    "masuk",
    "kredit",
    "gaji",
    "cashback",
    "refund",
    "pengembalian",
  ];
  for (final hint in inflowHints) {
    if (lower.contains(hint)) return Direction.inflow;
  }
  return Direction.outflow;
}

String extractMerchant(String raw) {
  // Try patterns like "di <Merchant>", "ke <Merchant>", "dari <Merchant>".
  final prepos = RegExp(
    r"\b(?:di|ke|dari|at|to)\s+([A-Za-z0-9 &'.\-]{2,36})",
    caseSensitive: false,
  ).firstMatch(raw);
  if (prepos != null) {
    final cleaned = prepos
        .group(1)!
        .replaceAll(RegExp(r"\s+(sebesar|senilai|berhasil|sukses|pada).*$", caseSensitive: false), "")
        .trim();
    if (cleaned.isNotEmpty) return cleaned;
  }
  // Fallback: strip currency token and common boilerplate.
  final stripped = raw
      .replaceAll(RegExp(r"(?:Rp\.?\s*|IDR\s*)[\d.,]+", caseSensitive: false), "")
      .replaceAll(RegExp(r"\b(pembayaran|transaksi|berhasil|sukses|debit|kredit)\b", caseSensitive: false), "")
      .replaceAll(RegExp(r"\s+"), " ")
      .trim();
  return stripped.isEmpty ? "Transaksi" : stripped.substring(0, stripped.length.clamp(0, 32));
}

String guessAccountFromText(String raw, List<WalletAccount> wallets) {
  final lower = raw.toLowerCase();
  for (final w in wallets) {
    if (lower.contains(w.name.toLowerCase())) return w.name;
  }
  return wallets.isNotEmpty ? wallets.first.name : "BCA";
}

/// Parse a raw payment notification string into a [Transaction], or null if no
/// valid Rupiah amount can be extracted.
Transaction? parseNotificationToTransaction(
  String rawText, {
  required List<CategoryRule> userRules,
  required List<WalletAccount> wallets,
  DateTime? occurredAt,
}) {
  final amount = parseRupiah(rawText);
  if (amount == null) return null;

  final direction = detectDirection(rawText);
  final merchant = extractMerchant(rawText);
  final account = guessAccountFromText(rawText, wallets);
  final lower = rawText.toLowerCase();

  final isTopUpKeyword = lower.contains("top up") ||
      lower.contains("topup") ||
      lower.contains("isi saldo");
  final mentionsOwnWallet = wallets.any(
    (w) => w.isOwnWallet && lower.contains(w.name.toLowerCase()),
  );

  TxType type;
  String? categoryKey;
  double confidence;
  bool needsReview;

  if (isTopUpKeyword && mentionsOwnWallet) {
    type = TxType.transfer;
    categoryKey = "transfer";
    confidence = 0.92;
    needsReview = false;
  } else if (direction == Direction.inflow) {
    type = TxType.income;
    categoryKey = "income";
    confidence = 0.90;
    needsReview = false;
  } else {
    type = TxType.expense;
    final guess = categorizeMerchant(merchant, userRules: userRules);
    if (guess.categoryKey == "transfer") {
      type = TxType.transfer;
      categoryKey = "transfer";
      confidence = guess.confidence;
      needsReview = false;
    } else {
      categoryKey = guess.categoryKey;
      confidence = guess.confidence;
      needsReview = guess.needsReview;
    }
  }

  final ts = occurredAt ?? DateTime.now();
  return Transaction(
    id: "tx_${ts.microsecondsSinceEpoch}",
    accountId: account,
    amount: amount,
    direction: direction,
    type: type,
    merchantRaw: merchant,
    categoryKey: categoryKey,
    occurredAt: ts,
    source: TxSource.notification,
    confidence: confidence,
    needsReview: needsReview,
  );
}
