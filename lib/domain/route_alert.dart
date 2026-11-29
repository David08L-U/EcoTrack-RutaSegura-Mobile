/// Entidad inmutable de dominio que representa una alerta de impacto
/// o emergencia detectada en ruta por el acelerómetro.
class RouteAlert {
  /// Umbral oficial de aceleración crítica en m/s² (Módulo 4).
  static const double criticalThresholdMs2 = 15.0;

  /// Ejes válidos reportados por el sensor o simulación manual.
  static const Set<String> validAxes = {'X', 'Y', 'Z', 'SIM'};

  final int? _id;
  final double _magnitudeMs2;
  final String _axis;
  final DateTime _timestamp;
  final bool _isSimulated;

  RouteAlert({
    int? id,
    required double magnitudeMs2,
    required String axis,
    DateTime? timestamp,
    bool isSimulated = false,
  })  : assert(
          magnitudeMs2 >= 0,
          'La magnitud de aceleración no puede ser negativa.',
        ),
        assert(
          validAxes.contains(axis.trim().toUpperCase()),
          'El eje debe ser X, Y, Z o SIM.',
        ),
        _id = id,
        _magnitudeMs2 = magnitudeMs2,
        _axis = axis.trim().toUpperCase(),
        _timestamp = timestamp ?? DateTime.now(),
        _isSimulated = isSimulated;

  int? get id => _id;
  double get magnitudeMs2 => _magnitudeMs2;
  String get axis => _axis;
  DateTime get timestamp => _timestamp;
  bool get isSimulated => _isSimulated;

  /// Getter computado: indica si la lectura supera el umbral crítico de 15.0 m/s².
  bool get isCritical => _magnitudeMs2 > criticalThresholdMs2;

  /// Getter computado: nivel de severidad legible para la interfaz.
  String get severityLabel => isCritical ? 'Crítica' : 'Normal';

  /// Getter computado: resumen breve del evento de impacto.
  String get summary =>
      '${_isSimulated ? "[Simulación] " : ""}Eje $_axis: '
      '${_magnitudeMs2.toStringAsFixed(2)} m/s² ($severityLabel)';
}
