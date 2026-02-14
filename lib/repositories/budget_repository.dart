import '../models/budget.dart';
import '../services/database_service.dart';

class BudgetRepository {
  final DatabaseService _databaseService = DatabaseService.instance;

  // Insérer un budget
  Future<int> insertBudget(Budget budget) async {
    final data = {
      'category_id': budget.categoryId,
      'amount_limit': budget.amountLimit,
      'current_spent': budget.currentSpent,
      'period_type': budget.periodType,
      'start_date': DateTime.now().toIso8601String(), // Date de début par défaut
      'end_date': _calculateEndDate(budget.periodType).toIso8601String(),
      'is_active': budget.isActive ? 1 : 0,
      'notifications_enabled': 1,
      'notification_threshold': 80.0,
    };

    return await _databaseService.insert('budgets', data);
  }

  // Obtenir tous les budgets actifs
  Future<List<Budget>> getAllActiveBudgets() async {
    final List<Map<String, dynamic>> maps = await _databaseService.query(
      'budgets',
      where: 'is_active = 1',
      orderBy: 'created_at DESC',
    );

    return List.generate(maps.length, (i) {
      return _mapToBudget(maps[i]);
    });
  }

  // Obtenir tous les budgets
  Future<List<Budget>> getAllBudgets() async {
    final List<Map<String, dynamic>> maps = await _databaseService.query(
      'budgets',
      orderBy: 'created_at DESC',
    );

    return List.generate(maps.length, (i) {
      return _mapToBudget(maps[i]);
    });
  }

  // Obtenir les budgets par période
  Future<List<Budget>> getBudgetsByPeriod(String periodType) async {
    final List<Map<String, dynamic>> maps = await _databaseService.query(
      'budgets',
      where: 'period_type = ? AND is_active = 1',
      whereArgs: [periodType],
      orderBy: 'created_at DESC',
    );

    return List.generate(maps.length, (i) {
      return _mapToBudget(maps[i]);
    });
  }

  // Obtenir un budget par ID
  Future<Budget?> getBudgetById(int id) async {
    final List<Map<String, dynamic>> maps = await _databaseService.query(
      'budgets',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );

    if (maps.isNotEmpty) {
      return _mapToBudget(maps.first);
    }
    return null;
  }

  // Obtenir un budget par catégorie
  Future<Budget?> getBudgetByCategory(String categoryId) async {
    final List<Map<String, dynamic>> maps = await _databaseService.query(
      'budgets',
      where: 'category_id = ? AND is_active = 1',
      whereArgs: [categoryId],
      limit: 1,
    );

    if (maps.isNotEmpty) {
      return _mapToBudget(maps.first);
    }
    return null;
  }

  // Mettre à jour un budget
  Future<int> updateBudget(Budget budget) async {
    final data = {
      'amount_limit': budget.amountLimit,
      'current_spent': budget.currentSpent,
      'period_type': budget.periodType,
      'is_active': budget.isActive ? 1 : 0,
    };

    return await _databaseService.update(
      'budgets',
      data,
      where: 'id = ?',
      whereArgs: [budget.id],
    );
  }

  // Mettre à jour le montant dépensé pour un budget
  Future<int> updateBudgetSpent(int budgetId, double spentAmount) async {
    final data = {'current_spent': spentAmount};
    
    return await _databaseService.update(
      'budgets',
      data,
      where: 'id = ?',
      whereArgs: [budgetId],
    );
  }

  // Ajouter une dépense au budget d'une catégorie
  Future<void> addExpenseToBudget(String categoryId, double amount) async {
    final budget = await getBudgetByCategory(categoryId);
    if (budget != null) {
      final newSpent = budget.currentSpent + amount;
      await updateBudgetSpent(int.parse(budget.id), newSpent);
    }
  }

  // Retirer une dépense du budget d'une catégorie
  Future<void> removeExpenseFromBudget(String categoryId, double amount) async {
    final budget = await getBudgetByCategory(categoryId);
    if (budget != null) {
      final newSpent = (budget.currentSpent - amount).clamp(0.0, double.infinity);
      await updateBudgetSpent(int.parse(budget.id), newSpent);
    }
  }

  // Désactiver un budget
  Future<int> deactivateBudget(int id) async {
    final data = {'is_active': 0};
    
    return await _databaseService.update(
      'budgets',
      data,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // Supprimer un budget
  Future<int> deleteBudget(int id) async {
    return await _databaseService.delete(
      'budgets',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // Obtenir les budgets dépassés
  Future<List<Budget>> getOverBudgetBudgets() async {
    final List<Map<String, dynamic>> maps = await _databaseService.query(
      'budgets',
      where: 'current_spent > amount_limit AND is_active = 1',
      orderBy: 'created_at DESC',
    );

    return List.generate(maps.length, (i) {
      return _mapToBudget(maps[i]);
    });
  }

  // Obtenir les budgets proches de la limite (>= 80%)
  Future<List<Budget>> getNearLimitBudgets() async {
    final List<Map<String, dynamic>> maps = await _databaseService.query(
      'budgets',
      where: '(current_spent / amount_limit) * 100 >= 80 AND current_spent <= amount_limit AND is_active = 1',
      orderBy: 'created_at DESC',
    );

    return List.generate(maps.length, (i) {
      return _mapToBudget(maps[i]);
    });
  }

  // Obtenir les statistiques globales des budgets
  Future<Map<String, double>> getBudgetStats() async {
    final result = await _databaseService.query('''
      SELECT 
        SUM(amount_limit) as total_allocated,
        SUM(current_spent) as total_spent,
        SUM(amount_limit - current_spent) as total_remaining,
        AVG(CASE WHEN amount_limit > 0 THEN (current_spent / amount_limit) * 100 ELSE 0 END) as avg_usage_percentage
      FROM budgets 
      WHERE is_active = 1
    ''');

    if (result.isNotEmpty) {
      return {
        'total_allocated': result.first['total_allocated'] as double? ?? 0.0,
        'total_spent': result.first['total_spent'] as double? ?? 0.0,
        'total_remaining': result.first['total_remaining'] as double? ?? 0.0,
        'avg_usage_percentage': result.first['avg_usage_percentage'] as double? ?? 0.0,
      };
    }
    
    return {
      'total_allocated': 0.0,
      'total_spent': 0.0,
      'total_remaining': 0.0,
      'avg_usage_percentage': 0.0,
    };
  }

  // Réinitialiser les budgets mensuels (à appeler au début de chaque mois)
  Future<void> resetMonthlyBudgets() async {
    final data = {'current_spent': 0.0};
    
    await _databaseService.update(
      'budgets',
      data,
      where: 'period_type = ? AND is_active = 1',
      whereArgs: ['monthly'],
    );
  }

  // Calculer la date de fin selon le type de période
  DateTime _calculateEndDate(String periodType) {
    final now = DateTime.now();
    
    switch (periodType) {
      case 'daily':
        return DateTime(now.year, now.month, now.day, 23, 59, 59);
      case 'weekly':
        final endOfWeek = now.add(Duration(days: 7 - now.weekday));
        return DateTime(endOfWeek.year, endOfWeek.month, endOfWeek.day, 23, 59, 59);
      case 'monthly':
        final endOfMonth = DateTime(now.year, now.month + 1, 0, 23, 59, 59);
        return endOfMonth;
      case 'yearly':
        return DateTime(now.year, 12, 31, 23, 59, 59);
      default:
        return DateTime(now.year, now.month + 1, 0, 23, 59, 59);
    }
  }

  // Mapper les données de la base vers le modèle Budget
  Budget _mapToBudget(Map<String, dynamic> map) {
    return Budget(
      id: map['id'].toString(),
      categoryId: map['category_id'].toString(),
      amountLimit: (map['amount_limit'] ?? 0).toDouble(),
      currentSpent: (map['current_spent'] ?? 0).toDouble(),
      periodType: map['period_type'] ?? 'monthly',
      notificationThreshold: (map['notification_threshold'] ?? 80).toDouble(),
      startDate: map['start_date'] != null 
          ? DateTime.parse(map['start_date'])
          : DateTime.now(),
      endDate: map['end_date'] != null 
          ? DateTime.parse(map['end_date'])
          : DateTime.now().add(const Duration(days: 30)),
      createdAt: map['created_at'] != null 
          ? DateTime.parse(map['created_at'])
          : DateTime.now(),
      updatedAt: map['updated_at'] != null 
          ? DateTime.parse(map['updated_at'])
          : DateTime.now(),
      isActive: (map['is_active'] ?? 1) == 1,
    );
  }

  // Vider tous les budgets
  Future<int> clearAllBudgets() async {
    return await _databaseService.delete('budgets');
  }
}
