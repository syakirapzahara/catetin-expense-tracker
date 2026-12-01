import "package:flutter/material.dart";
import "../models/transaction.dart";
import "../models/category.dart";
import "../widgets/spending_donut.dart";
import "../utils/money.dart";

// Home: this month's donut, a "needs review" nudge, and the transaction list.
// Uses sample data for now; later it reads the local SQLite ledger.

class HomeScreen extends StatelessWidget {
  final List<Transaction> transactions;
  const HomeScreen({super.key, required this.transactions});

  @override
  Widget build(BuildContext context) {
    final spending = transactions.where((t) => t.isSpending).toList();
    final totalSpending =
        spending.fold<int>(0, (sum, t) => sum + t.amount);

    // Group spending by category for the donut.
    final Map<String, int> byCat = {};
    for (final t in spending) {
      final key = t.categoryKey ?? "uncategorized";
      byCat[key] = (byCat[key] ?? 0) + t.amount;
    }
    final slices = byCat.entries
        .map((e) => DonutSlice(
            e.key, e.value, totalSpending == 0 ? 0 : e.value / totalSpending))
        .toList()
      ..sort((a, b) => b.total.compareTo(a.total));

    final reviewCount = transactions.where((t) => t.needsReview).length;
    final reviewTotal = transactions
        .where((t) => t.needsReview)
        .fold<int>(0, (s, t) => s + t.amount);

    return Scaffold(
      appBar: AppBar(title: const Text("Catetin")),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SpendingDonut(slices: slices, totalSpending: totalSpending),
          const SizedBox(height: 12),
          if (reviewCount > 0) _reviewBanner(context, reviewCount, reviewTotal),
          const SizedBox(height: 12),
          const Text("Transaksi",
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          ...transactions.map(_tile),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {}, // add manual transaction (later)
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _reviewBanner(BuildContext context, int count, int total) {
    return Card(
      color: categoryMeta("uncategorized").color.withOpacity(0.15),
      child: ListTile(
        leading: const Icon(Icons.help_outline),
        title: Text("$count transaksi perlu kategori"),
        subtitle: Text(SpendingDonut._rupiah(total)),
        trailing: const Icon(Icons.chevron_right),
        onTap: () {}, // open review queue (later)
      ),
    );
  }

  Widget _tile(Transaction t) {
    final meta = categoryMeta(t.categoryKey ?? "uncategorized");
    final sign = t.direction == Direction.outflow ? "-" : "+";
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: meta.color.withOpacity(0.2),
        child: Icon(meta.icon, color: meta.color, size: 20),
      ),
      title: Text(t.merchantRaw.isEmpty ? "(tanpa nama)" : t.merchantRaw),
      subtitle: Text(t.needsReview ? "Perlu dicek" : meta.label),
      trailing: Text("$sign${SpendingDonut._rupiah(t.amount)}"),
    );
  }
}
