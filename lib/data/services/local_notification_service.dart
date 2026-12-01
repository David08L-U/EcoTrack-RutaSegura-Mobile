import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../../domain/delivery_report.dart';
import '../../domain/route_alert.dart';

/// Servicio de notificaciones locales de alta prioridad con
/// `flutter_local_notifications`.
class LocalNotificationService {
  static const String impactChannelId = 'ecotrack_impact_alerts';
  static const String impactChannelName = 'Alertas de Impacto';
  static const String impactChannelDescription =
      'Notificaciones críticas cuando el acelerómetro supera 15.0 m/s².';

  static const String deliveryChannelId = 'ecotrack_delivery_confirmations';
  static const String deliveryChannelName = 'Confirmaciones de Envío';
  static const String deliveryChannelDescription =
      'Notificaciones de alta prioridad al confirmar un envío en campo.';

  static const String syncChannelId = 'ecotrack_background_sync';
  static const String syncChannelName = 'Sincronización en segundo plano';
  static const String syncChannelDescription =
      'Avisos de sincronización Offline-First ejecutada por WorkManager.';

  static final LocalNotificationService instance = LocalNotificationService();

  final FlutterLocalNotificationsPlugin _plugin;
  bool _isInitialized = false;

  LocalNotificationService({FlutterLocalNotificationsPlugin? plugin})
      : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  bool get isInitialized => _isInitialized;

  /// Inicializa el plugin de notificaciones, crea los canales de Android
  /// y solicita permiso de notificaciones en Android 13+.
  Future<void> initialize() async {
    if (_isInitialized || kIsWeb) return;

    try {
      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      const darwinInit = DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      );
      const linuxInit = LinuxInitializationSettings(
        defaultActionName: 'Abrir alerta',
      );
      const settings = InitializationSettings(
        android: androidInit,
        iOS: darwinInit,
        macOS: darwinInit,
        linux: linuxInit,
      );

      await _plugin.initialize(settings: settings);

      final androidPlugin = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();

      if (androidPlugin != null) {
        await androidPlugin.createNotificationChannel(
          const AndroidNotificationChannel(
            impactChannelId,
            impactChannelName,
            description: impactChannelDescription,
            importance: Importance.max,
            playSound: true,
            enableVibration: true,
          ),
        );
        await androidPlugin.createNotificationChannel(
          const AndroidNotificationChannel(
            deliveryChannelId,
            deliveryChannelName,
            description: deliveryChannelDescription,
            importance: Importance.max,
            playSound: true,
            enableVibration: true,
          ),
        );
        await androidPlugin.createNotificationChannel(
          const AndroidNotificationChannel(
            syncChannelId,
            syncChannelName,
            description: syncChannelDescription,
            importance: Importance.high,
          ),
        );
        await androidPlugin.requestNotificationsPermission();
      }

      _isInitialized = true;
    } catch (_) {
      // Ignora fallos de canal en entornos sin soporte de notificaciones.
    }
  }

  /// Dispara una notificación local de alta prioridad al detectarse un impacto.
  Future<void> showImpactAlertNotification(RouteAlert alert) async {
    if (kIsWeb) return;

    try {
      if (!_isInitialized) {
        await initialize();
      }

      final androidDetails = AndroidNotificationDetails(
        impactChannelId,
        impactChannelName,
        channelDescription: impactChannelDescription,
        importance: Importance.max,
        priority: Priority.high,
        category: AndroidNotificationCategory.alarm,
        playSound: true,
        enableVibration: true,
        ticker: 'Alerta de impacto EcoTrack',
      );

      const darwinDetails = DarwinNotificationDetails(
        presentAlert: true,
        presentBanner: true,
        presentList: true,
        presentSound: true,
        interruptionLevel: InterruptionLevel.timeSensitive,
      );

      final notificationDetails = NotificationDetails(
        android: androidDetails,
        iOS: darwinDetails,
        macOS: darwinDetails,
      );

      final notificationId =
          alert.timestamp.millisecondsSinceEpoch.remainder(100000);

      await _plugin.show(
        id: notificationId,
        title: '¡Alerta de Impacto Detectada!',
        body:
            '${alert.summary}. Superó el umbral de '
            '${RouteAlert.criticalThresholdMs2.toStringAsFixed(1)} m/s².',
        notificationDetails: notificationDetails,
        payload: 'impact_alert:${alert.axis}:${alert.magnitudeMs2}',
      );
    } catch (_) {
      // Mantiene la operación segura si el plugin no está disponible.
    }
  }

  /// Dispara una notificación local de alta prioridad (Importance.max) al
  /// confirmar el registro de un envío en campo.
  Future<void> showDeliveryConfirmedNotification(DeliveryReport report) async {
    if (kIsWeb) return;

    try {
      if (!_isInitialized) {
        await initialize();
      }

      const androidDetails = AndroidNotificationDetails(
        deliveryChannelId,
        deliveryChannelName,
        channelDescription: deliveryChannelDescription,
        importance: Importance.max,
        priority: Priority.high,
        playSound: true,
        enableVibration: true,
        ticker: 'Envío confirmado EcoTrack',
      );

      const darwinDetails = DarwinNotificationDetails(
        presentAlert: true,
        presentBanner: true,
        presentList: true,
        presentSound: true,
      );

      final notificationId =
          report.createdAt.millisecondsSinceEpoch.remainder(100000);

      await _plugin.show(
        id: notificationId,
        title: 'Envío confirmado · ${report.trackingCode}',
        body:
            'Destino: ${report.destination} (${report.cargoWeightKg.toStringAsFixed(1)} kg, Zona ${report.ecoZone}).',
        notificationDetails: const NotificationDetails(
          android: androidDetails,
          iOS: darwinDetails,
          macOS: darwinDetails,
        ),
        payload: 'delivery_confirmed:${report.trackingCode}',
      );
    } catch (_) {
      // Mantiene la operación segura si el plugin no está disponible.
    }
  }

  /// Envía una notificación informativa al completar sincronización en segundo plano.
  Future<void> showBackgroundSyncNotification({
    required int syncedCount,
  }) async {
    if (kIsWeb || syncedCount <= 0) return;

    try {
      if (!_isInitialized) {
        await initialize();
      }

      const androidDetails = AndroidNotificationDetails(
        syncChannelId,
        syncChannelName,
        channelDescription: syncChannelDescription,
        importance: Importance.high,
        priority: Priority.high,
      );

      const darwinDetails = DarwinNotificationDetails(
        presentAlert: true,
        presentBanner: true,
        presentSound: true,
      );

      await _plugin.show(
        id: 2001,
        title: 'EcoTrack · Sincronización completada',
        body:
            'Se sincronizaron $syncedCount entregas pendientes en segundo plano.',
        notificationDetails: const NotificationDetails(
          android: androidDetails,
          iOS: darwinDetails,
          macOS: darwinDetails,
        ),
        payload: 'background_sync:$syncedCount',
      );
    } catch (_) {
      // Ignora en plataformas o tests sin implementación nativa.
    }
  }
}
