import "package:flutter/material.dart";
import "../models/transaction.dart";
import "../models/category.dart";
import "../widgets/spending_donut.dart";
import "../utils/money.dart";
import "../data/transaction_repository.dart";
import "review_screen.dart";

// Home: this month's donut, a "needs review" nudge, and the transaction list.
// Reads everything through a TransactionRepository, so swapping the in-memory
// store for SQLite later changes nothing here.

class HomeScreen extends StatefulWidget {
  final TransactionRepository repo;
  const HomeScreen({super.key, required this.repo});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Transaction> _txs = [];
  int _totalSpending = 0;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final txs = await widget.repo.all();
    final total = await widget.repo.totalSpending();
    if (!mounted) return;
    setState(() {
      _txs = txs;
      _totalSpending = total;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final spending = _txs.where((t) => t.isSpending).toList();
    final Map<String, int> byCat = {};
    for (final t in spending) {
      final key = t.categoryKey ?? "uncategorized";
      byCat[key] = (byCat[key] ?? 0) + t.amount;
    }
    final slices = byCat.entries
        .map((e) => DonutSlice(e.key, e.value,
            _totalSpending == 0 ? 0 : e.value / _totalSpending))
        .toList()
      ..sort((a, b) => b.total.compareTo(a.total));

    final review = _txs.where((t) => t.needsReview).toList();
    final reviewTotal = review.fold<int>(0, (s, t) => s + t.amount);

    return Scaffold(
      appBar: AppBar(title: const Text("Catetin")),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            SpendingDonut(slices: slices, totalSpending: _totalSpending),
            const SizedBox(height: 12),
            if (review.isNotEmpty)
              _reviewBanner(context, review.length, reviewTotal),
            const SizedBox(height: 12),
            const Text("Transaksi",
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            ..._txs.map(_tile),
          ],
        ),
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
        subtitle: Text(rupiah(total)),
        trailing: const Icon(Icons.chevron_right),
        onTap: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => ReviewScreen(repo: widget.repo),
            ),
          );
          _load(); // refresh home after user confirms/deletes in Review
        },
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
      trailing: Text("$sign${rupiah(t.amount)}"),
    );
  }
}
