// Dart model mirroring the core Transaction type (packages/core/src/types.ts).
// Kept framework-free so screens, domain logic, and local storage share one shape.

enum TxType { expense, income, transfer }

enum Direction { inflow, outflow }

enum TxSource { notification, manual, email }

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
  final TxSource source;
  final double confidence; // 0..1
  final bool needsReview;
  final String? transferGroupId;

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
    this.source = TxSource.notification,
    this.confidence = 0.5,
    this.needsReview = false,
    this.transferGroupId,
  });

  /// Real spending only: outflow expenses, never transfers or income.
  bool get isSpending => type == TxType.expense && direction == Direction.outflow;

  int get confidencePercent => (confidence.clamp(0.0, 1.0) * 100).round();

  Transaction copyWith({
    String? id,
    String? accountId,
    int? amount,
    String? currency,
    Direction? direction,
    TxType? type,
    String? merchantRaw,
    String? categoryKey,
    bool clearCategory = false,
    String? note,
    DateTime? occurredAt,
    TxSource? source,
    double? confidence,
    bool? needsReview,
    String? transferGroupId,
  }) {
    return Transaction(
      id: id ?? this.id,
      accountId: accountId ?? this.accountId,
      amount: amount ?? this.amount,
      currency: currency ?? this.currency,
      direction: direction ?? this.direction,
      type: type ?? this.type,
      merchantRaw: merchantRaw ?? this.merchantRaw,
      categoryKey: clearCategory ? null : (categoryKey ?? this.categoryKey),
      note: note ?? this.note,
      occurredAt: occurredAt ?? this.occurredAt,
      source: source ?? this.source,
      confidence: confidence ?? this.confidence,
      needsReview: needsReview ?? this.needsReview,
      transferGroupId: transferGroupId ?? this.transferGroupId,
    );
  }
}
