import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:file_picker/file_picker.dart';
import '../providers/theme_provider.dart';
import '../services/backup_service.dart';
import '../services/database_service.dart';
import '../providers/transaction_provider.dart';
import '../providers/category_provider_simple.dart';
import '../providers/budget_provider_simple.dart';
import '../providers/savings_goal_provider.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen>
    with TickerProviderStateMixin {
  bool _isCreatingBackup = false;
  bool _isRestoring = false;
  bool _isExporting = false;
  bool _isClearingData = false;
  List<BackupInfo> _localBackups = [];
  
  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeInOut,
    ));

    _fadeController.forward();
    _loadLocalBackups();
  }

  @override
  void dispose() {
    _fadeController.dispose();
    super.dispose();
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
    final screenHeight = MediaQuery.of(context).size.height;
    final isSmallScreen = screenHeight < 700;

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: Row(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Theme.of(context).colorScheme.primary,
                    Theme.of(context).colorScheme.secondary,
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.settings,
                color: Colors.white,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Paramètres',
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 18,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        backgroundColor: Theme.of(context).colorScheme.surface,
        elevation: 0,
      ),
      body: FadeTransition(
        opacity: _fadeAnimation,
        child: ListView(
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.symmetric(
            horizontal: isSmallScreen ? 16.0 : 20.0,
            vertical: isSmallScreen ? 8.0 : 16.0,
          ),
          children: [
            // Section Apparence
            _buildSectionHeader(
              context,
              'Apparence',
              Icons.palette,
              isSmallScreen,
            ),
            SizedBox(height: isSmallScreen ? 8 : 12),
            _buildThemeToggle(context, isSmallScreen),
            
            SizedBox(height: isSmallScreen ? 20 : 24),
            
            // Section Sauvegarde
            _buildSectionHeader(
              context,
              'Sauvegarde et Restauration',
              Icons.backup,
              isSmallScreen,
            ),
            SizedBox(height: isSmallScreen ? 8 : 12),
            _buildBackupSection(context, isSmallScreen),
            
            SizedBox(height: isSmallScreen ? 20 : 24),
            
            // Section Données
            _buildSectionHeader(
              context,
              'Gestion des Données',
              Icons.storage,
              isSmallScreen,
            ),
            SizedBox(height: isSmallScreen ? 8 : 12),
            _buildDataManagementSection(context, isSmallScreen),
            
            SizedBox(height: isSmallScreen ? 20 : 24),
            
            // Section À propos
            _buildSectionHeader(
              context,
              'À propos',
              Icons.info,
              isSmallScreen,
            ),
            SizedBox(height: isSmallScreen ? 8 : 12),
            _buildAboutSection(context, isSmallScreen),
            
            SizedBox(height: isSmallScreen ? 20 : 30),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(
    BuildContext context,
    String title,
    IconData icon,
    bool isSmallScreen,
  ) {
    return Container(
      padding: EdgeInsets.all(isSmallScreen ? 12 : 16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Theme.of(context).colorScheme.primary.withOpacity(0.1),
            Theme.of(context).colorScheme.secondary.withOpacity(0.05),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Theme.of(context).colorScheme.primary.withOpacity(0.2),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Icon(
            icon,
            color: Theme.of(context).colorScheme.primary,
            size: isSmallScreen ? 20 : 24,
          ),
          const SizedBox(width: 12),
          Text(
            title,
            style: TextStyle(
              fontSize: isSmallScreen ? 16 : 18,
              fontWeight: FontWeight.bold,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildThemeToggle(BuildContext context, bool isSmallScreen) {
    return Consumer<ThemeProvider>(
      builder: (context, themeProvider, child) {
        return Container(
          padding: EdgeInsets.all(isSmallScreen ? 16 : 20),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 10,
                offset: const Offset(0, 2),
              ),
            ],
            border: Border.all(
              color: Theme.of(context).colorScheme.outline.withOpacity(0.3),
            ),
          ),
          child: Row(
            children: [
              Icon(
                themeProvider.isDarkMode ? Icons.dark_mode : Icons.light_mode,
                color: Theme.of(context).colorScheme.primary,
                size: isSmallScreen ? 20 : 24,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Thème',
                      style: TextStyle(
                        fontSize: isSmallScreen ? 16 : 17,
                        fontWeight: FontWeight.w600,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                    SizedBox(height: isSmallScreen ? 2 : 4),
                    Text(
                      themeProvider.isDarkMode ? 'Mode sombre' : 'Mode clair',
                      style: TextStyle(
                        fontSize: isSmallScreen ? 14 : 15,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ),
              Switch(
                value: themeProvider.isDarkMode,
                onChanged: (value) {
                  HapticFeedback.lightImpact();
                  themeProvider.toggleTheme();
                },
                activeColor: Theme.of(context).colorScheme.primary,
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildBackupSection(BuildContext context, bool isSmallScreen) {
    return Column(
      children: [
        _buildSettingsCard(
          context,
          'Créer une sauvegarde',
          'Sauvegarder toutes vos données localement',
          Icons.backup,
          Colors.blue,
          _isCreatingBackup,
          () => _createBackup(),
          isSmallScreen,
        ),
        SizedBox(height: isSmallScreen ? 8 : 12),
        _buildSettingsCard(
          context,
          'Restaurer une sauvegarde',
          'Restaurer vos données depuis un fichier',
          Icons.restore,
          Colors.green,
          _isRestoring,
          () => _restoreBackup(),
          isSmallScreen,
        ),
        SizedBox(height: isSmallScreen ? 8 : 12),
        _buildSettingsCard(
          context,
          'Exporter les données',
          'Exporter vos données au format JSON',
          Icons.file_download,
          Colors.orange,
          _isExporting,
          () => _exportData(),
          isSmallScreen,
        ),
        if (_localBackups.isNotEmpty) ...[
          SizedBox(height: isSmallScreen ? 12 : 16),
          Container(
            padding: EdgeInsets.all(isSmallScreen ? 16 : 20),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 2),
                ),
              ],
              border: Border.all(
                color: Theme.of(context).colorScheme.outline.withOpacity(0.3),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Sauvegardes locales',
                  style: TextStyle(
                    fontSize: isSmallScreen ? 16 : 17,
                    fontWeight: FontWeight.w600,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
                SizedBox(height: isSmallScreen ? 12 : 16),
                ..._localBackups.map((backup) => Padding(
                  padding: EdgeInsets.only(bottom: isSmallScreen ? 8 : 12),
                  child: Container(
                    padding: EdgeInsets.all(isSmallScreen ? 12 : 16),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: Theme.of(context).colorScheme.outline.withOpacity(0.3),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.backup_table,
                          color: Theme.of(context).colorScheme.primary,
                          size: isSmallScreen ? 18 : 20,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                backup.name,
                                style: TextStyle(
                                  fontSize: isSmallScreen ? 14 : 15,
                                  fontWeight: FontWeight.w500,
                                  color: Theme.of(context).colorScheme.onSurface,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                              SizedBox(height: isSmallScreen ? 2 : 4),
                              Text(
                                backup.formattedDate,
                                style: TextStyle(
                                  fontSize: isSmallScreen ? 12 : 13,
                                  color: Colors.grey[600],
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.restore, size: 18),
                          onPressed: () => _restoreLocalBackup(backup),
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ],
                    ),
                  ),
                )),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildDataManagementSection(BuildContext context, bool isSmallScreen) {
    return _buildSettingsCard(
      context,
      'Effacer toutes les données',
      'Supprimer définitivement toutes vos données',
      Icons.delete_forever,
      Colors.red,
      _isClearingData,
      () => _clearAllData(),
      isSmallScreen,
    );
  }

  Widget _buildAboutSection(BuildContext context, bool isSmallScreen) {
    return Container(
      padding: EdgeInsets.all(isSmallScreen ? 16 : 20),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
        border: Border.all(
          color: Theme.of(context).colorScheme.outline.withOpacity(0.3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.info,
                color: Theme.of(context).colorScheme.primary,
                size: isSmallScreen ? 20 : 24,
              ),
              const SizedBox(width: 12),
              Text(
                'BudgetBuddy',
                style: TextStyle(
                  fontSize: isSmallScreen ? 18 : 20,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
            ],
          ),
          SizedBox(height: isSmallScreen ? 12 : 16),
          _buildInfoRow(
            context,
            'Version',
            '1.0.0',
            isSmallScreen,
          ),
          SizedBox(height: isSmallScreen ? 8 : 12),
          _buildInfoRow(
            context,
            'Développeur',
            'BudgetBuddy Team',
            isSmallScreen,
          ),
          SizedBox(height: isSmallScreen ? 8 : 12),
          _buildInfoRow(
            context,
            'Technologie',
            'Flutter + SQLite',
            isSmallScreen,
          ),
        ],
      ),
    );
  }

  Widget _buildSettingsCard(
    BuildContext context,
    String title,
    String description,
    IconData icon,
    Color color,
    bool isLoading,
    VoidCallback onTap,
    bool isSmallScreen,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
        border: Border.all(
          color: Theme.of(context).colorScheme.outline.withOpacity(0.3),
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: isLoading ? null : () {
            HapticFeedback.lightImpact();
            onTap();
          },
          child: Padding(
            padding: EdgeInsets.all(isSmallScreen ? 16 : 20),
            child: Row(
              children: [
                Container(
                  padding: EdgeInsets.all(isSmallScreen ? 8 : 12),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(isSmallScreen ? 8 : 10),
                  ),
                  child: Icon(
                    icon,
                    color: color,
                    size: isSmallScreen ? 20 : 24,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: isSmallScreen ? 16 : 17,
                          fontWeight: FontWeight.w600,
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                      SizedBox(height: isSmallScreen ? 2 : 4),
                      Text(
                        description,
                        style: TextStyle(
                          fontSize: isSmallScreen ? 14 : 15,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ),
                if (isLoading)
                  SizedBox(
                    width: isSmallScreen ? 16 : 20,
                    height: isSmallScreen ? 16 : 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        Theme.of(context).colorScheme.primary,
                      ),
                    ),
                  )
                else
                  Icon(
                    Icons.arrow_forward_ios,
                    color: Theme.of(context).colorScheme.primary,
                    size: isSmallScreen ? 16 : 20,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInfoRow(
    BuildContext context,
    String label,
    String value,
    bool isSmallScreen,
  ) {
    return Row(
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: isSmallScreen ? 14 : 15,
            fontWeight: FontWeight.w500,
            color: Colors.grey[600],
          ),
        ),
        const Spacer(),
        Text(
          value,
          style: TextStyle(
            fontSize: isSmallScreen ? 14 : 15,
            fontWeight: FontWeight.w600,
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
      ],
    );
  }

  Future<void> _createBackup() async {
    setState(() => _isCreatingBackup = true);
    try {
      await BackupService.createBackup();
      _showSuccessSnackBar('Sauvegarde créée avec succès');
      await _loadLocalBackups();
    } catch (e) {
      _showErrorSnackBar('Erreur lors de la création de la sauvegarde: $e');
    } finally {
      setState(() => _isCreatingBackup = false);
    }
  }

  Future<void> _restoreBackup() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
      );
      
      if (result != null) {
        setState(() => _isRestoring = true);
        await BackupService.restoreFromFile();
        _showSuccessSnackBar('Données restaurées avec succès');
        
        // Recharger les données
        context.read<TransactionProvider>().loadTransactions();
        context.read<CategoryProvider>().loadCategories();
        context.read<BudgetProvider>().loadBudgets();
        context.read<SavingsGoalProvider>().loadSavingsGoals();
      }
    } catch (e) {
      _showErrorSnackBar('Erreur lors de la restauration: $e');
    } finally {
      setState(() => _isRestoring = false);
    }
  }

  Future<void> _restoreLocalBackup(BackupInfo backup) async {
    try {
      setState(() => _isRestoring = true);
      await BackupService.restoreFromFile();
      _showSuccessSnackBar('Données restaurées avec succès');
      
      // Recharger les données
      context.read<TransactionProvider>().loadTransactions();
      context.read<CategoryProvider>().loadCategories();
      context.read<BudgetProvider>().loadBudgets();
      context.read<SavingsGoalProvider>().loadSavingsGoals();
    } catch (e) {
      _showErrorSnackBar('Erreur lors de la restauration: $e');
    } finally {
      setState(() => _isRestoring = false);
    }
  }

  Future<void> _exportData() async {
    setState(() => _isExporting = true);
    try {
      await BackupService.shareCSV();
      _showSuccessSnackBar('Données exportées avec succès');
    } catch (e) {
      _showErrorSnackBar('Erreur lors de l\'exportation: $e');
    } finally {
      setState(() => _isExporting = false);
    }
  }

  Future<void> _clearAllData() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirmer la suppression'),
        content: const Text(
          'Êtes-vous sûr de vouloir supprimer toutes vos données ? Cette action est irréversible.',
        ),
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
      setState(() => _isClearingData = true);
      try {
        await DatabaseService.instance.clearDatabase();
        _showSuccessSnackBar('Toutes les données ont été supprimées');
        
        // Recharger les données
        context.read<TransactionProvider>().loadTransactions();
        context.read<CategoryProvider>().loadCategories();
        context.read<BudgetProvider>().loadBudgets();
        context.read<SavingsGoalProvider>().loadSavingsGoals();
      } catch (e) {
        _showErrorSnackBar('Erreur lors de la suppression: $e');
      } finally {
        setState(() => _isClearingData = false);
      }
    }
  }

  void _showSuccessSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle, color: Colors.white),
            const SizedBox(width: 12),
            Text(
              message,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        backgroundColor: Colors.green,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.error, color: Colors.white),
            const SizedBox(width: 12),
            Text(
              message,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        backgroundColor: Colors.red,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        margin: const EdgeInsets.all(16),
      ),
    );
  }
}
