import 'package:flutter_application_1/data/app_store.dart';
import 'package:flutter_application_1/models/workout.dart';
import 'package:material_ui/material_ui.dart';


import '../theme.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  Future<void> _editBodyWeight(BuildContext context) async {
    final store = AppStore.instance;
    final current = store.bodyWeight;
    var text = current == null ? '' : formatWeight(current);

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final weight = double.tryParse(text.trim());
          final valid = text.trim().isEmpty ||
              (weight != null && weight > 0 && weight < 2000);
          return AlertDialog(
            title: const Text('Body weight'),
            content: TextFormField(
              initialValue: text,
              autofocus: true,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: 'lb',
                helperText: 'Leave blank to clear it',
                errorText: valid ? null : 'Enter a weight in lb',
              ),
              onChanged: (v) => setDialogState(() => text = v),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: valid ? () => Navigator.pop(ctx, true) : null,
                child: const Text('Save'),
              ),
            ],
          );
        },
      ),
    );
    if (saved == true) store.setBodyWeight(double.tryParse(text.trim()));
  }

  @override
  Widget build(BuildContext context) {
    final store = AppStore.instance;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings',
            style: TextStyle(color: kBlue, fontWeight: FontWeight.bold)),
      ),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Daily water goal'),
              trailing: Text('${store.waterGoal} glasses',
                  style: const TextStyle(color: kGreen)),
            ),
            Slider(
              value: store.waterGoal.toDouble(),
              min: 1,
              max: 16,
              divisions: 15,
              label: '${store.waterGoal}',
              onChanged: (v) => store.setWaterGoal(v.round()),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Body weight'),
              subtitle: const Text(
                'Counts toward volume in bodyweight exercises. '
                'Changing it only affects new sets.',
                style: TextStyle(color: Colors.white54, fontSize: 12),
              ),
              trailing: Text(
                store.bodyWeight == null
                    ? 'Not set'
                    : '${formatWeight(store.bodyWeight!)} lb',
                style: const TextStyle(color: kGreen),
              ),
              onTap: () => _editBodyWeight(context),
            ),
            // Add more settings here (units, reminders, etc.)
          ],
        ),
      ),
    );
  }
}
