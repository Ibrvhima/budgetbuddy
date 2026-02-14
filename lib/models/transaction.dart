import 'package:flutter/foundation.dart';

class Transaction {
  final String id;
  final String title;
  final double amount;
  final DateTime date;
  final String categoryId;
  final String transactionType; // 'income' ou 'expense'
  final String? description;
  final String? paymentMethod;

  Transaction({
    required this.id,
    required this.title,
    required this.amount,
    required this.date,
    required this.categoryId,
    required this.transactionType,
    this.description,
    this.paymentMethod,
  });

  // Conversion depuis JSON
  factory Transaction.fromJson(Map<String, dynamic> json) {
    return Transaction(
      id: json['id']?.toString() ?? '',
      title: json['title'] ?? '',
      amount: (json['amount'] ?? 0).toDouble(),
      date: DateTime.parse(json['date'] ?? DateTime.now().toIso8601String()),
      categoryId: json['categoryId']?.toString() ?? '',
      transactionType: json['transactionType'] ?? 'expense',
      description: json['description'],
      paymentMethod: json['paymentMethod'],
    );
  }

  // Conversion vers JSON
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'amount': amount,
      'date': date.toIso8601String(),
      'categoryId': categoryId,
      'transactionType': transactionType,
      'description': description,
      'paymentMethod': paymentMethod,
    };
  }
}
