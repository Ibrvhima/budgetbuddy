import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';

class Budget {
  final String id;
  final String categoryId;
  final double amountLimit;
  final double currentSpent;
  final String periodType;
  final double notificationThreshold;
  final DateTime startDate;
  final DateTime endDate;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isActive;

  Budget({
    required this.id,
    required this.categoryId,
    required this.amountLimit,
    this.currentSpent = 0.0,
    this.periodType = 'monthly',
    this.notificationThreshold = 80.0,
    required this.startDate,
    required this.endDate,
    required this.createdAt,
    required this.updatedAt,
    this.isActive = true,
  });

  // Conversion depuis JSON
  factory Budget.fromJson(Map<String, dynamic> json) {
    return Budget(
      id: json['id']?.toString() ?? '',
      categoryId: json['categoryId']?.toString() ?? '',
      amountLimit: (json['amountLimit'] ?? 0).toDouble(),
      currentSpent: (json['currentSpent'] ?? 0).toDouble(),
      periodType: json['periodType'] ?? 'monthly',
      notificationThreshold: (json['notificationThreshold'] ?? 80).toDouble(),
      startDate: json['startDate'] != null 
          ? DateTime.parse(json['startDate'])
          : DateTime.now(),
      endDate: json['endDate'] != null 
          ? DateTime.parse(json['endDate'])
          : DateTime.now().add(const Duration(days: 30)),
      createdAt: json['createdAt'] != null 
          ? DateTime.parse(json['createdAt'])
          : DateTime.now(),
      updatedAt: json['updatedAt'] != null 
          ? DateTime.parse(json['updatedAt'])
          : DateTime.now(),
      isActive: json['isActive'] ?? true,
    );
  }

  // Conversion vers JSON
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'categoryId': categoryId,
      'amountLimit': amountLimit,
      'currentSpent': currentSpent,
      'periodType': periodType,
      'notificationThreshold': notificationThreshold,
      'startDate': startDate.toIso8601String(),
      'endDate': endDate.toIso8601String(),
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'isActive': isActive,
    };
  }

  // Propriétés calculées
  double get remainingAmount => amountLimit - currentSpent;
  double get usagePercentage => amountLimit > 0 ? (currentSpent / amountLimit) * 100 : 0;
  bool get isOverBudget => currentSpent > amountLimit;
  bool get isNearLimit => usagePercentage >= 80;

  // Copie avec modification
  Budget copyWith({
    String? id,
    String? categoryId,
    double? amountLimit,
    double? currentSpent,
    String? periodType,
    double? notificationThreshold,
    DateTime? startDate,
    DateTime? endDate,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? isActive,
  }) {
    return Budget(
      id: id ?? this.id,
      categoryId: categoryId ?? this.categoryId,
      amountLimit: amountLimit ?? this.amountLimit,
      currentSpent: currentSpent ?? this.currentSpent,
      periodType: periodType ?? this.periodType,
      notificationThreshold: notificationThreshold ?? this.notificationThreshold,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isActive: isActive ?? this.isActive,
    );
  }

  @override
  String toString() {
    return 'Budget(id: $id, categoryId: $categoryId, amountLimit: $amountLimit, currentSpent: $currentSpent)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Budget && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}
