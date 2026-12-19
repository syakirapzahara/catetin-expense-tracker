import "../models/transaction.dart";
import "../models/wallet_account.dart";

/// Two-sided transfer matcher mirroring `packages/core/src/transfer-matcher.ts`.
///
/// Prevents double counting when a user tops up their own e-wallet from a bank:
/// if an opposite-direction move on another own wallet occurs within [window]
/// and [feeTolerance] Rupiah, link both with a shared `transferGroupId` and mark
/// both as `TxType.transfer`.
class TransferMatchResult {
  final Transaction incoming;
  final Transaction? matchedCounterpart;

  const TransferMatchResult({
    required this.incoming,
    this.matchedCounterpart,
  });

  bool get matched => matchedCounterpart != null;
}

TransferMatchResult matchTransfer(
  Transaction incoming,
  List<Transaction> existing,
  List<WalletAccount> wallets, {
  Duration window = const Duration(minutes: 10),
  int feeTolerance = 2500,
}) {
  final ownNames = wallets
      .where((w) => w.isOwnWallet)
      .map((w) => w.name.toLowerCase())
      .toSet();

  if (!ownNames.contains(incoming.accountId.toLowerCase())) {
    return TransferMatchResult(incoming: incoming);
  }

  Transaction? best;
  int bestTimeDiff = 1 << 30;
  int bestAmountDiff = 1 << 30;

  for (final cand in existing) {
    if (cand.id == incoming.id) continue;
    if (cand.direction == incoming.direction) continue;
    if (cand.accountId.toLowerCase() == incoming.accountId.toLowerCase()) continue;
    if (!ownNames.contains(cand.accountId.toLowerCase())) continue;

    final timeDiff = incoming.occurredAt.difference(cand.occurredAt).abs();
    if (timeDiff > window) continue;

    final amountDiff = (incoming.amount - cand.amount).abs();
    if (amountDiff > feeTolerance) continue;

    final timeMs = timeDiff.inMilliseconds;
    if (timeMs < bestTimeDiff ||
        (timeMs == bestTimeDiff && amountDiff < bestAmountDiff)) {
      best = cand;
      bestTimeDiff = timeMs;
      bestAmountDiff = amountDiff;
    }
  }

  if (best == null) {
    return TransferMatchResult(incoming: incoming);
  }

  final groupId = best.transferGroupId ?? "trf_${incoming.occurredAt.millisecondsSinceEpoch}";
  return TransferMatchResult(
    incoming: incoming.copyWith(
      type: TxType.transfer,
      categoryKey: "transfer",
      needsReview: false,
      confidence: 0.98,
      transferGroupId: groupId,
    ),
    matchedCounterpart: best.copyWith(
      type: TxType.transfer,
      categoryKey: "transfer",
      needsReview: false,
      confidence: 0.98,
      transferGroupId: groupId,
    ),
  );
}
