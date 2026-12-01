import 'dart:async';

import 'package:flutter/material.dart';
import 'package:sensors_plus/sensors_plus.dart';

import '../../data/services/background_sync_service.dart';
import '../controllers/delivery_controller.dart';
import '../controllers/impact_alert_controller.dart';
import '../widgets/adaptive_filters.dart';
import '../widgets/catalog_card.dart';
import '../widgets/impact_monitor_card.dart';
import 'register_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({
    super.key,
    this.deliveryController,
    this.impactAlertController,
    this.accelerometerStream,
  });

  final DeliveryController? deliveryController;
  final ImpactAlertController? impactAlertController;
  final Stream<AccelerometerEvent>? accelerometerStream;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late final DeliveryController _deliveryController;
  late final bool _ownsDeliveryController;

  late final ImpactAlertController _impactController;
  late final bool _ownsImpactController;

  StreamSubscription<AccelerometerEvent>? _accelerometerSubscription;

  @override
  void initState() {
    super.initState();
    _ownsDeliveryController = widget.deliveryController == null;
    _deliveryController =
        widget.deliveryController ??
        DeliveryController(
          onScheduleBackgroundSync: BackgroundSyncService.scheduleImmediateSync,
        );

    _ownsImpactController = widget.impactAlertController == null;
    _impactController = widget.impactAlertController ?? ImpactAlertController();

    unawaited(_deliveryController.loadReports());
    unawaited(_impactController.loadAlerts());
    _startAccelerometerListener();
  }

  void _startAccelerometerListener() {
    runZonedGuarded(
      () {
        final stream =
            widget.accelerometerStream ?? accelerometerEventStream();
        _impactController.setMonitoringActive(true);
        _accelerometerSubscription = stream.listen(
          _impactController.handleAccelerometerEvent,
          onError: (Object _) {
            _impactController.reportSensorUnavailable(
              'Acelerómetro no disponible en este dispositivo. Usa la simulación.',
            );
          },
          cancelOnError: false,
        );
      },
      (Object _, StackTrace _) {
        _impactController.reportSensorUnavailable(
          'Acelerómetro no disponible en este dispositivo. Usa la simulación.',
        );
      },
    );
  }

  Future<void> _openRegisterPage() async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => RegisterPage(deliveryController: _deliveryController),
      ),
    );
  }

  Future<void> _handleRemoteSync() async {
    await _deliveryController.syncWithRemote();
    if (!mounted) return;
    final message =
        _deliveryController.errorMessage ?? _deliveryController.statusMessage;
    if (message != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
      _deliveryController.clearMessages();
    }
  }

  @override
  void dispose() {
    _accelerometerSubscription?.cancel();
    _accelerometerSubscription = null;
    if (_ownsImpactController) {
      _impactController.dispose();
    }
    if (_ownsDeliveryController) {
      _deliveryController.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverAppBar(
              actions: [
                ListenableBuilder(
                  listenable: _deliveryController,
                  builder: (context, _) {
                    return IconButton(
                      tooltip: 'Sincronizar entregas',
                      icon: _deliveryController.isSyncing
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.sync),
                      onPressed: _deliveryController.isSyncing
                          ? null
                          : _handleRemoteSync,
                    );
                  },
                ),
                IconButton(
                  tooltip: 'Registrar entrega',
                  icon: const Icon(Icons.add_circle_outline),
                  onPressed: _openRegisterPage,
                ),
              ],
              pinned: true,
              expandedHeight: 180,
              backgroundColor: colors.primaryContainer,
              flexibleSpace: FlexibleSpaceBar(
                title: const Text('EcoTrack'),
                background: ColoredBox(
                  color: colors.primaryContainer,
                  child: Align(
                    alignment: const Alignment(0.8, -0.4),
                    child: Icon(
                      Icons.eco_outlined,
                      size: 80,
                      color: colors.primary,
                    ),
                  ),
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ListenableBuilder(
                      listenable: _impactController,
                      builder: (context, _) {
                        final alert = _impactController.latestCriticalAlert;
                        if (!_impactController.isImpactActive ||
                            alert == null) {
                          return const SizedBox.shrink();
                        }
                        return ImpactAlertBanner(
                          alert: alert,
                          isPlayingAudio: _impactController.isPlayingAudio,
                          onDismiss: _impactController.dismissImpactAlert,
                        );
                      },
                    ),
                    Text(
                      'Entregas con propósito',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 8),
                    const Text('Ruta Segura · Distribución ecológica'),
                    const SizedBox(height: 8),
                    const Text(
                      'Persistencia SQLite Offline-First · Alerta de impacto activa.',
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'Explora por zona',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 12),
                    ListenableBuilder(
                      listenable: _deliveryController,
                      builder: (context, _) {
                        return AdaptiveFilters(
                          options: _deliveryController.zones,
                          selected: _deliveryController.selectedZone,
                          onSelected: _deliveryController.selectZone,
                        );
                      },
                    ),
                    const SizedBox(height: 24),
                    ListenableBuilder(
                      listenable: _deliveryController,
                      builder: (context, _) {
                        return Text(
                          'Catálogo · ${_deliveryController.visibleCount} entregas',
                          style: Theme.of(context).textTheme.titleLarge,
                        );
                      },
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
              sliver: SliverLayoutBuilder(
                builder: (context, constraints) {
                  final columns = (constraints.crossAxisExtent / 316)
                      .ceil()
                      .clamp(1, 100);
                  final width =
                      (constraints.crossAxisExtent - (columns - 1) * 16) /
                      columns;
                  // Conserva altura suficiente también con texto ampliado.
                  final height =
                      100 + 130 * MediaQuery.textScalerOf(context).scale(1);
                  return SliverToBoxAdapter(
                    child: ListenableBuilder(
                      listenable: _deliveryController,
                      builder: (context, _) {
                        final visibleReports =
                            _deliveryController.visibleReports;
                        return GridView.builder(
                          primary: false,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          padding: EdgeInsets.zero,
                          gridDelegate:
                              SliverGridDelegateWithMaxCrossAxisExtent(
                                maxCrossAxisExtent: 300,
                                mainAxisSpacing: 16,
                                crossAxisSpacing: 16,
                                childAspectRatio: width / height,
                              ),
                          itemCount: visibleReports.length,
                          itemBuilder: (context, index) =>
                              CatalogCard(report: visibleReports[index]),
                        );
                      },
                    ),
                  );
                },
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
              sliver: SliverToBoxAdapter(
                child: ListenableBuilder(
                  listenable: _impactController,
                  builder: (context, _) {
                    return ImpactMonitorCard(
                      currentMagnitudeMs2:
                          _impactController.currentMagnitudeMs2,
                      currentAxis: _impactController.currentAxis,
                      isMonitoring: _impactController.isMonitoring,
                      criticalAlertsCount:
                          _impactController.criticalAlertsCount,
                      sensorStatusMessage:
                          _impactController.sensorStatusMessage,
                      onSimulateImpact: _impactController.simulateImpact,
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
