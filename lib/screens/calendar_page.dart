import 'package:material_ui/material_ui.dart';

import '../data/app_store.dart';
import '../models/workout.dart';
import '../models/workout_summary.dart';
import '../theme.dart';
import '../widgets/live_builder.dart';
import '../widgets/loading_view.dart';
import '../widgets/ui.dart';
import 'workout_page.dart';

class CalendarPage extends StatefulWidget {
  const CalendarPage({super.key, required this.onOpenWorkout});

  /// Opens today's workout. Other days open on top of the calendar.
  final VoidCallback onOpenWorkout;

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

  void _openDay(DateTime day) {
    if (dayKey(day) == dayKey(DateTime.now())) return widget.onOpenWorkout();
    Navigator.push(
      context,
      MaterialPageRoute<void>(
          builder: (_) =>
              WorkoutPage(date: day, onOpenToday: widget.onOpenWorkout)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = AppStore.instance;
    return Scaffold(
      appBar: const PageAppBar('Calendar'),
      body: LiveBuilder(
        listenable: store,
        builder: (context) {
          // Changing a day before it has loaded would save over it.
          if (!store.loaded) return const LoadingView();
          final days = store.workoutDays(month: _month);
          final volume =
              days.fold<double>(0, (sum, d) => sum + store.volumeFor(d));
          return PageBody(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              children: [
                Panel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _monthGrid(store),
                      if (days.isNotEmpty) _legend(store, days),
                    ],
                  ),
                ),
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

  /// The colors used this month and what they mean.
  Widget _legend(AppStore store, List<DateTime> days) {
    final used = {
      for (final day in days) ...workoutTypes(store.exercisesFor(day)),
    };
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Wrap(
        spacing: 16,
        runSpacing: 8,
        children: [
          for (final type in WorkoutType.values)
            if (used.contains(type))
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                        color: typeColor(type), shape: BoxShape.circle),
                  ),
                  const SizedBox(width: 6),
                  Text(type.label, style: const TextStyle(fontSize: 13)),
                ],
              ),
        ],
      ),
    );
  }

  /// A filled circle means there was a workout. Today has a white ring.
  Widget _dayCell(AppStore store, DateTime day, DateTime today) {
    final types = store.hasWorkout(day)
        ? workoutTypes(store.exercisesFor(day))
        : const <WorkoutType>[];
    final isToday = day == today;
    final cell = Semantics(
      button: true,
      label: [shortDate(day), if (types.isNotEmpty) typeLabel(types)]
          .join(', '),
      excludeSemantics: true,
      onTap: () => _openDay(day),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: () => _openDay(day),
        child: Container(
          margin: const EdgeInsets.all(1),
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: isToday ? Colors.white : Colors.transparent,
              width: 2,
            ),
          ),
          child: _TypeMark(
            types,
            shape: const CircleBorder(),
            dotSize: 11,
            child: Text(
              '${day.day}',
              style: TextStyle(
                fontSize: 15,
                color: types.isNotEmpty
                    ? textOn(typeColor(types.first))
                    : (day.isAfter(today) ? kMuted : Colors.white),
                fontWeight: types.isNotEmpty || isToday
                    ? FontWeight.w800
                    : FontWeight.w500,
              ),
            ),
          ),
        ),
      ),
    );
    return types.isEmpty
        ? cell
        : Tooltip(
            message: typeLabel(types), excludeFromSemantics: true, child: cell);
  }

  Widget _workoutRow(AppStore store, DateTime day) {
    final exercises = store.exercisesFor(day);
    final types = workoutTypes(exercises);
    final topSet = topCompoundSet(exercises);
    final volume = store.volumeFor(day);
    final cardio = cardioSeconds(exercises);
    final held = heldSeconds(exercises);
    return Panel(
      padding: const EdgeInsets.all(14),
      onTap: () => _openDay(day),
      child: Row(
        children: [
          SizedBox.square(
            dimension: 50,
            child: _TypeMark(
              types,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
              child: Text(
                '${day.day}',
                style: TextStyle(
                  color: textOn(typeColor(types.first)),
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  typeLabel(types),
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
                  [
                    shortDate(day),
                    if (volume > 0 || (cardio == 0 && held == 0))
                      '${formatNumber(volume)} lb',
                    if (held > 0) '${formatSeconds(held)} held',
                    if (cardio > 0) '${formatMinutes(cardio)} cardio',
                  ].join(' · '),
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

/// A shape in the color of the main workout type. Any other types are small dots
/// on the bottom edge, clear of the number.
class _TypeMark extends StatelessWidget {
  const _TypeMark(
    this.types, {
    required this.shape,
    required this.child,
    this.dotSize = 15,
  });

  final List<WorkoutType> types;
  final ShapeBorder shape;
  final Widget child;
  final double dotSize;

  @override
  Widget build(BuildContext context) => Stack(
        fit: StackFit.expand,
        clipBehavior: Clip.none,
        children: [
          DecoratedBox(
            decoration: ShapeDecoration(
              color: types.isEmpty ? null : typeColor(types.first),
              shape: shape,
            ),
            child: Center(child: child),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: -dotSize / 2,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (final type in types.skip(1))
                  Container(
                    width: dotSize,
                    height: dotSize,
                    decoration: BoxDecoration(
                      color: typeColor(type),
                      shape: BoxShape.circle,
                      border: Border.all(color: kSurface, width: 1.5),
                    ),
                  ),
              ],
            ),
          ),
        ],
      );
}
