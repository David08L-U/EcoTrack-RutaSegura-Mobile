import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

/// Gestor singleton de la base de datos local SQLite (Offline-First).
class AppDatabase {
  static const String _databaseName = 'ecotrack_rutasegura.db';
  static const int _databaseVersion = 1;

  static const String tableDeliveryReports = 'delivery_reports';
  static const String tableRouteAlerts = 'route_alerts';

  AppDatabase._internal();
  static final AppDatabase instance = AppDatabase._internal();

  Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final databasesPath = await getDatabasesPath();
    final dbPath = join(databasesPath, _databaseName);

    return openDatabase(
      dbPath,
      version: _databaseVersion,
      onCreate: _onCreate,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE $tableDeliveryReports (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        tracking_code TEXT NOT NULL UNIQUE,
        destination TEXT NOT NULL,
        cargo_weight_kg REAL NOT NULL,
        eco_zone TEXT NOT NULL,
        is_synced INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE $tableRouteAlerts (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        magnitude_ms2 REAL NOT NULL,
        axis TEXT NOT NULL,
        timestamp TEXT NOT NULL,
        is_simulated INTEGER NOT NULL DEFAULT 0
      )
    ''');
  }

  Future<void> close() async {
    if (_database != null) {
      await _database!.close();
      _database = null;
    }
  }
}
