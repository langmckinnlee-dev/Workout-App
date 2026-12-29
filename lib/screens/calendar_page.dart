import 'package:material_ui/material_ui.dart';

import '../data/app_store.dart';
import '../models/workout.dart';
import '../models/workout_summary.dart';
import '../theme.dart';
import '../widgets/ui.dart';
import 'workout_page.dart';

class CalendarPage extends StatefulWidget {
  const CalendarPage({super.key});

  @override
  State<CalendarPage> createState() => _CalendarPageState();
}

class _CalendarPageState extends State<CalendarPage> {
  static const _monthNames = [
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December',
  ];
  static const _weekdayLabels = ['S', 'M', 'T', 'W', 'T', 'F', 'S'];

  late DateTime _month; // always the 1st of the month being shown

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _month = DateTime(now.year, now.month);
  }

  void _changeMonth(int delta) {
    setState(() => _month = DateTime(_month.year, _month.month + delta));
  }

  void _openDay(DateTime day) => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => WorkoutPage(date: day)),
      );

  @override
  Widget build(BuildContext context) {
    final store = AppStore.instance;
    return Scaffold(
      appBar: const PageAppBar('Calendar'),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final days = store.workoutDays(month: _month);
          final volume =
              days.fold<double>(0, (sum, d) => sum + store.volumeFor(d));
          return PageBody(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              children: [
                Panel(child: _monthGrid(store)),
                const SizedBox(height: 14),
                Panel(
                  child: Row(
                    children: [
                      Expanded(
                        child: BigStat('${days.length}',
                            days.length == 1 ? 'workout' : 'workouts'),
                      ),
                      Expanded(
                        flex: 2,
                        child: BigStat(
                            '${formatNumber(volume)} lb', 'lifted this month'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                if (days.isEmpty)
                  const Text(
                    'No workouts this month. Tap any day to add one.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: kMuted),
                  )
                else ...[
                  Text('Workouts',
                      style: Theme.of(context).textTheme.titleLarge),
                  for (final day in days) ...[
                    const SizedBox(height: 10),
                    _workoutRow(store, day),
                  ],
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _monthGrid(AppStore store) {
    final today = dayKey(DateTime.now());
    final daysInMonth = DateTime(_month.year, _month.month + 1, 0).day;
    // Sunday-first grid: DateTime.weekday is Mon=1..Sun=7, so Sun % 7 = 0.
    final leadingBlanks = _month.weekday % 7;

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                '${_monthNames[_month.month - 1]} ${_month.year}',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            IconButton.filledTonal(
              tooltip: 'Previous month',
              icon: const Icon(Icons.chevron_left),
              onPressed: () => _changeMonth(-1),
            ),
            const SizedBox(width: 4),
            IconButton.filledTonal(
              tooltip: 'Next month',
              icon: const Icon(Icons.chevron_right),
              onPressed: () => _changeMonth(1),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            for (final label in _weekdayLabels)
              Expanded(
                child: Center(
                  child: Text(label, style: const TextStyle(color: kMuted)),
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        GridView.count(
          crossAxisCount: 7,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            for (var i = 0; i < leadingBlanks; i++) const SizedBox(),
            for (var d = 1; d <= daysInMonth; d++)
              _dayCell(store, DateTime(_month.year, _month.month, d), today),
          ],
        ),
      ],
    );
  }

  /// A filled circle means there was a workout. Today has a blue ring.
  Widget _dayCell(AppStore store, DateTime day, DateTime today) {
    final trained = store.hasWorkout(day);
    final isToday = day == today;
    return Padding(
      padding: const EdgeInsets.all(3),
      child: Material(
        color: trained ? kGreen : Colors.transparent,
        shape: CircleBorder(
          side: isToday
              ? const BorderSide(color: kBlue, width: 3)
              : BorderSide.none,
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => _openDay(day),
          child: Center(
            child: Text(
              '${day.day}',
              semanticsLabel: '${shortDate(day)}${trained ? ', workout' : ''}',
              style: TextStyle(
                fontSize: 15,
                color: trained
                    ? Colors.black
                    : (day.isAfter(today) ? kMuted : Colors.white),
                fontWeight:
                    trained || isToday ? FontWeight.w800 : FontWeight.w500,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _workoutRow(AppStore store, DateTime day) {
    final exercises = store.exercisesFor(day);
    final topSet = topCompoundSet(exercises);
    return Panel(
      padding: const EdgeInsets.all(14),
      onTap: () => _openDay(day),
      child: Row(
        children: [
          Container(
            width: 50,
            height: 50,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: kSurfaceHigh,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              '${day.day}',
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  workoutType(exercises),
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w800),
                ),
                if (topSet != null)
                  Text(
                    topSet,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                const SizedBox(height: 2),
                Text(
                  '${shortDate(day)} · ${formatNumber(store.volumeFor(day))} lb',
                  style: const TextStyle(color: kMuted),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: kMuted),
        ],
      ),
    );
  }
}
