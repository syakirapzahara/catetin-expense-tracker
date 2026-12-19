import "package:flutter/material.dart";
import "package:provider/provider.dart";

import "../models/category.dart";
import "../models/transaction.dart";
import "../state/catetin_state.dart";
import "../theme/catetin_theme.dart";
import "../utils/money.dart";
import "../widgets/catetin_widgets.dart";
import "../widgets/empty_state.dart";
import "../widgets/transaction_row.dart";
import "add_transaction_screen.dart";
import "transaction_detail_screen.dart";

/// Transaksi — full searchable, filterable history grouped cleanly by date.
class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({super.key});

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<CatetinState>();
    final c = context.colors;
    final rows = state.filteredTransactions;

    if (_searchCtrl.text != state.searchQuery) {
      _searchCtrl.text = state.searchQuery;
      _searchCtrl.selection = TextSelection.collapsed(
        offset: _searchCtrl.text.length,
      );
    }

    // Group transactions by YYYY-MM-DD descending
    final Map<String, List<Transaction>> grouped = {};
    for (final tx in rows) {
      final key =
          "${tx.occurredAt.year}-${tx.occurredAt.month.toString().padLeft(2, '0')}-${tx.occurredAt.day.toString().padLeft(2, '0')}";
      grouped.putIfAbsent(key, () => []).add(tx);
    }
    final dateKeys = grouped.keys.toList()..sort((a, b) => b.compareTo(a));

    return SafeArea(
      bottom: false,
      child: CustomScrollView(
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 112),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                // ── Calm section header ─────────────────────────────────
                Text(
                  "CATATAN KECILMU",
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1.4,
                    color: c.muted,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  "Jejak uangmu.",
                  style: CatetinTheme.display(
                    size: 27,
                    weight: FontWeight.w800,
                    color: c.ink,
                    letterSpacing: -0.9,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  "Dari hal kecil sampai yang berarti.",
                  style: TextStyle(fontSize: 14, color: c.muted),
                ),

                const SizedBox(height: 18),

                // ── Month switcher ──────────────────────────────────────
                MonthSelector(
                  label: formatMonthYear(state.selectedYear, state.selectedMonth),
                  onPrev: () => state.shiftMonth(-1),
                  onNext: () => state.shiftMonth(1),
                ),

                const SizedBox(height: 18),

                // ── Search input ────────────────────────────────────────
                TextField(
                  controller: _searchCtrl,
                  onChanged: state.setSearchQuery,
                  decoration: InputDecoration(
                    hintText: "Cari merchant, dompet, atau catatan…",
                    prefixIcon: Icon(
                      Icons.search_rounded,
                      size: 20,
                      color: c.muted,
                    ),
                    suffixIcon: state.searchQuery.isNotEmpty
                        ? IconButton(
                            onPressed: () {
                              _searchCtrl.clear();
                              state.setSearchQuery("");
                            },
                            icon: Icon(
                              Icons.close_rounded,
                              size: 18,
                              color: c.muted,
                            ),
                          )
                        : null,
                  ),
                ),

                const SizedBox(height: 14),

                // ── Horizontal filter pills ─────────────────────────────
                SizedBox(
                  height: 40,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    children: const [
                      (TxFilter.all, "Semua"),
                      (TxFilter.expense, "Pengeluaran"),
                      (TxFilter.income, "Pemasukan"),
                      (TxFilter.transfer, "Transfer"),
                      (TxFilter.review, "Perlu dicek"),
                    ].map((entry) {
                      final (f, label) = entry;
                      final selected = state.filter == f;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(label),
                          selected: selected,
                          showCheckmark: false,
                          onSelected: (_) => state.setFilter(f),
                          backgroundColor: c.subtleSurface,
                          selectedColor: c.sage,
                          side: BorderSide.none,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          labelStyle: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: selected ? Colors.white : c.ink,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),

                // ── Active drilled-down category chip ───────────────────
                if (state.categoryFilter != null) ...[
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: InputChip(
                      label: Text(categoryMeta(state.categoryFilter).label),
                      deleteIcon: const Icon(Icons.close_rounded, size: 16),
                      onDeleted: state.clearCategoryFilter,
                      backgroundColor: c.sageSoft,
                      side: BorderSide.none,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      labelStyle: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: c.ink,
                      ),
                    ),
                  ),
                ],

                const SizedBox(height: 20),

                // ── Date-grouped transaction list ───────────────────────
                if (dateKeys.isEmpty)
                  CatetinEmptyState(
                    title: state.searchQuery.isNotEmpty ||
                            state.categoryFilter != null
                        ? "Nggak ketemu, nih."
                        : null,
                    message: state.searchQuery.isNotEmpty ||
                            state.categoryFilter != null
                        ? "Coba ubah kata kunci atau filter lainnya ya."
                        : null,
                    actionLabel: state.searchQuery.isNotEmpty ||
                            state.categoryFilter != null
                        ? "Reset filter"
                        : "Catat transaksi pertama",
                    onAction: () {
                      if (state.searchQuery.isNotEmpty ||
                          state.categoryFilter != null) {
                        _searchCtrl.clear();
                        state.setSearchQuery("");
                        state.setFilter(TxFilter.all);
                      } else {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const AddTransactionScreen(),
                          ),
                        );
                      }
                    },
                  )
                else
                  for (final key in dateKeys) ...[
                    _DateGroupSection(
                      date: grouped[key]!.first.occurredAt,
                      items: grouped[key]!,
                    ),
                    const SizedBox(height: 18),
                  ],
              ]),
            ),
          ),
        ],
      ),
    );
  }
}

class _DateGroupSection extends StatelessWidget {
  final DateTime date;
  final List<Transaction> items;

  const _DateGroupSection({
    required this.date,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final dailyOut = items
        .where((t) => t.isSpending)
        .fold<int>(0, (sum, t) => sum + t.amount);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                formatRelativeDay(date),
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: c.muted,
                ),
              ),
              if (dailyOut > 0)
                Text(
                  "Keluar ${rupiah(dailyOut)}",
                  style: TextStyle(fontSize: 12.5, color: c.muted),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        CatetinCard(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Column(
            children: [
              for (int i = 0; i < items.length; i++) ...[
                if (i > 0)
                  Divider(
                    height: 1,
                    indent: 62,
                    endIndent: 6,
                    color: c.border.withValues(alpha: 0.75),
                  ),
                TransactionRow(
                  tx: items[i],
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          TransactionDetailScreen(txId: items[i].id),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
