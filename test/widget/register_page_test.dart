import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ecotrack_rutasegura/data/local/delivery_report_dao.dart';
import 'package:ecotrack_rutasegura/data/models/delivery_report_model.dart';
import 'package:ecotrack_rutasegura/data/remote/delivery_remote_datasource.dart';
import 'package:ecotrack_rutasegura/presentation/controllers/delivery_controller.dart';
import 'package:ecotrack_rutasegura/presentation/views/register_page.dart';

void main() {
  testWidgets('Deshabilita el envío hasta aceptar los términos', (
    tester,
  ) async {
    // Arrange
    final controller = FakeDeliveryController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(splashFactory: InkRipple.splashFactory),
        home: RegisterPage(deliveryController: controller),
      ),
    );
    final submitButton = find.widgetWithText(FilledButton, 'Validar registro');
    final termsCheckbox = find.byType(CheckboxListTile);
    final onPressedBeforeAcceptingTerms = tester
        .widget<FilledButton>(submitButton)
        .onPressed;

    // Act
    await tester.ensureVisible(termsCheckbox);
    await tester.tap(termsCheckbox);
    await tester.pump();

    // Assert
    expect(onPressedBeforeAcceptingTerms, isNull);
    expect(tester.widget<FilledButton>(submitButton).onPressed, isNotNull);
  });

  testWidgets('Muestra error al validar un código de formato inválido', (
    tester,
  ) async {
    // Arrange
    final controller = FakeDeliveryController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(splashFactory: InkRipple.splashFactory),
        home: RegisterPage(deliveryController: controller),
      ),
    );
    await tester.enterText(find.byType(TextFormField).first, 'codigo-invalido');
    final termsCheckbox = find.byType(CheckboxListTile);
    final submitButton = find.widgetWithText(FilledButton, 'Validar registro');

    // Act
    await tester.ensureVisible(termsCheckbox);
    await tester.tap(termsCheckbox);
    await tester.pump();
    await tester.ensureVisible(submitButton);
    await tester.tap(submitButton);
    await tester.pump();

    // Assert
    expect(
      find.text('Usa tres letras mayúsculas y cuatro dígitos: ECO-1024.'),
      findsOneWidget,
    );
  });
}

class FakeDeliveryController extends DeliveryController {
  FakeDeliveryController()
    : super(
        dao: FakeDeliveryReportDao(),
        remoteDataSource: FakeDeliveryRemoteDataSource(),
        initialReports: const [],
      );
}

class FakeDeliveryReportDao implements DeliveryReportDao {
  @override
  Future<int> deleteById(int id) async => 1;

  @override
  Future<List<DeliveryReportModel>> getAll() async => [];

  @override
  Future<List<DeliveryReportModel>> getByEcoZone(String ecoZone) async => [];

  @override
  Future<DeliveryReportModel?> getByTrackingCode(String trackingCode) async =>
      null;

  @override
  Future<List<DeliveryReportModel>> getPendingSync() async => [];

  @override
  Future<int> insert(DeliveryReportModel report) async => 1;

  @override
  Future<int> markAsSynced(int id) async => 1;
}

class FakeDeliveryRemoteDataSource implements DeliveryRemoteDataSource {
  @override
  Future<List<DeliveryReportModel>> fetchRemoteReports({
    required String jwtToken,
    int limit = 10,
  }) async => [];

  @override
  Future<bool> syncReport(
    DeliveryReportModel report, {
    required String jwtToken,
  }) async => true;

  @override
  void dispose() {}
}
