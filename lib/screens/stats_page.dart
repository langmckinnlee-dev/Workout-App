import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../data/app_store.dart';
import '../models/fun_fact.dart';
import '../models/muscle.dart';
import '../models/workout.dart';
import '../theme.dart';
import '../widgets/muscle_diagram.dart';
import '../widgets/ui.dart';
import '../widgets/week_bars.dart';
import 'workout_page.dart';

/// How far back the body map looks. [days] is null for everything.
enum _Period {
  today('Today', 1),
  week('7 days', 7),
  month('30 days', 30),
  all('All time', null);

  const _Period(this.label, this.days);

  final String label;
  final int? days;
}

/// The Home tab.
class StatsPage extends StatefulWidget {
  const StatsPage({super.key, this.name, this.onOpenWater});

  /// The signed-in user's full name, for the greeting.
  final String? name;
  final VoidCallback? onOpenWater;

  @override
  State<StatsPage> createState() => _StatsPageState();
}

class _StatsPageState extends State<StatsPage> {
  _Period _period = _Period.week;

  String get _greeting {
    final hour = DateTime.now().hour;
    final hello = hour < 5
        ? 'Up late'
        : hour < 12
            ? 'Good morning'
            : hour < 18
                ? 'Good afternoon'
                : 'Good evening';
    final first = widget.name?.trim().split(' ').first ?? '';
    return first.isEmpty ? hello : '$hello, $first';
  }

  @override
  Widget build(BuildContext context) {
    final store = AppStore.instance;

    return Scaffold(
      appBar: PageAppBar(_greeting),
      // ListenableBuilder rebuilds whenever the store calls notifyListeners().
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          if (!store.loaded) {
            return const Center(child: CircularProgressIndicator());
          }
          final today = DateTime.now();
          const gap = SizedBox(height: 14);
          return PageBody(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              children: [
                _hero(store, today),
                gap,
                _week(store, today),
                gap,
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(child: _allTime(store)),
                      const SizedBox(width: 14),
                      Expanded(child: _water(store, today)),
                    ],
                  ),
                ),
                gap,
                _muscles(store, today),
              ],
            ),
          );
        },
      ),
    );
  }

  /// Today's workout, with the main button of the app.
  Widget _hero(AppStore store, DateTime today) {
    final started = store.hasWorkout(today);
    final exercises =
        started ? store.exercisesFor(today) : const <Exercise>[];
    final sets = exercises.fold<int>(0, (n, e) => n + e.sets.length);
    final past = store.workoutDays();

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0B5FA5), Color(0xFF0A7566)],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            started ? "Today's workout" : shortDate(today),
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 4),
          Text(
            started
                ? '${formatNumber(store.volumeFor(today))} lb'
                : 'Ready to lift?',
            style: const TextStyle(fontSize: 38, fontWeight: FontWeight.w900),
          ),
          Text(
            started
                ? '${_count(exercises.length, 'exercise')} · '
                    '${_count(sets, 'set')}'
                : past.isEmpty
                    ? 'Log a workout and watch your muscles light up.'
                    : 'Last workout: ${shortDate(past.first)}',
            style: const TextStyle(fontSize: 15),
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: Colors.black,
              minimumSize: const Size.fromHeight(52),
            ),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => WorkoutPage(date: today)),
            ),
            icon: const Icon(Icons.play_arrow_rounded),
            label: Text(started ? 'Continue workout' : "Start today's workout"),
          ),
        ],
      ),
    );
  }

  Widget _week(AppStore store, DateTime today) {
    final days = [
      for (var ago = 6; ago >= 0; ago--)
        DateTime(today.year, today.month, today.day - ago),
    ];
    final total = days.fold<double>(0, (sum, d) => sum + store.volumeFor(d));
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Last 7 days', style: Theme.of(context).textTheme.titleLarge),
          Text(
            '${_count(store.workoutsThisWeek, 'workout')} · '
            '${formatNumber(total)} lb',
            style: const TextStyle(color: kMuted),
          ),
          const SizedBox(height: 16),
          WeekBars(days: [
            for (final d in days)
              (day: d, volume: store.volumeFor(d), trained: store.hasWorkout(d)),
          ]),
        ],
      ),
    );
  }

  Widget _allTime(AppStore store) => Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const IconBadge(Icons.emoji_events, color: kOrange),
            const SizedBox(height: 14),
            BigStat('${formatNumber(store.allTimeVolume)} lb', 'lifted all time'),
            const SizedBox(height: 6),
            Text(
              heavyComparison(store.allTimeVolume) ?? '1,000 lb is up next',
              style:
                  const TextStyle(color: kOrange, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      );

  Widget _water(AppStore store, DateTime today) {
    final glasses = store.waterFor(today);
    return Panel(
      onTap: widget.onOpenWater,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const IconBadge(Icons.water_drop),
          const SizedBox(height: 14),
          BigStat('$glasses / ${store.waterGoal}', 'glasses today'),
          const SizedBox(height: 14),
          LinearProgressIndicator(
            value: (glasses / store.waterGoal).clamp(0.0, 1.0),
            minHeight: 8,
            borderRadius: BorderRadius.circular(4),
            backgroundColor: kSurfaceHigh,
          ),
        ],
      ),
    );
  }

  Widget _muscles(AppStore store, DateTime today) {
    final everything = store.exercisesBetween(DateTime(2000), DateTime(2100));
    final past = store.workoutDays();
    final sinceFirst =
        past.isEmpty ? 1 : daysBetween(past.last, today) + 1;
    // Averaged per week, without counting time from before the first workout.
    final days = math.min(_period.days ?? sinceFirst, sinceFirst);
    final isToday = _period == _Period.today;

    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Muscles worked', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 14),
          SegmentedButton<_Period>(
            showSelectedIcon: false,
            segments: [
              for (final p in _Period.values)
                ButtonSegment(value: p, label: Text(p.label)),
            ],
            selected: {_period},
            onSelectionChanged: (s) => setState(() => _period = s.first),
          ),
          const SizedBox(height: 20),
          MuscleDiagram(
            stats: computeMuscleStats(
              store.exercisesBetween(
                  DateTime(today.year, today.month, today.day - days + 1),
                  today),
              history: everything,
              weeks: math.max(1, days / 7),
              full: isToday ? kFullSetsDay : kFullSetsWeek,
            ),
          ),
        ],
      ),
    );
  }

  String _count(int n, String thing) => '$n $thing${n == 1 ? '' : 's'}';
}
