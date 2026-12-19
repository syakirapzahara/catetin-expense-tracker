import "package:flutter/material.dart";

import "../theme/catetin_theme.dart";
import "catetin_cat.dart";

/// Warm, friendly empty state with the cute Catetin cat mascot.
class CatetinEmptyState extends StatelessWidget {
  final bool isReviewClear;
  final String? title;
  final String? message;
  final String actionLabel;
  final VoidCallback onAction;

  const CatetinEmptyState({
    super.key,
    this.isReviewClear = false,
    this.title,
    this.message,
    required this.actionLabel,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    final resolvedTitle = title ??
        (isReviewClear
            ? "Semua beres.\nMeow-nthap!"
            : "Belum ada transaksi\nbulan ini");
    final resolvedMessage = message ??
        (isReviewClear
            ? "Makasih sudah bantu cek! Sekarang kamu bisa santai. Kami kabari lagi kalau ada yang perlu dicek."
            : "Nanti pengeluaranmu terkumpul rapi di sini. Untuk sekarang, mulai dari satu catatan kecil dulu.");

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 44),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: c.border),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CatetinCat(
            size: 112,
            mood: isReviewClear ? CatMood.chill : CatMood.happy,
          ),
          const SizedBox(height: 22),
          Text(
            resolvedTitle,
            textAlign: TextAlign.center,
            style: CatetinTheme.display(
              size: 22,
              weight: FontWeight.w800,
              color: c.ink,
              height: 1.25,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            resolvedMessage,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              height: 1.55,
              color: c.muted,
            ),
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: onAction,
            style: FilledButton.styleFrom(
              backgroundColor: c.sage,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            icon: const Icon(Icons.arrow_forward_rounded, size: 18),
            iconAlignment: IconAlignment.end,
            label: Text(
              actionLabel,
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }
}
