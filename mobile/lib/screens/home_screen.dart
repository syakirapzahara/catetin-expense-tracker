import "dart:math" as math;

import "package:flutter/material.dart";
import "package:provider/provider.dart";

import "../models/transaction.dart";
import "../state/catetin_state.dart";
import "../theme/catetin_theme.dart";
import "../utils/money.dart";
import "../widgets/catetin_widgets.dart";
import "../widgets/empty_state.dart";
import "../widgets/spending_donut.dart";
import "../widgets/transaction_row.dart";
import "add_transaction_screen.dart";
import "settings_screen.dart";
import "transaction_detail_screen.dart";
import "wallets_screen.dart";

/// Beranda — opens in 3 seconds to answer "where did my money go this month?"
/// Designed with calm Sage & Cream surfaces, generous padding, and clear focus.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<CatetinState>();
    final c = context.colors;

    if (state.loading) {
      return Center(
        child: CircularProgressIndicator(color: c.sage, strokeWidth: 2.5),
      );
    }

    final greeting = greetingForHour(DateTime.now().hour);
    final monthTxs = state.monthTransactions;
    final pending = state.pendingReview;
    final total = state.monthTotalSpending;
    final prevTotal = state.previousMonthSpending;
    final weekly = state.weeklySpending;

    return SafeArea(
      bottom: false,
      child: CustomScrollView(
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 112),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                // ── Top bar: brand mark + Wallet & Settings shortcuts ────
                Row(
                  children: [
                    const CatetinBrandMark(),
                    const Spacer(),
                    _HeaderIconButton(
                      icon: Icons.account_balance_wallet_outlined,
                      tooltip: "Dompet kamu",
                      filled: false,
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const WalletsScreen()),
                      ),
                    ),
                    const SizedBox(width: 6),
                    _HeaderIconButton(
                      icon: Icons.settings_outlined,
                      tooltip: "Pengaturan",
                      filled: true,
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const SettingsScreen()),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 18),

                // ── Calm greeting ────────────────────────────────────────
                Text(
                  "$greeting, Naya. Hari baru, cerita baru.",
                  style: TextStyle(fontSize: 13.5, color: c.muted),
                ),
                const SizedBox(height: 4),
                Text(
                  "Tenang, udah dicatetin.",
                  style: CatetinTheme.display(
                    size: 26,
                    weight: FontWeight.w800,
                    color: c.ink,
                    letterSpacing: -0.9,
                  ),
                ),

                const SizedBox(height: 20),

                // ── Month switcher ───────────────────────────────────────
                MonthSelector(
                  label: formatMonthYear(state.selectedYear, state.selectedMonth),
                  onPrev: () => state.shiftMonth(-1),
                  onNext: () => state.shiftMonth(1),
                ),

                const SizedBox(height: 18),

                if (monthTxs.isEmpty)
                  CatetinEmptyState(
                    actionLabel: "Catat transaksi pertama",
                    onAction: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const AddTransactionScreen(),
                      ),
                    ),
                  )
                else ...[
                  // ── Hero Donut Card ────────────────────────────────────
                  SpendingDonutCard(
                    slices: state.donutSlices,
                    totalSpending: total,
                    onTapCategory: state.openCategoryInTransactions,
                    onSwipePrevMonth: () => state.shiftMonth(-1),
                    onSwipeNextMonth: () => state.shiftMonth(1),
                  ),

                  const SizedBox(height: 16),

                  // ── Review Nudge / All-clear banner ────────────────────
                  if (pending.isNotEmpty)
                    _ReviewNudgeBanner(
                      count: pending.length,
                      total: state.pendingReviewTotal,
                      onTap: () => state.setTab(2),
                    )
                  else
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 15,
                      ),
                      decoration: BoxDecoration(
                        color: c.successBg,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.check_circle_outline_rounded,
                            size: 20,
                            color: c.successText,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              "Semua rapi. Kamu boleh santai.",
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: c.successText,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                  const SizedBox(height: 28),

                  // ── Recent transactions ────────────────────────────────
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        "Baru aja dicatetin",
                        style: CatetinTheme.display(
                          size: 17,
                          weight: FontWeight.w700,
                          color: c.ink,
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          state.setFilter(TxFilter.all);
                          state.setTab(1);
                        },
                        style: TextButton.styleFrom(
                          foregroundColor: c.sage,
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                        ),
                        child: const Text(
                          "Lihat semua",
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  CatetinCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    child: Column(
                      children: [
                        for (int i = 0; i < math.min(3, monthTxs.length); i++) ...[
                          if (i > 0)
                            Divider(
                              height: 1,
                              indent: 62,
                              endIndent: 6,
                              color: c.border.withValues(alpha: 0.75),
                            ),
                          TransactionRow(
                            tx: monthTxs[i],
                            onTap: () => _openDetail(context, monthTxs[i]),
                          ),
                        ],
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // ── Weekly spending rhythm ─────────────────────────────
                  _WeeklyRhythmCard(
                    weekly: weekly,
                    total: total,
                    previousMonthTotal: prevTotal,
                  ),

                  const SizedBox(height: 16),

                  // ── Gentle Wallet link card ────────────────────────────
                  InkWell(
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const WalletsScreen()),
                    ),
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 16,
                      ),
                      decoration: BoxDecoration(
                        color: c.subtleSurface,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.account_balance_wallet_outlined,
                            size: 20,
                            color: c.sage,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              "${state.wallets.length} dompet, satu cerita.",
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: c.ink,
                              ),
                            ),
                          ),
                          Icon(
                            Icons.arrow_forward_rounded,
                            size: 18,
                            color: c.sage,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ]),
            ),
          ),
        ],
      ),
    );
  }

  void _openDetail(BuildContext context, Transaction tx) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => TransactionDetailScreen(txId: tx.id)),
    );
  }
}

class _HeaderIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final bool filled;
  final VoidCallback onTap;

  const _HeaderIconButton({
    required this.icon,
    required this.tooltip,
    required this.filled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return IconButton(
      onPressed: onTap,
      tooltip: tooltip,
      style: IconButton.styleFrom(
        minimumSize: const Size(44, 44),
        backgroundColor: filled ? c.surface : Colors.transparent,
        foregroundColor: c.ink,
        shape: CircleBorder(
          side: filled ? BorderSide(color: c.border) : BorderSide.none,
        ),
      ),
      icon: Icon(icon, size: 21),
    );
  }
}

class _ReviewNudgeBanner extends StatelessWidget {
  final int count;
  final int total;
  final VoidCallback onTap;

  const _ReviewNudgeBanner({
    required this.count,
    required this.total,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: c.warningBg,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: c.warningBorder),
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: c.warningIconBg,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  Icons.auto_awesome_rounded,
                  size: 20,
                  color: c.warningText,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Bantu cek $count transaksi, yuk?",
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: c.warningText,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      "${rupiah(total)}  ·  tinggal pilih kategori",
                      style: TextStyle(
                        fontSize: 12.5,
                        color: c.warningText.withValues(alpha: 0.85),
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: c.warningText,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WeeklyRhythmCard extends StatelessWidget {
  final List<int> weekly;
  final int total;
  final int previousMonthTotal;

  const _WeeklyRhythmCard({
    required this.weekly,
    required this.total,
    required this.previousMonthTotal,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final maxVal = weekly.fold<int>(0, (a, b) => a > b ? a : b);

    String caption;
    if (previousMonthTotal <= 0) {
      caption = "Baru mulai bulan baru. Kita kenali polanya pelan-pelan, ya.";
    } else {
      final diffPct = ((total - previousMonthTotal) / previousMonthTotal * 100).round();
      if (diffPct > 3) {
        caption = "Bulan ini kamu keluar $diffPct% lebih banyak dari bulan lalu.";
      } else if (diffPct < -3) {
        caption = "Keren! Bulan ini kamu lebih hemat ${diffPct.abs()}% dari bulan lalu.";
      } else {
        caption = "Ritme pengeluaranmu cukup stabil dibanding bulan lalu.";
      }
    }

    return CatetinCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "Ritme minggu ini",
                style: CatetinTheme.display(
                  size: 16.5,
                  weight: FontWeight.w700,
                  color: c.ink,
                ),
              ),
              Icon(Icons.show_chart_rounded, size: 20, color: c.sage),
            ],
          ),
          const SizedBox(height: 22),
          SizedBox(
            height: 108,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: List.generate(4, (i) {
                final amount = weekly[i];
                final frac = maxVal > 0 ? (amount / maxVal) : 0.0;
                final barHeight = math.max(8.0, frac * 76.0);
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 400),
                          curve: Curves.easeOutCubic,
                          height: barHeight,
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: amount > 0 ? c.barFill : c.barTrack,
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(10),
                              bottom: Radius.circular(4),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          "Mgg ${i + 1}",
                          style: TextStyle(fontSize: 12, color: c.muted),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            caption,
            style: TextStyle(
              fontSize: 13.5,
              height: 1.5,
              color: c.muted,
            ),
          ),
        ],
      ),
    );
  }
}
