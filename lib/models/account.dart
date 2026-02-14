import 'package:flutter/foundation.dart';

class Account {
  final String id;
  final String name;
  final String accountType;
  final double initialBalance;
  final double currentBalance;
  final String currency;
  final bool isActive;
  final String? color;
  final String? icon;

  Account({
    required this.id,
    required this.name,
    required this.accountType,
    this.initialBalance = 0.0,
    this.currentBalance = 0.0,
    this.currency = 'GNF',
    this.isActive = true,
    this.color,
    this.icon,
  });

  // Types de comptes valides
  static const List<String> validAccountTypes = [
    'cash',
    'bank', 
    'credit_card',
    'savings',
    'investment'
  ];

  // Conversion depuis JSON
  factory Account.fromJson(Map<String, dynamic> json) {
    return Account(
      id: json['id']?.toString() ?? '',
      name: json['name'] ?? '',
      accountType: json['accountType'] ?? 'cash',
      initialBalance: (json['initialBalance'] ?? 0).toDouble(),
      currentBalance: (json['currentBalance'] ?? 0).toDouble(),
      currency: json['currency'] ?? 'GNF',
      isActive: json['isActive'] ?? true,
      color: json['color'],
      icon: json['icon'],
    );
  }

  // Conversion vers JSON
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'accountType': accountType,
      'initialBalance': initialBalance,
      'currentBalance': currentBalance,
      'currency': currency,
      'isActive': isActive,
      'color': color,
      'icon': icon,
    };
  }

  // Propriétés calculées
  double get balanceChange => currentBalance - initialBalance;
  double get balanceChangePercentage => initialBalance != 0 
      ? ((currentBalance - initialBalance) / initialBalance) * 100 
      : 0;

  // Obtenir le libellé du type de compte
  String get accountTypeLabel {
    switch (accountType) {
      case 'cash':
        return 'Espèces';
      case 'bank':
        return 'Compte bancaire';
      case 'credit_card':
        return 'Carte de crédit';
      case 'savings':
        return 'Compte épargne';
      case 'investment':
        return 'Compte investissement';
      default:
        return accountType;
    }
  }

  // Obtenir l'icône par défaut selon le type
  String get defaultIcon {
    switch (accountType) {
      case 'cash':
        return '💵';
      case 'bank':
        return '🏦';
      case 'credit_card':
        return '💳';
      case 'savings':
        return '🏦';
      case 'investment':
        return '📈';
      default:
        return '💰';
    }
  }

  // Obtenir la couleur par défaut selon le type
  String get defaultColor {
    switch (accountType) {
      case 'cash':
        return '#2ECC71';
      case 'bank':
        return '#3498DB';
      case 'credit_card':
        return '#E74C3C';
      case 'savings':
        return '#9B59B6';
      case 'investment':
        return '#F39C12';
      default:
        return '#95A5A6';
    }
  }

  // Copie avec modification
  Account copyWith({
    String? id,
    String? name,
    String? accountType,
    double? initialBalance,
    double? currentBalance,
    String? currency,
    bool? isActive,
    String? color,
    String? icon,
  }) {
    return Account(
      id: id ?? this.id,
      name: name ?? this.name,
      accountType: accountType ?? this.accountType,
      initialBalance: initialBalance ?? this.initialBalance,
      currentBalance: currentBalance ?? this.currentBalance,
      currency: currency ?? this.currency,
      isActive: isActive ?? this.isActive,
      color: color ?? this.color,
      icon: icon ?? this.icon,
    );
  }

  @override
  String toString() {
    return 'Account(id: $id, name: $name, accountType: $accountType, currentBalance: $currentBalance)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Account &&
        other.id == id &&
        other.name == name &&
        other.accountType == accountType &&
        other.initialBalance == initialBalance &&
        other.currentBalance == currentBalance &&
        other.currency == currency &&
        other.isActive == isActive &&
        other.color == color &&
        other.icon == icon;
  }

  @override
  int get hashCode {
    return Object.hash(id, name, accountType, initialBalance, currentBalance, currency, isActive, color, icon);
  }
}
