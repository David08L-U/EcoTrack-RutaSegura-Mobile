import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:workmanager/workmanager.dart';

import '../local/delivery_report_dao.dart';
import '../remote/delivery_remote_datasource.dart';
import 'local_notification_service.dart';

/// Punto de entrada obligatorio en un Isolate separado para tareas de WorkManager.
@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((taskName, inputData) async {
    WidgetsFlutterBinding.ensureInitialized();

    final remoteDataSource = DeliveryRemoteDataSource();
    try {
      if (taskName == BackgroundSyncService.syncTaskName ||
          taskName == BackgroundSyncService.immediateSyncTaskName ||
          taskName == Workmanager.iOSBackgroundTask) {
        final dao = DeliveryReportDao();
        final pendingReports = await dao.getPendingSync();
        final jwtToken =
            inputData?['jwtToken'] as String? ??
            BackgroundSyncService.defaultBackgroundJwtToken;

        int syncedCount = 0;
        for (final report in pendingReports) {
          final synced = await remoteDataSource.syncReport(
            report,
            jwtToken: jwtToken,
          );
          if (synced && report.id != null) {
            await dao.markAsSynced(report.id!);
            syncedCount++;
          }
        }

        if (syncedCount > 0) {
          await LocalNotificationService.instance.showBackgroundSyncNotification(
            syncedCount: syncedCount,
          );
        }
      }

      return true;
    } catch (_) {
      return false;
    } finally {
      remoteDataSource.dispose();
    }
  });
}

/// Servicio encargado de inicializar y programar tareas periódicas y puntuales
/// en segundo plano con `workmanager`.
class BackgroundSyncService {
  static const String syncTaskUniqueName = 'ecotrack_periodic_sync_unique';
  static const String syncTaskName = 'ecotrack_periodic_sync_task';

  static const String immediateSyncUniqueName = 'ecotrack_immediate_sync_unique';
  static const String immediateSyncTaskName = 'ecotrack_immediate_sync_task';

  static const String defaultBackgroundJwtToken =
      'ecotrack-ruta-segura-jwt-token';

  static bool get _isMobilePlatform =>
      !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  /// Inicializa WorkManager con [callbackDispatcher] y registra la tarea
  /// periódica de sincronización Offline-First (cada 15 minutos con red).
  static Future<void> initializeAndSchedule() async {
    if (!_isMobilePlatform) return;

    try {
      await Workmanager().initialize(callbackDispatcher);
      await Workmanager().registerPeriodicTask(
        syncTaskUniqueName,
        syncTaskName,
        frequency: const Duration(minutes: 15),
        existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
        constraints: Constraints(networkType: NetworkType.connected),
        inputData: const {'jwtToken': defaultBackgroundJwtToken},
      );
    } catch (_) {
      // Mantiene estable el arranque en entornos donde WorkManager no esté disponible.
    }
  }

  /// Programa una sincronización única en segundo plano cuando se registra
  /// una entrega local pendiente de envío.
  static Future<void> scheduleImmediateSync() async {
    if (!_isMobilePlatform) return;

    try {
      await Workmanager().registerOneOffTask(
        immediateSyncUniqueName,
        immediateSyncTaskName,
        existingWorkPolicy: ExistingWorkPolicy.replace,
        constraints: Constraints(networkType: NetworkType.connected),
        inputData: const {'jwtToken': defaultBackgroundJwtToken},
      );
    } catch (_) {
      // Evita interrumpir el registro local si falla el encolado en segundo plano.
    }
  }
}
