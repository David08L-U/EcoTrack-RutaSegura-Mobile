import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ecotrack_rutasegura/main.dart';
import 'package:ecotrack_rutasegura/presentation/views/register_page.dart';

void main() {
  testWidgets('Abre el formulario desde el catálogo', (tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.tap(find.byTooltip('Registrar entrega'));
    await tester.pumpAndSettle();
    expect(find.byType(Form), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Catálogo · 6 entregas'), findsOneWidget);
  });

  testWidgets('Bloquea el envío sin términos y valida los campos', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(splashFactory: InkRipple.splashFactory),
        home: const RegisterPage(),
      ),
    );
    final button = find.widgetWithText(FilledButton, 'Validar registro');
    expect(tester.widget<FilledButton>(button).onPressed, isNull);
    await tester.ensureVisible(find.byType(CheckboxListTile));
    await tester.tap(find.byType(CheckboxListTile));
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(button).onPressed, isNotNull);
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(find.text('Selecciona una zona.'), findsOneWidget);
    expect(find.textContaining('Usa tres letras'), findsOneWidget);
    expect(find.textContaining('Formulario válido.'), findsNothing);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'ECO-1024');
    await tester.enterText(fields.at(1), 'Mercado central');
    await tester.enterText(fields.at(2), '5001');
    await tester.pumpAndSettle();
    expect(
      find.text('Ingresa un peso mayor a 0 y hasta 5000 kg.'),
      findsOneWidget,
    );
    await tester.enterText(fields.at(2), '45,50');
    await tester.ensureVisible(find.byType(DropdownButtonFormField<String>));
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Centro').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(find.textContaining('Formulario válido.'), findsOneWidget);
    await tester.ensureVisible(find.byType(CheckboxListTile));
    await tester.tap(find.byType(CheckboxListTile));
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(button).onPressed, isNull);
    expect(tester.takeException(), isNull);
  });
}
