import 'package:material_ui/material_ui.dart';

import '../models/workout.dart';
import '../theme.dart';

/// Shows what an exercise is done with. Tap it to choose something else.
class EquipmentChip extends StatelessWidget {
  const EquipmentChip({
    super.key,
    required this.exercise,
    required this.custom,
    required this.onChanged,
  });

  final Exercise exercise;

  /// Names the user has typed before.
  final List<String> custom;

  /// Called with the choice, and its name if the user typed that.
  final void Function(Equipment? equipment, String? name) onChanged;

  /// Asks for the name of equipment that isn't in the list.
  Future<void> _type(BuildContext context) async {
    var text = exercise.customEquipment ?? '';
    final typed = await showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final name = text.trim();
          void done() => Navigator.pop(ctx, name);
          return AlertDialog(
            title: const Text('Other equipment'),
            content: TextFormField(
              initialValue: text,
              autofocus: true,
              maxLength: 30,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Name'),
              onChanged: (v) => setDialogState(() => text = v),
              onFieldSubmitted: (_) => name.isEmpty ? null : done(),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: name.isEmpty ? null : done,
                child: const Text('Use'),
              ),
            ],
          );
        },
      ),
    );
    if (typed == null || !context.mounted) return;

    // Typing a name that already exists picks that one.
    bool same(String other) => other.toLowerCase() == typed.toLowerCase();
    final builtIn = Equipment.values.where((e) => same(e.label)).firstOrNull;
    if (builtIn != null) return onChanged(builtIn, null);
    onChanged(Equipment.other, custom.where(same).firstOrNull ?? typed);
  }

  @override
  Widget build(BuildContext context) {
    final current = exercise.equipmentName;
    PopupMenuItem<void> item(String? name, VoidCallback onTap,
            {String? label}) =>
        PopupMenuItem(
          onTap: onTap,
          child: Text(
            label ?? name!,
            style: TextStyle(
                color: name == current ? kBlue : Colors.white,
                fontWeight: FontWeight.w600),
          ),
        );

    return PopupMenuButton<void>(
      tooltip: 'Choose equipment',
      itemBuilder: (_) => [
        item(null, () => onChanged(null, null), label: 'No equipment set'),
        for (final e in Equipment.values)
          if (e != Equipment.other) item(e.label, () => onChanged(e, null)),
        for (final name in custom)
          item(name, () => onChanged(Equipment.other, name)),
        item(Equipment.other.label, () => _type(context), label: 'Other...'),
      ],
      child: Chip(
        label: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(current ?? 'Equipment',
                  overflow: TextOverflow.ellipsis),
            ),
            const Icon(Icons.arrow_drop_down, size: 20),
          ],
        ),
        labelStyle: const TextStyle(
            color: Colors.white, fontWeight: FontWeight.w600),
      ),
    );
  }
}
