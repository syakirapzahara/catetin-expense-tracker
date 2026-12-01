// Dart model mirroring the core Transaction type (packages/core/src/types.ts).
// Kept framework-free so screens and the local database share one shape.

enum TxType { expense, income, transfer }

enum Direction { inflow, outflow }

class Transaction {
  final String id;
  final String accountId;
  final int amount; // smallest currency unit (rupiah), positive
  final String currency;
  final Direction direction;
  final TxType type;
  final String merchantRaw;
  final String? categoryKey;
  final String? note;
  final DateTime occurredAt;
  final double confidence; // 0..1
  final bool needsReview;

  const Transaction({
    required this.id,
    required this.accountId,
    required this.amount,
    this.currency = "IDR",
    required this.direction,
    required this.type,
    required this.merchantRaw,
    this.categoryKey,
    this.note,
    required this.occurredAt,
    this.confidence = 0.5,
    this.needsReview = false,
  });

  bool get isSpending => type == TxType.expense && direction == Direction.outflow;
}
