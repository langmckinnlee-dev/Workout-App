import 'package:material_ui/material_ui.dart';

/// Asks before something is deleted. True only if the user taps [action].
Future<bool> confirmDelete(
  BuildContext context, {
  required String title,
  required String message,
  String action = 'Delete',
}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(action, style: const TextStyle(color: Colors.redAccent)),
        ),
      ],
    ),
  );
  return ok ?? false;
}
