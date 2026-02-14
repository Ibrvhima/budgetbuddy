import '../models/savings_goal.dart';
import '../services/database_service.dart';

class SavingsGoalRepository {
  final DatabaseService _databaseService = DatabaseService.instance;

  // Insérer un objectif d'épargne
  Future<int> insertSavingsGoal(SavingsGoal goal) async {
    final data = {
      'name': goal.name,
      'target_amount': goal.targetAmount,
      'current_amount': goal.currentAmount,
      'target_date': goal.targetDate?.toIso8601String(),
      'icon': goal.icon,
      'color': goal.color,
      'is_completed': goal.isCompleted ? 1 : 0,
    };

    return await _databaseService.insert('savings_goals', data);
  }

  // Obtenir tous les objectifs d'épargne
  Future<List<SavingsGoal>> getAllSavingsGoals() async {
    final List<Map<String, dynamic>> maps = await _databaseService.query(
      'savings_goals',
      orderBy: 'created_at DESC',
    );

    return List.generate(maps.length, (i) {
      return _mapToSavingsGoal(maps[i]);
    });
  }

  // Obtenir les objectifs actifs (non complétés)
  Future<List<SavingsGoal>> getActiveSavingsGoals() async {
    final List<Map<String, dynamic>> maps = await _databaseService.query(
      'savings_goals',
      where: 'is_completed = 0',
      orderBy: 'target_date ASC, created_at DESC',
    );

    return List.generate(maps.length, (i) {
      return _mapToSavingsGoal(maps[i]);
    });
  }

  // Obtenir les objectifs complétés
  Future<List<SavingsGoal>> getCompletedSavingsGoals() async {
    final List<Map<String, dynamic>> maps = await _databaseService.query(
      'savings_goals',
      where: 'is_completed = 1',
      orderBy: 'updated_at DESC',
    );

    return List.generate(maps.length, (i) {
      return _mapToSavingsGoal(maps[i]);
    });
  }

  // Obtenir un objectif par ID
  Future<SavingsGoal?> getSavingsGoalById(int id) async {
    final List<Map<String, dynamic>> maps = await _databaseService.query(
      'savings_goals',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );

    if (maps.isNotEmpty) {
      return _mapToSavingsGoal(maps.first);
    }
    return null;
  }

  // Mettre à jour un objectif d'épargne
  Future<int> updateSavingsGoal(SavingsGoal goal) async {
    final data = {
      'name': goal.name,
      'target_amount': goal.targetAmount,
      'current_amount': goal.currentAmount,
      'target_date': goal.targetDate?.toIso8601String(),
      'icon': goal.icon,
      'color': goal.color,
      'is_completed': goal.isCompleted ? 1 : 0,
    };

    return await _databaseService.update(
      'savings_goals',
      data,
      where: 'id = ?',
      whereArgs: [goal.id],
    );
  }

  // Ajouter du montant à un objectif d'épargne
  Future<int> addToSavingsGoal(int goalId, double amount) async {
    final goal = await getSavingsGoalById(goalId);
    if (goal == null) return 0;

    final newAmount = goal.currentAmount + amount;
    final isCompleted = newAmount >= goal.targetAmount;

    final data = {
      'current_amount': newAmount,
      'is_completed': isCompleted ? 1 : 0,
    };

    return await _databaseService.update(
      'savings_goals',
      data,
      where: 'id = ?',
      whereArgs: [goalId],
    );
  }

  // Retirer du montant d'un objectif d'épargne
  Future<int> removeFromSavingsGoal(int goalId, double amount) async {
    final goal = await getSavingsGoalById(goalId);
    if (goal == null) return 0;

    final newAmount = (goal.currentAmount - amount).clamp(0.0, double.infinity);
    final isCompleted = newAmount >= goal.targetAmount;

    final data = {
      'current_amount': newAmount,
      'is_completed': isCompleted ? 1 : 0,
    };

    return await _databaseService.update(
      'savings_goals',
      data,
      where: 'id = ?',
      whereArgs: [goalId],
    );
  }

  // Marquer un objectif comme complété
  Future<int> markAsCompleted(int goalId) async {
    final data = {'is_completed': 1};
    
    return await _databaseService.update(
      'savings_goals',
      data,
      where: 'id = ?',
      whereArgs: [goalId],
    );
  }

  // Marquer un objectif comme non complété
  Future<int> markAsIncomplete(int goalId) async {
    final data = {'is_completed': 0};
    
    return await _databaseService.update(
      'savings_goals',
      data,
      where: 'id = ?',
      whereArgs: [goalId],
    );
  }

  // Supprimer un objectif d'épargne
  Future<int> deleteSavingsGoal(int id) async {
    return await _databaseService.delete(
      'savings_goals',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // Obtenir les statistiques globales d'épargne
  Future<Map<String, double>> getSavingsStats() async {
    final result = await _databaseService.query('''
      SELECT 
        COUNT(*) as total_goals,
        SUM(CASE WHEN is_completed = 1 THEN 1 ELSE 0 END) as completed_goals,
        SUM(target_amount) as total_target_amount,
        SUM(current_amount) as total_current_amount,
        SUM(target_amount - current_amount) as total_remaining_amount
      FROM savings_goals
    ''');

    if (result.isNotEmpty) {
      final totalGoals = result.first['total_goals'] as int? ?? 0;
      final completedGoals = result.first['completed_goals'] as int? ?? 0;
      
      return {
        'total_goals': totalGoals.toDouble(),
        'completed_goals': completedGoals.toDouble(),
        'completion_rate': totalGoals > 0 ? (completedGoals / totalGoals) * 100 : 0.0,
        'total_target_amount': result.first['total_target_amount'] as double? ?? 0.0,
        'total_current_amount': result.first['total_current_amount'] as double? ?? 0.0,
        'total_remaining_amount': result.first['total_remaining_amount'] as double? ?? 0.0,
      };
    }
    
    return {
      'total_goals': 0.0,
      'completed_goals': 0.0,
      'completion_rate': 0.0,
      'total_target_amount': 0.0,
      'total_current_amount': 0.0,
      'total_remaining_amount': 0.0,
    };
  }

  // Obtenir les objectifs qui approchent de la date limite
  Future<List<SavingsGoal>> getGoalsNearDeadline({int daysThreshold = 7}) async {
    final futureDate = DateTime.now().add(Duration(days: daysThreshold));
    
    final List<Map<String, dynamic>> maps = await _databaseService.query(
      'savings_goals',
      where: 'target_date <= ? AND is_completed = 0',
      whereArgs: [futureDate.toIso8601String()],
      orderBy: 'target_date ASC',
    );

    return List.generate(maps.length, (i) {
      return _mapToSavingsGoal(maps[i]);
    });
  }

  // Obtenir les objectifs qui sont proches d'être atteints (>= 80%)
  Future<List<SavingsGoal>> getGoalsNearTarget() async {
    final List<Map<String, dynamic>> maps = await _databaseService.query(
      'savings_goals',
      where: '(current_amount / target_amount) * 100 >= 80 AND current_amount < target_amount AND is_completed = 0',
      orderBy: '(current_amount / target_amount) DESC',
    );

    return List.generate(maps.length, (i) {
      return _mapToSavingsGoal(maps[i]);
    });
  }

  // Mapper les données de la base vers le modèle SavingsGoal
  SavingsGoal _mapToSavingsGoal(Map<String, dynamic> map) {
    return SavingsGoal(
      id: map['id'].toString(),
      name: map['name'] ?? '',
      targetAmount: (map['target_amount'] ?? 0).toDouble(),
      currentAmount: (map['current_amount'] ?? 0).toDouble(),
      targetDate: map['target_date'] != null 
          ? DateTime.parse(map['target_date']) 
          : null,
      icon: map['icon'],
      color: map['color'],
      isCompleted: (map['is_completed'] ?? 0) == 1,
    );
  }

  // Vider tous les objectifs d'épargne
  Future<int> clearAllSavingsGoals() async {
    return await _databaseService.delete('savings_goals');
  }
}
