import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

/// BOC: Database Helper Class to initialize DB.
/// PURPOSE: To Setup Local DB Path , DB Name, and Version.
/// BY: Anurag Chauhan ON 18-04-2024
/// TASK ID: 148845
class DatabaseHelper {
  static final DatabaseHelper _databaseHelper = DatabaseHelper._createInstance();
  static Database? _database;
  //BOC: Increasing DB version (6 to 7) for functionality of calculated fields by Archit on 18-12-2025
  final int _version = 7;
  // EOC
  final String _databaseName = 'barcode_to_sheet.db';

  DatabaseHelper._createInstance();

  factory DatabaseHelper() {
    return _databaseHelper;
  }

  Future<Database?> get database async {
    _database ??= await initializeDatabase();
    return _database;
  }

  Future<Database?> initializeDatabase() async {
    String databasesPath = await getDatabasesPath();
    String path = join(databasesPath, _databaseName);

    if (path.isNotEmpty) {
      Database usersDatabase = await openDatabase(path, version: _version, onCreate: _createDb, onUpgrade: _upgradeDb);
      return usersDatabase;
    } else {
      return null;
    }
  }

  /// BOC: DB upgrade to version 7
  /// PURPOSE: To add three columns in the 'table_inventory_sheets_columns' namely
  /// 'calculation_rule' (to track what rule the user has selected),
  /// 'calculation_dep_column' (to store the column on calculated column depends),
  /// 'calculation_frequency_column' (to count the number of times calculated field is used for subscription/products purchases)
  /// BY: Archit Chauhan ON 18-12-2025
  _upgradeDb(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 7) {
      await db.execute('ALTER TABLE table_inventory_sheets_columns ADD COLUMN calculation_rule INTEGER DEFAULT 0');
      await db.execute('ALTER TABLE table_inventory_sheets_columns ADD COLUMN calculation_dep_column INTEGER DEFAULT 0');
      await db.execute('ALTER TABLE table_inventory_sheets_columns ADD COLUMN calculation_frequency_column INTEGER DEFAULT 0');
    }
  }
  ///EOC

  void _createDb(Database db, int newVersion) async {
    // Create table_sheets
    await db.execute('''
    CREATE TABLE table_sheets (
      _id INTEGER PRIMARY KEY,
      sheet_name TEXT,
      created_date TEXT,
      modified_date TEXT
    )
  ''');

    // Create table_sheet_columns
    await db.execute('''
    CREATE TABLE table_sheet_columns (
      _id INTEGER PRIMARY KEY,
      sheet_id INTEGER,
      column_name TEXT,
      created_date TEXT,
      modified_date TEXT
    )
  ''');

    // Create table_sheet_columns_values
    await db.execute('''
    CREATE TABLE table_sheet_columns_values (
      _id INTEGER PRIMARY KEY,
      sheet_id INTEGER,
      column_id INTEGER,
      form_id INTEGER,
      column_value TEXT,
      created_date TEXT,
      modified_date TEXT
    )
  ''');

    // Create table_inventory_sheets
    await db.execute('''
    CREATE TABLE table_inventory_sheets (
      _id INTEGER PRIMARY KEY,
      sheet_name TEXT,
      created_date TEXT,
      modified_date TEXT,
      google_sheet_id TEXT
    )
  ''');

    // Create table_inventory_sheets_columns_type
    await db.execute('''
    CREATE TABLE table_inventory_sheets_columns_type (
      _id INTEGER PRIMARY KEY,
      column_id INTEGER,
      column_value TEXT,
      isDefault INTEGER,
      update_flag INTEGER,
      created_date TEXT,
      modified_date TEXT
    )
  ''');

    // Create table_inventory_sheets_columns
    // BOC: Added three columns for db migration (version 7), By Archit on 18-12-2025
    await db.execute('''
    CREATE TABLE table_inventory_sheets_columns (
      _id INTEGER PRIMARY KEY,
      sheet_id INTEGER,
      column_name TEXT,
      column_type TEXT,
      is_scannable TEXT,
      is_unique TEXT,
      calculation_rule INTEGER DEFAULT 0,
      calculation_dep_column INTEGER DEFAULT 0,
      calculation_frequency_column INTEGER DEFAULT 0,
      created_date TEXT,
      modified_date TEXT
    )
  ''');
    // EOC: Added three columns for db migration (version 7), By Archit on 18-12-2025

    // Create table_enterprise_logged_in
    await db.execute('''
    CREATE TABLE table_enterprise_logged_in (
      _id INTEGER PRIMARY KEY,
      enterprise_name TEXT,
      enterprise_id TEXT,
      email_id TEXT,
      created_date TEXT,
      modified_date TEXT
    )
  ''');

    // Create table_inventory_sheets_offline_rows
    await db.execute('''
    CREATE TABLE table_inventory_sheets_offline_rows (
      _id INTEGER PRIMARY KEY,
      google_sheet_id TEXT,
      sheet_id INTEGER,
      row_id INTEGER,
      row_data TEXT
    )
  ''');
  }
}

/// EOC
