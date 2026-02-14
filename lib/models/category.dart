import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';

class Category {
  final String id;
  final String name;
  final String icon;
  final String color;
  final String categoryType; // 'income' ou 'expense'

  Category({
    required this.id,
    required this.name,
    required this.icon,
    required this.color,
    required this.categoryType,
  });

  // Conversion depuis JSON
  factory Category.fromJson(Map<String, dynamic> json) {
    return Category(
      id: json['id']?.toString() ?? '',
      name: json['name'] ?? '',
      icon: json['icon'] ?? '📁',
      color: json['color'] ?? '#000000',
      categoryType: json['categoryType'] ?? 'expense',
    );
  }

  // Conversion vers JSON
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'icon': icon,
      'color': color,
      'categoryType': categoryType,
    };
  }
}
