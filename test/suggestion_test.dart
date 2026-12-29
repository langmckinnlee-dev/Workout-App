import 'package:flutter_application_1/models/exercise_library.dart';
import 'package:flutter_application_1/models/suggestion.dart';
import 'package:flutter_application_1/models/workout.dart';
import 'package:flutter_application_1/models/workout_summary.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final today = DateTime(2026, 12, 16);
  List<Exercise> hard(List<String> names) => [
        for (final name in names)
          kPresetExercises.firstWhere((p) => p.name == name).toExercise()
            ..sets.addAll([
              for (var i = 0; i < 6; i++) SetEntry(weight: 100, reps: 10),
            ]),
      ];
  final push = hard(['Bench Press', 'Overhead Press']);
  final pull = hard(['Pull-Up', 'Barbell Row', 'Barbell Curl']);
  final legs = hard(['Back Squat', 'Romanian Deadlift']);
  DateTime ago(int days) => DateTime(2026, 12, 16 - days);

  test('suggests what has rested longest', () {
    expect(suggestWorkout({}, today), isNull);
    expect(
        suggestWorkout({ago(6): legs, ago(5): push, ago(4): pull}, today),
        (type: WorkoutType.legs, daysAgo: 6));
    expect(suggestWorkout({ago(1): push, ago(5): pull, ago(4): legs}, today),
        (type: WorkoutType.pull, daysAgo: 5));
  });

  test('suggests rest when everything is tired', () {
    expect(suggestWorkout({ago(0): [...push, ...pull, ...legs]}, today)?.type,
        isNull);
  });
}
