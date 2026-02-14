import 'package:flutter/foundation.dart';
import '../models/category.dart' as cat;
import '../repositories/category_repository.dart';

class CategoryProvider extends ChangeNotifier {
  final CategoryRepository _repository = CategoryRepository();
  List<cat.Category> _categories = [];
  bool _isLoading = false;
  String? _error;

  List<cat.Category> get categories => _categories;
  bool get isLoading => _isLoading;
  String? get error => _error;

  // Obtenir les catégories de revenus
  List<cat.Category> get incomeCategories => 
      _categories.where((c) => c.categoryType == 'income').toList();

  // Obtenir les catégories de dépenses
  List<cat.Category> get expenseCategories => 
      _categories.where((c) => c.categoryType == 'expense').toList();

  // Charger les catégories depuis la base de données
  Future<void> loadCategories() async {
    _setLoading(true);
    try {
      _categories = await _repository.getAllActiveCategories();
      _error = null;
    } catch (e) {
      _error = e.toString();
    } finally {
      _setLoading(false);
    }
  }

  // Ajouter une catégorie
  Future<void> addCategory(cat.Category category) async {
    try {
      await _repository.insertCategory(category);
      _categories.add(category);
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }

  // Mettre à jour une catégorie
  Future<void> updateCategory(cat.Category category) async {
    try {
      await _repository.updateCategory(category);
      final index = _categories.indexWhere((c) => c.id == category.id);
      if (index != -1) {
        _categories[index] = category;
        notifyListeners();
      }
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }

  // Supprimer une catégorie
  Future<void> deleteCategory(String id) async {
    try {
      await _repository.deleteCategory(int.parse(id));
      _categories.removeWhere((c) => c.id == id);
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }

  // Obtenir une catégorie par ID
  cat.Category? getCategoryById(String id) {
    try {
      return _categories.firstWhere((c) => c.id == id);
    } catch (e) {
      return null;
    }
  }

  // Recharger les catégories depuis la base
  Future<void> refreshCategories() async {
    await loadCategories();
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
