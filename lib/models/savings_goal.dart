import 'package:flutter/foundation.dart';

class SavingsGoal {
  final String id;
  final String name;
  final double targetAmount;
  final double currentAmount;
  final DateTime? targetDate;
  final String? icon;
  final String? color;
  final bool isCompleted;

  SavingsGoal({
    required this.id,
    required this.name,
    required this.targetAmount,
    this.currentAmount = 0.0,
    this.targetDate,
    this.icon,
    this.color,
    this.isCompleted = false,
  });

  // Conversion depuis JSON
  factory SavingsGoal.fromJson(Map<String, dynamic> json) {
    return SavingsGoal(
      id: json['id']?.toString() ?? '',
      name: json['name'] ?? '',
      targetAmount: (json['targetAmount'] ?? 0).toDouble(),
      currentAmount: (json['currentAmount'] ?? 0).toDouble(),
      targetDate: json['targetDate'] != null 
          ? DateTime.parse(json['targetDate']) 
          : null,
      icon: json['icon'],
      color: json['color'],
      isCompleted: json['isCompleted'] ?? false,
    );
  }

  // Conversion vers JSON
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'targetAmount': targetAmount,
      'currentAmount': currentAmount,
      'targetDate': targetDate?.toIso8601String(),
      'icon': icon,
      'color': color,
      'isCompleted': isCompleted,
    };
  }

  // Propriétés calculées
  double get remainingAmount => targetAmount - currentAmount;
  double get progressPercentage => targetAmount > 0 ? (currentAmount / targetAmount) * 100 : 0;
  bool get isNearTarget => progressPercentage >= 80;
  
  // Jours restants jusqu'à l'objectif
  int? get daysRemaining {
    if (targetDate == null) return null;
    final now = DateTime.now();
    final difference = targetDate!.difference(now);
    return difference.inDays > 0 ? difference.inDays : 0;
  }

  // Texte formaté des jours restants
  String get formattedDaysRemaining {
    if (targetDate == null) return 'Pas de date limite';
    
    final now = DateTime.now();
    final difference = targetDate!.difference(now);
    
    if (difference.inDays <= 0) {
      return 'Date dépassée';
    } else if (difference.inDays == 1) {
      return '1 jour restant';
    } else if (difference.inDays < 30) {
      return '${difference.inDays} jours restants';
    } else if (difference.inDays < 365) {
      final months = (difference.inDays / 30).floor();
      final remainingDays = difference.inDays % 30;
      if (remainingDays == 0) {
        return '$months mois';
      } else {
        return '$months mois et $remainingDays jours';
      }
    } else {
      final years = (difference.inDays / 365).floor();
      final remainingDays = difference.inDays % 365;
      if (remainingDays == 0) {
        return '$years an${years > 1 ? 's' : ''}';
      } else if (remainingDays < 30) {
        return '$years an${years > 1 ? 's' : ''} et $remainingDays jours';
      } else {
        final months = (remainingDays / 30).floor();
        return '$years an${years > 1 ? 's' : ''} et $months mois';
      }
    }
  }

  // Montant à économiser par jour pour atteindre l'objectif
  double get dailySavingsNeeded {
    if (targetDate == null || daysRemaining == null || daysRemaining! <= 0) return 0;
    return remainingAmount / daysRemaining!;
  }

  // Copie avec modification
  SavingsGoal copyWith({
    String? id,
    String? name,
    double? targetAmount,
    double? currentAmount,
    DateTime? targetDate,
    String? icon,
    String? color,
    bool? isCompleted,
  }) {
    return SavingsGoal(
      id: id ?? this.id,
      name: name ?? this.name,
      targetAmount: targetAmount ?? this.targetAmount,
      currentAmount: currentAmount ?? this.currentAmount,
      targetDate: targetDate ?? this.targetDate,
      icon: icon ?? this.icon,
      color: color ?? this.color,
      isCompleted: isCompleted ?? this.isCompleted,
    );
  }

  @override
  String toString() {
    return 'SavingsGoal(id: $id, name: $name, targetAmount: $targetAmount, currentAmount: $currentAmount)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is SavingsGoal &&
        other.id == id &&
        other.name == name &&
        other.targetAmount == targetAmount &&
        other.currentAmount == currentAmount &&
        other.targetDate == targetDate &&
        other.icon == icon &&
        other.color == color &&
        other.isCompleted == isCompleted;
  }

  @override
  int get hashCode {
    return Object.hash(id, name, targetAmount, currentAmount, targetDate, icon, color, isCompleted);
  }
}
