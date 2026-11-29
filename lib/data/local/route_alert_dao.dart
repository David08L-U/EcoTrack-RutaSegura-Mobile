import 'package:sqflite/sqflite.dart';

import '../../domain/route_alert.dart';
import '../models/route_alert_model.dart';
import 'app_database.dart';

/// DAO para persistencia local de alertas de impacto/emergencia en SQLite.
///
/// Todas las consultas seleccionan columnas explícitas y utilizan parámetros
/// posicionales (`whereArgs`) para prevenir ataques de Inyección SQL.
class RouteAlertDao {
  static const List<String> _columns = [
    'id',
    'magnitude_ms2',
    'axis',
    'timestamp',
    'is_simulated',
  ];

  final AppDatabase _appDatabase;

  RouteAlertDao({AppDatabase? appDatabase})
      : _appDatabase = appDatabase ?? AppDatabase.instance;

  Future<int> insert(RouteAlertModel alert) async {
    final db = await _appDatabase.database;
    return db.insert(
      AppDatabase.tableRouteAlerts,
      alert.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<RouteAlertModel>> getAll() async {
    final db = await _appDatabase.database;
    final rows = await db.query(
      AppDatabase.tableRouteAlerts,
      columns: _columns,
      orderBy: 'timestamp DESC',
    );
    return rows.map(RouteAlertModel.fromMap).toList();
  }

  Future<List<RouteAlertModel>> getCriticalAlerts() async {
    final db = await _appDatabase.database;
    final rows = await db.query(
      AppDatabase.tableRouteAlerts,
      columns: _columns,
      where: 'magnitude_ms2 > ?',
      whereArgs: [RouteAlert.criticalThresholdMs2],
      orderBy: 'timestamp DESC',
    );
    return rows.map(RouteAlertModel.fromMap).toList();
  }

  Future<int> deleteById(int id) async {
    final db = await _appDatabase.database;
    return db.delete(
      AppDatabase.tableRouteAlerts,
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
