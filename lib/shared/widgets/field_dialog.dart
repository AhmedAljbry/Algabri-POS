import 'package:material_ui/material_ui.dart';

import '../../app/appearance.dart';

typedef DialogField = ({
  String label,
  String value,
  bool secret,
  TextInputType? keyboard,
});

Future<List<String>?> requestFields(
  BuildContext context,
  String title,
  List<DialogField> fields, {
  String? description,
  String? confirmLabel,
}) {
  final values = [for (final field in fields) field.value];
  return showDialog<List<String>>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (description != null) ...[
              Text(description),
              const SizedBox(height: 12),
            ],
            for (var index = 0; index < fields.length; index++)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: TextFormField(
                  initialValue: values[index],
                  obscureText: fields[index].secret,
                  autocorrect: !fields[index].secret,
                  enableSuggestions: !fields[index].secret,
                  keyboardType: fields[index].keyboard,
                  decoration: InputDecoration(labelText: fields[index].label),
                  onChanged: (value) => values[index] = value,
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(context.tr('Cancel', 'إلغاء')),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, values),
          child: Text(confirmLabel ?? context.tr('Save', 'حفظ')),
        ),
      ],
    ),
  );
}

DialogField field(
  String label, {
  String value = '',
  bool secret = false,
  TextInputType? keyboard,
}) => (label: label, value: value, secret: secret, keyboard: keyboard);
