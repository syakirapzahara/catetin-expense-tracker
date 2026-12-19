import "package:flutter/material.dart";
import "package:provider/provider.dart";

import "../models/category.dart";
import "../state/catetin_state.dart";
import "../theme/catetin_theme.dart";
import "../utils/money.dart";
import "../widgets/catetin_cat.dart";
import "../widgets/catetin_widgets.dart";
import "../widgets/empty_state.dart";
import "add_transaction_screen.dart";
import "transaction_detail_screen.dart";

/// Insight — deeper analytics without clutter: top 5 merchants,
/// month-over-month comparison, and detected recurring subscriptions.
class InsightsScreen extends StatelessWidget {
  const InsightsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<CatetinState>();
    final c = context.colors;
    final expenses = state.monthExpenses;
    final slices = state.donutSlices;
    final topMerchants = state.topMerchants;
    final subscriptions = state.detectedSubscriptions;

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
                // ── Calm header ─────────────────────────────────────────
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
                  "Kenali polamu.",
                  style: CatetinTheme.display(
                    size: 27,
                    weight: FontWeight.w800,
                    color: c.ink,
                    letterSpacing: -0.9,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  "Sedikit perhatian, lebih banyak tenang.",
                  style: TextStyle(fontSize: 14, color: c.muted),
                ),

                const SizedBox(height: 18),

                MonthSelector(
                  label: formatMonthYear(state.selectedYear, state.selectedMonth),
                  onPrev: () => state.shiftMonth(-1),
                  onNext: () => state.shiftMonth(1),
                ),

                const SizedBox(height: 18),

                if (expenses.isEmpty)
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
                  // ── Cozy Hero Card with peeking Cat mascot ────────────
                  Container(
                    width: double.infinity,
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      color: c.heroSurface,
                      borderRadius: BorderRadius.circular(26),
                    ),
                    child: Stack(
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(22, 22, 92, 22),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "SEDIKIT LEBIH KENAL",
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 1.2,
                                  color: c.sage,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                "Tiap pengeluaran\npunya cerita.",
                                style: CatetinTheme.display(
                                  size: 21,
                                  weight: FontWeight.w800,
                                  color: c.ink,
                                  height: 1.25,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                slices.isNotEmpty
                                    ? "${categoryMeta(slices.first.categoryKey).label} jadi bagian terbesar bulanmu. Kita lihat lebih dekat?"
                                    : "Mulai lihat pola belanja bulan ini pelan-pelan.",
                                style: TextStyle(
                                  fontSize: 13.5,
                                  height: 1.5,
                                  color: c.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Positioned(
                          right: 14,
                          top: 34,
                          child: Transform.rotate(
                            angle: 0.18,
                            child: const CatetinCat(
                              size: 62,
                              mood: CatMood.curious,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 18),

                  // ── Top 5 Merchants ───────────────────────────────────
                  CatetinCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "5 tujuan uangmu",
                          style: CatetinTheme.display(
                            size: 16.5,
                            weight: FontWeight.w700,
                            color: c.ink,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          "Merchant dengan pengeluaran terbesar",
                          style: TextStyle(fontSize: 13, color: c.muted),
                        ),
                        const SizedBox(height: 20),
                        for (int i = 0; i < topMerchants.length; i++) ...[
                          if (i > 0) const SizedBox(height: 16),
                          _TopMerchantRow(
                            rank: i + 1,
                            name: topMerchants[i].key,
                            amount: topMerchants[i].value.amount,
                            fraction: topMerchants[i].value.amount /
                                topMerchants.first.value.amount,
                            color:
                                categoryMeta(topMerchants[i].value.categoryKey)
                                    .color,
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => TransactionDetailScreen(
                                  txId: topMerchants[i].value.latest.id,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // ── Month vs Previous Month ───────────────────────────
                  CatetinCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Bulan ini vs bulan lalu",
                          style: CatetinTheme.display(
                            size: 16.5,
                            weight: FontWeight.w700,
                            color: c.ink,
                          ),
                        ),
                        const SizedBox(height: 16),
                        for (int i = 0; i < slices.length; i++) ...[
                          if (i > 0) const SizedBox(height: 14),
                          _MoMRow(
                            label: categoryMeta(slices[i].categoryKey).label,
                            current: slices[i].amount,
                            previous: state.previousMonthCategorySpending(
                              slices[i].categoryKey,
                            ),
                            dotColor: categoryMeta(slices[i].categoryKey).color,
                          ),
                        ],
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // ── Detected Subscriptions (median gap + MAD) ─────────
                  CatetinCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.autorenew_rounded,
                              size: 20,
                              color: c.sage,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              "Langganan terdeteksi",
                              style: CatetinTheme.display(
                                size: 16.5,
                                weight: FontWeight.w700,
                                color: c.ink,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        if (subscriptions.isEmpty)
                          Text(
                            "Belum ada pola pembayaran berulang. Kalau sudah kenal polanya, kami bantu ingatkan di sini.",
                            style: TextStyle(
                              fontSize: 13.5,
                              height: 1.5,
                              color: c.muted,
                            ),
                          )
                        else
                          for (int i = 0; i < subscriptions.length; i++) ...[
                            if (i > 0)
                              Padding(
                                padding: const EdgeInsets.symmetric(vertical: 10),
                                child: Divider(height: 1, color: c.border),
                              ),
                            Row(
                              children: [
                                Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: c.subtleSurface,
                                    borderRadius: BorderRadius.circular(13),
                                  ),
                                  child: Icon(
                                    Icons.calendar_today_rounded,
                                    size: 18,
                                    color: c.sage,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        subscriptions[i].merchant,
                                        style: TextStyle(
                                          fontSize: 14.5,
                                          fontWeight: FontWeight.w700,
                                          color: c.ink,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        "${subscriptions[i].periodLabel}  ·  jatuh tempo ${formatDayMonth(subscriptions[i].nextDue)}",
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          color: c.muted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Text(
                                  rupiah(subscriptions[i].amount),
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: c.ink,
                                  ),
                                ),
                              ],
                            ),
                          ],
                      ],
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
}

class _TopMerchantRow extends StatelessWidget {
  final int rank;
  final String name;
  final int amount;
  final double fraction;
  final Color color;
  final VoidCallback onTap;

  const _TopMerchantRow({
    required this.rank,
    required this.name,
    required this.amount,
    required this.fraction,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    "$rank. $name",
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: c.ink,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  rupiah(amount),
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: c.ink,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(
                value: fraction.clamp(0.05, 1.0),
                minHeight: 8,
                backgroundColor: c.barTrack,
                valueColor: AlwaysStoppedAnimation(color),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MoMRow extends StatelessWidget {
  final String label;
  final int current;
  final int previous;
  final Color dotColor;

  const _MoMRow({
    required this.label,
    required this.current,
    required this.previous,
    required this.dotColor,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    String prevText;
    if (previous <= 0) {
      prevText = "Bulan lalu: belum ada catatan";
    } else {
      final diff = ((current - previous) / previous * 100).round();
      final sign = diff > 0 ? "+" : "";
      prevText = "Bulan lalu: ${rupiah(previous)} ($sign$diff%)";
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 9,
              height: 9,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: dotColor,
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: c.ink,
                ),
              ),
            ),
            Text(
              rupiah(current),
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: c.ink,
              ),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.only(left: 18, top: 3),
          child: Text(
            prevText,
            style: TextStyle(fontSize: 12.5, color: c.muted),
          ),
        ),
      ],
    );
  }
}
