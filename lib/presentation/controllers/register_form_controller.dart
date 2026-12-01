import 'package:flutter/foundation.dart';

import '../../domain/delivery_report.dart';
import 'delivery_controller.dart';

/// Controlador de estado y validaciones para el formulario de registro de entregas.
///
/// Separa las validaciones con expresiones regulares y el envío a SQLite del
/// método `build()` de la vista.
class RegisterFormController extends ChangeNotifier {
  static final RegExp destinationPattern = RegExp(
    r'^[\p{L}\p{N} .,#/°º\-]{3,100}$',
    unicode: true,
  );
  static final RegExp weightPattern = RegExp(r'^\d+(?:[.,]\d{1,2})?$');

  static const List<String> availableZones = [
    'Centro',
    'Norte',
    'Sur',
    'Rural',
  ];

  final DeliveryController _deliveries;

  String? _selectedZone;
  bool _acceptedTerms = false;
  bool _isSubmitting = false;
  bool _isDisposed = false;
  String? _feedbackMessage;

  RegisterFormController({required DeliveryController deliveryController})
      : _deliveries = deliveryController;

  String? get selectedZone => _selectedZone;
  bool get acceptedTerms => _acceptedTerms;
  bool get isSubmitting => _isSubmitting;
  bool get canSubmit => _acceptedTerms && !_isSubmitting;
  String? get feedbackMessage => _feedbackMessage;

  String? validateTrackingCode(String? value) {
    return DeliveryReport.trackingCodePattern.hasMatch((value ?? '').trim())
        ? null
        : 'Usa tres letras mayúsculas y cuatro dígitos: ECO-1024.';
  }

  String? validateDestination(String? value) {
    return destinationPattern.hasMatch((value ?? '').trim())
        ? null
        : 'Escribe un destino de 3 a 100 caracteres válidos.';
  }

  String? validateWeight(String? value) {
    final text = (value ?? '').trim();
    final weight = double.tryParse(text.replaceAll(',', '.'));
    if (!weightPattern.hasMatch(text) ||
        weight == null ||
        weight <= 0 ||
        weight > 5000) {
      return 'Ingresa un peso mayor a 0 y hasta 5000 kg.';
    }
    return null;
  }

  String? validateZone(String? value) {
    return value == null ? 'Selecciona una zona.' : null;
  }

  void setSelectedZone(String? zone) {
    if (_selectedZone == zone) return;
    _selectedZone = zone;
    _safeNotifyListeners();
  }

  void setAcceptedTerms(bool value) {
    if (_acceptedTerms == value) return;
    _acceptedTerms = value;
    _safeNotifyListeners();
  }

  Future<bool> submit({
    required String trackingCode,
    required String destination,
    required String weightText,
  }) async {
    if (!canSubmit || _selectedZone == null) return false;

    final weight = double.tryParse(weightText.trim().replaceAll(',', '.'));
    if (weight == null) return false;

    _isSubmitting = true;
    _feedbackMessage = null;
    _safeNotifyListeners();

    final saved = await _deliveries.registerReport(
      trackingCode: trackingCode.trim().toUpperCase(),
      destination: destination.trim(),
      cargoWeightKg: weight,
      ecoZone: _selectedZone!,
    );

    _isSubmitting = false;
    _feedbackMessage = saved
        ? (_deliveries.statusMessage ??
            'Formulario válido. Entrega registrada en base de datos local.')
        : (_deliveries.errorMessage ??
            'No se pudo guardar la entrega.');
    _safeNotifyListeners();

    return saved;
  }

  void _safeNotifyListeners() {
    if (!_isDisposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }
}
