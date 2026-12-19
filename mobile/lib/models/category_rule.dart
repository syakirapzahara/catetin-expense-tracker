/// A user-taught categorization rule: when a merchant contains [keyword],
/// automatically assign [categoryKey] with high confidence.
class CategoryRule {
  final String keyword;
  final String categoryKey;
  final int hits;

  const CategoryRule({
    required this.keyword,
    required this.categoryKey,
    this.hits = 1,
  });

  CategoryRule copyWith({String? keyword, String? categoryKey, int? hits}) {
    return CategoryRule(
      keyword: keyword ?? this.keyword,
      categoryKey: categoryKey ?? this.categoryKey,
      hits: hits ?? this.hits,
    );
  }
}
