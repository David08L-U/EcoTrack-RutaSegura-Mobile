import 'package:flutter_test/flutter_test.dart';
import 'package:ecotrack_rutasegura/data/local/delivery_report_dao.dart';
import 'package:ecotrack_rutasegura/data/models/delivery_report_model.dart';
import 'package:ecotrack_rutasegura/data/remote/delivery_remote_datasource.dart';
import 'package:ecotrack_rutasegura/domain/route_alert.dart';
import 'package:ecotrack_rutasegura/presentation/controllers/delivery_controller.dart';

void main() {
  test('DeliveryReportModel conserva datos al convertir a mapa y volver', () {
    // Arrange
    final createdAt = DateTime.utc(2026, 11, 30, 18, 30);
    final report = DeliveryReportModel(
      id: 42,
      trackingCode: 'ECO-1024',
      destination: 'Mercado central',
      cargoWeightKg: 45.5,
      ecoZone: 'Centro',
      isSynced: true,
      createdAt: createdAt,
    );

    // Act
    final restored = DeliveryReportModel.fromMap(report.toMap());

    // Assert
    expect(restored.id, report.id);
    expect(restored.trackingCode, report.trackingCode);
    expect(restored.destination, report.destination);
    expect(restored.cargoWeightKg, report.cargoWeightKg);
    expect(restored.ecoZone, report.ecoZone);
    expect(restored.isSynced, report.isSynced);
    expect(restored.createdAt, report.createdAt);
  });

  test('RouteAlert rechaza magnitud inválida con AssertionError', () {
    // Arrange
    RouteAlert createInvalidAlert() => RouteAlert(magnitudeMs2: -1, axis: 'X');

    // Act
    final creation = createInvalidAlert;

    // Assert
    expect(creation, throwsA(isA<AssertionError>()));
  });

  test('DeliveryController notifica al cambiar la zona seleccionada', () {
    // Arrange
    final controller = DeliveryController(
      dao: FakeDeliveryReportDao(),
      remoteDataSource: FakeDeliveryRemoteDataSource(),
      initialReports: const [],
    );
    addTearDown(controller.dispose);
    var listenerCalls = 0;
    controller.addListener(() => listenerCalls++);

    // Act
    controller.selectZone('Norte');

    // Assert
    expect(controller.selectedZone, 'Norte');
    expect(listenerCalls, 1);
  });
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
