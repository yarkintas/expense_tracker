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

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'iconCodePoint': icon.codePoint,
      'iconFontFamily': icon.fontFamily,
      'colorValue': color.value,
    };
  }

  factory CategoryModel.fromJson(Map<String, dynamic> json) {
    return CategoryModel(
      id: json['id'],
      name: json['name'],
      icon: IconData(
        json['iconCodePoint'],
        fontFamily: json['iconFontFamily'],
      ),
      color: Color(json['colorValue']),
    );
  }
}

final List<CategoryModel> defaultCategories = [
  const CategoryModel(id: '1', name: 'Gıda', icon: Icons.restaurant, color: Colors.orange),
  const CategoryModel(id: '2', name: 'Ulaşım', icon: Icons.directions_car, color: Colors.blue),
  const CategoryModel(id: '3', name: 'Eğlence', icon: Icons.sports_esports, color: Colors.purple),
  const CategoryModel(id: '4', name: 'Sağlık', icon: Icons.favorite, color: Colors.red),
  const CategoryModel(id: '5', name: 'Alışveriş', icon: Icons.shopping_bag, color: Colors.teal),
  const CategoryModel(id: '6', name: 'Maaş/Gelir', icon: Icons.account_balance_wallet, color: Colors.green),
  const CategoryModel(id: '7', name: 'Diğer', icon: Icons.more_horiz, color: Colors.grey),
];
