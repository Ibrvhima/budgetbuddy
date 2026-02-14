import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:file_picker/file_picker.dart';
import 'package:share_plus/share_plus.dart';
import 'package:intl/intl.dart';
import '../services/database_service.dart';
import '../repositories/transaction_repository.dart';
import '../repositories/category_repository.dart';
import '../repositories/budget_repository.dart';
import '../repositories/savings_goal_repository.dart';

class BackupService {
  static const String _backupFileName = 'budget_buddy_backup.json';
  static const String _csvFileName = 'budget_buddy_export.csv';

  // Créer une sauvegarde complète
  static Future<Map<String, dynamic>> createBackup() async {
    try {
      final transactionRepo = TransactionRepository();
      final categoryRepo = CategoryRepository();
      final budgetRepo = BudgetRepository();
      final savingsRepo = SavingsGoalRepository();

      // Récupérer toutes les données
      final transactions = await transactionRepo.getAllTransactions();
      final categories = await categoryRepo.getAllCategories();
      final budgets = await budgetRepo.getAllBudgets();
      final savingsGoals = await savingsRepo.getAllSavingsGoals();

      // Créer le backup
      final backup = {
        'version': '1.0.0',
        'date': DateTime.now().toIso8601String(),
        'data': {
          'transactions': transactions.map((t) => t.toJson()).toList(),
          'categories': categories.map((c) => c.toJson()).toList(),
          'budgets': budgets.map((b) => b.toJson()).toList(),
          'savings_goals': savingsGoals.map((s) => s.toJson()).toList(),
        },
      };

      return backup;
    } catch (e) {
      throw Exception('Erreur lors de la création de la sauvegarde: $e');
    }
  }

  // Sauvegarder dans un fichier local
  static Future<String> saveBackupToLocal() async {
    try {
      final backup = await createBackup();
      final directory = await getApplicationDocumentsDirectory();
      final file = File('${directory.path}/$_backupFileName');
      
      await file.writeAsString(json.encode(backup));
      return file.path;
    } catch (e) {
      throw Exception('Erreur lors de la sauvegarde locale: $e');
    }
  }

  // Partager la sauvegarde
  static Future<void> shareBackup() async {
    try {
      final backup = await createBackup();
      final jsonString = json.encode(backup);
      
      await Share.share(
        jsonString,
        subject: 'BudgetBuddy Backup - ${DateFormat('dd/MM/yyyy').format(DateTime.now())}',
      );
    } catch (e) {
      throw Exception('Erreur lors du partage de la sauvegarde: $e');
    }
  }

  // Exporter en CSV
  static Future<String> exportToCSV() async {
    try {
      final transactionRepo = TransactionRepository();
      final categoryRepo = CategoryRepository();
      
      final transactions = await transactionRepo.getAllTransactions();
      final categories = await categoryRepo.getAllCategories();
      
      // Créer un map des catégories pour le nom
      final categoryMap = {for (var cat in categories) cat.id: cat.name};
      
      // Créer le contenu CSV
      final csvContent = StringBuffer();
      csvContent.writeln('Date,Titre,Montant,Catégorie,Type,Description,Méthode de paiement');
      
      for (final transaction in transactions) {
        final categoryName = categoryMap[transaction.categoryId] ?? 'Inconnue';
        final date = DateFormat('dd/MM/yyyy').format(transaction.date);
        
        csvContent.writeln(
          '$date,${transaction.title},${transaction.amount},$categoryName,${transaction.transactionType},${transaction.description ?? ''},${transaction.paymentMethod ?? ''}'
        );
      }
      
      return csvContent.toString();
    } catch (e) {
      throw Exception('Erreur lors de l\'export CSV: $e');
    }
  }

  // Partager l'export CSV
  static Future<void> shareCSV() async {
    try {
      final csvContent = await exportToCSV();
      
      await Share.share(
        csvContent,
        subject: 'BudgetBuddy Export CSV - ${DateFormat('dd/MM/yyyy').format(DateTime.now())}',
      );
    } catch (e) {
      throw Exception('Erreur lors du partage CSV: $e');
    }
  }

  // Sauvegarder le CSV localement
  static Future<String> saveCSVToLocal() async {
    try {
      final csvContent = await exportToCSV();
      final directory = await getApplicationDocumentsDirectory();
      final file = File('${directory.path}/$_csvFileName');
      
      await file.writeAsString(csvContent);
      return file.path;
    } catch (e) {
      throw Exception('Erreur lors de la sauvegarde CSV locale: $e');
    }
  }

  // Restaurer depuis un fichier
  static Future<RestoreResult> restoreFromFile() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
      );

      if (result == null || result.files.isEmpty) {
        throw Exception('Aucun fichier sélectionné');
      }

      final file = File(result.files.first.path!);
      final content = await file.readAsString();
      final backup = json.decode(content) as Map<String, dynamic>;

      return await _performRestore(backup);
    } catch (e) {
      throw Exception('Erreur lors de la restauration: $e');
    }
  }

  // Effectuer la restauration
  static Future<RestoreResult> _performRestore(Map<String, dynamic> backup) async {
    try {
      final data = backup['data'] as Map<String, dynamic>?;
      if (data == null) {
        throw Exception('Format de sauvegarde invalide');
      }

      final result = RestoreResult();
      
      // Restaurer les catégories
      if (data.containsKey('categories')) {
        final categoriesData = data['categories'] as List;
        result.categoriesRestored = categoriesData.length;
        
        for (final categoryData in categoriesData) {
          try {
            final categoryRepo = CategoryRepository();
            // TODO: Implémenter la restauration des catégories
          } catch (e) {
            result.errors.add('Erreur catégorie: $e');
          }
        }
      }

      // Restaurer les transactions
      if (data.containsKey('transactions')) {
        final transactionsData = data['transactions'] as List;
        result.transactionsRestored = transactionsData.length;
        
        for (final transactionData in transactionsData) {
          try {
            final transactionRepo = TransactionRepository();
            // TODO: Implémenter la restauration des transactions
          } catch (e) {
            result.errors.add('Erreur transaction: $e');
          }
        }
      }

      // Restaurer les budgets
      if (data.containsKey('budgets')) {
        final budgetsData = data['budgets'] as List;
        result.budgetsRestored = budgetsData.length;
        
        for (final budgetData in budgetsData) {
          try {
            final budgetRepo = BudgetRepository();
            // TODO: Implémenter la restauration des budgets
          } catch (e) {
            result.errors.add('Erreur budget: $e');
          }
        }
      }

      // Restaurer les objectifs d'épargne
      if (data.containsKey('savings_goals')) {
        final savingsData = data['savings_goals'] as List;
        result.savingsGoalsRestored = savingsData.length;
        
        for (final savingData in savingsData) {
          try {
            final savingsRepo = SavingsGoalRepository();
            // TODO: Implémenter la restauration des objectifs d'épargne
          } catch (e) {
            result.errors.add('Erreur objectif d\'épargne: $e');
          }
        }
      }

      return result;
    } catch (e) {
      throw Exception('Erreur lors de la restauration des données: $e');
    }
  }

  // Obtenir la liste des sauvegardes locales
  static Future<List<BackupInfo>> getLocalBackups() async {
    try {
      final directory = await getApplicationDocumentsDirectory();
      final files = await directory.list().toList();
      
      final backups = <BackupInfo>[];
      
      for (final file in files) {
        if (file is File && file.path.endsWith('.json')) {
          final stat = await file.stat();
          backups.add(BackupInfo(
            path: file.path,
            name: file.path.split('/').last,
            size: stat.size,
            date: stat.modified,
          ));
        }
      }
      
      // Trier par date (plus récent en premier)
      backups.sort((a, b) => b.date.compareTo(a.date));
      
      return backups;
    } catch (e) {
      throw Exception('Erreur lors de la récupération des sauvegardes: $e');
    }
  }

  // Supprimer une sauvegarde locale
  static Future<void> deleteLocalBackup(String path) async {
    try {
      final file = File(path);
      if (await file.exists()) {
        await file.delete();
      }
    } catch (e) {
      throw Exception('Erreur lors de la suppression de la sauvegarde: $e');
    }
  }
}

class RestoreResult {
  int categoriesRestored = 0;
  int transactionsRestored = 0;
  int budgetsRestored = 0;
  int savingsGoalsRestored = 0;
  List<String> errors = [];

  bool get hasErrors => errors.isNotEmpty;
  bool get success => !hasErrors;
}

class BackupInfo {
  final String path;
  final String name;
  final int size;
  final DateTime date;

  BackupInfo({
    required this.path,
    required this.name,
    required this.size,
    required this.date,
  });

  String get formattedSize {
    if (size < 1024) return '$size o';
    if (size < 1024 * 1024) return '${(size / 1024).toStringAsFixed(1)} Ko';
    return '${(size / (1024 * 1024)).toStringAsFixed(1)} Mo';
  }

  String get formattedDate => DateFormat('dd/MM/yyyy HH:mm').format(date);
}
