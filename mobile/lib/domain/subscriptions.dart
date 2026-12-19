import "../models/transaction.dart";
import "categorizer.dart";

/// Recurring-charge detector mirroring `packages/core/src/subscriptions.ts`.
///
/// Uses median gap + MAD (median absolute deviation) so a skipped month or
/// irregular trial does not poison the period estimate.
class DetectedSubscription {
  final String merchant;
  final int amount;
  final String periodLabel; // "Mingguan", "Bulanan", "Tahunan", "Tagihan rutin"
  final int periodDays;
  final DateTime nextDue;
  final DateTime lastSeen;
  final int occurrences;
  final bool isVariable;

  const DetectedSubscription({
    required this.merchant,
    required this.amount,
    required this.periodLabel,
    required this.periodDays,
    required this.nextDue,
    required this.lastSeen,
    required this.occurrences,
    this.isVariable = false,
  });
}

double _median(List<double> sorted) {
  final n = sorted.length;
  if (n == 0) return 0;
  final mid = n ~/ 2;
  return n.isOdd ? sorted[mid] : (sorted[mid - 1] + sorted[mid]) / 2.0;
}

List<DetectedSubscription> detectSubscriptions(List<Transaction> transactions) {
  final spending = transactions.where((t) => t.isSpending).toList();
  final Map<String, List<Transaction>> groups = {};

  for (final tx in spending) {
    final key = normalizeMerchant(tx.merchantRaw)
        .replaceAll(RegExp(r"[#\d]+"), "")
        .trim();
    if (key.isEmpty) continue;
    groups.putIfAbsent(key, () => []).add(tx);
  }

  final List<DetectedSubscription> results = [];

  for (final entry in groups.entries) {
    final list = entry.value;
    if (list.length < 3) continue;

    list.sort((a, b) => a.occurredAt.compareTo(b.occurredAt));

    final gaps = <double>[];
    for (int i = 1; i < list.length; i++) {
      final days = list[i].occurredAt.difference(list[i - 1].occurredAt).inHours / 24.0;
      if (days >= 1) gaps.add(days);
    }
    if (gaps.length < 2) continue;

    final sortedGaps = List<double>.of(gaps)..sort();
    final medGap = _median(sortedGaps);
    final absDevs = sortedGaps.map((g) => (g - medGap).abs()).toList()..sort();
    final mad = _median(absDevs);

    String? periodLabel;
    int periodDays = medGap.round();
    if ((medGap - 7).abs() <= 2 && mad <= 2) {
      periodLabel = "Mingguan";
      periodDays = 7;
    } else if (medGap >= 26 && medGap <= 34 && mad <= 4) {
      periodLabel = "Bulanan";
      periodDays = 30;
    } else if (medGap >= 85 && medGap <= 96 && mad <= 7) {
      periodLabel = "3 bulanan";
      periodDays = 90;
    } else if (medGap >= 355 && medGap <= 375 && mad <= 10) {
      periodLabel = "Tahunan";
      periodDays = 365;
    }
    if (periodLabel == null) continue;

    final amounts = list.map((t) => t.amount.toDouble()).toList()..sort();
    final medAmount = _median(amounts);
    final maxDrift = amounts.map((a) => (a - medAmount).abs()).reduce((a, b) => a > b ? a : b);
    final isVariable = medAmount > 0 && (maxDrift / medAmount) > 0.15;

    final last = list.last;
    results.add(
      DetectedSubscription(
        merchant: last.merchantRaw,
        amount: last.amount,
        periodLabel: isVariable ? "$periodLabel (variabel)" : periodLabel,
        periodDays: periodDays,
        nextDue: last.occurredAt.add(Duration(days: periodDays)),
        lastSeen: last.occurredAt,
        occurrences: list.length,
        isVariable: isVariable,
      ),
    );
  }

  results.sort((a, b) => a.nextDue.compareTo(b.nextDue));
  return results;
}
