import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../../models/scan_history.dart';
import '../utils/constants.dart';

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  factory DatabaseHelper() => _instance;
  DatabaseHelper._internal();

  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, AppConstants.dbName);

    return openDatabase(
      path,
      version: AppConstants.dbVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE ${AppConstants.tableName} (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        content TEXT NOT NULL,
        type TEXT NOT NULL,
        scanned_at TEXT NOT NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_${AppConstants.tableName}_scanned_at '
      'ON ${AppConstants.tableName} (scanned_at DESC)',
    );
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_${AppConstants.tableName}_scanned_at '
        'ON ${AppConstants.tableName} (scanned_at DESC)',
      );
    }
  }

  Future<int> insertScan(ScanHistory scan) async {
    final db = await database;
    return db.insert(
      AppConstants.tableName,
      scan.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<ScanHistory>> getAllScans({int limit = 500}) async {
    final db = await database;
    final maps = await db.query(
      AppConstants.tableName,
      orderBy: 'scanned_at DESC',
      limit: limit,
    );
    return maps.map(ScanHistory.fromMap).toList();
  }

  Future<int> deleteScan(int id) async {
    final db = await database;
    return db.delete(
      AppConstants.tableName,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> deleteAllScans() async {
    final db = await database;
    return db.delete(AppConstants.tableName);
  }

  Future<void> close() async {
    final db = _database;
    if (db != null) {
      await db.close();
      _database = null;
    }
  }
}
