import 'package:sqflite/sqflite.dart';

import '../models/delivery_report_model.dart';
import 'app_database.dart';

/// DAO para persistencia local de reportes de entrega en SQLite.
///
/// Todas las consultas seleccionan columnas explícitas y utilizan parámetros
/// posicionales (`whereArgs`) para prevenir ataques de Inyección SQL.
class DeliveryReportDao {
  static const List<String> _columns = [
    'id',
    'tracking_code',
    'destination',
    'cargo_weight_kg',
    'eco_zone',
    'is_synced',
    'created_at',
  ];

  final AppDatabase _appDatabase;

  DeliveryReportDao({AppDatabase? appDatabase})
      : _appDatabase = appDatabase ?? AppDatabase.instance;

  Future<int> insert(DeliveryReportModel report) async {
    final db = await _appDatabase.database;
    return db.insert(
      AppDatabase.tableDeliveryReports,
      report.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<DeliveryReportModel>> getAll() async {
    final db = await _appDatabase.database;
    final rows = await db.query(
      AppDatabase.tableDeliveryReports,
      columns: _columns,
      orderBy: 'created_at DESC',
    );
    return rows.map(DeliveryReportModel.fromMap).toList();
  }

  Future<DeliveryReportModel?> getByTrackingCode(String trackingCode) async {
    final db = await _appDatabase.database;
    final rows = await db.query(
      AppDatabase.tableDeliveryReports,
      columns: _columns,
      where: 'tracking_code = ?',
      whereArgs: [trackingCode.trim()],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return DeliveryReportModel.fromMap(rows.first);
  }

  Future<List<DeliveryReportModel>> getByEcoZone(String ecoZone) async {
    final db = await _appDatabase.database;
    final rows = await db.query(
      AppDatabase.tableDeliveryReports,
      columns: _columns,
      where: 'eco_zone = ?',
      whereArgs: [ecoZone.trim()],
      orderBy: 'created_at DESC',
    );
    return rows.map(DeliveryReportModel.fromMap).toList();
  }

  Future<List<DeliveryReportModel>> getPendingSync() async {
    final db = await _appDatabase.database;
    final rows = await db.query(
      AppDatabase.tableDeliveryReports,
      columns: _columns,
      where: 'is_synced = ?',
      whereArgs: [0],
      orderBy: 'created_at ASC',
    );
    return rows.map(DeliveryReportModel.fromMap).toList();
  }

  Future<int> markAsSynced(int id) async {
    final db = await _appDatabase.database;
    return db.update(
      AppDatabase.tableDeliveryReports,
      {'is_synced': 1},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> deleteById(int id) async {
    final db = await _appDatabase.database;
    return db.delete(
      AppDatabase.tableDeliveryReports,
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
