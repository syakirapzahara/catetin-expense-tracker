import "../models/transaction.dart";

// Repository: the one place the UI talks to for transactions. Today it holds an
// in-memory list; swapping to SQLite (Drift) later changes only this file, not
// the screens. Screens depend on this interface, never on the database.
//
// This mirrors the core ledger rules (packages/core/src/ledger.ts): add rejects
// non-positive amounts and duplicate ids; totals exclude transfers and income.

abstract class TransactionRepository {
  Future<List<Transaction>> all();

  /// Alias for [all]; used by Review screen to get the full list for filtering.
  Future<List<Transaction>> listAll() => all();

  Future<void> add(Transaction tx);
  Future<void> update(Transaction tx);
  Future<void> delete(String id);

  /// Mark a transaction as reviewed and set (or keep) its category.
  Future<void> confirmCategory(String id, String? categoryKey) async {
    final list = await all();
    final tx = list.firstWhere((t) => t.id == id);
    await update(_withCategory(tx, categoryKey));
  }

  /// Real spending only: out-expenses, excluding transfers and income.
  Future<int> totalSpending();

  /// Transactions the system could not categorize (the review queue).
  Future<List<Transaction>> needingReview();
}

/// Copy a Transaction with updated category and needsReview cleared.
Transaction _withCategory(Transaction tx, String? categoryKey) {
  return Transaction(
    id: tx.id,
    accountId: tx.accountId,
    amount: tx.amount,
    currency: tx.currency,
    direction: tx.direction,
    type: tx.type,
    merchantRaw: tx.merchantRaw,
    categoryKey: categoryKey,
    note: tx.note,
    occurredAt: tx.occurredAt,
    confidence: 1.0,       // confirmed by user = full confidence
    needsReview: false,    // leaves the review queue
  );
}

/// Default in-memory implementation. Good enough to build and demo the UI
/// before the SQLite layer is wired in.
class InMemoryTransactionRepository implements TransactionRepository {
  final List<Transaction> _items;

  InMemoryTransactionRepository([List<Transaction>? seed])
      : _items = List.of(seed ?? const []);

  @override
  Future<List<Transaction>> all() async =>
      List.unmodifiable(_items..sort((a, b) => b.occurredAt.compareTo(a.occurredAt)));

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
  Future<int> totalSpending() async =>
      _items.where((t) => t.isSpending).fold<int>(0, (s, t) => s + t.amount);

  @override
  Future<List<Transaction>> needingReview() async =>
      _items.where((t) => t.needsReview).toList();
}
