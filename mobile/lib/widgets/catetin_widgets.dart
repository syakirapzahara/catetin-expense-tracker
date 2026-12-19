import "package:flutter/material.dart";

import "../models/category.dart";
import "../theme/catetin_theme.dart";
import "catetin_cat.dart";

/// Consistent, calm white/forest card used across screens.
class CatetinCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final double radius;
  final VoidCallback? onTap;

  const CatetinCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.color,
    this.radius = 24,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final box = Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? c.surface,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: c.border),
      ),
      child: child,
    );

    if (onTap == null) return box;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(radius),
        child: box,
      ),
    );
  }
}

/// Brand mark: cute cat + "catetin." with terracotta dot.
class CatetinBrandMark extends StatelessWidget {
  const CatetinBrandMark({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const CatetinCat(size: 36),
        const SizedBox(width: 8),
        RichText(
          text: TextSpan(
            style: CatetinTheme.display(
              size: 24,
              weight: FontWeight.w800,
              color: c.ink,
              letterSpacing: -1.0,
            ),
            children: [
              const TextSpan(text: "catetin"),
              TextSpan(
                text: ".",
                style: TextStyle(color: c.terracotta),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Centered airy month switcher (< Desember 2026 >).
class MonthSelector extends StatelessWidget {
  final String label;
  final VoidCallback onPrev;
  final VoidCallback onNext;

  const MonthSelector({
    super.key,
    required this.label,
    required this.onPrev,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _ChevronButton(
          icon: Icons.chevron_left_rounded,
          tooltip: "Bulan sebelumnya",
          onTap: onPrev,
        ),
        const SizedBox(width: 12),
        SizedBox(
          width: 148,
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w700,
              color: c.ink,
            ),
          ),
        ),
        const SizedBox(width: 12),
        _ChevronButton(
          icon: Icons.chevron_right_rounded,
          tooltip: "Bulan berikutnya",
          onTap: onNext,
        ),
      ],
    );
  }
}

class _ChevronButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  const _ChevronButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return IconButton(
      onPressed: onTap,
      tooltip: tooltip,
      style: IconButton.styleFrom(
        minimumSize: const Size(40, 40),
        backgroundColor: c.subtleSurface.withValues(alpha: 0.65),
        foregroundColor: c.ink,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      icon: Icon(icon, size: 20),
    );
  }
}

/// Reusable bottom sheet for picking an expense category in 1 tap.
Future<String?> showCategoryPickerSheet(
  BuildContext context, {
  String? selectedKey,
}) {
  final c = context.colors;
  final isDark = context.isDark;
  final items = kSelectableExpenseCategories;

  return showModalBottomSheet<String>(
    context: context,
    backgroundColor: c.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (ctx) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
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
                "Pilih kategori",
                style: CatetinTheme.display(
                  size: 19,
                  weight: FontWeight.w700,
                  color: c.ink,
                ),
              ),
              const SizedBox(height: 14),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: items.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 2.75,
                ),
                itemBuilder: (ctx, i) {
                  final meta = items[i];
                  final isSelected = meta.key == selectedKey;
                  return InkWell(
                    onTap: () => Navigator.pop(ctx, meta.key),
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: isSelected ? c.sageSoft : c.canvas,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isSelected ? c.sage : c.border,
                          width: isSelected ? 1.5 : 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              color: meta.bgFor(isDark),
                              borderRadius: BorderRadius.circular(10),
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
                  );
                },
              ),
            ],
          ),
        ),
      );
    },
  );
}

/// Consistent sage floating snackbar with optional Undo action.
void showCatetinSnack(
  BuildContext context,
  String message, {
  String? actionLabel,
  VoidCallback? onAction,
}) {
  final c = context.colors;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: c.snackbarBg,
        elevation: 0,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        content: Text(
          message,
          style: const TextStyle(color: Colors.white, fontSize: 13.5),
        ),
        action: actionLabel != null && onAction != null
            ? SnackBarAction(
                label: actionLabel,
                textColor: c.snackbarAction,
                onPressed: onAction,
              )
            : null,
      ),
    );
}
