import "package:flutter/material.dart";
import "../data/transaction_repository.dart";
import "../models/transaction.dart";
import "../models/category.dart";
import "../utils/money.dart";

/// Review screen — shows every transaction flagged [needsReview] or low-confidence.
///
/// The user can:
///   • confirm the guessed category (tap ✓),
///   • pick a different category (tap the category chip to open a picker),
///   • delete a transaction that was mis-parsed (swipe left).
///
/// Once confirmed the transaction leaves this list and goes into the donut.
class ReviewScreen extends StatefulWidget {
  final TransactionRepository repo;

  const ReviewScreen({super.key, required this.repo});

  @override
  State<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends State<ReviewScreen> {
  List<Transaction> _pending = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final all = await widget.repo.listAll();
    setState(() {
      _pending = all
          .where((t) => t.needsReview || t.confidence < 0.6)
          .toList()
        ..sort((a, b) => b.occurredAt.compareTo(a.occurredAt));
      _loading = false;
    });
  }

  Future<void> _confirm(Transaction tx, String? newCategoryKey) async {
    await widget.repo.confirmCategory(tx.id, newCategoryKey ?? tx.categoryKey);
    await _load();
  }

  Future<void> _delete(Transaction tx) async {
    await widget.repo.delete(tx.id);
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text("Perlu Dicek"),
        actions: [
          if (!_loading && _pending.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.error,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    "${_pending.length}",
                    style: const TextStyle(color: Colors.white, fontSize: 12),
                  ),
                ),
              ),
            ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _pending.isEmpty
              ? _EmptyState()
              : ListView.builder(
                  itemCount: _pending.length,
                  itemBuilder: (context, i) => _ReviewTile(
                    tx: _pending[i],
                    onConfirm: (cat) => _confirm(_pending[i], cat),
                    onDelete: () => _delete(_pending[i]),
                  ),
                ),
    );
  }
}

// ── Individual review tile ────────────────────────────────────────────────────

class _ReviewTile extends StatelessWidget {
  final Transaction tx;
  final void Function(String? categoryKey) onConfirm;
  final VoidCallback onDelete;

  const _ReviewTile({
    required this.tx,
    required this.onConfirm,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final meta = categoryMeta(tx.categoryKey ?? "uncategorized");
    final isOut = tx.direction == Direction.outflow;

    return Dismissible(
      key: Key(tx.id),
      direction: DismissDirection.endToStart,
      background: Container(
        color: Colors.red,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      onDismissed: (_) => onDelete(),
      child: Card(
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top row: merchant + amount
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      tx.merchantRaw,
                      style: const TextStyle(
                          fontWeight: FontWeight.w600, fontSize: 15),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Text(
                    "${isOut ? '−' : '+'}${rupiah(tx.amount)}",
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: isOut ? Colors.red[700] : Colors.green[700],
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 6),

              // Bottom row: category chip + confidence + confirm button
              Row(
                children: [
                  // Category chip — tappable to change
                  GestureDetector(
                    onTap: () => _pickCategory(context),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: meta.color.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: meta.color.withOpacity(0.5)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(meta.icon, size: 13, color: meta.color),
                          const SizedBox(width: 4),
                          Text(
                            meta.label,
                            style: TextStyle(
                                fontSize: 12,
                                color: meta.color,
                                fontWeight: FontWeight.w500),
                          ),
                          const SizedBox(width: 4),
                          Icon(Icons.edit, size: 11, color: meta.color),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(width: 8),

                  // Confidence badge
                  Text(
                    "${(tx.confidence * 100).round()}% yakin",
                    style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                  ),

                  const Spacer(),

                  // Confirm button
                  TextButton.icon(
                    onPressed: () => onConfirm(tx.categoryKey),
                    icon: const Icon(Icons.check, size: 16),
                    label: const Text("Betul"),
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.green[700],
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                  ),
                ],
              ),

              // Date
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(
                  _formatDate(tx.occurredAt),
                  style: TextStyle(fontSize: 11, color: Colors.grey[500]),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickCategory(BuildContext context) async {
    final picked = await showModalBottomSheet<String>(
      context: context,
      builder: (_) => _CategoryPicker(),
    );
    if (picked != null) onConfirm(picked);
  }

  String _formatDate(DateTime dt) {
    const months = [
      "", "Jan", "Feb", "Mar", "Apr", "Mei", "Jun",
      "Jul", "Agu", "Sep", "Okt", "Nov", "Des"
    ];
    return "${dt.day} ${months[dt.month]} ${dt.year}";
  }
}

// ── Category picker bottom sheet ─────────────────────────────────────────────

class _CategoryPicker extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final cats = kCategories.values
        .where((c) => c.key != "uncategorized")
        .toList();

    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              "Pilih kategori",
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
          ),
          Flexible(
            child: GridView.count(
              crossAxisCount: 3,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: 2.5,
              children: cats
                  .map(
                    (meta) => GestureDetector(
                      onTap: () => Navigator.pop(context, meta.key),
                      child: Container(
                        decoration: BoxDecoration(
                          color: meta.color.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(8),
                          border:
                              Border.all(color: meta.color.withOpacity(0.4)),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(meta.icon, size: 14, color: meta.color),
                            const SizedBox(width: 4),
                            Text(
                              meta.label,
                              style: TextStyle(
                                  fontSize: 11,
                                  color: meta.color,
                                  fontWeight: FontWeight.w500),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Empty state ───────────────────────────────────────────────────────────────

class _EmptyState extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.check_circle_outline,
              size: 64, color: Colors.green[300]),
          const SizedBox(height: 16),
          const Text(
            "Semua bersih!",
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          Text(
            "Tidak ada transaksi yang perlu dikonfirmasi.",
            style: TextStyle(color: Colors.grey[600]),
          ),
        ],
      ),
    );
  }
}
