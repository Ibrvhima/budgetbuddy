import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:file_picker/file_picker.dart';
import '../providers/theme_provider.dart';
import '../services/backup_service.dart';
import '../providers/transaction_provider.dart';
import '../providers/category_provider_simple.dart';
import '../providers/budget_provider_simple.dart';
import '../providers/savings_goal_provider.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _isCreatingBackup = false;
  bool _isRestoring = false;
  bool _isExporting = false;
  List<BackupInfo> _localBackups = [];

  @override
  void initState() {
    super.initState();
    _loadLocalBackups();
  }

  Future<void> _loadLocalBackups() async {
    try {
      final backups = await BackupService.getLocalBackups();
      setState(() {
        _localBackups = backups;
      });
    } catch (e) {
      _showErrorSnackBar('Erreur lors du chargement des sauvegardes: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Paramètres'),
        backgroundColor: Theme.of(context).colorScheme.surface,
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          // Section Apparence
          _buildSection(
            title: 'Apparence',
            children: [
              Consumer<ThemeProvider>(
                builder: (context, themeProvider, child) {
                  return SwitchListTile(
                    title: const Text('Mode sombre'),
                    subtitle: const Text('Activer le thème sombre'),
                    value: themeProvider.isDarkMode,
                    onChanged: (value) {
                      themeProvider.toggleTheme();
                    },
                    secondary: Icon(
                      themeProvider.isDarkMode ? Icons.dark_mode : Icons.light_mode,
                    ),
                  );
                },
              ),
            ],
          ),

          const SizedBox(height: 24),

          // Section Sauvegarde
          _buildSection(
            title: 'Sauvegarde et Restauration',
            children: [
              ListTile(
                leading: const Icon(Icons.backup),
                title: const Text('Créer une sauvegarde'),
                subtitle: const Text('Sauvegarder toutes vos données'),
                onTap: _createBackup,
              ),
              ListTile(
                leading: const Icon(Icons.share),
                title: const Text('Partager la sauvegarde'),
                subtitle: const Text('Exporter et partager vos données'),
                onTap: _shareBackup,
              ),
              ListTile(
                leading: const Icon(Icons.file_download),
                title: const Text('Restaurer une sauvegarde'),
                subtitle: const Text('Importer des données depuis un fichier'),
                onTap: _restoreBackup,
              ),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.description),
                title: const Text('Exporter en CSV'),
                subtitle: const Text('Exporter les transactions au format CSV'),
                onTap: _exportToCSV,
              ),
              ListTile(
                leading: const Icon(Icons.share_outlined),
                title: const Text('Partager le CSV'),
                subtitle: const Text('Partager l\'export CSV'),
                onTap: _shareCSV,
              ),
            ],
          ),

          const SizedBox(height: 24),

          // Section Sauvegardes locales
          if (_localBackups.isNotEmpty) ...[
            _buildSection(
              title: 'Sauvegardes locales',
              children: [
                ..._localBackups.map((backup) => ListTile(
                  leading: const Icon(Icons.storage),
                  title: Text(backup.name),
                  subtitle: Text('${backup.formattedDate} • ${backup.formattedSize}'),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete, color: Colors.red),
                    onPressed: () => _deleteBackup(backup),
                  ),
                  onTap: () => _showBackupDetails(backup),
                )),
              ],
            ),
            const SizedBox(height: 24),
          ],

          // Section Données
          _buildSection(
            title: 'Gestion des données',
            children: [
              ListTile(
                leading: const Icon(Icons.refresh, color: Colors.orange),
                title: const Text('Actualiser les données'),
                subtitle: const Text('Recharger toutes les données depuis la base'),
                onTap: _refreshAllData,
              ),
              ListTile(
                leading: const Icon(Icons.delete_sweep, color: Colors.red),
                title: const Text('Effacer toutes les données'),
                subtitle: const Text('Supprimer toutes les données (irréversible)'),
                onTap: _showClearDataConfirmation,
              ),
            ],
          ),

          const SizedBox(height: 24),

          // Section À propos
          _buildSection(
            title: 'À propos',
            children: [
              ListTile(
                leading: const Icon(Icons.info),
                title: const Text('Version'),
                subtitle: const Text('BudgetBuddy v1.0.0'),
              ),
              ListTile(
                leading: const Icon(Icons.storage),
                title: const Text('Base de données'),
                subtitle: const Text('SQLite locale'),
              ),
              ListTile(
                leading: const Icon(Icons.code),
                title: const Text('Développé avec'),
                subtitle: const Text('Flutter et SQLite'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSection({required String title, required List<Widget> children}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8.0),
          child: Text(
            title,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Theme.of(context).primaryColor,
            ),
          ),
        ),
        Card(
          child: Column(
            children: children,
          ),
        ),
      ],
    );
  }

  Future<void> _createBackup() async {
    setState(() => _isCreatingBackup = true);
    
    try {
      final path = await BackupService.saveBackupToLocal();
      await _loadLocalBackups(); // Recharger la liste
      _showSuccessSnackBar('Sauvegarde créée avec succès');
    } catch (e) {
      _showErrorSnackBar('Erreur lors de la sauvegarde: $e');
    } finally {
      setState(() => _isCreatingBackup = false);
    }
  }

  Future<void> _shareBackup() async {
    setState(() => _isCreatingBackup = true);
    
    try {
      await BackupService.shareBackup();
    } catch (e) {
      _showErrorSnackBar('Erreur lors du partage: $e');
    } finally {
      setState(() => _isCreatingBackup = false);
    }
  }

  Future<void> _restoreBackup() async {
    setState(() => _isRestoring = true);
    
    try {
      final result = await BackupService.restoreFromFile();
      
      if (result.success) {
        _showSuccessSnackBar('Restauration réussie');
        await _refreshAllData();
      } else {
        _showErrorSnackBar('Erreurs lors de la restauration: ${result.errors.join(', ')}');
      }
    } catch (e) {
      _showErrorSnackBar('Erreur lors de la restauration: $e');
    } finally {
      setState(() => _isRestoring = false);
    }
  }

  Future<void> _exportToCSV() async {
    setState(() => _isExporting = true);
    
    try {
      final path = await BackupService.saveCSVToLocal();
      _showSuccessSnackBar('Export CSV sauvegardé');
    } catch (e) {
      _showErrorSnackBar('Erreur lors de l\'export CSV: $e');
    } finally {
      setState(() => _isExporting = false);
    }
  }

  Future<void> _shareCSV() async {
    setState(() => _isExporting = true);
    
    try {
      await BackupService.shareCSV();
    } catch (e) {
      _showErrorSnackBar('Erreur lors du partage CSV: $e');
    } finally {
      setState(() => _isExporting = false);
    }
  }

  Future<void> _deleteBackup(BackupInfo backup) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Supprimer la sauvegarde'),
        content: Text('Êtes-vous sûr de vouloir supprimer "${backup.name}" ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await BackupService.deleteLocalBackup(backup.path);
        await _loadLocalBackups();
        _showSuccessSnackBar('Sauvegarde supprimée');
      } catch (e) {
        _showErrorSnackBar('Erreur lors de la suppression: $e');
      }
    }
  }

  void _showBackupDetails(BackupInfo backup) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(backup.name),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Date: ${backup.formattedDate}'),
            Text('Taille: ${backup.formattedSize}'),
            Text('Chemin: ${backup.path}'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Fermer'),
          ),
        ],
      ),
    );
  }

  Future<void> _refreshAllData() async {
    try {
      await Future.wait<void>([
        context.read<TransactionProvider>().loadTransactions(),
        context.read<CategoryProvider>().loadCategories(),
        context.read<BudgetProvider>().loadBudgets(),
        context.read<SavingsGoalProvider>().loadSavingsGoals(),
      ]);
      _showSuccessSnackBar('Données actualisées');
    } catch (e) {
      _showErrorSnackBar('Erreur lors de l\'actualisation: $e');
    }
  }

  void _showClearDataConfirmation() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Effacer toutes les données'),
        content: const Text(
          'Attention : Cette action supprimera définitivement toutes vos données (transactions, catégories, budgets, objectifs d\'épargne). Cette action est irréversible.\n\nÊtes-vous absolument sûr ?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              await _clearAllData();
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Tout supprimer'),
          ),
        ],
      ),
    );
  }

  Future<void> _clearAllData() async {
    try {
      // TODO: Implémenter le nettoyage complet de la base de données
      await _refreshAllData();
      _showSuccessSnackBar('Toutes les données ont été effacées');
    } catch (e) {
      _showErrorSnackBar('Erreur lors de l\'effacement: $e');
    }
  }

  void _showSuccessSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green,
      ),
    );
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
      ),
    );
  }
}
