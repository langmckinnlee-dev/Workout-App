import 'workout.dart';

String _name(Exercise e) => e.name.trim().toLowerCase();

/// The heaviest set finished for [exercise] with the same equipment (more reps
/// wins a tie), or null if there isn't one. For bodyweight exercises the
/// weight is what was added. Either side of a unilateral set can be the best.
({double weight, int reps})? personalBest(
    Iterable<Exercise> history, Exercise exercise) {
  ({double weight, int reps})? best;
  for (final e in history) {
    if (_name(e) != _name(exercise) ||
        e.equipment != exercise.equipment ||
        e.bodyweight != exercise.bodyweight) {
      continue;
    }
    for (final s in e.sets) {
      for (final (weight, reps) in [
        (s.weight, s.reps),
        (s.rightWeight ?? 0.0, s.rightReps ?? 0),
      ]) {
        if (reps <= 0) continue; // a failed attempt, or no right side
        if (best == null ||
            weight > best.weight ||
            (weight == best.weight && reps > best.reps)) {
          best = (weight: weight, reps: reps);
        }
      }
    }
  }
  return best;
}

/// The most recent exercise called [name], or null if it was never logged.
Exercise? lastLogged(Map<DateTime, List<Exercise>> workouts, String name) {
  final key = name.trim().toLowerCase();
  final days = workouts.keys.toList()..sort((a, b) => b.compareTo(a));
  for (final day in days) {
    for (final e in workouts[day]!.reversed) {
      if (_name(e) == key) return e;
    }
  }
  return null;
}
