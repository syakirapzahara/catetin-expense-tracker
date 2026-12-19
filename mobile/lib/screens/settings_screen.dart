import "package:flutter/material.dart";
import "package:provider/provider.dart";

import "../models/category.dart";
import "../state/catetin_state.dart";
import "../theme/catetin_theme.dart";
import "../utils/money.dart";
import "../widgets/catetin_cat.dart";
import "../widgets/catetin_widgets.dart";
import "wallets_screen.dart";

/// Pengaturan — calm personal controls: dark mode, Android notification access,
/// learned categorization rules, wallet shortcut, and local privacy controls.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _confirmReset = false;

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
          "Pengaturan",
          style: CatetinTheme.display(size: 17, weight: FontWeight.w700, color: c.ink),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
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
              "Ruang nyamanmu.",
              style: CatetinTheme.display(
                size: 27,
                weight: FontWeight.w800,
                color: c.ink,
                letterSpacing: -0.9,
              ),
            ),
            const SizedBox(height: 20),

            // ── Local Profile Card ──────────────────────────────────────
            CatetinCard(
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: Color(0xFFE8D6B9),
                    ),
                    child: Text(
                      "N",
                      style: CatetinTheme.display(
                        size: 20,
                        weight: FontWeight.w800,
                        color: const Color(0xFF6C5A3C),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Naya",
                          style: TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w700,
                            color: c.ink,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          "Catatan lokal di perangkat ini",
                          style: TextStyle(fontSize: 13, color: c.muted),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: c.subtleSurface,
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      "Lokal",
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: c.sage,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // ── Appearance & Android Notification Access ────────────────
            CatetinCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Bikin nyaman",
                    style: CatetinTheme.display(
                      size: 16.5,
                      weight: FontWeight.w700,
                      color: c.ink,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Icon(Icons.dark_mode_outlined, size: 20, color: c.sage),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          "Mode gelap",
                          style: TextStyle(fontSize: 14.5, color: c.ink),
                        ),
                      ),
                      Switch(
                        value: state.darkMode,
                        onChanged: (v) => state.toggleDarkMode(v),
                      ),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Divider(height: 1, color: c.border.withValues(alpha: 0.75)),
                  ),
                  InkWell(
                    onTap: () async {
                      await state.openNotificationSettings();
                      if (!context.mounted) return;
                      showCatetinSnack(
                        context,
                        "Aktifkan Catetin di Pengaturan Android → Akses notifikasi.",
                      );
                    },
                    borderRadius: BorderRadius.circular(12),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          Icon(
                            Icons.notifications_active_outlined,
                            size: 20,
                            color: c.sage,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  "Akses notifikasi Android",
                                  style: TextStyle(fontSize: 14.5, color: c.ink),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  state.hasNotificationPermission
                                      ? "Aktif · membaca notifikasi pembayaran"
                                      : "Ketuk untuk aktifkan di pengaturan HP",
                                  style: TextStyle(fontSize: 12, color: c.muted),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            Icons.chevron_right_rounded,
                            size: 20,
                            color: c.muted,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  // Test the real Dart parser + categorizer + transfer matcher pipeline
                  OutlinedButton.icon(
                    onPressed: () async {
                      final tx = await state.simulateIncomingNotification();
                      if (!context.mounted || tx == null) return;
                      showCatetinSnack(
                        context,
                        "Notif masuk: ${tx.merchantRaw} (${rupiah(tx.amount)})"
                        "${tx.needsReview ? ' · perlu dicek' : ' · otomatis dicatat'}",
                      );
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: c.sage,
                      side: BorderSide(color: c.border),
                      minimumSize: const Size.fromHeight(44),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(Icons.auto_awesome_outlined, size: 17),
                    label: const Text(
                      "Simulasi notifikasi pembayaran masuk",
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 14),

            // ── Wallet Management Shortcut ──────────────────────────────
            CatetinCard(
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const WalletsScreen()),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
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
                      "Kelola dompet",
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                        color: c.ink,
                      ),
                    ),
                  ),
                  Text(
                    "${state.wallets.length}",
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: c.muted,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Icon(Icons.chevron_right_rounded, size: 20, color: c.muted),
                ],
              ),
            ),

            const SizedBox(height: 14),

            // ── Learned Categorization Rules ────────────────────────────
            CatetinCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Kategori & aturan belajar",
                    style: CatetinTheme.display(
                      size: 16.5,
                      weight: FontWeight.w700,
                      color: c.ink,
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (state.rules.isEmpty)
                    Text(
                      "Pilihanmu saat review akan tersimpan di sini. Makin sering dibantu, makin pintar.",
                      style: TextStyle(
                        fontSize: 13.5,
                        height: 1.5,
                        color: c.muted,
                      ),
                    )
                  else
                    for (int i = 0; i < state.rules.length; i++) ...[
                      if (i > 0) Divider(height: 16, color: c.border),
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  state.rules[i].keyword,
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: c.ink,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  categoryMeta(state.rules[i].categoryKey).label,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: c.muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: () =>
                                state.deleteRule(state.rules[i].keyword),
                            icon: Icon(
                              Icons.delete_outline_rounded,
                              size: 19,
                              color: c.expense,
                            ),
                          ),
                        ],
                      ),
                    ],
                ],
              ),
            ),

            const SizedBox(height: 14),

            // ── Privacy & Local Data ────────────────────────────────────
            CatetinCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Privasi & data lokal",
                    style: CatetinTheme.display(
                      size: 16.5,
                      weight: FontWeight.w700,
                      color: c.ink,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    "Catatan disimpan lokal di perangkatmu. Catetin tidak pernah meminta password bank atau kode OTP.",
                    style: TextStyle(
                      fontSize: 13.5,
                      height: 1.5,
                      color: c.muted,
                    ),
                  ),
                  const SizedBox(height: 14),
                  if (state.allTransactions.isEmpty)
                    TextButton(
                      onPressed: () async {
                        await state.restoreSampleData();
                        if (!context.mounted) return;
                        showCatetinSnack(context, "Data contoh dipulihkan.");
                      },
                      style: TextButton.styleFrom(
                        foregroundColor: c.sage,
                        padding: EdgeInsets.zero,
                      ),
                      child: const Text(
                        "Muat ulang data contoh",
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  TextButton(
                    onPressed: () =>
                        setState(() => _confirmReset = !_confirmReset),
                    style: TextButton.styleFrom(
                      foregroundColor: c.expense,
                      padding: EdgeInsets.zero,
                    ),
                    child: const Text(
                      "Hapus semua data lokal",
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                  if (_confirmReset) ...[
                    const SizedBox(height: 10),
                    Divider(height: 1, color: c.border),
                    const SizedBox(height: 12),
                    Text(
                      "Yakin mau kosongkan semua transaksi, dompet, dan aturan di perangkat ini?",
                      style: TextStyle(fontSize: 13.5, height: 1.5, color: c.ink),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () =>
                                setState(() => _confirmReset = false),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: c.ink,
                              side: BorderSide(color: c.border),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: const Text("Batal"),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: FilledButton(
                            onPressed: () async {
                              await state.resetAllLocalData();
                              setState(() => _confirmReset = false);
                              if (!context.mounted) return;
                              showCatetinSnack(
                                context,
                                "Semua data lokal sudah dihapus.",
                              );
                            },
                            style: FilledButton.styleFrom(
                              backgroundColor: c.expense,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: const Text("Ya, hapus"),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(height: 28),

            // ── Cute footer ─────────────────────────────────────────────
            Column(
              children: [
                const CatetinCat(size: 40, mood: CatMood.chill),
                const SizedBox(height: 10),
                Text(
                  "catetin.  ·  versi 1.0",
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: c.muted,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  "Dibuat untuk hidup yang lebih ringan.",
                  style: TextStyle(fontSize: 12, color: c.muted),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
