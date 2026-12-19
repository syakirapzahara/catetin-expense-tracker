import "package:flutter/material.dart";
import "package:provider/provider.dart";

import "../models/wallet_account.dart";
import "../state/catetin_state.dart";
import "../theme/catetin_theme.dart";
import "../widgets/catetin_widgets.dart";

/// Dompet — register own bank/e-wallet accounts to power transfer detection
/// so wallet top-ups are never double-counted as spending.
class WalletsScreen extends StatelessWidget {
  const WalletsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<CatetinState>();
    final c = context.colors;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        title: Text(
          "Dompet kamu",
          style: CatetinTheme.display(size: 17, weight: FontWeight.w700, color: c.ink),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 36),
          physics: const BouncingScrollPhysics(),
          children: [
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
              "Dompet kamu.",
              style: CatetinTheme.display(
                size: 27,
                weight: FontWeight.w800,
                color: c.ink,
                letterSpacing: -0.9,
              ),
            ),
            const SizedBox(height: 16),

            // ── Transfer-detection explainer banner ─────────────────────
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: c.subtleSurface,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.swap_horiz_rounded, size: 22, color: c.sage),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      "Daftarkan dompetmu. Biar pindah uang antar akun sendiri nggak dihitung belanja dua kali.",
                      style: TextStyle(
                        fontSize: 13.5,
                        height: 1.5,
                        color: c.ink,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 18),

            // ── Registered wallets ──────────────────────────────────────
            for (final wallet in state.wallets) ...[
              CatetinCard(
                padding: const EdgeInsets.fromLTRB(18, 18, 14, 10),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: c.subtleSurface,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Icon(
                            _iconFor(wallet.kind),
                            size: 22,
                            color: c.sage,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                wallet.name,
                                style: TextStyle(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w700,
                                  color: c.ink,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                wallet.lastDigits != null &&
                                        wallet.lastDigits!.isNotEmpty
                                    ? "${wallet.kindLabel}  ·  •••• ${wallet.lastDigits}"
                                    : wallet.kindLabel,
                                style: TextStyle(fontSize: 13, color: c.muted),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: () {
                            state.deleteWallet(wallet.id);
                            showCatetinSnack(
                              context,
                              "Dompet ${wallet.name} dihapus.",
                            );
                          },
                          tooltip: "Hapus dompet",
                          icon: Icon(
                            Icons.delete_outline_rounded,
                            size: 20,
                            color: c.expense,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Divider(height: 1, color: c.border.withValues(alpha: 0.75)),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          "Ini dompet saya sendiri",
                          style: TextStyle(fontSize: 13.5, color: c.ink),
                        ),
                        Switch(
                          value: wallet.isOwnWallet,
                          onChanged: (v) =>
                              state.toggleWalletOwn(wallet.id, v),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],

            const SizedBox(height: 8),

            // ── Add wallet CTA ──────────────────────────────────────────
            FilledButton.icon(
              onPressed: () => _openAddWalletSheet(context, state),
              style: FilledButton.styleFrom(
                backgroundColor: c.sage,
                foregroundColor: Colors.white,
                minimumSize: const Size.fromHeight(52),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
              ),
              icon: const Icon(Icons.add_rounded, size: 20),
              label: const Text(
                "Tambah dompet",
                style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );
  }

  IconData _iconFor(WalletKind kind) {
    switch (kind) {
      case WalletKind.bank:
        return Icons.account_balance_rounded;
      case WalletKind.ewallet:
        return Icons.account_balance_wallet_rounded;
      case WalletKind.cash:
        return Icons.payments_outlined;
    }
  }

  Future<void> _openAddWalletSheet(
    BuildContext context,
    CatetinState state,
  ) async {
    final c = context.colors;
    final nameCtrl = TextEditingController();
    final digitsCtrl = TextEditingController();
    WalletKind kind = WalletKind.ewallet;
    bool isOwn = true;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: c.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                16,
                20,
                MediaQuery.of(ctx).viewInsets.bottom + 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: c.border,
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    "Tambah dompet baru",
                    style: CatetinTheme.display(
                      size: 19,
                      weight: FontWeight.w700,
                      color: c.ink,
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: nameCtrl,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: "Nama dompet",
                      hintText: "Misalnya, BNI, DANA, atau Tunai",
                    ),
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final k in WalletKind.values)
                        ChoiceChip(
                          label: Text(
                            k == WalletKind.bank
                                ? "Bank"
                                : k == WalletKind.ewallet
                                    ? "E-wallet"
                                    : "Tunai",
                          ),
                          selected: kind == k,
                          showCheckmark: false,
                          selectedColor: c.sage,
                          backgroundColor: c.subtleSurface,
                          side: BorderSide.none,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          labelStyle: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: kind == k ? Colors.white : c.ink,
                          ),
                          onSelected: (_) => setModalState(() => kind = k),
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: digitsCtrl,
                    keyboardType: TextInputType.number,
                    maxLength: 4,
                    decoration: const InputDecoration(
                      labelText: "4 digit terakhir (opsional)",
                      counterText: "",
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        "Dompet saya sendiri",
                        style: TextStyle(fontSize: 14, color: c.ink),
                      ),
                      Switch(
                        value: isOwn,
                        onChanged: (v) => setModalState(() => isOwn = v),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () {
                      final name = nameCtrl.text.trim();
                      if (name.isEmpty) return;
                      state.addWallet(
                        WalletAccount(
                          id: "w_${DateTime.now().microsecondsSinceEpoch}",
                          name: name,
                          kind: kind,
                          lastDigits: digitsCtrl.text.trim().isEmpty
                              ? null
                              : digitsCtrl.text.trim(),
                          isOwnWallet: isOwn,
                        ),
                      );
                      Navigator.pop(ctx);
                      showCatetinSnack(
                        context,
                        "Dompet $name ditambahkan di perangkat ini.",
                      );
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: c.sage,
                      foregroundColor: Colors.white,
                      minimumSize: const Size.fromHeight(50),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: const Text(
                      "Simpan dompet",
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
