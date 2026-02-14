import '../models/transaction.dart';
import '../services/database_service.dart';

class TransactionRepository {
  final DatabaseService _databaseService = DatabaseService.instance;

  // Insérer une transaction
  Future<int> insertTransaction(Transaction transaction) async {
    final data = {
      'title': transaction.title,
      'amount': transaction.amount,
      'date': transaction.date.toIso8601String(),
      'category_id': transaction.categoryId,
      'transaction_type': transaction.transactionType,
      'payment_method': transaction.paymentMethod,
      'description': transaction.description,
      'location': null, // Pas dans le modèle actuel
      'is_recurring': 0, // Pas dans le modèle actuel
      'recurring_pattern': null,
      'next_occurrence': null,
    };

    return await _databaseService.insert('transactions', data);
  }

  // Obtenir toutes les transactions
  Future<List<Transaction>> getAllTransactions() async {
    final List<Map<String, dynamic>> maps = await _databaseService.query(
      'transactions',
      orderBy: 'date DESC',
    );

    return List.generate(maps.length, (i) {
      return _mapToTransaction(maps[i]);
    });
  }

  // Obtenir les transactions par période
  Future<List<Transaction>> getTransactionsByPeriod(DateTime start, DateTime end) async {
    final List<Map<String, dynamic>> maps = await _databaseService.query(
      'transactions',
      where: 'date BETWEEN ? AND ?',
      whereArgs: [start.toIso8601String(), end.toIso8601String()],
      orderBy: 'date DESC',
    );

    return List.generate(maps.length, (i) {
      return _mapToTransaction(maps[i]);
    });
  }

  // Obtenir les transactions par catégorie
  Future<List<Transaction>> getTransactionsByCategory(String categoryId) async {
    final List<Map<String, dynamic>> maps = await _databaseService.query(
      'transactions',
      where: 'category_id = ?',
      whereArgs: [categoryId],
      orderBy: 'date DESC',
    );

    return List.generate(maps.length, (i) {
      return _mapToTransaction(maps[i]);
    });
  }

  // Obtenir les transactions par type (income/expense)
  Future<List<Transaction>> getTransactionsByType(String transactionType) async {
    final List<Map<String, dynamic>> maps = await _databaseService.query(
      'transactions',
      where: 'transaction_type = ?',
      whereArgs: [transactionType],
      orderBy: 'date DESC',
    );

    return List.generate(maps.length, (i) {
      return _mapToTransaction(maps[i]);
    });
  }

  // Obtenir une transaction par ID
  Future<Transaction?> getTransactionById(int id) async {
    final List<Map<String, dynamic>> maps = await _databaseService.query(
      'transactions',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );

    if (maps.isNotEmpty) {
      return _mapToTransaction(maps.first);
    }
    return null;
  }

  // Mettre à jour une transaction
  Future<int> updateTransaction(Transaction transaction) async {
    final data = {
      'title': transaction.title,
      'amount': transaction.amount,
      'date': transaction.date.toIso8601String(),
      'category_id': transaction.categoryId,
      'transaction_type': transaction.transactionType,
      'payment_method': transaction.paymentMethod,
      'description': transaction.description,
    };

    return await _databaseService.update(
      'transactions',
      data,
      where: 'id = ?',
      whereArgs: [transaction.id],
    );
  }

  // Supprimer une transaction
  Future<int> deleteTransaction(int id) async {
    return await _databaseService.delete(
      'transactions',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // Obtenir le solde total
  Future<double> getTotalBalance() async {
    final result = await _databaseService.query('transactions');
    double balance = 0.0;
    
    for (var row in result) {
      final amount = row['amount'] as double;
      final type = row['transaction_type'] as String;
      
      if (type == 'income') {
        balance += amount;
      } else {
        balance -= amount;
      }
    }
    
    return balance;
  }

  // Obtenir le total des revenus
  Future<double> getTotalIncome() async {
    final result = await _databaseService.query(
      'transactions',
      where: 'transaction_type = ?',
      whereArgs: ['income'],
    );
    
    double total = 0.0;
    for (var row in result) {
      total += (row['amount'] as double);
    }
    return total;
  }

  // Obtenir le total des dépenses
  Future<double> getTotalExpenses() async {
    final result = await _databaseService.query(
      'transactions',
      where: 'transaction_type = ?',
      whereArgs: ['expense'],
    );
    
    double total = 0.0;
    for (var row in result) {
      total += (row['amount'] as double);
    }
    return total;
  }

  // Obtenir les statistiques par catégorie pour une période
  Future<Map<String, double>> getCategoryStats(DateTime start, DateTime end) async {
    final result = await _databaseService.query('''
      SELECT c.name, SUM(t.amount) as total
      FROM transactions t
      JOIN categories c ON t.category_id = c.id
      WHERE t.date BETWEEN ? AND ? AND t.transaction_type = 'expense'
      GROUP BY t.category_id, c.name
      ORDER BY total DESC
    ''', whereArgs: [start.toIso8601String(), end.toIso8601String()]);

    Map<String, double> stats = {};
    for (var row in result) {
      stats[row['name'] as String] = row['total'] as double;
    }
    
    return stats;
  }

  // Obtenir les transactions récentes (limité)
  Future<List<Transaction>> getRecentTransactions({int limit = 10}) async {
    final List<Map<String, dynamic>> maps = await _databaseService.query(
      'transactions',
      orderBy: 'date DESC',
      limit: limit,
    );

    return List.generate(maps.length, (i) {
      return _mapToTransaction(maps[i]);
    });
  }

  // Mapper les données de la base vers le modèle Transaction
  Transaction _mapToTransaction(Map<String, dynamic> map) {
    return Transaction(
      id: map['id'].toString(),
      title: map['title'] ?? '',
      amount: (map['amount'] ?? 0).toDouble(),
      date: DateTime.parse(map['date'] ?? DateTime.now().toIso8601String()),
      categoryId: map['category_id'].toString(),
      transactionType: map['transaction_type'] ?? 'expense',
      description: map['description'],
      paymentMethod: map['payment_method'],
    );
  }

  // Vider toutes les transactions
  Future<int> clearAllTransactions() async {
    return await _databaseService.delete('transactions');
  }
}
