/// Entidad inmutable de dominio que representa un reporte o pedido
/// de distribución ecológica registrado en campo.
class DeliveryReport {
  /// Expresión regular oficial para códigos de seguimiento (ej. ECO-1024, RUT-0042).
  static final RegExp trackingCodePattern = RegExp(r'^[A-Z]{3}-\d{4}$');

  final int? _id;
  final String _trackingCode;
  final String _destination;
  final double _cargoWeightKg;
  final String _ecoZone;
  final bool _isSynced;
  final DateTime _createdAt;

  DeliveryReport({
    int? id,
    required String trackingCode,
    required String destination,
    required double cargoWeightKg,
    required String ecoZone,
    bool isSynced = false,
    DateTime? createdAt,
  })  : assert(
          trackingCodePattern.hasMatch(trackingCode.trim()),
          'El código de seguimiento debe cumplir el formato AAA-0000 (ej. ECO-1024).',
        ),
        assert(
          destination.trim().isNotEmpty,
          'El destino no puede estar vacío.',
        ),
        assert(
          cargoWeightKg > 0 && cargoWeightKg <= 5000,
          'El peso de la carga debe ser mayor a 0 kg y máximo 5000 kg.',
        ),
        assert(
          ecoZone.trim().isNotEmpty,
          'La zona ecológica no puede estar vacía.',
        ),
        _id = id,
        _trackingCode = trackingCode.trim(),
        _destination = destination.trim(),
        _cargoWeightKg = cargoWeightKg,
        _ecoZone = ecoZone.trim(),
        _isSynced = isSynced,
        _createdAt = createdAt ?? DateTime.now();

  int? get id => _id;
  String get trackingCode => _trackingCode;
  String get destination => _destination;
  double get cargoWeightKg => _cargoWeightKg;
  String get ecoZone => _ecoZone;
  bool get isSynced => _isSynced;
  DateTime get createdAt => _createdAt;

  /// Getter computado: ahorro estimado de CO2 (kg) frente a transporte convencional.
  double get estimatedCo2SavedKg =>
      double.parse((_cargoWeightKg * 0.24).toStringAsFixed(2));

  /// Getter computado: indica si la carga requiere manejo especial (>= 100 kg).
  bool get isHeavyLoad => _cargoWeightKg >= 100.0;

  /// Getter computado: etiqueta legible del estado de sincronización Offline-First.
  String get syncStatusLabel => _isSynced ? 'Sincronizado' : 'Pendiente (Offline)';

  /// Crea una copia inmutable con campos actualizados.
  DeliveryReport copyWith({
    int? id,
    String? trackingCode,
    String? destination,
    double? cargoWeightKg,
    String? ecoZone,
    bool? isSynced,
    DateTime? createdAt,
  }) {
    return DeliveryReport(
      id: id ?? _id,
      trackingCode: trackingCode ?? _trackingCode,
      destination: destination ?? _destination,
      cargoWeightKg: cargoWeightKg ?? _cargoWeightKg,
      ecoZone: ecoZone ?? _ecoZone,
      isSynced: isSynced ?? _isSynced,
      createdAt: createdAt ?? _createdAt,
    );
  }
}
