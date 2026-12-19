import "package:flutter/material.dart";

/// Category metadata matching the soft pastel Figma palette and @catetin/core keys.
///
/// The special "uncategorized" key renders as the striped grey "Perlu dicek" slice.
class CategoryMeta {
  final String key;
  final String label;
  final String shortLabel;
  final IconData icon;
  final Color color;
  final Color softBg;
  final Color darkSoftBg;

  const CategoryMeta({
    required this.key,
    required this.label,
    required this.shortLabel,
    required this.icon,
    required this.color,
    required this.softBg,
    required this.darkSoftBg,
  });

  Color bgFor(bool isDark) => isDark ? darkSoftBg : softBg;
}

const Map<String, CategoryMeta> kCategories = {
  "food": CategoryMeta(
    key: "food",
    label: "Makan & minum",
    shortLabel: "Makan",
    icon: Icons.restaurant_rounded,
    color: Color(0xFFE7A47E),
    softBg: Color(0xFFFCF0E6),
    darkSoftBg: Color(0xFF3E352E),
  ),
  "transport": CategoryMeta(
    key: "transport",
    label: "Transportasi",
    shortLabel: "Transport",
    icon: Icons.directions_bus_rounded,
    color: Color(0xFF8FAE99),
    softBg: Color(0xFFEDF3EE),
    darkSoftBg: Color(0xFF2E3F35),
  ),
  "shopping": CategoryMeta(
    key: "shopping",
    label: "Belanja",
    shortLabel: "Belanja",
    icon: Icons.shopping_bag_rounded,
    color: Color(0xFFB6A3CB),
    softBg: Color(0xFFF2EDF7),
    darkSoftBg: Color(0xFF393445),
  ),
  "groceries": CategoryMeta(
    key: "groceries",
    label: "Belanja harian",
    shortLabel: "Harian",
    icon: Icons.local_grocery_store_rounded,
    color: Color(0xFF97B99D),
    softBg: Color(0xFFECF4ED),
    darkSoftBg: Color(0xFF2F3F34),
  ),
  "bills": CategoryMeta(
    key: "bills",
    label: "Tagihan",
    shortLabel: "Tagihan",
    icon: Icons.receipt_long_rounded,
    color: Color(0xFFE7CB7D),
    softBg: Color(0xFFFAF5E5),
    darkSoftBg: Color(0xFF3F3B2B),
  ),
  "entertainment": CategoryMeta(
    key: "entertainment",
    label: "Hiburan",
    shortLabel: "Hiburan",
    icon: Icons.auto_awesome_rounded,
    color: Color(0xFF8BB6C3),
    softBg: Color(0xFFEAF3F6),
    darkSoftBg: Color(0xFF2D3C42),
  ),
  "health": CategoryMeta(
    key: "health",
    label: "Kesehatan",
    shortLabel: "Kesehatan",
    icon: Icons.favorite_rounded,
    color: Color(0xFFD7A3AD),
    softBg: Color(0xFFFAEEF1),
    darkSoftBg: Color(0xFF413237),
  ),
  "education": CategoryMeta(
    key: "education",
    label: "Pendidikan",
    shortLabel: "Pendidikan",
    icon: Icons.menu_book_rounded,
    color: Color(0xFFA3B98B),
    softBg: Color(0xFFEFF4E8),
    darkSoftBg: Color(0xFF333E2E),
  ),
  "uncategorized": CategoryMeta(
    key: "uncategorized",
    label: "Perlu dicek",
    shortLabel: "Lainnya",
    icon: Icons.help_outline_rounded,
    color: Color(0xFFC9CEC6),
    softBg: Color(0xFFF0F1ED),
    darkSoftBg: Color(0xFF383E39),
  ),
};

/// Special visual metadata for non-expense types (income & transfer).
const CategoryMeta kTransferMeta = CategoryMeta(
  key: "transfer",
  label: "Transfer",
  shortLabel: "Transfer",
  icon: Icons.swap_horiz_rounded,
  color: Color(0xFF8FAE99),
  softBg: Color(0xFFEEF2EE),
  darkSoftBg: Color(0xFF324036),
);

const CategoryMeta kIncomeMeta = CategoryMeta(
  key: "income",
  label: "Pemasukan",
  shortLabel: "Pemasukan",
  icon: Icons.south_west_rounded,
  color: Color(0xFF456954),
  softBg: Color(0xFFE8F1E7),
  darkSoftBg: Color(0xFF2B4133),
);

List<CategoryMeta> get kSelectableExpenseCategories => kCategories.values
    .where((c) => c.key != "uncategorized")
    .toList(growable: false);

CategoryMeta categoryMeta(String? key) {
  if (key == "transfer") return kTransferMeta;
  if (key == "income") return kIncomeMeta;
  return kCategories[key] ?? kCategories["uncategorized"]!;
}
