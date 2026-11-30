import 'package:flutter/material.dart';

import '../../domain/delivery_report.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();
  static final _destinationPattern = RegExp(
    r'^[\p{L}\p{N} .,#/°º\-]{3,100}$',
    unicode: true,
  );
  static final _weightPattern = RegExp(r'^\d+(?:[.,]\d{1,2})?$');
  bool _acceptedTerms = false;

  void _submit() {
    if (!_acceptedTerms || !_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Formulario válido. Demostración: la entrega no se ha guardado.',
        ),
      ),
    );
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
                      'Completa los datos de la entrega. Este formulario es una demostración y no guarda información.',
                    ),
                    const SizedBox(height: 24),
                    TextFormField(
                      decoration: const InputDecoration(
                        labelText: 'Código de seguimiento',
                        hintText: 'ECO-1024',
                        border: OutlineInputBorder(),
                      ),
                      textCapitalization: TextCapitalization.characters,
                      textInputAction: TextInputAction.next,
                      maxLength: 8,
                      validator: (value) =>
                          DeliveryReport.trackingCodePattern.hasMatch(
                            (value ?? '').trim(),
                          )
                          ? null
                          : 'Usa tres letras mayúsculas y cuatro dígitos: ECO-1024.',
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      decoration: const InputDecoration(
                        labelText: 'Destino',
                        hintText: 'Mercado central',
                        border: OutlineInputBorder(),
                      ),
                      textCapitalization: TextCapitalization.sentences,
                      textInputAction: TextInputAction.next,
                      maxLength: 100,
                      validator: (value) =>
                          _destinationPattern.hasMatch((value ?? '').trim())
                          ? null
                          : 'Escribe un destino de 3 a 100 caracteres válidos.',
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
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
                      validator: (value) {
                        final text = (value ?? '').trim();
                        final weight = double.tryParse(
                          text.replaceAll(',', '.'),
                        );
                        if (!_weightPattern.hasMatch(text) ||
                            weight == null ||
                            weight <= 0 ||
                            weight > 5000) {
                          return 'Ingresa un peso mayor a 0 y hasta 5000 kg.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 24),
                    DropdownButtonFormField<String>(
                      decoration: const InputDecoration(
                        labelText: 'Zona ecológica',
                        border: OutlineInputBorder(),
                      ),
                      items: [
                        for (final zone in ['Centro', 'Norte', 'Sur'])
                          DropdownMenuItem(value: zone, child: Text(zone)),
                      ],
                      onChanged: (_) {},
                      validator: (value) =>
                          value == null ? 'Selecciona una zona.' : null,
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Términos de la demostración: los datos solo se validan en pantalla y no se envían ni se almacenan.',
                    ),
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      controlAffinity: ListTileControlAffinity.leading,
                      title: const Text(
                        'Acepto los términos de la demostración',
                      ),
                      value: _acceptedTerms,
                      onChanged: (value) =>
                          setState(() => _acceptedTerms = value ?? false),
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: _acceptedTerms ? _submit : null,
                      icon: const Icon(Icons.check),
                      label: const Text('Validar registro'),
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
