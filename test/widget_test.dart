import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ecotrack_rutasegura/main.dart';

void main() {
  testWidgets('El catálogo filtra entregas por zona', (tester) async {
    await tester.pumpWidget(const MyApp());
    expect(find.text('Catálogo · 6 entregas'), findsOneWidget);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Norte'));
    await tester.pumpAndSettle();
    expect(find.text('Catálogo · 2 entregas'), findsOneWidget);
    expect(find.text('RUT-0042'), findsOneWidget);
    expect(find.text('ECO-1024'), findsNothing);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Todas'));
    await tester.pumpAndSettle();
    expect(find.text('Catálogo · 6 entregas'), findsOneWidget);
  });

  for (final width in [320.0, 768.0, 1200.0]) {
    testWidgets('El catálogo se adapta a ancho $width', (tester) async {
      tester.view.physicalSize = Size(width, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(const MyApp());
      await tester.fling(
        find.byType(CustomScrollView),
        const Offset(0, -600),
        1000,
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('RUT-0044'), findsOneWidget);
    });
  }
}
