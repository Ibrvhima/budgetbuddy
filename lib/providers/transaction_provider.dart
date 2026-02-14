import 'package:flutter/foundation.dart';
import '../models/transaction.dart';
import '../repositories/transaction_repository.dart';

class TransactionProvider extends ChangeNotifier {
  final TransactionRepository _repository = TransactionRepository();
  List<Transaction> _transactions = [];
  bool _isLoading = false;
  String? _error;

  List<Transaction> get transactions => _transactions;
  List<Transaction> get recentTransactions => _transactions.take(10).toList();
  bool get isLoading => _isLoading;
  String? get error => _error;
  double get totalBalance => getTotalBalance();
  double get totalIncome => getTotalIncome();
  double get totalExpenses => getTotalExpenses();

  // Charger les transactions depuis la base de données
  Future<void> loadTransactions() async {
    _setLoading(true);
    try {
      _transactions = await _repository.getAllTransactions();
      _error = null;
    } catch (e) {
      _error = e.toString();
    } finally {
      _setLoading(false);
    }
  }

  // Ajouter une transaction
  Future<void> addTransaction(Transaction transaction) async {
    try {
      await _repository.insertTransaction(transaction);
      _transactions.insert(0, transaction);
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }

  // Mettre à jour une transaction
  Future<void> updateTransaction(Transaction transaction) async {
    try {
      await _repository.updateTransaction(transaction);
      final index = _transactions.indexWhere((t) => t.id == transaction.id);
      if (index != -1) {
        _transactions[index] = transaction;
        notifyListeners();
      }
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }

  // Supprimer une transaction
  Future<void> deleteTransaction(String id) async {
    try {
      await _repository.deleteTransaction(int.parse(id));
      _transactions.removeWhere((t) => t.id == id);
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }

  // Obtenir les transactions par période
  Future<List<Transaction>> getTransactionsByPeriod(DateTime start, DateTime end) async {
    try {
      return await _repository.getTransactionsByPeriod(start, end);
    } catch (e) {
      _error = e.toString();
      return [];
    }
  }

  // Obtenir les transactions par catégorie
  Future<List<Transaction>> getTransactionsByCategory(String categoryId) async {
    try {
      return await _repository.getTransactionsByCategory(categoryId);
    } catch (e) {
      _error = e.toString();
      return [];
    }
  }

  // Obtenir les transactions récentes
  Future<List<Transaction>> getRecentTransactions({int limit = 10}) async {
    try {
      return await _repository.getRecentTransactions(limit: limit);
    } catch (e) {
      _error = e.toString();
      return [];
    }
  }

  // Obtenir le solde total
  double getTotalBalance() {
    return _transactions.fold(0.0, (sum, transaction) {
      return sum + (transaction.transactionType == 'income' ? transaction.amount : -transaction.amount);
    });
  }

  // Obtenir le total des revenus
  double getTotalIncome() {
    return _transactions
        .where((t) => t.transactionType == 'income')
        .fold(0.0, (sum, t) => sum + t.amount);
  }

  // Obtenir le total des dépenses
  double getTotalExpenses() {
    return _transactions
        .where((t) => t.transactionType == 'expense')
        .fold(0.0, (sum, t) => sum + t.amount);
  }

  // Effacer l'erreur
  void clearError() {
    _error = null;
    notifyListeners();
  }

  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }
}
