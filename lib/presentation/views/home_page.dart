import 'package:flutter/material.dart';

import '../../domain/delivery_report.dart';
import 'register_page.dart';
import '../widgets/adaptive_filters.dart';
import '../widgets/catalog_card.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  static const _zones = ['Todas', 'Centro', 'Norte', 'Sur'];
  String _selectedZone = 'Todas';

  // Datos de muestra para maquetación; no representan entregas reales.
  final _reports = [
    DeliveryReport(
      trackingCode: 'ECO-1024',
      destination: 'Mercado central',
      cargoWeightKg: 45,
      ecoZone: 'Centro',
    ),
    DeliveryReport(
      trackingCode: 'RUT-0042',
      destination: 'Centro de acopio norte',
      cargoWeightKg: 120,
      ecoZone: 'Norte',
    ),
    DeliveryReport(
      trackingCode: 'ECO-1025',
      destination: 'Huerto comunitario',
      cargoWeightKg: 28,
      ecoZone: 'Sur',
    ),
    DeliveryReport(
      trackingCode: 'RUT-0043',
      destination: 'Cooperativa del centro',
      cargoWeightKg: 80,
      ecoZone: 'Centro',
    ),
    DeliveryReport(
      trackingCode: 'ECO-1026',
      destination: 'Punto verde norte',
      cargoWeightKg: 60,
      ecoZone: 'Norte',
    ),
    DeliveryReport(
      trackingCode: 'RUT-0044',
      destination: 'Mercado del sur',
      cargoWeightKg: 35,
      ecoZone: 'Sur',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final visibleReports = _reports
        .where(
          (report) =>
              _selectedZone == 'Todas' || report.ecoZone == _selectedZone,
        )
        .toList();
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverAppBar(
              actions: [
                IconButton(
                  tooltip: 'Registrar entrega',
                  icon: const Icon(Icons.add_circle_outline),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const RegisterPage(),
                    ),
                  ),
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
                    Text(
                      'Entregas con propósito',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 8),
                    const Text('Ruta Segura · Distribución ecológica'),
                    const SizedBox(height: 8),
                    const Text(
                      'Vista de demostración con entregas de ejemplo.',
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'Explora por zona',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 12),
                    AdaptiveFilters(
                      options: _zones,
                      selected: _selectedZone,
                      onSelected: (zone) =>
                          setState(() => _selectedZone = zone),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'Catálogo · ${visibleReports.length} entregas',
                      style: Theme.of(context).textTheme.titleLarge,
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
                    child: GridView.builder(
                      primary: false,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      padding: EdgeInsets.zero,
                      gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                        maxCrossAxisExtent: 300,
                        mainAxisSpacing: 16,
                        crossAxisSpacing: 16,
                        childAspectRatio: width / height,
                      ),
                      itemCount: visibleReports.length,
                      itemBuilder: (context, index) =>
                          CatalogCard(report: visibleReports[index]),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
