import 'package:flutter/material.dart';

import '../controllers/delivery_controller.dart';
import '../controllers/register_form_controller.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key, this.deliveryController});

  final DeliveryController? deliveryController;

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final _trackingCodeController = TextEditingController();
  final _destinationController = TextEditingController();
  final _weightController = TextEditingController();

  late final DeliveryController _deliveryController;
  late final bool _ownsDeliveryController;
  late final RegisterFormController _formController;

  @override
  void initState() {
    super.initState();
    _ownsDeliveryController = widget.deliveryController == null;
    _deliveryController = widget.deliveryController ?? DeliveryController();
    _formController = RegisterFormController(
      deliveryController: _deliveryController,
    );
  }

  @override
  void dispose() {
    _trackingCodeController.dispose();
    _destinationController.dispose();
    _weightController.dispose();
    _formController.dispose();
    if (_ownsDeliveryController) {
      _deliveryController.dispose();
    }
    super.dispose();
  }

  Future<void> _handleSubmit() async {
    if (!_formController.canSubmit || !_formKey.currentState!.validate()) {
      return;
    }
    FocusScope.of(context).unfocus();

    final saved = await _formController.submit(
      trackingCode: _trackingCodeController.text,
      destination: _destinationController.text,
      weightText: _weightController.text,
    );

    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          _formController.feedbackMessage ??
              (saved
                  ? 'Entrega registrada correctamente.'
                  : 'No se pudo guardar la entrega.'),
        ),
      ),
    );
    if (saved && widget.deliveryController != null && Navigator.of(context).canPop()) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Registrar entrega')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Form(
                key: _formKey,
                autovalidateMode: AutovalidateMode.onUserInteraction,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Una nueva entrega ecológica',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Completa los datos de la entrega. Se almacenará en SQLite local (Offline-First) para su sincronización.',
                    ),
                    const SizedBox(height: 24),
                    TextFormField(
                      controller: _trackingCodeController,
                      decoration: const InputDecoration(
                        labelText: 'Código de seguimiento',
                        hintText: 'ECO-1024',
                        border: OutlineInputBorder(),
                      ),
                      textCapitalization: TextCapitalization.characters,
                      textInputAction: TextInputAction.next,
                      maxLength: 8,
                      validator: _formController.validateTrackingCode,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _destinationController,
                      decoration: const InputDecoration(
                        labelText: 'Destino',
                        hintText: 'Mercado central',
                        border: OutlineInputBorder(),
                      ),
                      textCapitalization: TextCapitalization.sentences,
                      textInputAction: TextInputAction.next,
                      maxLength: 100,
                      validator: _formController.validateDestination,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _weightController,
                      decoration: const InputDecoration(
                        labelText: 'Peso de la carga (kg)',
                        hintText: '45.5',
                        helperText:
                            'Mayor a 0 y hasta 5000 kg; máximo dos decimales.',
                        border: OutlineInputBorder(),
                      ),
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      textInputAction: TextInputAction.done,
                      validator: _formController.validateWeight,
                    ),
                    const SizedBox(height: 24),
                    ListenableBuilder(
                      listenable: _formController,
                      builder: (context, _) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            DropdownButtonFormField<String>(
                              initialValue: _formController.selectedZone,
                              decoration: const InputDecoration(
                                labelText: 'Zona ecológica',
                                border: OutlineInputBorder(),
                              ),
                              items: [
                                for (final zone
                                    in RegisterFormController.availableZones)
                                  DropdownMenuItem(
                                    value: zone,
                                    child: Text(zone),
                                  ),
                              ],
                              onChanged: _formController.setSelectedZone,
                              validator: _formController.validateZone,
                            ),
                            const SizedBox(height: 16),
                            const Text(
                              'Los datos ingresados se guardan localmente en SQLite y se sincronizan en segundo plano cuando haya red.',
                            ),
                            CheckboxListTile(
                              contentPadding: EdgeInsets.zero,
                              controlAffinity: ListTileControlAffinity.leading,
                              title: const Text(
                                'Acepto los términos de registro y envío de entregas',
                              ),
                              value: _formController.acceptedTerms,
                              onChanged: (value) =>
                                  _formController.setAcceptedTerms(
                                    value ?? false,
                                  ),
                            ),
                            const SizedBox(height: 16),
                            FilledButton.icon(
                              onPressed: _formController.canSubmit
                                  ? _handleSubmit
                                  : null,
                              icon: _formController.isSubmitting
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Icon(Icons.check),
                              label: Text(
                                _formController.isSubmitting
                                    ? 'Guardando...'
                                    : 'Validar registro',
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
