import 'package:flutter_application_1/data/app_store.dart';
import 'package:flutter_application_1/models/workout.dart';
import 'package:material_ui/material_ui.dart';

import '../theme.dart';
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

  @override
  Widget build(BuildContext context) {
    final store = AppStore.instance;
    final today = dayKey(DateTime.now());
    final daysInMonth = DateTime(_month.year, _month.month + 1, 0).day;
    // Sunday-first grid: DateTime.weekday is Mon=1..Sun=7, so Sun % 7 = 0.
    final leadingBlanks = _month.weekday % 7;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Calendar',
            style: TextStyle(color: kBlue, fontWeight: FontWeight.bold)),
      ),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) => Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    icon: const Icon(Icons.chevron_left),
                    onPressed: () => _changeMonth(-1),
                  ),
                  Text(
                    '${_monthNames[_month.month - 1]} ${_month.year}',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  IconButton(
                    icon: const Icon(Icons.chevron_right),
                    onPressed: () => _changeMonth(1),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  for (final label in _weekdayLabels)
                    Expanded(
                      child: Center(
                        child: Text(label,
                            style: const TextStyle(color: Colors.white54)),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              GridView.count(
                crossAxisCount: 7,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  for (var i = 0; i < leadingBlanks; i++) const SizedBox(),
                  for (var d = 1; d <= daysInMonth; d++)
                    _DayCell(
                      day: DateTime(_month.year, _month.month, d),
                      isToday:
                          dayKey(DateTime(_month.year, _month.month, d)) ==
                              today,
                      hasWorkout: store
                          .hasWorkout(DateTime(_month.year, _month.month, d)),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => WorkoutPage(
                              date: DateTime(_month.year, _month.month, d)),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.day,
    required this.isToday,
    required this.hasWorkout,
    required this.onTap,
  });

  final DateTime day;
  final bool isToday;
  final bool hasWorkout;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          border: isToday ? Border.all(color: kBlue, width: 2) : null,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('${day.day}',
                style: TextStyle(
                    color: isToday ? kBlue : Colors.white,
                    fontWeight: isToday ? FontWeight.bold : null)),
            const SizedBox(height: 4),
            // Green dot = a workout was logged that day.
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: hasWorkout ? kGreen : Colors.transparent,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
