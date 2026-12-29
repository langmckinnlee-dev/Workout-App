import 'package:material_ui/material_ui.dart';

import '../data/app_store.dart';
import '../models/muscle.dart';
import '../theme.dart';
import '../widgets/app_drawer.dart';
import '../widgets/muscle_diagram.dart';
import 'workout_page.dart';

enum _Period { today, week, all }

class StatsPage extends StatefulWidget {
  const StatsPage({super.key});

  @override
  State<StatsPage> createState() => _StatsPageState();
}

class _StatsPageState extends State<StatsPage> {
  _Period _period = _Period.week;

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
        builder: (context, _) {
          if (!store.loaded) {
            return const Center(child: CircularProgressIndicator());
          }

          // Which logged exercises count toward the muscle diagram.
          final exercises = switch (_period) {
            _Period.today => store.exercisesBetween(today, today),
            _Period.week => store.exercisesBetween(
                today.subtract(const Duration(days: 6)), today),
            _Period.all => store.exercisesBetween(DateTime(2000), DateTime(2100)),
          };

          // Colour is the average workload per day: today / 1, week / 7,
          // all time / number of days you've logged a workout.
          final divisor = switch (_period) {
            _Period.today => 1.0,
            _Period.week => 7.0,
            _Period.all => store.daysLogged < 1 ? 1.0 : store.daysLogged.toDouble(),
          };

                    // Workload (per-day average) that counts as "full red" in each view.
          // Week and all-time are lower because rest days pull the average down.
          final fullRed = switch (_period) {
            _Period.today => 10.0,
            _Period.week => 4.0,
            _Period.all => 3.0,
          };

          final muscleStats = computeMuscleStats(
            exercises,
            history: store.exercisesBetween(DateTime(2000), DateTime(2100)),
            divisor: divisor,
            fullRed: fullRed,
          );

          return ListView(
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
              Text(
                'Muscles worked',
                style: Theme.of(context)
                    .textTheme
                    .titleLarge
                    ?.copyWith(color: kBlue),
              ),
              const SizedBox(height: 12),
              SegmentedButton<_Period>(
                segments: const [
                  ButtonSegment(value: _Period.today, label: Text('Today')),
                  ButtonSegment(value: _Period.week, label: Text('7 days')),
                  ButtonSegment(value: _Period.all, label: Text('All time')),
                ],
                selected: {_period},
                onSelectionChanged: (s) => setState(() => _period = s.first),
              ),
              if (_period == _Period.all)
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: Text(
                    'Average per workout day, so colours show your usual '
                    "training and don't build up over time.",
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white54),
                  ),
                ),
              const SizedBox(height: 16),
              MuscleDiagram(stats: muscleStats),
              const SizedBox(height: 24),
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
          );
        },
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