import '../../domain/delivery_report.dart';

/// Modelo de datos para [DeliveryReport] con serialización SQLite/JSON.
class DeliveryReportModel extends DeliveryReport {
  DeliveryReportModel({
    super.id,
    required super.trackingCode,
    required super.destination,
    required super.cargoWeightKg,
    required super.ecoZone,
    super.isSynced,
    super.createdAt,
  });

  /// Crea un [DeliveryReportModel] a partir de una entidad de dominio.
  factory DeliveryReportModel.fromEntity(DeliveryReport entity) {
    return DeliveryReportModel(
      id: entity.id,
      trackingCode: entity.trackingCode,
      destination: entity.destination,
      cargoWeightKg: entity.cargoWeightKg,
      ecoZone: entity.ecoZone,
      isSynced: entity.isSynced,
      createdAt: entity.createdAt,
    );
  }

  /// Deserializa un registro proveniente de SQLite (`Map<String, Object?>`).
  factory DeliveryReportModel.fromMap(Map<String, Object?> map) {
    return DeliveryReportModel(
      id: map['id'] as int?,
      trackingCode: map['tracking_code'] as String,
      destination: map['destination'] as String,
      cargoWeightKg: (map['cargo_weight_kg'] as num).toDouble(),
      ecoZone: map['eco_zone'] as String,
      isSynced: (map['is_synced'] as int) == 1,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }

  /// Serializa el modelo para inserción/actualización en SQLite.
  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'tracking_code': trackingCode,
      'destination': destination,
      'cargo_weight_kg': cargoWeightKg,
      'eco_zone': ecoZone,
      'is_synced': isSynced ? 1 : 0,
      'created_at': createdAt.toIso8601String(),
    };
  }
}
