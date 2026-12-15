import 'package:flutter_application_1/data/app_store.dart';
import 'package:material_ui/material_ui.dart';


import '../theme.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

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
            // Add more settings here (units, reminders, etc.)
          ],
        ),
      ),
    );
  }
}
