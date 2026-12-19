import "package:flutter/material.dart";
import "package:provider/provider.dart";

import "../models/category.dart";
import "../models/transaction.dart";
import "../state/catetin_state.dart";
import "../theme/catetin_theme.dart";
import "../utils/money.dart";
import "../widgets/catetin_widgets.dart";
import "../widgets/empty_state.dart";

/// Review — one-tap triage queue for uncertain transactions.
/// Shows one calm card at a time so the user never feels overwhelmed.
class ReviewScreen extends StatefulWidget {
  const ReviewScreen({super.key});

  @override
  State<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends State<ReviewScreen> {
  bool _rememberRule = true;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<CatetinState>();
    final c = context.colors;
    final isDark = context.isDark;
    final pending = state.pendingReview;
    final current = pending.isNotEmpty ? pending.first : null;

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
                  "Cek dikit, beres.",
                  style: CatetinTheme.display(
                    size: 27,
                    weight: FontWeight.w800,
                    color: c.ink,
                    letterSpacing: -0.9,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  "Satu ketukan, catatan makin pintar.",
                  style: TextStyle(fontSize: 14, color: c.muted),
                ),

                const SizedBox(height: 20),

                if (current == null)
                  CatetinEmptyState(
                    isReviewClear: true,
                    actionLabel: "Lihat transaksi",
                    onAction: () => state.setTab(1),
                  )
                else ...[
                  // ── Remaining progress strip ──────────────────────────
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      color: c.subtleSurface,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          "${pending.length} transaksi lagi",
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: c.ink,
                          ),
                        ),
                        Text(
                          rupiah(state.pendingReviewTotal),
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: c.sage,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 18),

                  // ── Single focused triage card (swipe left to delete) ─
                  Dismissible(
                    key: ValueKey(current.id),
                    direction: DismissDirection.endToStart,
                    background: Container(
                      alignment: Alignment.centerRight,
                      padding: const EdgeInsets.only(right: 26),
                      decoration: BoxDecoration(
                        color: c.expense.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(28),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.delete_outline_rounded,
                            color: c.expense,
                            size: 26,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            "Hapus",
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: c.expense,
                            ),
                          ),
                        ],
                      ),
                    ),
                    onDismissed: (_) => _deleteTx(context, state, current),
                    child: _TriageHeroCard(tx: current),
                  ),

                  const SizedBox(height: 24),

                  // ── 1-tap category grid ───────────────────────────────
                  Text(
                    "Ini pengeluaran untuk apa?",
                    style: CatetinTheme.display(
                      size: 15.5,
                      weight: FontWeight.w700,
                      color: c.ink,
                    ),
                  ),
                  const SizedBox(height: 12),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: kSelectableExpenseCategories.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: 10,
                      crossAxisSpacing: 10,
                      childAspectRatio: 2.7,
                    ),
                    itemBuilder: (ctx, i) {
                      final meta = kSelectableExpenseCategories[i];
                      final isGuessed = current.categoryKey == meta.key;
                      return Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: () =>
                              _confirmTx(context, state, current, meta.key),
                          borderRadius: BorderRadius.circular(18),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            decoration: BoxDecoration(
                              color: c.surface,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: isGuessed ? c.sage : c.border,
                                width: isGuessed ? 1.5 : 1,
                              ),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 34,
                                  height: 34,
                                  decoration: BoxDecoration(
                                    color: meta.bgFor(isDark),
                                    borderRadius: BorderRadius.circular(11),
                                  ),
                                  child: Icon(
                                    meta.icon,
                                    size: 17,
                                    color: isDark
                                        ? meta.color
                                        : const Color(0xFF56674A),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    meta.shortLabel,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w600,
                                      color: c.ink,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),

                  const SizedBox(height: 16),

                  // ── Remember rule checkbox ────────────────────────────
                  InkWell(
                    onTap: () => setState(() => _rememberRule = !_rememberRule),
                    borderRadius: BorderRadius.circular(12),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 24,
                            height: 24,
                            child: Checkbox(
                              value: _rememberRule,
                              onChanged: (v) =>
                                  setState(() => _rememberRule = v ?? true),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              "Ingat untuk merchant ini",
                              style: TextStyle(fontSize: 14, color: c.muted),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 10),

                  // ── Secondary actions: Delete / Skip ──────────────────
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      TextButton.icon(
                        onPressed: () => _deleteTx(context, state, current),
                        style: TextButton.styleFrom(
                          foregroundColor: c.expense,
                        ),
                        icon: const Icon(Icons.delete_outline_rounded, size: 18),
                        label: const Text(
                          "Geser kiri / hapus",
                          style: TextStyle(fontSize: 13.5),
                        ),
                      ),
                      TextButton(
                        onPressed: () => state.skipReviewItem(current),
                        style: TextButton.styleFrom(foregroundColor: c.muted),
                        child: const Text(
                          "Lewati dulu",
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmTx(
    BuildContext context,
    CatetinState state,
    Transaction tx,
    String categoryKey,
  ) async {
    await state.confirmReview(tx, categoryKey, rememberRule: _rememberRule);
    if (!context.mounted) return;
    showCatetinSnack(
      context,
      _rememberRule
          ? "${tx.merchantRaw} dicatat & aturannya disimpan."
          : "${tx.merchantRaw} dicatat. Makasih sudah bantu cek!",
    );
  }

  Future<void> _deleteTx(
    BuildContext context,
    CatetinState state,
    Transaction tx,
  ) async {
    await state.deleteTransaction(tx.id);
    if (!context.mounted) return;
    showCatetinSnack(
      context,
      "Transaksi dihapus. Masih bisa dibatalkan.",
      actionLabel: "Urungkan",
      onAction: () => state.undoLastDelete(),
    );
  }
}

class _TriageHeroCard extends StatelessWidget {
  final Transaction tx;

  const _TriageHeroCard({required this.tx});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final guessMeta = categoryMeta(tx.categoryKey);

    return CatetinCard(
      radius: 28,
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 26),
      child: Column(
        children: [
          Container(
            width: 62,
            height: 62,
            decoration: BoxDecoration(
              color: c.warningIconBg,
              borderRadius: BorderRadius.circular(22),
            ),
            child: Icon(
              guessMeta.icon,
              size: 28,
              color: c.warningText,
            ),
          ),
          const SizedBox(height: 18),
          Text(
            tx.merchantRaw,
            textAlign: TextAlign.center,
            style: CatetinTheme.display(
              size: 21,
              weight: FontWeight.w700,
              color: c.ink,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            "${formatShortDate(tx.occurredAt)}  ·  ${formatTime(tx.occurredAt)}  ·  ${tx.accountId}",
            style: TextStyle(fontSize: 13, color: c.muted),
          ),
          const SizedBox(height: 18),
          Text(
            rupiah(tx.amount),
            style: CatetinTheme.display(
              size: 34,
              weight: FontWeight.w800,
              color: c.ink,
              letterSpacing: -1.3,
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
            decoration: BoxDecoration(
              color: c.warningBg,
              borderRadius: BorderRadius.circular(99),
            ),
            child: Text(
              "Tebakan: ${guessMeta.shortLabel}  ·  ${tx.confidencePercent}% yakin",
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: c.warningText,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
