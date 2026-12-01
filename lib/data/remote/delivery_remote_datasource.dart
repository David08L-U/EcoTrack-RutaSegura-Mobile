import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../models/delivery_report_model.dart';

/// Fuente de datos remota para consumir y sincronizar reportes de entrega
/// mediante una API REST pública autenticada con token JWT.
class DeliveryRemoteDataSource {
  static const String defaultBaseUrl = 'https://jsonplaceholder.typicode.com';

  final http.Client _client;
  final String _baseUrl;

  DeliveryRemoteDataSource({
    http.Client? client,
    String baseUrl = defaultBaseUrl,
  })  : _client = client ?? http.Client(),
        _baseUrl = baseUrl;

  /// Descarga reportes desde la API REST pública inyectando la cabecera
  /// de seguridad `'Authorization': 'Bearer <token>'`, decodifica el JSON
  /// y propaga cualquier excepción de red mediante `rethrow`.
  Future<List<DeliveryReportModel>> fetchRemoteReports({
    required String jwtToken,
    int limit = 10,
  }) async {
    final uri = Uri.parse('$_baseUrl/posts?_limit=$limit');

    try {
      final response = await _client.get(
        uri,
        headers: {
          'Authorization': 'Bearer $jwtToken',
          'Accept': 'application/json',
        },
      );

      if (response.statusCode != 200) {
        throw HttpException(
          'Error al consultar la API REST (HTTP ${response.statusCode}).',
          uri: uri,
        );
      }

      final List<dynamic> decoded = jsonDecode(response.body) as List<dynamic>;
      const zones = ['Norte', 'Sur', 'Centro', 'Rural'];

      return decoded.map((item) {
        final map = item as Map<String, dynamic>;
        final rawId = (map['id'] as num).toInt();
        final paddedCode = rawId.toString().padLeft(4, '0');
        final title = (map['title'] as String? ?? 'Ruta ecológica').trim();

        return DeliveryReportModel(
          id: rawId,
          trackingCode: 'ECO-$paddedCode',
          destination: title.isEmpty ? 'Destino remoto #$rawId' : title,
          cargoWeightKg: 15.0 + (rawId % 10) * 12.5,
          ecoZone: zones[rawId % zones.length],
          isSynced: true,
        );
      }).toList();
    } catch (_) {
      rethrow;
    }
  }

  /// Envía un reporte local a la API REST para sincronización Offline-First.
  Future<bool> syncReport(
    DeliveryReportModel report, {
    required String jwtToken,
  }) async {
    final uri = Uri.parse('$_baseUrl/posts');

    try {
      final response = await _client.post(
        uri,
        headers: {
          'Authorization': 'Bearer $jwtToken',
          'Content-Type': 'application/json; charset=UTF-8',
          'Accept': 'application/json',
        },
        body: jsonEncode(report.toMap()),
      );

      if (response.statusCode != 201 && response.statusCode != 200) {
        throw HttpException(
          'Error al sincronizar el reporte (HTTP ${response.statusCode}).',
          uri: uri,
        );
      }

      return true;
    } catch (_) {
      rethrow;
    }
  }

  void dispose() {
    _client.close();
  }
}
