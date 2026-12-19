import "../models/transaction.dart";

/// Repository: the single storage boundary the UI & state talk to.
/// Swapping from [InMemoryTransactionRepository] to Drift (SQLite) later
/// changes only this layer, not any screen.
abstract class TransactionRepository {
  Future<List<Transaction>> all();
  Future<List<Transaction>> listAll() => all();

  Future<void> add(Transaction tx);
  Future<void> update(Transaction tx);
  Future<void> delete(String id);
  Future<void> clearAll();

  Future<void> confirmCategory(String id, String? categoryKey) async {
    final list = await all();
    final tx = list.firstWhere((t) => t.id == id);
    await update(
      tx.copyWith(
        categoryKey: categoryKey,
        confidence: 1.0,
        needsReview: false,
      ),
    );
  }

  Future<int> totalSpending();
  Future<List<Transaction>> needingReview();
}

/// Default in-memory implementation backed by a clean list.
/// Mirrors core ledger invariants: rejects non-positive amounts & duplicate ids;
/// totals strictly exclude transfers and income.
class InMemoryTransactionRepository extends TransactionRepository {
  final List<Transaction> _items;

  InMemoryTransactionRepository([List<Transaction>? seed])
      : _items = List.of(seed ?? const []);

  @override
  Future<List<Transaction>> all() async {
    final sorted = List<Transaction>.of(_items)
      ..sort((a, b) => b.occurredAt.compareTo(a.occurredAt));
    return List.unmodifiable(sorted);
  }

  @override
  Future<void> add(Transaction tx) async {
    if (tx.amount <= 0) {
      throw ArgumentError("amount must be positive");
    }
    if (_items.any((t) => t.id == tx.id)) {
      throw StateError("duplicate transaction id: ${tx.id}");
    }
    _items.add(tx);
  }

  @override
  Future<void> update(Transaction tx) async {
    final i = _items.indexWhere((t) => t.id == tx.id);
    if (i == -1) throw StateError("transaction not found: ${tx.id}");
    _items[i] = tx;
  }

  @override
  Future<void> delete(String id) async {
    final before = _items.length;
    _items.removeWhere((t) => t.id == id);
    if (_items.length == before) {
      throw StateError("transaction not found: $id");
    }
  }

  @override
  Future<void> clearAll() async {
    _items.clear();
  }

  @override
  Future<int> totalSpending() async =>
      _items.where((t) => t.isSpending).fold<int>(0, (s, t) => s + t.amount);

  @override
  Future<List<Transaction>> needingReview() async =>
      _items.where((t) => t.needsReview).toList();
}
