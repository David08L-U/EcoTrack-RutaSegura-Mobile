import '../../domain/route_alert.dart';

/// Modelo de datos para [RouteAlert] con serialización SQLite/JSON.
class RouteAlertModel extends RouteAlert {
  RouteAlertModel({
    super.id,
    required super.magnitudeMs2,
    required super.axis,
    super.timestamp,
    super.isSimulated,
  });

  /// Crea un [RouteAlertModel] a partir de una entidad de dominio.
  factory RouteAlertModel.fromEntity(RouteAlert entity) {
    return RouteAlertModel(
      id: entity.id,
      magnitudeMs2: entity.magnitudeMs2,
      axis: entity.axis,
      timestamp: entity.timestamp,
      isSimulated: entity.isSimulated,
    );
  }

  /// Deserializa un registro proveniente de SQLite (`Map<String, Object?>`).
  factory RouteAlertModel.fromMap(Map<String, Object?> map) {
    return RouteAlertModel(
      id: map['id'] as int?,
      magnitudeMs2: (map['magnitude_ms2'] as num).toDouble(),
      axis: map['axis'] as String,
      timestamp: DateTime.parse(map['timestamp'] as String),
      isSimulated: (map['is_simulated'] as int) == 1,
    );
  }

  /// Serializa el modelo para inserción/actualización en SQLite.
  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'magnitude_ms2': magnitudeMs2,
      'axis': axis,
      'timestamp': timestamp.toIso8601String(),
      'is_simulated': isSimulated ? 1 : 0,
    };
  }
}
