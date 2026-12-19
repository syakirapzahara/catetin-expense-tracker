import "package:flutter/material.dart";
import "package:flutter/services.dart";
import "package:provider/provider.dart";

import "../domain/categorizer.dart";
import "../models/category.dart";
import "../models/transaction.dart";
import "../state/catetin_state.dart";
import "../theme/catetin_theme.dart";
import "../utils/money.dart";
import "../widgets/catetin_widgets.dart";

/// Catat Manual — clean, distraction-free manual entry for cash or one-off items.
/// Automatically suggests categories using the user's learned rules & keywords.
class AddTransactionScreen extends StatefulWidget {
  const AddTransactionScreen({super.key});

  @override
  State<AddTransactionScreen> createState() => _AddTransactionScreenState();
}

class _AddTransactionScreenState extends State<AddTransactionScreen> {
  final _amountCtrl = TextEditingController();
  final _merchantCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();

  TxType _type = TxType.expense;
  String _categoryKey = "food";
  bool _categoryTouched = false;
  DateTime _occurredAt = DateTime.now();
  String? _selectedWallet;

  @override
  void dispose() {
    _amountCtrl.dispose();
    _merchantCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<CatetinState>();
    final c = context.colors;
    final isDark = context.isDark;

    final walletNames = state.wallets.isNotEmpty
        ? state.wallets.map((w) => w.name).toList()
        : ["Tunai"];
    _selectedWallet ??= walletNames.first;
    if (!walletNames.contains(_selectedWallet)) {
      _selectedWallet = walletNames.first;
    }

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.close_rounded),
        ),
        title: Text(
          "Catat yang baru",
          style: CatetinTheme.display(size: 17, weight: FontWeight.w700, color: c.ink),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          physics: const BouncingScrollPhysics(),
          children: [
            // ── Hero Amount Card ────────────────────────────────────────
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: c.heroSurface,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _type == TxType.expense
                        ? "Jumlah pengeluaran (Rp)"
                        : _type == TxType.income
                            ? "Jumlah pemasukan (Rp)"
                            : "Jumlah transfer (Rp)",
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: c.sage,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        "Rp ",
                        style: CatetinTheme.display(
                          size: 28,
                          weight: FontWeight.w800,
                          color: c.muted,
                        ),
                      ),
                      Expanded(
                        child: TextField(
                          controller: _amountCtrl,
                          autofocus: true,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          style: CatetinTheme.display(
                            size: 36,
                            weight: FontWeight.w800,
                            color: c.ink,
                            letterSpacing: -1.2,
                          ),
                          decoration: InputDecoration(
                            hintText: "0",
                            hintStyle: CatetinTheme.display(
                              size: 36,
                              weight: FontWeight.w800,
                              color: c.muted.withValues(alpha: 0.5),
                            ),
                            filled: false,
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            contentPadding: EdgeInsets.zero,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // ── Transaction Type Pills ──────────────────────────────────
            Text(
              "Jenis transaksi",
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: c.ink,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                for (final item in const [
                  (TxType.expense, "Pengeluaran"),
                  (TxType.income, "Pemasukan"),
                  (TxType.transfer, "Transfer"),
                ])
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(
                        right: item.$1 == TxType.transfer ? 0 : 8,
                      ),
                      child: ChoiceChip(
                        label: Center(child: Text(item.$2)),
                        selected: _type == item.$1,
                        showCheckmark: false,
                        selectedColor: c.sage,
                        backgroundColor: c.subtleSurface,
                        side: BorderSide.none,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        labelStyle: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: _type == item.$1 ? Colors.white : c.ink,
                        ),
                        onSelected: (_) => setState(() => _type = item.$1),
                      ),
                    ),
                  ),
              ],
            ),

            const SizedBox(height: 18),

            // ── Merchant Input (auto-guesses category from rules/keywords)
            Text(
              "Nama merchant",
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: c.ink,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _merchantCtrl,
              textCapitalization: TextCapitalization.sentences,
              onChanged: (val) {
                if (_categoryTouched || _type != TxType.expense) return;
                final guess = categorizeMerchant(val, userRules: state.rules);
                if (guess.categoryKey != "uncategorized" &&
                    guess.categoryKey != "transfer") {
                  setState(() => _categoryKey = guess.categoryKey);
                }
              },
              decoration: const InputDecoration(
                hintText: "Misalnya, Kopi Tuku atau GoFood",
              ),
            ),

            if (_type == TxType.expense) ...[
              const SizedBox(height: 18),
              Text(
                "Kategori",
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: c.ink,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: kSelectableExpenseCategories.map((meta) {
                  final selected = _categoryKey == meta.key;
                  return InkWell(
                    onTap: () => setState(() {
                      _categoryKey = meta.key;
                      _categoryTouched = true;
                    }),
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: selected ? c.sageSoft : c.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: selected ? c.sage : c.border,
                          width: selected ? 1.5 : 1,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            meta.icon,
                            size: 15,
                            color: isDark ? meta.color : const Color(0xFF56674A),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            meta.shortLabel,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: c.ink,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],

            const SizedBox(height: 18),

            // ── Wallet Selector ─────────────────────────────────────────
            Text(
              "Pakai dompet",
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: c.ink,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: walletNames.map((name) {
                final selected = _selectedWallet == name;
                return ChoiceChip(
                  label: Text(name),
                  selected: selected,
                  showCheckmark: false,
                  selectedColor: c.sage,
                  backgroundColor: c.subtleSurface,
                  side: BorderSide.none,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  labelStyle: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: selected ? Colors.white : c.ink,
                  ),
                  onSelected: (_) => setState(() => _selectedWallet = name),
                );
              }).toList(),
            ),

            const SizedBox(height: 18),

            // ── Date & Time Picker ──────────────────────────────────────
            Text(
              "Tanggal & waktu",
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: c.ink,
              ),
            ),
            const SizedBox(height: 8),
            CatetinCard(
              radius: 16,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              onTap: _pickDateTime,
              child: Row(
                children: [
                  Icon(Icons.calendar_today_rounded, size: 18, color: c.sage),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      "${formatShortDate(_occurredAt)}  ·  ${formatTime(_occurredAt)}",
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: c.ink,
                      ),
                    ),
                  ),
                  Text(
                    "Ubah",
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: c.sage,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 18),

            // ── Optional Note ───────────────────────────────────────────
            Text(
              "Catatan (opsional)",
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: c.ink,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _noteCtrl,
              decoration: const InputDecoration(
                hintText: "Ada cerita kecil di baliknya?",
              ),
            ),

            const SizedBox(height: 26),

            // ── Save CTA ────────────────────────────────────────────────
            FilledButton.icon(
              onPressed: () => _submit(context, state),
              style: FilledButton.styleFrom(
                backgroundColor: c.sage,
                foregroundColor: Colors.white,
                minimumSize: const Size.fromHeight(54),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
              ),
              icon: const Icon(Icons.check_rounded, size: 20),
              label: const Text(
                "Simpan catatan",
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickDateTime() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _occurredAt,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (date == null || !mounted) return;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_occurredAt),
    );
    if (!mounted) return;

    setState(() {
      _occurredAt = DateTime(
        date.year,
        date.month,
        date.day,
        time?.hour ?? _occurredAt.hour,
        time?.minute ?? _occurredAt.minute,
      );
    });
  }

  Future<void> _submit(BuildContext context, CatetinState state) async {
    final amount = int.tryParse(_amountCtrl.text.trim()) ?? 0;
    final merchant = _merchantCtrl.text.trim();

    if (amount <= 0) {
      showCatetinSnack(context, "Masukkan nominal lebih dari Rp 0 dulu, ya.");
      return;
    }
    if (merchant.isEmpty) {
      showCatetinSnack(context, "Tulis nama merchant atau keterangannya dulu.");
      return;
    }

    final tx = Transaction(
      id: "tx_${DateTime.now().microsecondsSinceEpoch}",
      accountId: _selectedWallet ?? "Tunai",
      amount: amount,
      direction: _type == TxType.income ? Direction.inflow : Direction.outflow,
      type: _type,
      merchantRaw: merchant,
      categoryKey: _type == TxType.transfer
          ? "transfer"
          : _type == TxType.income
              ? "income"
              : _categoryKey,
      note: _noteCtrl.text.trim().isEmpty ? null : _noteCtrl.text.trim(),
      occurredAt: _occurredAt,
      source: TxSource.manual,
      confidence: 1.0,
      needsReview: false,
    );

    await state.addTransaction(tx);
    if (!context.mounted) return;
    Navigator.pop(context);
    showCatetinSnack(context, "Satu catatan kecil, sudah tersimpan.");
  }
}
