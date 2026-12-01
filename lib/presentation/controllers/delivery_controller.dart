import 'package:flutter/foundation.dart';

import '../../data/local/delivery_report_dao.dart';
import '../../data/models/delivery_report_model.dart';
import '../../data/remote/delivery_remote_datasource.dart';
import '../../data/services/local_notification_service.dart';
import '../../domain/delivery_report.dart';

/// Controlador de estado para el catálogo de entregas Offline-First.
///
/// Conecta la persistencia local SQLite ([DeliveryReportDao]) y la API REST
/// autenticada con JWT ([DeliveryRemoteDataSource]) con la vista mediante
/// [ChangeNotifier], manteniendo la lógica de negocio fuera de `build()`.
class DeliveryController extends ChangeNotifier {
  static const List<String> availableZones = [
    'Todas',
    'Centro',
    'Norte',
    'Sur',
    'Rural',
  ];

  static const String defaultJwtToken = 'ecotrack-ruta-segura-jwt-token';

  static final List<DeliveryReportModel> _seedReports = [
    DeliveryReportModel(
      trackingCode: 'ECO-1024',
      destination: 'Mercado central',
      cargoWeightKg: 45,
      ecoZone: 'Centro',
    ),
    DeliveryReportModel(
      trackingCode: 'RUT-0042',
      destination: 'Centro de acopio norte',
      cargoWeightKg: 120,
      ecoZone: 'Norte',
    ),
    DeliveryReportModel(
      trackingCode: 'ECO-1025',
      destination: 'Huerto comunitario',
      cargoWeightKg: 28,
      ecoZone: 'Sur',
    ),
    DeliveryReportModel(
      trackingCode: 'RUT-0043',
      destination: 'Cooperativa del centro',
      cargoWeightKg: 80,
      ecoZone: 'Centro',
    ),
    DeliveryReportModel(
      trackingCode: 'ECO-1026',
      destination: 'Punto verde norte',
      cargoWeightKg: 60,
      ecoZone: 'Norte',
    ),
    DeliveryReportModel(
      trackingCode: 'RUT-0044',
      destination: 'Mercado del sur',
      cargoWeightKg: 35,
      ecoZone: 'Sur',
    ),
  ];

  final DeliveryReportDao _dao;
  DeliveryRemoteDataSource? _remoteDataSource;
  final bool _ownsRemoteDataSource;
  final LocalNotificationService _notificationService;
  final Future<void> Function()? _scheduleBackgroundSync;

  List<DeliveryReport> _reports;
  String _selectedZone = 'Todas';
  bool _isLoading = false;
  bool _isSyncing = false;
  bool _isDisposed = false;
  String? _statusMessage;
  String? _errorMessage;

  DeliveryController({
    DeliveryReportDao? dao,
    DeliveryRemoteDataSource? remoteDataSource,
    LocalNotificationService? notificationService,
    List<DeliveryReport>? initialReports,
    Future<void> Function()? onScheduleBackgroundSync,
  })  : _dao = dao ?? DeliveryReportDao(),
        _remoteDataSource = remoteDataSource,
        _ownsRemoteDataSource = remoteDataSource == null,
        _notificationService =
            notificationService ?? LocalNotificationService.instance,
        _scheduleBackgroundSync = onScheduleBackgroundSync,
        _reports = List<DeliveryReport>.from(initialReports ?? _seedReports);

  DeliveryRemoteDataSource _ensureRemoteDataSource() {
    return _remoteDataSource ??= DeliveryRemoteDataSource();
  }

  List<String> get zones => availableZones;
  String get selectedZone => _selectedZone;
  bool get isLoading => _isLoading;
  bool get isSyncing => _isSyncing;
  String? get statusMessage => _statusMessage;
  String? get errorMessage => _errorMessage;

  List<DeliveryReport> get reports => List<DeliveryReport>.unmodifiable(_reports);

  List<DeliveryReport> get visibleReports {
    if (_selectedZone == 'Todas') {
      return List<DeliveryReport>.unmodifiable(_reports);
    }
    return List<DeliveryReport>.unmodifiable(
      _reports.where((report) => report.ecoZone == _selectedZone),
    );
  }

  int get visibleCount => visibleReports.length;

  int get pendingSyncCount =>
      _reports.where((report) => !report.isSynced).length;

  double get totalCo2SavedKg {
    final total = _reports.fold<double>(
      0,
      (sum, report) => sum + report.estimatedCo2SavedKg,
    );
    return double.parse(total.toStringAsFixed(2));
  }

  /// Carga reportes almacenados localmente en SQLite (Offline-First).
  /// Si la base local está vacía en el primer inicio, inserta las entregas base.
  Future<void> loadReports() async {
    _isLoading = true;
    _errorMessage = null;
    _safeNotifyListeners();

    try {
      var storedReports = await _dao.getAll();
      if (storedReports.isEmpty) {
        for (final seed in _seedReports) {
          await _dao.insert(seed);
        }
        storedReports = await _dao.getAll();
      }
      if (storedReports.isNotEmpty) {
        _reports = storedReports;
      }
    } catch (_) {
      // Mantiene los reportes en memoria si SQLite no está disponible en el entorno.
    } finally {
      _isLoading = false;
      _safeNotifyListeners();
    }
  }

  /// Actualiza la zona seleccionada para filtrar el catálogo.
  void selectZone(String zone) {
    if (_selectedZone == zone || !availableZones.contains(zone)) return;
    _selectedZone = zone;
    _safeNotifyListeners();
  }

  /// Registra una nueva entrega en SQLite y actualiza el estado observable.
  Future<bool> registerReport({
    required String trackingCode,
    required String destination,
    required double cargoWeightKg,
    required String ecoZone,
  }) async {
    _errorMessage = null;
    _statusMessage = null;

    try {
      final model = DeliveryReportModel(
        trackingCode: trackingCode.trim().toUpperCase(),
        destination: destination.trim(),
        cargoWeightKg: cargoWeightKg,
        ecoZone: ecoZone.trim(),
        isSynced: false,
      );

      DeliveryReport savedReport = model;
      try {
        final insertedId = await _dao.insert(model);
        savedReport = model.copyWith(id: insertedId);
        final refreshed = await _dao.getAll();
        if (refreshed.isNotEmpty) {
          _reports = refreshed;
        } else {
          _upsertInMemory(savedReport);
        }
      } catch (_) {
        _upsertInMemory(savedReport);
      }

      _statusMessage =
          'Formulario válido. Entrega ${savedReport.trackingCode} guardada localmente (Offline-First).';
      _safeNotifyListeners();

      await _notificationService.showDeliveryConfirmedNotification(savedReport);

      final scheduleSync = _scheduleBackgroundSync;
      if (scheduleSync != null) {
        try {
          await scheduleSync();
        } catch (_) {
          // La programación en segundo plano es opcional fuera de móvil.
        }
      }
      return true;
    } catch (error) {
      _errorMessage = 'No se pudo registrar la entrega: $error';
      _safeNotifyListeners();
      return false;
    }
  }

  /// Sincroniza entregas pendientes con la API REST (JWT Bearer) y descarga
  /// reportes remotos para mantener actualizado el catálogo local SQLite.
  Future<void> syncWithRemote({String jwtToken = defaultJwtToken}) async {
    if (_isSyncing) return;

    _isSyncing = true;
    _errorMessage = null;
    _statusMessage = null;
    _safeNotifyListeners();

    try {
      int syncedCount = 0;

      List<DeliveryReportModel> pending;
      try {
        pending = await _dao.getPendingSync();
      } catch (_) {
        pending = _reports
            .where((report) => !report.isSynced)
            .map(DeliveryReportModel.fromEntity)
            .toList();
      }

      final remoteDataSource = _ensureRemoteDataSource();

      for (final report in pending) {
        final ok = await remoteDataSource.syncReport(
          report,
          jwtToken: jwtToken,
        );
        if (ok) {
          syncedCount++;
          if (report.id != null) {
            try {
              await _dao.markAsSynced(report.id!);
            } catch (_) {}
          }
          _upsertInMemory(report.copyWith(isSynced: true));
        }
      }

      final remoteReports = await remoteDataSource.fetchRemoteReports(
        jwtToken: jwtToken,
        limit: 4,
      );

      for (final remote in remoteReports) {
        try {
          await _dao.insert(remote);
        } catch (_) {
          _upsertInMemory(remote);
        }
      }

      try {
        final refreshed = await _dao.getAll();
        if (refreshed.isNotEmpty) {
          _reports = refreshed;
        }
      } catch (_) {}

      _statusMessage =
          'Sincronización completa: $syncedCount enviadas, ${remoteReports.length} remotas.';
    } catch (_) {
      _errorMessage =
          'Sin conexión al servidor. Tus entregas permanecen seguras en SQLite.';
    } finally {
      _isSyncing = false;
      _safeNotifyListeners();
    }
  }

  void clearMessages() {
    if (_statusMessage == null && _errorMessage == null) return;
    _statusMessage = null;
    _errorMessage = null;
    _safeNotifyListeners();
  }

  void _upsertInMemory(DeliveryReport report) {
    final index = _reports.indexWhere(
      (item) => item.trackingCode == report.trackingCode,
    );
    if (index >= 0) {
      _reports[index] = report;
    } else {
      _reports.insert(0, report);
    }
  }

  void _safeNotifyListeners() {
    if (!_isDisposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    if (_ownsRemoteDataSource) {
      _remoteDataSource?.dispose();
    }
    super.dispose();
  }
}
