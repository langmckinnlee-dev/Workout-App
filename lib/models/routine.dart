import 'workout.dart';

/// The same exercise with the same setup, but without any sets. Sets suggest
/// last time's numbers by themselves.
Exercise again(Exercise e) => Exercise(
      e.name,
      primary: e.primary,
      secondary: e.secondary,
      intensity: e.intensity,
      unilateral: e.unilateral,
      bodyweight: e.bodyweight,
      cardio: e.cardio,
      equipment: e.equipment,
      customEquipment: e.customEquipment,
      distanceUnit: e.distanceUnit,
    );

String _key(Exercise e) => e.name.trim().toLowerCase();

/// The newest workouts from before [today] that aren't the same as each other,
/// newest first. Two are the same if they have the same exercises.
List<DateTime> workoutsToRepeat(
    Map<DateTime, List<Exercise>> workouts, DateTime today,
    {int limit = 5}) {
  final days = [
    for (final MapEntry(key: day, value: exercises) in workouts.entries)
      if (day.isBefore(dayKey(today)) && exercises.isNotEmpty) day,
  ]..sort((a, b) => b.compareTo(a));
  final seen = <String>{};
  return days
      .where((day) =>
          seen.add(((workouts[day]!.map(_key).toSet().toList())..sort())
              .join('\n')))
      .take(limit)
      .toList();
}

/// Copies of [from] that aren't in [into] yet.
List<Exercise> missingFrom(List<Exercise> into, Iterable<Exercise> from) {
  final have = into.map(_key).toSet();
  return [
    for (final e in from)
      if (have.add(_key(e))) again(e),
  ];
}
