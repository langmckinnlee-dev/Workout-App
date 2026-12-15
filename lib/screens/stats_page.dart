import 'package:flutter_application_1/widgets/app_drawer.dart';
import 'package:flutter_application_1/data/app_store.dart';
import 'package:material_ui/material_ui.dart';


import '../theme.dart';

import 'workout_page.dart';

class StatsPage extends StatelessWidget {
  const StatsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = AppStore.instance;
    final today = DateTime.now();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Stats',
            style: TextStyle(color: kBlue, fontWeight: FontWeight.bold)),
      ),
      drawer: const AppDrawer(),
      // ListenableBuilder rebuilds whenever the store calls notifyListeners().
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) => !store.loaded
            ? const Center(child: CircularProgressIndicator())
            : ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _StatCard(
              label: "Today's volume",
              value: '${store.volumeFor(today).toStringAsFixed(0)} lb',
              icon: Icons.fitness_center,
            ),
            _StatCard(
              label: 'Workouts (last 7 days)',
              value: '${store.workoutsThisWeek}',
              icon: Icons.local_fire_department,
            ),
            _StatCard(
              label: 'All-time volume',
              value: '${store.allTimeVolume.toStringAsFixed(0)} lb',
              icon: Icons.emoji_events,
            ),
            _StatCard(
              label: 'Water today',
              value: '${store.waterFor(today)} / ${store.waterGoal} glasses',
              icon: Icons.water_drop,
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: kBlue,
                foregroundColor: Colors.black,
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => WorkoutPage(date: today)),
              ),
              icon: const Icon(Icons.play_arrow),
              label: const Text("Start today's workout"),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(icon, color: kBlue),
            const SizedBox(width: 16),
            Expanded(
              child: Text(label,
                  style: Theme.of(context).textTheme.titleMedium),
            ),
            Text(value,
                style: Theme.of(context)
                    .textTheme
                    .titleLarge
                    ?.copyWith(color: kGreen)),
          ],
        ),
      ),
    );
  }
}
