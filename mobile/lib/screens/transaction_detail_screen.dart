import "package:flutter/material.dart";
import "package:provider/provider.dart";

import "../models/category.dart";
import "../models/transaction.dart";
import "../state/catetin_state.dart";
import "../theme/catetin_theme.dart";
import "../utils/money.dart";
import "../widgets/catetin_widgets.dart";

/// Detail Transaksi — full info, inline category/type edit, auto-saving note,
/// and delete with Undo.
class TransactionDetailScreen extends StatefulWidget {
  final String txId;

  const TransactionDetailScreen({super.key, required this.txId});

  @override
  State<TransactionDetailScreen> createState() =>
      _TransactionDetailScreenState();
}

class _TransactionDetailScreenState extends State<TransactionDetailScreen> {
  final _noteCtrl = TextEditingController();
  bool _noteInitialized = false;

  @override
  void dispose() {
    _noteCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<CatetinState>();
    final c = context.colors;

    final txIndex = state.allTransactions.indexWhere((t) => t.id == widget.txId);
    if (txIndex == -1) {
      return Scaffold(
        appBar: AppBar(title: const Text("Detail transaksi")),
        body: Center(
          child: Text("Transaksi tidak ditemukan.", style: TextStyle(color: c.muted)),
        ),
      );
    }

    final tx = state.allTransactions[txIndex];
    if (!_noteInitialized) {
      _noteCtrl.text = tx.note ?? "";
      _noteInitialized = true;
    }

    final typeLabel = tx.type == TxType.expense
        ? "Pengeluaran"
        : tx.type == TxType.income
            ? "Pemasukan"
            : "Transfer  ·  bukan pengeluaran";

    final sourceLabel = tx.source == TxSource.manual
        ? "Manual"
        : tx.source == TxSource.email
            ? "Dari email"
            : "Dari notifikasi";

    final amountColor = tx.type == TxType.expense
        ? c.expense
        : tx.type == TxType.income
            ? c.income
            : c.muted;

    final catMeta = categoryMeta(
      tx.type == TxType.transfer
          ? "transfer"
          : tx.type == TxType.income
              ? "income"
              : (tx.needsReview ? "uncategorized" : tx.categoryKey),
    );

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        title: Text(
          "Detail transaksi",
          style: CatetinTheme.display(size: 17, weight: FontWeight.w700, color: c.ink),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 36),
          physics: const BouncingScrollPhysics(),
          children: [
            // ── Hero Amount Card ────────────────────────────────────────
            CatetinCard(
              radius: 26,
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 28),
              child: Column(
                children: [
                  Text(
                    tx.merchantRaw,
                    textAlign: TextAlign.center,
                    style: CatetinTheme.display(
                      size: 21,
                      weight: FontWeight.w700,
                      color: c.ink,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    rupiah(tx.amount),
                    style: CatetinTheme.display(
                      size: 35,
                      weight: FontWeight.w800,
                      color: amountColor,
                      letterSpacing: -1.2,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: c.subtleSurface,
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      typeLabel,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: c.sage,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // ── Editable Metadata Card ──────────────────────────────────
            CatetinCard(
              child: Column(
                children: [
                  if (tx.type == TxType.expense) ...[
                    _TapDetailRow(
                      label: "Kategori",
                      value: catMeta.label,
                      trailingIcon: Icons.chevron_right_rounded,
                      onTap: () async {
                        final picked = await showCategoryPickerSheet(
                          context,
                          selectedKey: tx.categoryKey,
                        );
                        if (picked != null) {
                          await state.updateTransaction(
                            tx.copyWith(
                              categoryKey: picked,
                              confidence: 1.0,
                              needsReview: false,
                            ),
                          );
                        }
                      },
                    ),
                    _divider(c),
                  ],
                  _TapDetailRow(
                    label: "Jenis",
                    value: tx.type == TxType.expense
                        ? "Pengeluaran"
                        : tx.type == TxType.income
                            ? "Pemasukan"
                            : "Transfer",
                    trailingIcon: Icons.swap_vert_rounded,
                    onTap: () => _pickType(context, state, tx),
                  ),
                  _divider(c),
                  _StaticDetailRow(
                    label: "Tanggal",
                    value: formatShortDate(tx.occurredAt),
                  ),
                  _divider(c),
                  _StaticDetailRow(
                    label: "Waktu",
                    value: formatTime(tx.occurredAt),
                  ),
                  _divider(c),
                  _StaticDetailRow(
                    label: "Dompet",
                    value: tx.accountId,
                  ),
                  _divider(c),
                  _StaticDetailRow(
                    label: "Sumber",
                    value: sourceLabel,
                  ),
                  if (tx.confidence < 0.8) ...[
                    const SizedBox(height: 16),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: c.warningBg,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(
                        "${tx.confidencePercent}% yakin  ·  bantu cek kategorinya, ya.",
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: c.warningText,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(height: 20),

            // ── Note field ──────────────────────────────────────────────
            Text(
              "Catatan kecil",
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: c.ink,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _noteCtrl,
              minLines: 3,
              maxLines: 5,
              onChanged: (val) {
                state.updateTransaction(tx.copyWith(note: val));
              },
              decoration: const InputDecoration(
                hintText: "Makan siang bareng tim…",
              ),
            ),
            const SizedBox(height: 8),
            Text(
              "Otomatis tersimpan di perangkat ini.",
              style: TextStyle(fontSize: 12, color: c.muted),
            ),

            const SizedBox(height: 24),

            // ── Delete button ───────────────────────────────────────────
            TextButton.icon(
              onPressed: () async {
                final navigator = Navigator.of(context);
                await state.deleteTransaction(tx.id);
                if (!context.mounted) return;
                navigator.pop();
                showCatetinSnack(
                  context,
                  "Transaksi dihapus. Masih bisa dibatalkan.",
                  actionLabel: "Urungkan",
                  onAction: () => state.undoLastDelete(),
                );
              },
              style: TextButton.styleFrom(
                foregroundColor: c.expense,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              icon: const Icon(Icons.delete_outline_rounded, size: 19),
              label: const Text(
                "Hapus transaksi",
                style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _divider(CatetinColors c) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 13),
        child: Divider(height: 1, color: c.border.withValues(alpha: 0.75)),
      );

  Future<void> _pickType(
    BuildContext context,
    CatetinState state,
    Transaction tx,
  ) async {
    final c = context.colors;
    final picked = await showModalBottomSheet<TxType>(
      context: context,
      backgroundColor: c.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Ubah jenis transaksi",
                style: CatetinTheme.display(
                  size: 18,
                  weight: FontWeight.w700,
                  color: c.ink,
                ),
              ),
              const SizedBox(height: 12),
              for (final option in [
                (TxType.expense, "Pengeluaran", "Masuk hitungan donut bulanan"),
                (TxType.transfer, "Transfer", "Pindah dompet sendiri, tidak dihitung belanja"),
                (TxType.income, "Pemasukan", "Gaji, refund, atau uang masuk"),
              ])
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 6),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  title: Text(
                    option.$2,
                    style: TextStyle(fontWeight: FontWeight.w600, color: c.ink),
                  ),
                  subtitle: Text(
                    option.$3,
                    style: TextStyle(fontSize: 12.5, color: c.muted),
                  ),
                  trailing: tx.type == option.$1
                      ? Icon(Icons.check_rounded, color: c.sage)
                      : null,
                  onTap: () => Navigator.pop(ctx, option.$1),
                ),
            ],
          ),
        ),
      ),
    );

    if (picked == null || picked == tx.type) return;
    await state.updateTransaction(
      tx.copyWith(
        type: picked,
        direction: picked == TxType.income ? Direction.inflow : Direction.outflow,
        categoryKey: picked == TxType.transfer
            ? "transfer"
            : picked == TxType.income
                ? "income"
                : (tx.categoryKey == "transfer" || tx.categoryKey == "income"
                    ? "uncategorized"
                    : tx.categoryKey),
        needsReview: picked == TxType.expense &&
            (tx.categoryKey == "transfer" || tx.categoryKey == "income"),
      ),
    );
  }
}

class _StaticDetailRow extends StatelessWidget {
  final String label;
  final String value;

  const _StaticDetailRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: TextStyle(fontSize: 14, color: c.muted)),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: c.ink,
            ),
          ),
        ),
      ],
    );
  }
}

class _TapDetailRow extends StatelessWidget {
  final String label;
  final String value;
  final IconData trailingIcon;
  final VoidCallback onTap;

  const _TapDetailRow({
    required this.label,
    required this.value,
    required this.trailingIcon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: TextStyle(fontSize: 14, color: c.muted)),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: c.sage,
                  ),
                ),
                const SizedBox(width: 4),
                Icon(trailingIcon, size: 18, color: c.sage),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
