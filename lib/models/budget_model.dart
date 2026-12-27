class BudgetModel {
  static const String overallId = 'monthly_total';

  final String id;
  final String? categoryId;
  final double monthlyLimit;

  const BudgetModel({
    required this.id,
    required this.categoryId,
    required this.monthlyLimit,
  });

  factory BudgetModel.forCategory({
    String? categoryId,
    required double monthlyLimit,
  }) {
    return BudgetModel(
      id: idForCategory(categoryId),
      categoryId: categoryId,
      monthlyLimit: monthlyLimit,
    );
  }

  static String idForCategory(String? categoryId) =>
      categoryId == null ? overallId : 'cat_$categoryId';

  bool get isOverall => categoryId == null;

  BudgetModel copyWith({
    String? id,
    String? categoryId,
    double? monthlyLimit,
  }) {
    return BudgetModel(
      id: id ?? this.id,
      categoryId: categoryId ?? this.categoryId,
      monthlyLimit: monthlyLimit ?? this.monthlyLimit,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'categoryId': categoryId,
      'monthlyLimit': monthlyLimit,
    };
  }

  factory BudgetModel.fromJson(Map<String, dynamic> json) {
    final categoryId = json['categoryId'] as String?;
    return BudgetModel(
      id: (json['id'] as String?) ?? idForCategory(categoryId),
      categoryId: categoryId,
      monthlyLimit: (json['monthlyLimit'] as num).toDouble(),
    );
  }

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'category_id': categoryId,
      'monthly_limit': monthlyLimit,
    };
  }

  factory BudgetModel.fromMap(Map<String, Object?> map) {
    return BudgetModel(
      id: map['id']! as String,
      categoryId: map['category_id'] as String?,
      monthlyLimit: (map['monthly_limit']! as num).toDouble(),
    );
  }
}
