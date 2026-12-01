import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:sensors_plus/sensors_plus.dart';

import '../../data/local/route_alert_dao.dart';
import '../../data/models/route_alert_model.dart';
import '../../data/services/alert_audio_service.dart';
import '../../data/services/local_notification_service.dart';
import '../../domain/route_alert.dart';

/// Controlador de estado para el monitoreo del acelerómetro y la Alerta de Impacto.
///
/// Evalúa las lecturas de `sensors_plus` contra el umbral crítico de 15.0 m/s²
/// ([RouteAlert.criticalThresholdMs2]), persiste las alertas en SQLite
/// ([RouteAlertDao]), reproduce el audio local ([AlertAudioService]) y envía
/// notificaciones de alta prioridad ([LocalNotificationService]).
class ImpactAlertController extends ChangeNotifier {
  static const Duration defaultAlertCooldown = Duration(seconds: 3);
  static const Duration _uiThrottleInterval = Duration(milliseconds: 200);

  final RouteAlertDao _alertDao;
  final AlertAudioService _audioService;
  final LocalNotificationService _notificationService;
  final bool _ownsAudioService;
  final Duration _cooldownDuration;

  double _currentMagnitudeMs2 = 0.0;
  String _currentAxis = 'Z';
  bool _isMonitoring = false;
  bool _isImpactActive = false;
  bool _isDisposed = false;
  String? _sensorStatusMessage;
  RouteAlert? _latestCriticalAlert;
  List<RouteAlert> _alerts = const [];
  DateTime? _lastAlertTriggeredAt;
  DateTime? _lastUiUpdateAt;

  ImpactAlertController({
    RouteAlertDao? alertDao,
    AlertAudioService? audioService,
    LocalNotificationService? notificationService,
    Duration alertCooldown = defaultAlertCooldown,
  })  : _alertDao = alertDao ?? RouteAlertDao(),
        _audioService = audioService ?? AlertAudioService(),
        _notificationService =
            notificationService ?? LocalNotificationService.instance,
        _ownsAudioService = audioService == null,
        _cooldownDuration = alertCooldown {
    _audioService.setOnPlaybackChanged(_safeNotifyListeners);
  }

  double get currentMagnitudeMs2 => _currentMagnitudeMs2;
  String get currentAxis => _currentAxis;
  bool get isMonitoring => _isMonitoring;
  bool get isImpactActive => _isImpactActive;
  bool get isPlayingAudio => _audioService.isPlaying;
  String? get sensorStatusMessage => _sensorStatusMessage;
  RouteAlert? get latestCriticalAlert => _latestCriticalAlert;
  List<RouteAlert> get alerts => List<RouteAlert>.unmodifiable(_alerts);

  int get criticalAlertsCount =>
      _alerts.where((alert) => alert.isCritical).length;

  /// Carga el historial de alertas de impacto almacenado en SQLite.
  Future<void> loadAlerts() async {
    try {
      final stored = await _alertDao.getAll();
      _alerts = stored;
      _safeNotifyListeners();
    } catch (_) {
      // Mantiene lista vacía en entornos donde SQLite no esté disponible.
    }
  }

  void setMonitoringActive(bool active) {
    if (_isMonitoring == active) return;
    _isMonitoring = active;
    if (active) {
      _sensorStatusMessage = null;
    }
    _safeNotifyListeners();
  }

  void reportSensorUnavailable(String message) {
    _isMonitoring = false;
    _sensorStatusMessage = message;
    _safeNotifyListeners();
  }

  /// Procesa cada lectura del acelerómetro proveniente de `sensors_plus`.
  /// Si la aceleración en cualquiera de los ejes (X, Y, Z) supera 15.0 m/s²,
  /// dispara la Alerta de Impacto.
  void handleAccelerometerEvent(AccelerometerEvent event) {
    if (_isDisposed) return;

    final (axis, peakAxisAcceleration) = _resolvePeakAxisReading(
      event.x,
      event.y,
      event.z,
    );
    final now = DateTime.now();

    _currentMagnitudeMs2 = peakAxisAcceleration;
    _currentAxis = axis;
    _isMonitoring = true;
    _sensorStatusMessage = null;

    final exceedsThreshold =
        event.x.abs() > RouteAlert.criticalThresholdMs2 ||
        event.y.abs() > RouteAlert.criticalThresholdMs2 ||
        event.z.abs() > RouteAlert.criticalThresholdMs2;

    if (exceedsThreshold) {
      final inCooldown =
          _lastAlertTriggeredAt != null &&
          now.difference(_lastAlertTriggeredAt!) < _cooldownDuration;

      if (!inCooldown) {
        _lastAlertTriggeredAt = now;
        _lastUiUpdateAt = now;
        unawaited(
          _triggerImpactAlert(
            magnitudeMs2: peakAxisAcceleration,
            axis: axis,
            isSimulated: false,
          ),
        );
        return;
      }
    }

    final shouldRefreshUi =
        _lastUiUpdateAt == null ||
        now.difference(_lastUiUpdateAt!) >= _uiThrottleInterval;
    if (shouldRefreshUi) {
      _lastUiUpdateAt = now;
      _safeNotifyListeners();
    }
  }

  /// Permite simular un impacto superior a 15.0 m/s² (útil en emuladores o pruebas).
  Future<void> simulateImpact({double magnitudeMs2 = 18.5}) async {
    if (_isDisposed) return;
    _currentMagnitudeMs2 = magnitudeMs2;
    _currentAxis = 'SIM';
    await _triggerImpactAlert(
      magnitudeMs2: magnitudeMs2,
      axis: 'SIM',
      isSimulated: true,
    );
  }

  /// Detiene el sonido y descarta el banner de alerta activa.
  Future<void> dismissImpactAlert() async {
    if (_isDisposed) return;
    await _audioService.stop();
    _isImpactActive = false;
    _safeNotifyListeners();
  }

  Future<void> _triggerImpactAlert({
    required double magnitudeMs2,
    required String axis,
    required bool isSimulated,
  }) async {
    final alertModel = RouteAlertModel(
      magnitudeMs2: magnitudeMs2,
      axis: axis,
      isSimulated: isSimulated,
    );

    _isImpactActive = true;
    _latestCriticalAlert = alertModel;
    _alerts = [alertModel, ..._alerts];
    _safeNotifyListeners();

    try {
      await _alertDao.insert(alertModel);
    } catch (_) {
      // Mantiene la alerta en memoria si SQLite no está disponible.
    }

    await _audioService.playImpactAlert();
    await _notificationService.showImpactAlertNotification(alertModel);
  }

  (String, double) _resolvePeakAxisReading(double x, double y, double z) {
    final absX = x.abs();
    final absY = y.abs();
    final absZ = z.abs();
    if (absX >= absY && absX >= absZ) return ('X', absX);
    if (absY >= absX && absY >= absZ) return ('Y', absY);
    return ('Z', absZ);
  }

  void _safeNotifyListeners() {
    if (!_isDisposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    _audioService.setOnPlaybackChanged(null);
    if (_ownsAudioService) {
      unawaited(_audioService.dispose());
    }
    super.dispose();
  }
}
