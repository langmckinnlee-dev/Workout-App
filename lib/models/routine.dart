import 'exercise_library.dart';
import 'workout.dart';
import 'workout_summary.dart';

/// The same exercise with the same setup, but without any sets. Sets suggest
/// last time's numbers by themselves.
///
/// Planks were logged by reps before there were holds, and become one here.
Exercise again(Exercise e) {
  final newHold = !e.hold &&
      kPresetExercises.any((p) => p.hold && p.name.toLowerCase() == e.key);
  return Exercise(
    e.name,
    primary: e.primary,
    secondary: e.secondary,
    intensity: e.intensity,
    unilateral: e.unilateral,
    bodyweight: e.bodyweight || newHold,
    hold: e.hold || newHold,
    cardio: e.cardio,
    equipment: e.equipment,
    customEquipment: e.customEquipment,
    distanceUnit: e.distanceUnit,
    note: e.note,
  );
}

/// The kind of workout, without the abs or cardio that was added to it: a leg
/// day with abs is still a leg day.
String _kind(List<Exercise> exercises) {
  final types = workoutTypes(exercises);
  final main = types
      .where((t) => t != WorkoutType.abs && t != WorkoutType.cardio)
      .toList();
  return typeLabel(main.isEmpty ? [types.first] : main);
}

/// The last workout of each kind from before [today], newest first.
List<DateTime> workoutsToRepeat(
    Map<DateTime, List<Exercise>> workouts, DateTime today) {
  final days = [
    for (final MapEntry(key: day, value: exercises) in workouts.entries)
      if (day.isBefore(dayKey(today)) && exercises.isNotEmpty) day,
  ]..sort((a, b) => b.compareTo(a));
  final seen = <String>{};
  return days.where((day) => seen.add(_kind(workouts[day]!))).toList();
}

/// Copies of [from] that aren't in [into] yet.
List<Exercise> missingFrom(List<Exercise> into, Iterable<Exercise> from) {
  final have = {for (final e in into) e.key};
  return [
    for (final e in from)
      if (have.add(e.key)) again(e),
  ];
}

/// A list of exercises the user saved to do more often, e.g. "Leg day".
class Routine {
  const Routine(this.name, this.exercises);

  final String name;

  /// Without sets.
  final List<Exercise> exercises;

  /// Two routines can't have the same name.
  static String keyOf(String name) => name.trim().toLowerCase();

  Map<String, dynamic> toMap() => {
        'name': name,
        'exercises': [for (final e in exercises) e.toMap()],
      };

  /// Null if it can't be read, e.g. because it's from a newer version.
  static Routine? fromMap(Object? m) {
    try {
      final map = m as Map;
      return Routine(map['name'] as String, [
        for (final e in map['exercises'] as List)
          Exercise.fromMap(Map<String, dynamic>.from(e as Map)),
      ]);
    } catch (_) {
      return null;
    }
  }
}

const _starters = {
  'Full body': ['Leg Press', 'Machine Chest Press', 'Lat Pulldown', //
    'Dumbbell Shoulder Press', 'Leg Curl', 'Plank'],
  'Push': ['Bench Press', 'Overhead Press', 'Incline Dumbbell Press',
    'Lateral Raise', 'Tricep Pushdown'],
  'Pull': ['Lat Pulldown', 'Seated Cable Row', 'Face Pull', 'Dumbbell Curl',
    'Hammer Curl'],
  'Legs': ['Back Squat', 'Romanian Deadlift', 'Leg Press', 'Leg Curl',
    'Standing Calf Raise'],
};

/// Simple workouts for someone who hasn't logged much yet.
List<Routine> starterRoutines() => [
      for (final MapEntry(key: name, value: exercises) in _starters.entries)
        Routine(name, [
          for (final e in exercises)
            kPresetExercises.firstWhere((p) => p.name == e).toExercise(),
        ]),
    ];
