import 'package:flutter_application_1/models/exercise_library.dart';
import 'package:flutter_application_1/models/muscle_group.dart';
import 'package:flutter_application_1/models/workout.dart';
import 'package:flutter_application_1/models/workout_summary.dart';
import 'package:flutter_test/flutter_test.dart';

Exercise _lift(String name, {int sets = 3, double weight = 100, int reps = 8}) {
  final preset =
      kPresetExercises.where((p) => p.name == name).firstOrNull;
  return (preset?.toExercise() ?? Exercise(name))
    ..sets.addAll([
      for (var i = 0; i < sets; i++) SetEntry(weight: weight, reps: reps),
    ]);
}

String _type(List<String> names) =>
    typeLabel(workoutTypes([for (final n in names) _lift(n)]));

void main() {
  test('names the type of workout', () {
    for (final (names, type) in [
      (['Incline Bench Press', 'Dumbbell Bench Press', 'Chest Dip', 'Tricep Pushdown'], 'Push'),
      (['Incline Bench Press', 'Supline Press', 'Tricep Pushdown', 'Cable Lateral Raise'], 'Push'),
      (['Smith Machine Chest Supported Row', 'Preacher Curl', 'Cable Lateral raises'], 'Pull'),
      (['Deadlift', 'Preacher Curl', 'Lat Pulldown', 'Back Extension'], 'Pull'),
      (['Back Squat', 'Leg Extension', 'Standing Calf Raise', 'Prone Leg Curl'], 'Legs'),
      (['Back Squat', 'Hip abduction', 'Hip Adduction', 'Hamstring Curl'], 'Legs'),
      (['Deadlift', 'Leg Press', 'Leg Curl'], 'Lower'),
      (['Bench Press', 'Barbell Row', 'Overhead Press', 'Pull-Up'], 'Upper'),
      (['Barbell Curl', 'Tricep Pushdown'], 'Arms'),
      (['Barbell Curl', 'Hammer Curl'], 'Arms'),
      (['Skull Crusher', 'Tricep Pushdown', 'Crunch'], 'Arms + Abs'),
      (['Bench Press', 'Dumbbell Fly', 'Barbell Row', 'Lat Pulldown'], 'Chest & Back'),
      (['Bench Press', 'Pec Deck', 'Deadlift', 'Pull-Up'], 'Chest & Back'),
      (['Bench Press', 'Chest Dip', 'Barbell Row', 'Lat Pulldown', 'Barbell Curl', 'Skull Crusher'], 'Upper'),
      (['Bench Press', 'Chest Dip', 'Tricep Pushdown', 'Skull Crusher'], 'Push'),
      (['Back Squat', 'Leg Press', 'Bench Press', 'Barbell Row'], 'Full body'),
      (['Back Squat', 'Leg Curl', 'Bench Press', 'Chest Dip'], 'Push + Legs'),
      (['Back Squat', 'Leg Curl', 'Crunch'], 'Legs + Abs'),
      (['Plank', 'Russian Twist'], 'Abs'),
      (['Treadmill'], 'Cardio'),
      (['Incline Walk'], 'Cardio'),
      (['Bench Press', 'Rowing Machine'], 'Push + Cardio'),
      (['Walking Lunge', 'Leg Curl'], 'Legs'),
      (['Zzz'], 'Workout'),
    ]) {
      expect(_type(names), type, reason: '$names');
    }
  });

  test('a few sets of something else do not change the type', () {
    expect(
        workoutTypes([
          _lift('Bench Press', sets: 5),
          _lift('Overhead Press', sets: 5),
          _lift('Face Pull', sets: 3),
        ]),
        [WorkoutType.push]);
  });

  test('anything added as cardio counts as cardio', () {
    final zumba = Exercise.fromMap(Exercise('Zumba', cardio: true).toMap())
      ..sets.add(SetEntry.time(1800));
    expect(workoutTypes([zumba]), [WorkoutType.cardio]);
  });

  test('choosing that it is not cardio wins over the name', () {
    final e = Exercise('Bike Crunch',
        cardio: false, primary: [MuscleGroup.abs])
      ..sets.add(SetEntry(weight: 0, reps: 20));
    expect(workoutTypes([e]), [WorkoutType.abs]);
  });

  test('works before any set is logged', () {
    expect(workoutTypes([_lift('Back Squat', sets: 0)]), [WorkoutType.legs]);
  });

  group('the top compound set', () {
    test('is the heaviest one, and skips isolation lifts', () {
      expect(
          topCompoundSet([
            _lift('Bench Press', weight: 185, reps: 5),
            _lift('Chest Dip', weight: 25),
            _lift('Leg Press Calf Raise', weight: 400),
            _lift('Bench Press', weight: 185, reps: 6),
          ]),
          'Bench Press · 185 lb × 6');
    });

    test('is left out when there was no compound lift', () {
      expect(topCompoundSet([_lift('Preacher Curl'), _lift('Plank')]), isNull);
      expect(topCompoundSet([]), isNull);
    });

    test('ignores failed attempts', () {
      expect(
          topCompoundSet([
            _lift('Back Squat', weight: 225, reps: 5)
              ..sets.add(SetEntry(
                  weight: 315, reps: 0, outcome: SetOutcome.missed)),
          ]),
          'Back Squat · 225 lb × 5');
    });

    test('counts body weight', () {
      final pullUp = _lift('Pull-Up', sets: 0)
        ..sets.add(SetEntry(weight: 25, reps: 6, bodyWeight: 180));
      expect(topCompoundSet([_lift('Barbell Row', weight: 135), pullUp]),
          'Pull-Up · BW + 25 lb × 6');
    });
  });
}
