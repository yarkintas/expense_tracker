import 'package:flutter/material.dart';
import 'transaction_model.dart';

enum CategoryKind { expense, income }

const Map<String, IconData> categoryIconRegistry = {
  'restaurant': Icons.restaurant,
  'directions_car': Icons.directions_car,
  'sports_esports': Icons.sports_esports,
  'favorite': Icons.favorite,
  'shopping_bag': Icons.shopping_bag,
  'receipt_long': Icons.receipt_long,
  'more_horiz': Icons.more_horiz,
  'account_balance_wallet': Icons.account_balance_wallet,
  'work': Icons.work,
  'trending_up': Icons.trending_up,
  'savings': Icons.savings,
  'home': Icons.home,
  'school': Icons.school,
  'local_cafe': Icons.local_cafe,
  'flight': Icons.flight,
  'pets': Icons.pets,
  'fitness_center': Icons.fitness_center,
  'subscriptions': Icons.subscriptions,
  'card_giftcard': Icons.card_giftcard,
  'phone_android': Icons.phone_android,
};

const List<Color> categoryColorPalette = [
  Color(0xFFD97706),
  Color(0xFF2563EB),
  Color(0xFF7C3AED),
  Color(0xFFDC2626),
  Color(0xFF0D9488),
  Color(0xFF4F46E5),
  Color(0xFF15803D),
  Color(0xFF0F766E),
  Color(0xFFBE123C),
  Color(0xFFC2410C),
  Color(0xFF0284C7),
  Color(0xFF6E7B73),
];

class CategoryModel {
  final String id;
  final String name;
  final String iconKey;
  final int colorValue;
  final CategoryKind kind;
  final bool isDefault;
  final int sortOrder;

  const CategoryModel({
    required this.id,
    required this.name,
    required this.iconKey,
    required this.colorValue,
    required this.kind,
    this.isDefault = false,
    this.sortOrder = 0,
  });

  IconData get icon => categoryIconRegistry[iconKey] ?? Icons.more_horiz;

  Color get color => Color(colorValue);

  bool get isProtectedFallback =>
      id == fallbackExpenseCategory.id || id == fallbackIncomeCategory.id;

  CategoryModel copyWith({
    String? id,
    String? name,
    String? iconKey,
    int? colorValue,
    CategoryKind? kind,
    bool? isDefault,
    int? sortOrder,
  }) {
    return CategoryModel(
      id: id ?? this.id,
      name: name ?? this.name,
      iconKey: iconKey ?? this.iconKey,
      colorValue: colorValue ?? this.colorValue,
      kind: kind ?? this.kind,
      isDefault: isDefault ?? this.isDefault,
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'iconKey': iconKey,
      'colorValue': colorValue,
      'kind': kind == CategoryKind.income ? 'income' : 'expense',
      'isDefault': isDefault,
      'sortOrder': sortOrder,
    };
  }

  factory CategoryModel.fromJson(Map<String, dynamic> json) {
    final rawIconKey = json['iconKey'] as String?;
    final safeIconKey =
        rawIconKey != null && categoryIconRegistry.containsKey(rawIconKey)
            ? rawIconKey
            : 'more_horiz';
    return CategoryModel(
      id: json['id'] as String,
      name: json['name'] as String,
      iconKey: safeIconKey,
      colorValue: (json['colorValue'] as num).toInt(),
      kind: json['kind'] == 'income'
          ? CategoryKind.income
          : CategoryKind.expense,
      isDefault: json['isDefault'] as bool? ?? false,
      sortOrder: (json['sortOrder'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'name': name,
      'icon_key': iconKey,
      'color_value': colorValue,
      'kind': kind == CategoryKind.income ? 'income' : 'expense',
      'is_default': isDefault ? 1 : 0,
      'sort_order': sortOrder,
    };
  }

  factory CategoryModel.fromMap(Map<String, Object?> map) {
    final rawIconKey = map['icon_key'] as String?;
    final safeIconKey =
        rawIconKey != null && categoryIconRegistry.containsKey(rawIconKey)
            ? rawIconKey
            : 'more_horiz';
    return CategoryModel(
      id: map['id']! as String,
      name: map['name']! as String,
      iconKey: safeIconKey,
      colorValue: map['color_value']! as int,
      kind: map['kind'] == 'income'
          ? CategoryKind.income
          : CategoryKind.expense,
      isDefault: (map['is_default'] as int? ?? 0) == 1,
      sortOrder: map['sort_order'] as int? ?? 0,
    );
  }
}

const CategoryModel fallbackExpenseCategory = CategoryModel(
  id: '7',
  name: 'Diğer',
  iconKey: 'more_horiz',
  colorValue: 0xFF6E7B73,
  kind: CategoryKind.expense,
  isDefault: true,
  sortOrder: 60,
);

const CategoryModel fallbackIncomeCategory = CategoryModel(
  id: '11',
  name: 'Diğer Gelir',
  iconKey: 'savings',
  colorValue: 0xFF6E7B73,
  kind: CategoryKind.income,
  isDefault: true,
  sortOrder: 130,
);

/// Kept as alias for backwards compatibility with existing callers/tests.
const CategoryModel fallbackCategory = fallbackExpenseCategory;

const List<CategoryModel> defaultCategories = [
  CategoryModel(
    id: '1',
    name: 'Gıda',
    iconKey: 'restaurant',
    colorValue: 0xFFD97706,
    kind: CategoryKind.expense,
    isDefault: true,
    sortOrder: 10,
  ),
  CategoryModel(
    id: '2',
    name: 'Ulaşım',
    iconKey: 'directions_car',
    colorValue: 0xFF2563EB,
    kind: CategoryKind.expense,
    isDefault: true,
    sortOrder: 20,
  ),
  CategoryModel(
    id: '3',
    name: 'Eğlence',
    iconKey: 'sports_esports',
    colorValue: 0xFF7C3AED,
    kind: CategoryKind.expense,
    isDefault: true,
    sortOrder: 30,
  ),
  CategoryModel(
    id: '4',
    name: 'Sağlık',
    iconKey: 'favorite',
    colorValue: 0xFFDC2626,
    kind: CategoryKind.expense,
    isDefault: true,
    sortOrder: 40,
  ),
  CategoryModel(
    id: '5',
    name: 'Alışveriş',
    iconKey: 'shopping_bag',
    colorValue: 0xFF0D9488,
    kind: CategoryKind.expense,
    isDefault: true,
    sortOrder: 50,
  ),
  CategoryModel(
    id: '8',
    name: 'Fatura',
    iconKey: 'receipt_long',
    colorValue: 0xFF4F46E5,
    kind: CategoryKind.expense,
    isDefault: true,
    sortOrder: 55,
  ),
  fallbackExpenseCategory,
  CategoryModel(
    id: '6',
    name: 'Maaş',
    iconKey: 'account_balance_wallet',
    colorValue: 0xFF15803D,
    kind: CategoryKind.income,
    isDefault: true,
    sortOrder: 100,
  ),
  CategoryModel(
    id: '9',
    name: 'Ek Gelir',
    iconKey: 'work',
    colorValue: 0xFF0F766E,
    kind: CategoryKind.income,
    isDefault: true,
    sortOrder: 110,
  ),
  CategoryModel(
    id: '10',
    name: 'Yatırım',
    iconKey: 'trending_up',
    colorValue: 0xFF2563EB,
    kind: CategoryKind.income,
    isDefault: true,
    sortOrder: 120,
  ),
  fallbackIncomeCategory,
];

CategoryModel categoryById(
  String id, {
  List<CategoryModel> categories = defaultCategories,
  TransactionType? type,
}) {
  for (final category in categories) {
    if (category.id == id) {
      return category;
    }
  }
  if (type == TransactionType.income) {
    return fallbackIncomeCategory;
  }
  return fallbackExpenseCategory;
}
