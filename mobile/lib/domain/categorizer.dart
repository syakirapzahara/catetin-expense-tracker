import "../models/category_rule.dart";

/// Pure Dart categorizer mirroring `packages/core/src/categorizer.ts`.
///
/// Layered and explainable (first match wins):
/// 1. User-taught rules (highest priority)
/// 2. Built-in Indonesian merchant keyword map
/// 3. Fallback -> "uncategorized" with low confidence (triggers Review queue)

class CategoryGuess {
  final String categoryKey;
  final double confidence; // 0..1
  final String source; // user-rule | keyword | none

  const CategoryGuess({
    required this.categoryKey,
    required this.confidence,
    required this.source,
  });

  bool get needsReview => categoryKey == "uncategorized" || confidence < 0.65;
}

const List<(String, String)> kDefaultKeywords = [
  // Food (specific before generic brand)
  ("gofood", "food"),
  ("grabfood", "food"),
  ("shopeefood", "food"),
  ("kopi", "food"),
  ("tuku", "food"),
  ("kenangan", "food"),
  ("janji jiwa", "food"),
  ("mcd", "food"),
  ("kfc", "food"),
  ("starbucks", "food"),
  ("warung", "food"),
  ("makan", "food"),
  // Transport
  ("gojek", "transport"),
  ("grab", "transport"),
  ("gocar", "transport"),
  ("bluebird", "transport"),
  ("mrt", "transport"),
  ("transjakarta", "transport"),
  ("pertamina", "transport"),
  ("spbu", "transport"),
  ("parkir", "transport"),
  // Shopping
  ("shopee", "shopping"),
  ("tokopedia", "shopping"),
  ("lazada", "shopping"),
  ("tiktok shop", "shopping"),
  ("uniqlo", "shopping"),
  ("zara", "shopping"),
  // Groceries
  ("indomaret", "groceries"),
  ("alfamart", "groceries"),
  ("superindo", "groceries"),
  ("hypermart", "groceries"),
  // Bills
  ("pln", "bills"),
  ("token listrik", "bills"),
  ("indihome", "bills"),
  ("biznet", "bills"),
  ("internet", "bills"),
  ("pdam", "bills"),
  ("bpjs", "bills"),
  ("telkomsel", "bills"),
  ("xl axiata", "bills"),
  // Entertainment
  ("netflix", "entertainment"),
  ("spotify", "entertainment"),
  ("youtube", "entertainment"),
  ("disney", "entertainment"),
  ("steam", "entertainment"),
  ("bioskop", "entertainment"),
  ("xxi", "entertainment"),
  // Health
  ("apotek", "health"),
  ("kimia farma", "health"),
  ("halodoc", "health"),
  ("klinik", "health"),
  // Education
  ("gramedia", "education"),
  ("udemy", "education"),
  ("coursera", "education"),
  ("buku", "education"),
  // Transfers / top-ups
  ("top up", "transfer"),
  ("topup", "transfer"),
  ("isi saldo", "transfer"),
];

String normalizeMerchant(String raw) =>
    raw.toLowerCase().replaceAll(RegExp(r"\s+"), " ").trim();

CategoryGuess categorizeMerchant(
  String merchantRaw, {
  List<CategoryRule> userRules = const [],
}) {
  final text = normalizeMerchant(merchantRaw);
  if (text.isEmpty) {
    return const CategoryGuess(
      categoryKey: "uncategorized",
      confidence: 0.0,
      source: "none",
    );
  }

  // 1. User rules win over defaults.
  for (final rule in userRules) {
    final kw = normalizeMerchant(rule.keyword);
    if (kw.isNotEmpty && text.contains(kw)) {
      return CategoryGuess(
        categoryKey: rule.categoryKey,
        confidence: 0.96,
        source: "user-rule",
      );
    }
  }

  // 2. Built-in Indonesian keyword defaults.
  for (final (kw, cat) in kDefaultKeywords) {
    if (text.contains(kw)) {
      return CategoryGuess(
        categoryKey: cat,
        confidence: 0.84,
        source: "keyword",
      );
    }
  }

  // 3. No match -> needs review.
  return const CategoryGuess(
    categoryKey: "uncategorized",
    confidence: 0.35,
    source: "none",
  );
}
