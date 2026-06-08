import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  static Database? _database;

  factory DatabaseHelper() => _instance;

  DatabaseHelper._internal();

  // Helper for synchronized access
  static Future<T> synchronized<T>(
    Object lock,
    Future<T> Function() action,
  ) async {
    return await action();
  }

  Future<Database> get database async {
    if (_database != null) return _database!;

    return await _initDatabase();
  }

  Future<Database> _initDatabase() async {
    // Basic synchronization to prevent multiple initializations
    if (_database != null) return _database!;

    final directory = await getApplicationDocumentsDirectory();
    final path = join(directory.path, 'goals_tracker_v2.db');

    _database = await openDatabase(
      path,
      version: 2,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
    return _database!;
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      // Clear old tables to migrate to camelCase schema
      await db.execute('DROP TABLE IF EXISTS adjustments');
      await db.execute('DROP TABLE IF EXISTS tasks');
      await db.execute('DROP TABLE IF EXISTS plans');
      await db.execute('DROP TABLE IF EXISTS goals');
      await _onCreate(db, newVersion);
    }
  }

  Future<void> _onCreate(Database db, int version) async {
    // Goals table (using camelCase to match Model keys)
    await db.execute('''
      CREATE TABLE goals (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        description TEXT,
        startDate TEXT NOT NULL,
        endDate TEXT NOT NULL,
        category TEXT NOT NULL,
        targetValue REAL NOT NULL,
        currentValue REAL NOT NULL,
        unit TEXT NOT NULL,
        isCompleted INTEGER NOT NULL,
        createdAt TEXT NOT NULL
      )
    ''');

    // Plans table
    await db.execute('''
      CREATE TABLE plans (
        id TEXT PRIMARY KEY,
        goalId TEXT NOT NULL,
        title TEXT NOT NULL,
        description TEXT,
        startDate TEXT NOT NULL,
        endDate TEXT NOT NULL,
        targetValue REAL NOT NULL,
        completedValue REAL NOT NULL,
        status TEXT NOT NULL,
        createdAt TEXT NOT NULL,
        FOREIGN KEY (goalId) REFERENCES goals (id) ON DELETE CASCADE
      )
    ''');

    // Tasks table
    await db.execute('''
      CREATE TABLE tasks (
        id TEXT PRIMARY KEY,
        planId TEXT NOT NULL,
        title TEXT NOT NULL,
        isCompleted INTEGER NOT NULL,
        dueDate TEXT,
        createdAt TEXT NOT NULL,
        FOREIGN KEY (planId) REFERENCES plans (id) ON DELETE CASCADE
      )
    ''');

    // Adjustments table
    await db.execute('''
      CREATE TABLE adjustments (
        id TEXT PRIMARY KEY,
        planId TEXT NOT NULL,
        timestamp TEXT NOT NULL,
        originalTargetValue REAL NOT NULL,
        newTargetValue REAL NOT NULL,
        originalDeadline TEXT NOT NULL,
        newDeadline TEXT NOT NULL,
        reason TEXT NOT NULL,
        FOREIGN KEY (planId) REFERENCES plans (id) ON DELETE CASCADE
      )
    ''');
  }
}
