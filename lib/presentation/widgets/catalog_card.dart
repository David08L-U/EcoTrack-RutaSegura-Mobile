import 'package:flutter/material.dart';

import '../../domain/delivery_report.dart';

class CatalogCard extends StatelessWidget {
  const CatalogCard({super.key, required this.report});

  final DeliveryReport report;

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
            Icon(
              Icons.local_shipping_outlined,
              color: colors.primary,
              size: 30,
            ),
            const SizedBox(height: 12),
            Text(
              report.trackingCode,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            Text(
              report.destination,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 8),
            Text(
              'Zona ${report.ecoZone}',
              style: TextStyle(color: colors.primary),
            ),
            const SizedBox(height: 4),
            Text('${report.cargoWeightKg.toStringAsFixed(0)} kg de carga'),
          ],
        ),
      ),
    );
  }
}
