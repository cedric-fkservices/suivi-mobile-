import 'package:flutter/material.dart';

class DialogField {
  const DialogField(
    this.label, {
    this.required = true,
    this.obscure = false,
    this.keyboard,
    this.initial = '',
  });

  final String label;
  final bool required;
  final bool obscure;
  final TextInputType? keyboard;
  final String initial;
}

Future<List<String>?> showFormDialog(
  BuildContext context, {
  required String title,
  required List<DialogField> fields,
  String confirmLabel = 'Enregistrer',
}) {
  final controllers = [
    for (final f in fields) TextEditingController(text: f.initial),
  ];
  final formKey = GlobalKey<FormState>();

  return showDialog<List<String>>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Form(
        key: formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < fields.length; i++)
                TextFormField(
                  controller: controllers[i],
                  obscureText: fields[i].obscure,
                  keyboardType: fields[i].keyboard,
                  decoration: InputDecoration(
                    label: Text.rich(
                      TextSpan(
                        text: fields[i].label,
                        children: [
                          if (fields[i].required)
                            const TextSpan(
                              text: ' *',
                              style: TextStyle(color: Colors.red),
                            ),
                        ],
                      ),
                    ),
                  ),
                  validator: (value) =>
                      fields[i].required &&
                          (value == null || value.trim().isEmpty)
                      ? 'Champ obligatoire'
                      : null,
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Annuler'),
        ),
        FilledButton(
          onPressed: () {
            if (formKey.currentState!.validate()) {
              Navigator.of(context)
                  .pop([for (final c in controllers) c.text.trim()]);
            }
          },
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
}
