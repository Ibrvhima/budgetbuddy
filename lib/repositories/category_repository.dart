import '../models/category.dart' as cat;
import '../services/database_service.dart';

class CategoryRepository {
  final DatabaseService _databaseService = DatabaseService.instance;

  // Insérer une catégorie
  Future<int> insertCategory(cat.Category category) async {
    final data = {
      'name': category.name,
      'icon': category.icon,
      'color': category.color,
      'category_type': category.categoryType,
      'is_default': 0, // Les catégories ajoutées par l'utilisateur ne sont pas par défaut
      'is_active': 1,
      'sort_order': 999, // Placer à la fin par défaut
    };

    return await _databaseService.insert('categories', data);
  }

  // Obtenir toutes les catégories actives
  Future<List<cat.Category>> getAllActiveCategories() async {
    final List<Map<String, dynamic>> maps = await _databaseService.query(
      'categories',
      where: 'is_active = 1',
      orderBy: 'sort_order ASC, name ASC',
    );

    return List.generate(maps.length, (i) {
      return _mapToCategory(maps[i]);
    });
  }

  // Obtenir toutes les catégories
  Future<List<cat.Category>> getAllCategories() async {
    final List<Map<String, dynamic>> maps = await _databaseService.query(
      'categories',
      orderBy: 'sort_order ASC, name ASC',
    );

    return List.generate(maps.length, (i) {
      return _mapToCategory(maps[i]);
    });
  }

  // Obtenir les catégories de revenus
  Future<List<cat.Category>> getIncomeCategories() async {
    final List<Map<String, dynamic>> maps = await _databaseService.query(
      'categories',
      where: 'category_type = ? AND is_active = 1',
      whereArgs: ['income'],
      orderBy: 'sort_order ASC',
    );

    return List.generate(maps.length, (i) {
      return _mapToCategory(maps[i]);
    });
  }

  // Obtenir les catégories de dépenses
  Future<List<cat.Category>> getExpenseCategories() async {
    final List<Map<String, dynamic>> maps = await _databaseService.query(
      'categories',
      where: 'category_type = ? AND is_active = 1',
      whereArgs: ['expense'],
      orderBy: 'sort_order ASC',
    );

    return List.generate(maps.length, (i) {
      return _mapToCategory(maps[i]);
    });
  }

  // Obtenir une catégorie par ID
  Future<cat.Category?> getCategoryById(int id) async {
    final List<Map<String, dynamic>> maps = await _databaseService.query(
      'categories',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );

    if (maps.isNotEmpty) {
      return _mapToCategory(maps.first);
    }
    return null;
  }

  // Obtenir une catégorie par nom
  Future<cat.Category?> getCategoryByName(String name) async {
    final List<Map<String, dynamic>> maps = await _databaseService.query(
      'categories',
      where: 'name = ?',
      whereArgs: [name],
      limit: 1,
    );

    if (maps.isNotEmpty) {
      return _mapToCategory(maps.first);
    }
    return null;
  }

  // Mettre à jour une catégorie
  Future<int> updateCategory(cat.Category category) async {
    final data = {
      'name': category.name,
      'icon': category.icon,
      'color': category.color,
      'category_type': category.categoryType,
    };

    return await _databaseService.update(
      'categories',
      data,
      where: 'id = ?',
      whereArgs: [category.id],
    );
  }

  // Mettre à jour l'ordre de tri
  Future<int> updateCategoryOrder(int categoryId, int newOrder) async {
    final data = {'sort_order': newOrder};
    
    return await _databaseService.update(
      'categories',
      data,
      where: 'id = ?',
      whereArgs: [categoryId],
    );
  }

  // Désactiver une catégorie (soft delete)
  Future<int> deactivateCategory(int id) async {
    final data = {'is_active': 0};
    
    return await _databaseService.update(
      'categories',
      data,
      where: 'id = ? AND is_default = 0', // Ne pas désactiver les catégories par défaut
      whereArgs: [id],
    );
  }

  // Supprimer une catégorie (hard delete)
  Future<int> deleteCategory(int id) async {
    return await _databaseService.delete(
      'categories',
      where: 'id = ? AND is_default = 0', // Ne pas supprimer les catégories par défaut
      whereArgs: [id],
    );
  }

  // Réactiver une catégorie
  Future<int> activateCategory(int id) async {
    final data = {'is_active': 1};
    
    return await _databaseService.update(
      'categories',
      data,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // Vérifier si une catégorie est utilisée dans des transactions
  Future<bool> isCategoryUsed(int categoryId) async {
    final result = await _databaseService.query(
      'transactions',
      where: 'category_id = ?',
      whereArgs: [categoryId],
      limit: 1,
    );
    
    return result.isNotEmpty;
  }

  // Obtenir le nombre de transactions pour une catégorie
  Future<int> getCategoryTransactionCount(int categoryId) async {
    final result = await _databaseService.query(
      'transactions',
      columns: ['COUNT(*) as count'],
      where: 'category_id = ?',
      whereArgs: [categoryId],
    );
    
    return result.first['count'] as int;
  }

  // Mapper les données de la base vers le modèle Category
  cat.Category _mapToCategory(Map<String, dynamic> map) {
    return cat.Category(
      id: map['id'].toString(),
      name: map['name'] ?? '',
      icon: map['icon'] ?? '📁',
      color: map['color'] ?? '#000000',
      categoryType: map['category_type'] ?? 'expense',
    );
  }

  // Obtenir les catégories par défaut
  Future<List<cat.Category>> getDefaultCategories() async {
    final List<Map<String, dynamic>> maps = await _databaseService.query(
      'categories',
      where: 'is_default = 1 AND is_active = 1',
      orderBy: 'sort_order ASC',
    );

    return List.generate(maps.length, (i) {
      return _mapToCategory(maps[i]);
    });
  }

  // Obtenir les catégories personnalisées
  Future<List<cat.Category>> getCustomCategories() async {
    final List<Map<String, dynamic>> maps = await _databaseService.query(
      'categories',
      where: 'is_default = 0 AND is_active = 1',
      orderBy: 'sort_order ASC, name ASC',
    );

    return List.generate(maps.length, (i) {
      return _mapToCategory(maps[i]);
    });
  }
}
