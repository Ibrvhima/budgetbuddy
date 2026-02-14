import 'package:flutter/foundation.dart';
import '../models/savings_goal.dart';
import '../repositories/savings_goal_repository.dart';

class SavingsGoalProvider extends ChangeNotifier {
  final SavingsGoalRepository _repository = SavingsGoalRepository();
  List<SavingsGoal> _savingsGoals = [];
  bool _isLoading = false;
  String? _error;

  List<SavingsGoal> get savingsGoals => _savingsGoals;
  bool get isLoading => _isLoading;
  String? get error => _error;

  // Obtenir les objectifs actifs (non complétés)
  List<SavingsGoal> get activeGoals => 
      _savingsGoals.where((g) => !g.isCompleted).toList();

  // Obtenir les objectifs complétés
  List<SavingsGoal> get completedGoals => 
      _savingsGoals.where((g) => g.isCompleted).toList();

  // Obtenir le total des objectifs d'épargne
  double get totalTargetAmount => _savingsGoals.fold(0.0, (sum, goal) => sum + goal.targetAmount);
  
  // Obtenir le total actuellement épargné
  double get totalCurrentAmount => _savingsGoals.fold(0.0, (sum, goal) => sum + goal.currentAmount);
  
  // Obtenir le total restant à épargner
  double get totalRemainingAmount => _savingsGoals.fold(0.0, (sum, goal) => sum + goal.remainingAmount);
  
  // Obtenir le pourcentage de progression global
  double get overallProgressPercentage => totalTargetAmount > 0 
      ? (totalCurrentAmount / totalTargetAmount) * 100 
      : 0.0;

  // Charger les objectifs d'épargne depuis la base de données
  Future<void> loadSavingsGoals() async {
    _setLoading(true);
    try {
      _savingsGoals = await _repository.getAllSavingsGoals();
      _error = null;
    } catch (e) {
      _error = e.toString();
    } finally {
      _setLoading(false);
    }
  }

  // Ajouter un objectif d'épargne
  Future<void> addSavingsGoal(SavingsGoal goal) async {
    try {
      await _repository.insertSavingsGoal(goal);
      _savingsGoals.insert(0, goal);
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }

  // Mettre à jour un objectif d'épargne
  Future<void> updateSavingsGoal(SavingsGoal goal) async {
    try {
      await _repository.updateSavingsGoal(goal);
      final index = _savingsGoals.indexWhere((g) => g.id == goal.id);
      if (index != -1) {
        _savingsGoals[index] = goal;
        notifyListeners();
      }
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }

  // Supprimer un objectif d'épargne
  Future<void> deleteSavingsGoal(String id) async {
    try {
      await _repository.deleteSavingsGoal(int.parse(id));
      _savingsGoals.removeWhere((g) => g.id == id);
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }

  // Ajouter du montant à un objectif d'épargne
  Future<void> addToSavingsGoal(String goalId, double amount) async {
    try {
      await _repository.addToSavingsGoal(int.parse(goalId), amount);
      
      // Mettre à jour l'objectif local
      final goalIndex = _savingsGoals.indexWhere((g) => g.id == goalId);
      if (goalIndex != -1) {
        final newAmount = _savingsGoals[goalIndex].currentAmount + amount;
        final isCompleted = newAmount >= _savingsGoals[goalIndex].targetAmount;
        
        final updatedGoal = _savingsGoals[goalIndex].copyWith(
          currentAmount: newAmount,
          isCompleted: isCompleted,
        );
        _savingsGoals[goalIndex] = updatedGoal;
        notifyListeners();
      }
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }

  // Retirer du montant d'un objectif d'épargne
  Future<void> removeFromSavingsGoal(String goalId, double amount) async {
    try {
      await _repository.removeFromSavingsGoal(int.parse(goalId), amount);
      
      // Mettre à jour l'objectif local
      final goalIndex = _savingsGoals.indexWhere((g) => g.id == goalId);
      if (goalIndex != -1) {
        final newAmount = (_savingsGoals[goalIndex].currentAmount - amount).clamp(0.0, double.infinity);
        final isCompleted = newAmount >= _savingsGoals[goalIndex].targetAmount;
        
        final updatedGoal = _savingsGoals[goalIndex].copyWith(
          currentAmount: newAmount,
          isCompleted: isCompleted,
        );
        _savingsGoals[goalIndex] = updatedGoal;
        notifyListeners();
      }
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }

  // Marquer un objectif comme complété
  Future<void> markAsCompleted(String goalId) async {
    try {
      await _repository.markAsCompleted(int.parse(goalId));
      
      // Mettre à jour l'objectif local
      final goalIndex = _savingsGoals.indexWhere((g) => g.id == goalId);
      if (goalIndex != -1) {
        final updatedGoal = _savingsGoals[goalIndex].copyWith(isCompleted: true);
        _savingsGoals[goalIndex] = updatedGoal;
        notifyListeners();
      }
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }

  // Marquer un objectif comme non complété
  Future<void> markAsIncomplete(String goalId) async {
    try {
      await _repository.markAsIncomplete(int.parse(goalId));
      
      // Mettre à jour l'objectif local
      final goalIndex = _savingsGoals.indexWhere((g) => g.id == goalId);
      if (goalIndex != -1) {
        final updatedGoal = _savingsGoals[goalIndex].copyWith(isCompleted: false);
        _savingsGoals[goalIndex] = updatedGoal;
        notifyListeners();
      }
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }

  // Obtenir un objectif par ID
  SavingsGoal? getSavingsGoalById(String id) {
    try {
      return _savingsGoals.firstWhere((g) => g.id == id);
    } catch (e) {
      return null;
    }
  }

  // Obtenir les objectifs proches de la date limite
  Future<List<SavingsGoal>> getGoalsNearDeadline({int daysThreshold = 7}) async {
    try {
      return await _repository.getGoalsNearDeadline(daysThreshold: daysThreshold);
    } catch (e) {
      _error = e.toString();
      return [];
    }
  }

  // Obtenir les objectifs proches d'être atteints
  Future<List<SavingsGoal>> getGoalsNearTarget() async {
    try {
      return await _repository.getGoalsNearTarget();
    } catch (e) {
      _error = e.toString();
      return [];
    }
  }

  // Obtenir les statistiques d'épargne
  Future<Map<String, double>> getSavingsStats() async {
    try {
      return await _repository.getSavingsStats();
    } catch (e) {
      _error = e.toString();
      return {
        'total_goals': 0.0,
        'completed_goals': 0.0,
        'completion_rate': 0.0,
        'total_target_amount': 0.0,
        'total_current_amount': 0.0,
        'total_remaining_amount': 0.0,
      };
    }
  }

  // Recharger les objectifs depuis la base
  Future<void> refreshSavingsGoals() async {
    await loadSavingsGoals();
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
