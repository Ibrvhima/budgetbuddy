import 'package:flutter/foundation.dart';
import '../models/budget.dart';
import '../repositories/budget_repository.dart';

class BudgetProvider extends ChangeNotifier {
  final BudgetRepository _repository = BudgetRepository();
  List<Budget> _budgets = [];
  bool _isLoading = false;
  String? _error;

  List<Budget> get budgets => _budgets;
  bool get isLoading => _isLoading;
  String? get error => _error;
  double get totalBudgetRemaining => _budgets.fold(0.0, (sum, budget) => sum + (budget.amountLimit - budget.currentSpent));
  
  // Nouveaux getters pour les totaux
  double get totalBudgetAmount => _budgets.fold(0.0, (sum, budget) => sum + budget.amountLimit);
  double get totalSpentAmount => _budgets.fold(0.0, (sum, budget) => sum + budget.currentSpent);
  double get overallUsagePercentage => totalBudgetAmount > 0 ? (totalSpentAmount / totalBudgetAmount) * 100 : 0.0;

  // Obtenir les budgets mensuels
  List<Budget> get monthlyBudgets => 
      _budgets.where((b) => b.periodType == 'monthly').toList();

  // Obtenir les budgets dépassés
  List<Budget> get overBudgetBudgets => 
      _budgets.where((b) => b.isOverBudget).toList();

  // Obtenir les budgets proches de la limite
  List<Budget> get nearLimitBudgets => 
      _budgets.where((b) => b.isNearLimit).toList();

  // Charger les budgets depuis la base de données
  Future<void> loadBudgets() async {
    _setLoading(true);
    try {
      _budgets = await _repository.getAllActiveBudgets();
      _error = null;
    } catch (e) {
      _error = e.toString();
    } finally {
      _setLoading(false);
    }
  }

  // Ajouter un budget
  Future<void> addBudget(Budget budget) async {
    try {
      await _repository.insertBudget(budget);
      _budgets.add(budget);
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }

  // Ajouter un budget avec paramètres individuels
  Future<void> addBudgetWithParams({
    required String categoryId,
    required double amountLimit,
    required String period,
    required double notificationThreshold,
  }) async {
    _setLoading(true);
    try {
      final budget = Budget(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        categoryId: categoryId,
        amountLimit: amountLimit,
        currentSpent: 0.0,
        periodType: period,
        notificationThreshold: notificationThreshold,
        startDate: DateTime.now(),
        endDate: _calculateEndDate(period),
        isActive: true,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
      
      await _repository.insertBudget(budget);
      _budgets.add(budget);
      _error = null;
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    } finally {
      _setLoading(false);
    }
  }

  // Calculer la date de fin selon la période
  DateTime _calculateEndDate(String period) {
    final now = DateTime.now();
    switch (period) {
      case 'weekly':
        return now.add(const Duration(days: 7));
      case 'monthly':
        return DateTime(now.year, now.month + 1, 0);
      case 'yearly':
        return DateTime(now.year + 1, now.month, now.day);
      default:
        return DateTime(now.year, now.month + 1, 0);
    }
  }

  // Mettre à jour un budget
  Future<void> updateBudget(Budget budget) async {
    try {
      await _repository.updateBudget(budget);
      final index = _budgets.indexWhere((b) => b.id == budget.id);
      if (index != -1) {
        _budgets[index] = budget;
        notifyListeners();
      }
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }

  // Supprimer un budget
  Future<void> deleteBudget(String id) async {
    try {
      await _repository.deleteBudget(int.parse(id));
      _budgets.removeWhere((b) => b.id == id);
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }

  // Ajouter une dépense au budget d'une catégorie
  Future<void> addExpenseToBudget(String categoryId, double amount) async {
    try {
      await _repository.addExpenseToBudget(categoryId, amount);
      
      // Mettre à jour le budget local
      final budgetIndex = _budgets.indexWhere((b) => b.categoryId == categoryId);
      if (budgetIndex != -1) {
        final updatedBudget = _budgets[budgetIndex].copyWith(
          currentSpent: _budgets[budgetIndex].currentSpent + amount,
        );
        _budgets[budgetIndex] = updatedBudget;
        notifyListeners();
      }
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }

  // Retirer une dépense du budget d'une catégorie
  Future<void> removeExpenseFromBudget(String categoryId, double amount) async {
    try {
      await _repository.removeExpenseFromBudget(categoryId, amount);
      
      // Mettre à jour le budget local
      final budgetIndex = _budgets.indexWhere((b) => b.categoryId == categoryId);
      if (budgetIndex != -1) {
        final newSpent = (_budgets[budgetIndex].currentSpent - amount).clamp(0.0, double.infinity);
        final updatedBudget = _budgets[budgetIndex].copyWith(
          currentSpent: newSpent,
        );
        _budgets[budgetIndex] = updatedBudget;
        notifyListeners();
      }
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }

  // Obtenir un budget par catégorie
  Budget? getBudgetByCategory(String categoryId) {
    try {
      return _budgets.firstWhere((b) => b.categoryId == categoryId);
    } catch (e) {
      return null;
    }
  }

  // Recharger les budgets depuis la base
  Future<void> refreshBudgets() async {
    await loadBudgets();
  }

  // Obtenir le total alloué
  double getTotalAllocated() {
    return _budgets.fold(0.0, (sum, budget) => sum + budget.amountLimit);
  }

  // Obtenir le total dépensé
  double getTotalSpent() {
    return _budgets.fold(0.0, (sum, budget) => sum + budget.currentSpent);
  }

  // Obtenir le total restant
  double getTotalRemaining() {
    return _budgets.fold(0.0, (sum, budget) => sum + budget.remainingAmount);
  }

  // Obtenir le pourcentage d'utilisation moyen
  double getAverageUsagePercentage() {
    if (_budgets.isEmpty) return 0.0;
    final totalUsage = _budgets.fold(0.0, (sum, budget) => sum + budget.usagePercentage);
    return totalUsage / _budgets.length;
  }

  // Obtenir un budget par ID
  Budget? getBudgetById(String id) {
    try {
      return _budgets.firstWhere((b) => b.id == id);
    } catch (e) {
      return null;
    }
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
