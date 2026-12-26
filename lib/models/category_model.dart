import 'package:flutter/material.dart';

class CategoryModel {
  final String id;
  final String name;
  final IconData icon;
  final Color color;

  const CategoryModel({
    required this.id,
    required this.name,
    required this.icon,
    required this.color,
  });
}

const CategoryModel fallbackCategory = CategoryModel(
  id: '7',
  name: 'Diğer',
  icon: Icons.more_horiz,
  color: Colors.grey,
);

const List<CategoryModel> defaultCategories = [
  CategoryModel(
    id: '1',
    name: 'Gıda',
    icon: Icons.restaurant,
    color: Colors.orange,
  ),
  CategoryModel(
    id: '2',
    name: 'Ulaşım',
    icon: Icons.directions_car,
    color: Colors.blue,
  ),
  CategoryModel(
    id: '3',
    name: 'Eğlence',
    icon: Icons.sports_esports,
    color: Colors.purple,
  ),
  CategoryModel(
    id: '4',
    name: 'Sağlık',
    icon: Icons.favorite,
    color: Colors.red,
  ),
  CategoryModel(
    id: '5',
    name: 'Alışveriş',
    icon: Icons.shopping_bag,
    color: Colors.teal,
  ),
  CategoryModel(
    id: '6',
    name: 'Maaş / Gelir',
    icon: Icons.account_balance_wallet,
    color: Colors.green,
  ),
  fallbackCategory,
  CategoryModel(
    id: '8',
    name: 'Fatura',
    icon: Icons.receipt_long,
    color: Colors.indigo,
  ),
];

CategoryModel categoryById(String id) {
  for (final category in defaultCategories) {
    if (category.id == id) {
      return category;
    }
  }
  return fallbackCategory;
}
