import "dart:math" as math;
import "dart:ui" as ui;

import "package:flutter/material.dart";

import "../models/category.dart";
import "../state/catetin_state.dart";
import "../theme/catetin_theme.dart";
import "../utils/money.dart";

/// Rounded-cap pastel donut chart faithful to the Figma design.
///
/// Features:
/// - Soft rounded arc ends with gentle spacing between slices.
/// - Diagonal striped grey pattern on the "Perlu dicek" (`uncategorized`) slice
///   so uncertain transactions are visibly distinct yet inviting.
/// - Calm center summary: "Total pengeluaran", large Manrope Rupiah total,
///   and "Tanpa hitung transfer" reassurance badge.
/// - Clean 2-column tappable legend right below.
class SpendingDonutCard extends StatelessWidget {
  final List<CategorySlice> slices;
  final int totalSpending;
  final ValueChanged<String> onTapCategory;
  final VoidCallback? onSwipeNextMonth;
  final VoidCallback? onSwipePrevMonth;

  const SpendingDonutCard({
    super.key,
    required this.slices,
    required this.totalSpending,
    required this.onTapCategory,
    this.onSwipeNextMonth,
    this.onSwipePrevMonth,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return GestureDetector(
      onHorizontalDragEnd: (details) {
        final v = details.primaryVelocity ?? 0;
        if (v < -300) {
          onSwipeNextMonth?.call();
        } else if (v > 300) {
          onSwipePrevMonth?.call();
        }
      },
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 22),
        decoration: BoxDecoration(
          color: c.heroSurface,
          borderRadius: BorderRadius.circular(28),
        ),
        child: Column(
          children: [
            // Donut ring + center text
            SizedBox(
              width: 254,
              height: 254,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0.0, end: 1.0),
                    duration: const Duration(milliseconds: 520),
                    curve: Curves.easeOutCubic,
                    builder: (context, progress, _) {
                      return CustomPaint(
                        size: const Size(254, 254),
                        painter: _DonutPainter(
                          slices: slices,
                          progress: progress,
                          trackColor: c.donutTrack,
                          stripeBase: c.stripeBase,
                          stripeLine: c.stripeLine,
                        ),
                      );
                    },
                  ),
                  // Center readout
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 34),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.spa_outlined,
                          size: 18,
                          color: c.terracotta,
                        ),
                        const SizedBox(height: 6),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            "Total pengeluaran",
                            style: TextStyle(
                              fontSize: 12,
                              color: c.muted,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            rupiah(totalSpending),
                            style: CatetinTheme.display(
                              size: 27,
                              weight: FontWeight.w800,
                              color: c.ink,
                              letterSpacing: -1.1,
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.check_rounded,
                                size: 13,
                                color: c.sage,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                "Tanpa hitung transfer",
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: c.muted,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            if (slices.isNotEmpty) ...[
              const SizedBox(height: 18),
              // Calm 2-column tappable legend
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: slices.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 12,
                  childAspectRatio: 2.85,
                ),
                itemBuilder: (context, index) {
                  final slice = slices[index];
                  final meta = categoryMeta(slice.categoryKey);
                  final isReview = slice.categoryKey == "uncategorized";
                  return InkWell(
                    onTap: () => onTapCategory(slice.categoryKey),
                    borderRadius: BorderRadius.circular(14),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 4,
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: isReview ? c.stripeBase : meta.color,
                              border: isReview
                                  ? Border.all(color: c.muted.withValues(alpha: 0.5), width: 1)
                                  : null,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  meta.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: c.muted,
                                    height: 1.2,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  rupiah(slice.amount),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                    color: c.ink,
                                    height: 1.2,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  final List<CategorySlice> slices;
  final double progress;
  final Color trackColor;
  final Color stripeBase;
  final Color stripeLine;

  const _DonutPainter({
    required this.slices,
    required this.progress,
    required this.trackColor,
    required this.stripeBase,
    required this.stripeLine,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    const strokeWidth = 23.0;
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2 - 4;
    final rect = Rect.fromCircle(center: center, radius: radius);

    // Background track
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = trackColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth,
    );

    if (slices.isEmpty) return;

    // Subtle gap between slices when there are multiple categories
    final gapRad = slices.length > 1 ? 0.085 : 0.0;
    double startAngle = -math.pi / 2;

    for (final slice in slices) {
      final rawSweep = slice.fraction * 2 * math.pi * progress;
      final sweep = math.max(0.02, rawSweep - gapRad);
      final meta = categoryMeta(slice.categoryKey);
      final isReview = slice.categoryKey == "uncategorized";

      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round;

      if (isReview) {
        paint.shader = ui.Gradient.linear(
          const Offset(0, 0),
          const Offset(9, 9),
          [stripeBase, stripeBase, stripeLine, stripeLine],
          const [0.0, 0.55, 0.55, 1.0],
          TileMode.repeated,
        );
      } else {
        paint.color = meta.color;
      }

      canvas.drawArc(
        rect,
        startAngle + gapRad / 2,
        sweep,
        false,
        paint,
      );

      startAngle += rawSweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter old) =>
      old.slices != slices ||
      old.progress != progress ||
      old.trackColor != trackColor;
}
