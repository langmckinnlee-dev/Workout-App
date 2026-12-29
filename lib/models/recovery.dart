import 'dart:math' as math;

import 'muscle.dart';
import 'workout.dart';

/// Days until a muscle has fully recovered from a hard session. Big muscles
/// usually need longer.
int recoveryDays(MuscleGroup m) => m.large ? 3 : 2;

/// Below this tiredness (0 to 1), a muscle is ready to train again.
const double _kReady = 0.2;

/// How rested a muscle is. This is only an estimate from how many hard sets
/// it did and how many days ago.
class Recovery {
  const Recovery({required this.rested, required this.daysUntilReady});

  /// 0 = just had a hard session, 1 = fully rested.
  final double rested;

  final int daysUntilReady;

  bool get isReady => daysUntilReady == 0;
}

/// How rested every muscle is on [today].
Map<MuscleGroup, Recovery> computeRecovery(
    Map<DateTime, List<Exercise>> workouts, DateTime today) {
  final history = [for (final day in workouts.values) ...day];
  final longest = MuscleGroup.values.map(recoveryDays).reduce(math.max);
  final sessions = [
    for (final MapEntry(key: day, value: exercises) in workouts.entries)
      if (daysBetween(day, today) case final ago
          when ago >= 0 && ago < longest)
        (
          ago: ago,
          stats: computeMuscleStats(exercises,
              history: history, full: kFullSetsDay),
        ),
  ];

  // Tiredness fades evenly over the recovery days.
  double tiredIn(MuscleGroup m, int days) => sessions
      .fold<double>(
          0,
          (sum, s) =>
              sum +
              s.stats.intensity(m) *
                  math.max(0, 1 - (s.ago + days) / recoveryDays(m)))
      .clamp(0, 1);

  return {
    for (final m in MuscleGroup.values)
      m: Recovery(
        rested: 1 - tiredIn(m, 0),
        daysUntilReady: [
          for (var d = 0; d <= recoveryDays(m); d++) d,
        ].firstWhere((d) => tiredIn(m, d) <= _kReady),
      ),
  };
}

/// The last day each muscle was worked, by [today]. Muscles never worked are
/// left out.
Map<MuscleGroup, DateTime> lastTrained(
    Map<DateTime, List<Exercise>> workouts, DateTime today) {
  final last = <MuscleGroup, DateTime>{};
  for (final MapEntry(key: day, value: exercises) in workouts.entries) {
    if (day.isAfter(today)) continue;
    for (final e in exercises) {
      if (!e.sets.any((s) => s.hasReps)) continue;
      final target = targetOf(e);
      for (final m in [...?target?.primary, ...?target?.secondary]) {
        final before = last[m];
        if (before == null || day.isAfter(before)) last[m] = day;
      }
    }
  }
  return last;
}
