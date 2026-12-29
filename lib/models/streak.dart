import 'workout.dart';

/// The Sunday that starts the week of [day], like in the calendar.
DateTime weekStart(DateTime day) =>
    DateTime(day.year, day.month, day.day - day.weekday % 7);

/// How the user is doing on their goal of [goal] workouts a week.
class WeekStreak {
  WeekStreak(Iterable<DateTime> workoutDays, DateTime today, this.goal) {
    final counts = <DateTime, int>{};
    for (final day in workoutDays.map(dayKey).toSet()) {
      if (day.isAfter(today)) continue;
      counts.update(weekStart(day), (n) => n + 1, ifAbsent: () => 1);
    }
    var week = weekStart(today);
    done = counts[week] ?? 0;
    // This week only counts once it's done, but isn't lost before it's over.
    if (done >= goal) weeks++;
    while (true) {
      week = DateTime(week.year, week.month, week.day - 7);
      if ((counts[week] ?? 0) < goal) break;
      weeks++;
    }
  }

  final int goal;

  /// Days with a workout this week.
  late final int done;

  /// Weeks in a row that reached the goal.
  int weeks = 0;
}
