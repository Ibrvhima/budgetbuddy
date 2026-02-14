import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseService {
  static Database? _database;
  static const String _databaseName = 'budget_buddy.db';
  static const int _databaseVersion = 1;

  // Singleton pattern
  DatabaseService._privateConstructor();
  static final DatabaseService instance = DatabaseService._privateConstructor();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    String path = join(await getDatabasesPath(), _databaseName);
    
    return await openDatabase(
      path,
      version: _databaseVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    // Table des transactions
    await db.execute('''
      CREATE TABLE transactions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        amount REAL NOT NULL CHECK(amount >= 0),
        date DATETIME NOT NULL,
        category_id INTEGER NOT NULL,
        transaction_type TEXT NOT NULL CHECK(transaction_type IN ('income', 'expense')),
        payment_method TEXT,
        description TEXT,
        location TEXT,
        is_recurring BOOLEAN DEFAULT 0,
        recurring_pattern TEXT,
        next_occurrence DATETIME,
        created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
        updated_at DATETIME DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (category_id) REFERENCES categories(id) ON DELETE RESTRICT
      )
    ''');

    // Table des catégories
    await db.execute('''
      CREATE TABLE categories (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL UNIQUE,
        icon TEXT NOT NULL,
        color TEXT NOT NULL,
        category_type TEXT NOT NULL CHECK(category_type IN ('income', 'expense')),
        is_default BOOLEAN DEFAULT 1,
        is_active BOOLEAN DEFAULT 1,
        sort_order INTEGER DEFAULT 0,
        created_at DATETIME DEFAULT CURRENT_TIMESTAMP
      )
    ''');

    // Table des budgets
    await db.execute('''
      CREATE TABLE budgets (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        category_id INTEGER NOT NULL,
        amount_limit REAL NOT NULL CHECK(amount_limit >= 0),
        period_type TEXT NOT NULL CHECK(period_type IN ('daily', 'weekly', 'monthly', 'yearly')),
        start_date DATETIME NOT NULL,
        end_date DATETIME,
        current_spent REAL DEFAULT 0,
        is_active BOOLEAN DEFAULT 1,
        notifications_enabled BOOLEAN DEFAULT 1,
        notification_threshold REAL DEFAULT 80,
        created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
        updated_at DATETIME DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (category_id) REFERENCES categories(id) ON DELETE CASCADE
      )
    ''');

    // Table des objectifs d'épargne
    await db.execute('''
      CREATE TABLE savings_goals (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        target_amount REAL NOT NULL CHECK(target_amount > 0),
        current_amount REAL DEFAULT 0,
        target_date DATETIME,
        icon TEXT,
        color TEXT,
        is_completed BOOLEAN DEFAULT 0,
        created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
        updated_at DATETIME DEFAULT CURRENT_TIMESTAMP
      )
    ''');

    // Table des comptes bancaires
    await db.execute('''
      CREATE TABLE accounts (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        account_type TEXT CHECK(account_type IN ('cash', 'bank', 'credit_card', 'savings', 'investment')),
        initial_balance REAL DEFAULT 0,
        current_balance REAL DEFAULT 0,
        currency TEXT DEFAULT 'GNF',
        is_active BOOLEAN DEFAULT 1,
        color TEXT,
        icon TEXT,
        created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
        updated_at DATETIME DEFAULT CURRENT_TIMESTAMP
      )
    ''');

    // Table de liaison transactions-comptes
    await db.execute('''
      CREATE TABLE transaction_accounts (
        transaction_id INTEGER NOT NULL,
        account_id INTEGER NOT NULL,
        amount REAL NOT NULL,
        PRIMARY KEY (transaction_id, account_id),
        FOREIGN KEY (transaction_id) REFERENCES transactions(id) ON DELETE CASCADE,
        FOREIGN KEY (account_id) REFERENCES accounts(id) ON DELETE CASCADE
      )
    ''');

    // Table des rapports générés
    await db.execute('''
      CREATE TABLE reports (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        report_type TEXT NOT NULL CHECK(report_type IN ('monthly', 'yearly', 'custom')),
        period_start DATETIME NOT NULL,
        period_end DATETIME NOT NULL,
        total_income REAL DEFAULT 0,
        total_expense REAL DEFAULT 0,
        net_balance REAL DEFAULT 0,
        report_data TEXT,
        generated_at DATETIME DEFAULT CURRENT_TIMESTAMP,
        is_favorite BOOLEAN DEFAULT 0
      )
    ''');

    // Table des paramètres utilisateur
    await db.execute('''
      CREATE TABLE user_settings (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        setting_key TEXT NOT NULL UNIQUE,
        setting_value TEXT,
        setting_type TEXT CHECK(setting_type IN ('string', 'integer', 'real', 'boolean', 'json')),
        category TEXT,
        description TEXT,
        created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
        updated_at DATETIME DEFAULT CURRENT_TIMESTAMP
      )
    ''');

    // Table d'audit des modifications
    await db.execute('''
      CREATE TABLE audit_log (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        table_name TEXT NOT NULL,
        record_id INTEGER NOT NULL,
        action TEXT NOT NULL CHECK(action IN ('INSERT', 'UPDATE', 'DELETE')),
        old_values TEXT,
        new_values TEXT,
        changed_at DATETIME DEFAULT CURRENT_TIMESTAMP,
        changed_by TEXT DEFAULT 'system'
      )
    ''');

    // Créer les index pour optimiser les performances
    await db.execute('CREATE INDEX idx_transactions_date ON transactions(date)');
    await db.execute('CREATE INDEX idx_transactions_category ON transactions(category_id)');
    await db.execute('CREATE INDEX idx_transactions_type ON transactions(transaction_type)');
    await db.execute('CREATE INDEX idx_budgets_category ON budgets(category_id)');
    await db.execute('CREATE INDEX idx_budgets_period ON budgets(period_type)');

    // Insérer les données initiales
    await _insertInitialData(db);
  }

  Future<void> _insertInitialData(Database db) async {
    // Insertion des catégories par défaut (Dépenses)
    await db.transaction((txn) async {
      await txn.rawInsert('''
        INSERT INTO categories (name, icon, color, category_type, sort_order) VALUES
        ('Alimentation', '🍔', '#FF6B6B', 'expense', 1),
        ('Transport', '🚗', '#4ECDC4', 'expense', 2),
        ('Logement', '🏠', '#45B7D1', 'expense', 3),
        ('Services', '💡', '#96CEB4', 'expense', 4),
        ('Shopping', '🛍️', '#FFEAA7', 'expense', 5),
        ('Loisirs', '🎬', '#DDA0DD', 'expense', 6),
        ('Santé', '🏥', '#F7DC6F', 'expense', 7),
        ('Éducation', '📚', '#BB8FCE', 'expense', 8),
        ('Autres dépenses', '📦', '#AAB7B8', 'expense', 9)
      ''');

      // Insertion des catégories par défaut (Revenus)
      await txn.rawInsert('''
        INSERT INTO categories (name, icon, color, category_type, sort_order) VALUES
        ('Salaire', '💰', '#2ECC71', 'income', 10),
        ('Freelance', '💼', '#3498DB', 'income', 11),
        ('Investissements', '📈', '#9B59B6', 'income', 12),
        ('Cadeaux', '🎁', '#E74C3C', 'income', 13),
        ('Remboursements', '↪️', '#F39C12', 'income', 14),
        ('Autres revenus', '📥', '#95A5A6', 'income', 15)
      ''');

      // Insertion des paramètres par défaut
      await txn.rawInsert('''
        INSERT INTO user_settings (setting_key, setting_value, setting_type, category) VALUES
        ('currency', 'GNF', 'string', 'general'),
        ('language', 'fr', 'string', 'general'),
        ('first_day_of_week', '1', 'integer', 'general'),
        ('theme', 'light', 'string', 'appearance'),
        ('default_transaction_type', 'expense', 'string', 'transactions'),
        ('backup_interval', '7', 'integer', 'backup'),
        ('notifications_enabled', '1', 'boolean', 'notifications'),
        ('biometric_auth', '0', 'boolean', 'security'),
        ('data_encryption', '0', 'boolean', 'security')
      ''');

      // Insertion d'un compte par défaut
      await txn.rawInsert('''
        INSERT INTO accounts (name, account_type, initial_balance, current_balance, currency, icon, color)
        VALUES ('Compte principal', 'cash', 0, 0, 'GNF', '💳', '#2ECC71')
      ''');
    });
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    // Gérer les migrations futures ici
  }

  // Méthodes utilitaires
  Future<int> insert(String table, Map<String, dynamic> data) async {
    final db = await database;
    data['created_at'] = DateTime.now().toIso8601String();
    data['updated_at'] = DateTime.now().toIso8601String();
    return await db.insert(table, data);
  }

  Future<List<Map<String, dynamic>>> query(String table, {
    bool? distinct,
    List<String>? columns,
    String? where,
    List<dynamic>? whereArgs,
    String? groupBy,
    String? having,
    String? orderBy,
    int? limit,
    int? offset,
  }) async {
    final db = await database;
    return await db.query(
      table,
      distinct: distinct,
      columns: columns,
      where: where,
      whereArgs: whereArgs,
      groupBy: groupBy,
      having: having,
      orderBy: orderBy,
      limit: limit,
      offset: offset,
    );
  }

  Future<int> update(String table, Map<String, dynamic> values, {
    String? where,
    List<dynamic>? whereArgs,
  }) async {
    final db = await database;
    values['updated_at'] = DateTime.now().toIso8601String();
    return await db.update(table, values, where: where, whereArgs: whereArgs);
  }

  Future<int> delete(String table, {
    String? where,
    List<dynamic>? whereArgs,
  }) async {
    final db = await database;
    return await db.delete(table, where: where, whereArgs: whereArgs);
  }

  Future<void> close() async {
    final db = _database;
    if (db != null) {
      await db.close();
      _database = null;
    }
  }

  // Méthode pour vider la base de données (pour les tests)
  Future<void> clearDatabase() async {
    final db = await database;
    await db.delete('transactions');
    await db.delete('budgets');
    await db.delete('savings_goals');
    await db.delete('transaction_accounts');
    await db.delete('reports');
    await db.delete('audit_log');
  }
}
