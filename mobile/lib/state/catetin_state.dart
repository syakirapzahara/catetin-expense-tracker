import "package:flutter/material.dart";

import "../capture/notification_capture.dart";
import "../data/sample_data.dart";
import "../data/transaction_repository.dart";
import "../domain/categorizer.dart";
import "../domain/notification_parser.dart";
import "../domain/subscriptions.dart";
import "../domain/transfer_matcher.dart";
import "../models/category.dart";
import "../models/category_rule.dart";
import "../models/transaction.dart";
import "../models/wallet_account.dart";

class CategorySlice {
  final String categoryKey;
  final int amount;
  final double fraction;

  const CategorySlice({
    required this.categoryKey,
    required this.amount,
    required this.fraction,
  });
}

enum TxFilter { all, expense, income, transfer, review }

/// Central UI state wired to [TransactionRepository], pure Dart domain logic,
/// and the Android [NotificationCapture] bridge.
class CatetinState extends ChangeNotifier {
  final TransactionRepository _repo;
  final NotificationCapture _capture;

  List<Transaction> _transactions = [];
  List<WalletAccount> _wallets = initialSampleWallets();
  List<CategoryRule> _rules = [];

  int _selectedYear;
  int _selectedMonth;
  int _currentTab = 0;

  TxFilter _filter = TxFilter.all;
  String? _categoryFilter;
  String _searchQuery = "";

  bool _darkMode = false;
  bool _hasNotificationPermission = false;
  bool _loading = true;
  bool _disposed = false;

  Transaction? _lastDeleted;
  int _simIndex = 0;

  CatetinState({
    required TransactionRepository repository,
    NotificationCapture? capture,
  })  : _repo = repository,
        _capture = capture ?? NotificationCapture(),
        _selectedYear = DateTime.now().year,
        _selectedMonth = DateTime.now().month;

  // ── Getters ────────────────────────────────────────────────────────────────

  bool get loading => _loading;
  bool get darkMode => _darkMode;
  bool get hasNotificationPermission => _hasNotificationPermission;
  int get currentTab => _currentTab;
  int get selectedYear => _selectedYear;
  int get selectedMonth => _selectedMonth;

  TxFilter get filter => _filter;
  String? get categoryFilter => _categoryFilter;
  String get searchQuery => _searchQuery;

  List<Transaction> get allTransactions => List.unmodifiable(_transactions);
  List<WalletAccount> get wallets => List.unmodifiable(_wallets);
  List<CategoryRule> get rules => List.unmodifiable(_rules);

  /// Transactions in the currently selected month & year.
  List<Transaction> get monthTransactions => _transactions
      .where((t) =>
          t.occurredAt.year == _selectedYear &&
          t.occurredAt.month == _selectedMonth)
      .toList(growable: false);

  /// Real spending only (outflow expenses, transfers & income excluded).
  List<Transaction> get monthExpenses =>
      monthTransactions.where((t) => t.isSpending).toList(growable: false);

  int get monthTotalSpending =>
      monthExpenses.fold<int>(0, (sum, t) => sum + t.amount);

  /// Previous month spending total for gentle comparison copy.
  int get previousMonthSpending {
    final prev = DateTime(_selectedYear, _selectedMonth - 1, 1);
    return _transactions
        .where((t) =>
            t.isSpending &&
            t.occurredAt.year == prev.year &&
            t.occurredAt.month == prev.month)
        .fold<int>(0, (sum, t) => sum + t.amount);
  }

  /// Previous month spending for a specific category key.
  int previousMonthCategorySpending(String categoryKey) {
    final prev = DateTime(_selectedYear, _selectedMonth - 1, 1);
    return _transactions
        .where((t) {
          if (!t.isSpending) return false;
          if (t.occurredAt.year != prev.year || t.occurredAt.month != prev.month) {
            return false;
          }
          final effectiveKey = t.needsReview
              ? "uncategorized"
              : (t.categoryKey ?? "uncategorized");
          return effectiveKey == categoryKey;
        })
        .fold<int>(0, (sum, t) => sum + t.amount);
  }

  /// Review queue for the selected month (needsReview or low confidence).
  List<Transaction> get pendingReview => monthTransactions
      .where((t) => t.needsReview || (t.isSpending && t.confidence < 0.65))
      .toList(growable: false);

  int get pendingReviewTotal =>
      pendingReview.fold<int>(0, (sum, t) => sum + t.amount);

  /// Spending grouped into donut slices, sorted descending with "Perlu dicek"
  /// kept clear and tappable.
  List<CategorySlice> get donutSlices {
    final total = monthTotalSpending;
    if (total <= 0) return const [];

    final Map<String, int> totals = {};
    for (final tx in monthExpenses) {
      final key = tx.needsReview
          ? "uncategorized"
          : (tx.categoryKey ?? "uncategorized");
      totals[key] = (totals[key] ?? 0) + tx.amount;
    }

    final list = totals.entries
        .where((e) => e.value > 0)
        .map(
          (e) => CategorySlice(
            categoryKey: e.key,
            amount: e.value,
            fraction: e.value / total,
          ),
        )
        .toList()
      ..sort((a, b) {
        if (a.categoryKey == "uncategorized") return 1;
        if (b.categoryKey == "uncategorized") return -1;
        return b.amount.compareTo(a.amount);
      });
    return list;
  }

  /// Spending bucketed into 4 weeks of the selected month (Mgg 1..4).
  List<int> get weeklySpending {
    final buckets = [0, 0, 0, 0];
    for (final tx in monthExpenses) {
      final idx = ((tx.occurredAt.day - 1) ~/ 7).clamp(0, 3);
      buckets[idx] += tx.amount;
    }
    return buckets;
  }

  /// Top 5 merchants by total spending in the selected month.
  List<MapEntry<String, ({int amount, String categoryKey, Transaction latest})>>
      get topMerchants {
    final Map<String, List<Transaction>> byMerchant = {};
    for (final tx in monthExpenses) {
      byMerchant.putIfAbsent(tx.merchantRaw, () => []).add(tx);
    }
    final entries = byMerchant.entries.map((e) {
      final total = e.value.fold<int>(0, (s, t) => s + t.amount);
      final latest = e.value.first;
      final catKey = latest.needsReview
          ? "uncategorized"
          : (latest.categoryKey ?? "uncategorized");
      return MapEntry(e.key, (amount: total, categoryKey: catKey, latest: latest));
    }).toList()
      ..sort((a, b) => b.value.amount.compareTo(a.value.amount));
    return entries.take(5).toList(growable: false);
  }

  /// Detected recurring subscriptions across all history (median gap + MAD).
  List<DetectedSubscription> get detectedSubscriptions =>
      detectSubscriptions(_transactions);

  /// Filtered transactions for the Transactions tab.
  List<Transaction> get filteredTransactions {
    final query = _searchQuery.trim().toLowerCase();
    return monthTransactions.where((t) {
      switch (_filter) {
        case TxFilter.all:
          break;
        case TxFilter.expense:
          if (t.type != TxType.expense) return false;
          break;
        case TxFilter.income:
          if (t.type != TxType.income) return false;
          break;
        case TxFilter.transfer:
          if (t.type != TxType.transfer) return false;
          break;
        case TxFilter.review:
          if (!t.needsReview) return false;
          break;
      }

      if (_categoryFilter != null) {
        if (_categoryFilter == "uncategorized") {
          if (!t.needsReview) return false;
        } else {
          if (t.needsReview || t.categoryKey != _categoryFilter) return false;
        }
      }

      if (query.isNotEmpty) {
        final haystack =
            "${t.merchantRaw} ${t.note ?? ''} ${t.accountId} ${categoryMeta(t.categoryKey).label}"
                .toLowerCase();
        if (!haystack.contains(query)) return false;
      }
      return true;
    }).toList(growable: false);
  }

  // ── Lifecycle ──────────────────────────────────────────────────────────────

  Future<void> init() async {
    try {
      _transactions = await _repo.all();
    } finally {
      _loading = false;
      if (!_disposed) notifyListeners();
    }

    // Platform channel check & listener attach run non-blocking so local data
    // paints immediately on both Android and non-Android/test environments.
    _capture.start((rawText) {
      if (!_disposed) ingestNotificationText(rawText);
    });
    final granted = await _capture.hasPermission();
    if (!_disposed && granted != _hasNotificationPermission) {
      _hasNotificationPermission = granted;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _capture.stop();
    super.dispose();
  }

  // ── Navigation & Filters ───────────────────────────────────────────────────

  void setTab(int index) {
    if (_currentTab == index) return;
    _currentTab = index;
    notifyListeners();
  }

  void shiftMonth(int delta) {
    final next = DateTime(_selectedYear, _selectedMonth + delta, 1);
    _selectedYear = next.year;
    _selectedMonth = next.month;
    notifyListeners();
  }

  void openCategoryInTransactions(String categoryKey) {
    _filter = TxFilter.expense;
    _categoryFilter = categoryKey;
    _searchQuery = "";
    _currentTab = 1;
    notifyListeners();
  }

  void setFilter(TxFilter f) {
    _filter = f;
    _categoryFilter = null;
    notifyListeners();
  }

  void clearCategoryFilter() {
    _categoryFilter = null;
    notifyListeners();
  }

  void setSearchQuery(String q) {
    _searchQuery = q;
    notifyListeners();
  }

  void toggleDarkMode([bool? value]) {
    _darkMode = value ?? !_darkMode;
    notifyListeners();
  }

  // ── Transactions CRUD & Learning Loop ──────────────────────────────────────

  Future<void> addTransaction(Transaction tx) async {
    final match = matchTransfer(tx, _transactions, _wallets);
    await _repo.add(match.incoming);
    if (match.matchedCounterpart != null) {
      await _repo.update(match.matchedCounterpart!);
    }
    _transactions = await _repo.all();
    _selectedYear = tx.occurredAt.year;
    _selectedMonth = tx.occurredAt.month;
    notifyListeners();
  }

  Future<void> updateTransaction(Transaction tx) async {
    await _repo.update(tx);
    _transactions = await _repo.all();
    notifyListeners();
  }

  Future<void> deleteTransaction(String id) async {
    final idx = _transactions.indexWhere((t) => t.id == id);
    if (idx != -1) {
      _lastDeleted = _transactions[idx];
    }
    await _repo.delete(id);
    _transactions = await _repo.all();
    notifyListeners();
  }

  Future<bool> undoLastDelete() async {
    final tx = _lastDeleted;
    if (tx == null) return false;
    _lastDeleted = null;
    await _repo.add(tx);
    _transactions = await _repo.all();
    notifyListeners();
    return true;
  }

  /// One-tap triage confirmation from Review screen.
  Future<void> confirmReview(
    Transaction tx,
    String categoryKey, {
    bool rememberRule = true,
  }) async {
    await _repo.confirmCategory(tx.id, categoryKey);
    if (rememberRule) {
      _upsertRule(tx.merchantRaw, categoryKey);
    }
    _transactions = await _repo.all();
    notifyListeners();
  }

  /// Move a pending review item to the back of the queue ("Lewati dulu").
  void skipReviewItem(Transaction tx) {
    final list = List<Transaction>.of(_transactions);
    final idx = list.indexWhere((t) => t.id == tx.id);
    if (idx == -1) return;
    final item = list.removeAt(idx);
    list.add(item);
    _transactions = list;
    notifyListeners();
  }

  /// Live notification ingestion pipeline: parse -> categorize -> transfer match -> save.
  Future<Transaction?> ingestNotificationText(String rawText) async {
    final parsed = parseNotificationToTransaction(
      rawText,
      userRules: _rules,
      wallets: _wallets,
    );
    if (parsed == null) return null;
    await addTransaction(parsed);
    return parsed;
  }

  /// Demo helper in Settings so users can test the real notification parser
  /// pipeline right away even without an Android payment notification firing.
  Future<Transaction?> simulateIncomingNotification() async {
    const samples = [
      "GoPay: Pembayaran berhasil Rp 32.000 di Kopi Tuku",
      "BCA: Transfer keluar Rp 75.000 ke Warung Pak Budi",
      "BCA: Top up GoPay Rp 150.000 berhasil",
      "OVO: Pembayaran Rp 48.000 di Apotek Kimia Farma",
    ];
    final text = samples[_simIndex % samples.length];
    _simIndex++;
    return ingestNotificationText(text);
  }

  // ── Rules & Wallets ────────────────────────────────────────────────────────

  void _upsertRule(String merchantRaw, String categoryKey) {
    final kw = normalizeMerchant(merchantRaw);
    if (kw.isEmpty) return;
    final idx = _rules.indexWhere((r) => normalizeMerchant(r.keyword) == kw);
    if (idx != -1) {
      _rules[idx] = _rules[idx].copyWith(
        categoryKey: categoryKey,
        hits: _rules[idx].hits + 1,
      );
    } else {
      _rules = [
        CategoryRule(keyword: merchantRaw.trim(), categoryKey: categoryKey),
        ..._rules,
      ];
    }
  }

  void deleteRule(String keyword) {
    _rules = _rules.where((r) => r.keyword != keyword).toList();
    notifyListeners();
  }

  void addWallet(WalletAccount wallet) {
    _wallets = [..._wallets, wallet];
    notifyListeners();
  }

  void toggleWalletOwn(String id, bool isOwn) {
    _wallets = _wallets
        .map((w) => w.id == id ? w.copyWith(isOwnWallet: isOwn) : w)
        .toList();
    notifyListeners();
  }

  void deleteWallet(String id) {
    _wallets = _wallets.where((w) => w.id != id).toList();
    notifyListeners();
  }

  Future<void> openNotificationSettings() async {
    await _capture.openPermissionSettings();
    _hasNotificationPermission = await _capture.hasPermission();
    notifyListeners();
  }

  Future<void> resetAllLocalData() async {
    await _repo.clearAll();
    _transactions = [];
    _rules = [];
    _wallets = [];
    notifyListeners();
  }

  Future<void> restoreSampleData() async {
    await _repo.clearAll();
    for (final tx in initialSampleTransactions()) {
      await _repo.add(tx);
    }
    _wallets = initialSampleWallets();
    _transactions = await _repo.all();
    notifyListeners();
  }
}
