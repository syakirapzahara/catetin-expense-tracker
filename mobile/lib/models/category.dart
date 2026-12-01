import "package:flutter/material.dart";

// Category metadata for the UI. Keys match CategoryKey in packages/core.
// The special "uncategorized" key is the grey "needs review" donut slice.

class CategoryMeta {
  final String key;
  final String label;
  final IconData icon;
  final Color color;

  const CategoryMeta(this.key, this.label, this.icon, this.color);
}

const Map<String, CategoryMeta> kCategories = {
  "food": CategoryMeta("food", "Makanan", Icons.restaurant, Color(0xFFEF5350)),
  "transport":
      CategoryMeta("transport", "Transport", Icons.directions_car, Color(0xFF42A5F5)),
  "shopping":
      CategoryMeta("shopping", "Belanja", Icons.shopping_bag, Color(0xFFAB47BC)),
  "groceries":
      CategoryMeta("groceries", "Belanja Harian", Icons.local_grocery_store, Color(0xFF66BB6A)),
  "bills": CategoryMeta("bills", "Tagihan", Icons.receipt_long, Color(0xFFFFA726)),
  "entertainment":
      CategoryMeta("entertainment", "Hiburan", Icons.movie, Color(0xFFEC407A)),
  "health": CategoryMeta("health", "Kesehatan", Icons.local_hospital, Color(0xFF26C6DA)),
  // The review slice: grey, tappable, shows what still needs a category.
  "uncategorized":
      CategoryMeta("uncategorized", "Perlu Dicek", Icons.help_outline, Color(0xFF9E9E9E)),
};

CategoryMeta categoryMeta(String key) =>
    kCategories[key] ?? kCategories["uncategorized"]!;
