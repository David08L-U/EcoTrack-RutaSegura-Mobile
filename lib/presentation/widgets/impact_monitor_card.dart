import 'package:flutter/material.dart';

import '../../domain/route_alert.dart';

/// Banner emergente que se muestra solo cuando hay una alerta de impacto activa.
class ImpactAlertBanner extends StatelessWidget {
  const ImpactAlertBanner({
    super.key,
    required this.alert,
    required this.isPlayingAudio,
    required this.onDismiss,
  });

  final RouteAlert alert;
  final bool isPlayingAudio;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 0,
      color: colors.errorContainer,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colors.error),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.warning_amber_rounded, color: colors.error),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '¡Alerta de Impacto Detectada!',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: colors.onErrorContainer,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              alert.summary,
              style: TextStyle(color: colors.onErrorContainer),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: colors.error,
                    foregroundColor: colors.onError,
                  ),
                  onPressed: onDismiss,
                  icon: Icon(
                    isPlayingAudio ? Icons.volume_off : Icons.check_circle,
                  ),
                  label: Text(
                    isPlayingAudio ? 'Silenciar alerta' : 'Confirmar alerta',
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Panel de estado del acelerómetro y control de alertas de impacto.
class ImpactMonitorCard extends StatelessWidget {
  const ImpactMonitorCard({
    super.key,
    required this.currentMagnitudeMs2,
    required this.currentAxis,
    required this.isMonitoring,
    required this.criticalAlertsCount,
    required this.sensorStatusMessage,
    required this.onSimulateImpact,
  });

  final double currentMagnitudeMs2;
  final String currentAxis;
  final bool isMonitoring;
  final int criticalAlertsCount;
  final String? sensorStatusMessage;
  final VoidCallback onSimulateImpact;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: colors.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  isMonitoring ? Icons.sensors : Icons.sensors_off,
                  color: colors.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Monitor de Impacto · Acelerómetro',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              sensorStatusMessage ??
                  'Lectura actual: ${currentMagnitudeMs2.toStringAsFixed(2)} m/s² '
                      '(Eje $currentAxis) · Umbral crítico: '
                      '${RouteAlert.criticalThresholdMs2.toStringAsFixed(1)} m/s²',
            ),
            const SizedBox(height: 4),
            Text(
              'Alertas críticas registradas en SQLite: $criticalAlertsCount',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: onSimulateImpact,
                  icon: const Icon(Icons.notifications_active_outlined),
                  label: const Text('Simular impacto (>15 m/s²)'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
