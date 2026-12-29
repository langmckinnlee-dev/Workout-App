import 'package:flutter_application_1/models/fun_fact.dart';
import 'package:flutter_application_1/models/muscle_group.dart';
import 'package:flutter_application_1/models/workout.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('volume', () {
    test('adds up weight x reps over every set', () {
      final e = Exercise('Bench')
        ..sets.addAll([
          SetEntry(weight: 100, reps: 10),
          SetEntry(weight: 110, reps: 5),
        ]);
      expect(e.volume, 1550);
    });

    test('counts both sides of a unilateral set', () {
      final s = SetEntry(weight: 40, reps: 10, rightWeight: 35, rightReps: 8);
      expect(s.volume, 680);
    });
  });

  group('bodyweight volume', () {
    test('includes your body weight and anything added', () {
      expect(SetEntry(weight: 0, reps: 10, bodyWeight: 180).volume, 1800);
      expect(SetEntry(weight: 25, reps: 10, bodyWeight: 180).volume, 2050);
    });

    test('counts your body weight on each side of a unilateral set', () {
      final s = SetEntry(
          weight: 0, reps: 5, rightWeight: 10, rightReps: 4, bodyWeight: 100);
      expect(s.volume, 500 + 440);
    });
  });

  group('saving and loading', () {
    test('an exercise comes back the same', () {
      final original = Exercise(
        'Lunge',
        primary: [MuscleGroup.quads],
        secondary: [MuscleGroup.glutes],
        intensity: 6,
        unilateral: true,
        bodyweight: true,
        equipment: Equipment.dumbbell,
      )..sets.addAll([
          SetEntry(
            weight: 40,
            reps: 10,
            rightWeight: 37.5,
            rightReps: 9,
            outcome: SetOutcome.toFailure,
            bodyWeight: 180.5,
            setSeconds: 42,
            restSeconds: 95,
          ),
          SetEntry(weight: 60, reps: 0, outcome: SetOutcome.missed),
        ]);

      final loaded = Exercise.fromMap(original.toMap());

      expect(loaded.id, original.id);
      expect(loaded.primary, [MuscleGroup.quads]);
      expect(loaded.secondary, [MuscleGroup.glutes]);
      expect(loaded.sets.first.rightWeight, 37.5);
      expect(loaded.bodyweight, isTrue);
      expect(loaded.equipment, Equipment.dumbbell);
      expect(loaded.sets.first.bodyWeight, 180.5);
      expect(loaded.sets.first.setSeconds, 42);
      expect(loaded.sets.first.restSeconds, 95);
      expect(loaded.sets.first.outcome, SetOutcome.toFailure);
      expect(loaded.sets.last.outcome, SetOutcome.missed);
      expect(loaded.toMap(), original.toMap());
    });

    test('an old workout without the newer fields still loads', () {
      final e = Exercise.fromMap({
        'name': 'Bench',
        'sets': [
          {'weight': 135, 'reps': 8},
        ],
      }, index: 2);

      expect(e.id, 'old-2');
      expect(e.intensity, 8);
      expect(e.sets.single.outcome, SetOutcome.completed);
      expect(e.unilateral, isFalse);
      expect(e.sets.single.isUnilateral, isFalse);
      expect(e.volume, 1080);
    });

    test('an old exercise taken to failure marks each of its sets', () {
      final e = Exercise.fromMap({
        'name': 'Bench',
        'toFailure': true,
        'sets': [
          {'weight': 135, 'reps': 8},
          {'weight': 135, 'reps': 6},
        ],
      });
      expect(e.sets.map((s) => s.outcome),
          everyElement(SetOutcome.toFailure));
      expect(Exercise.fromMap(e.toMap()).sets.last.outcome,
          SetOutcome.toFailure);
    });

    test('custom equipment keeps its name', () {
      final e = Exercise('Bench',
          equipment: Equipment.other, customEquipment: 'Axle bar');
      expect(Exercise.fromMap(e.toMap()).equipmentName, 'Axle bar');
      expect(Exercise('Bench', equipment: Equipment.other).equipmentName,
          'Other');
    });

    test('unknown muscle names are skipped', () {
      final e = Exercise.fromMap({
        'name': 'Bench',
        'primary': ['chest', 'not a muscle'],
      });
      expect(e.primary, [MuscleGroup.lowerChest]);
      expect(e.secondary, [MuscleGroup.upperChest]);
    });
  });

  test('every word in an exercise name gets a capital letter', () {
    for (final (typed, fixed) in [
      ('hip abduction', 'Hip Abduction'),
      ('Cable Lateral raises (single-arm)', 'Cable Lateral Raises (Single-Arm)'),
      ("farmer's walk", "Farmer's Walk"),
      ('RDL', 'RDL'),
      ('ez bar curl w/ 21s', 'Ez Bar Curl W/ 21s'),
      ('élévation latérale', 'Élévation Latérale'),
      ('', ''),
    ]) {
      expect(titleCase(typed), fixed);
      // Past workouts are matched by the lowercase name.
      expect(fixed.toLowerCase(), typed.toLowerCase());
    }
  });

  test('names in past workouts are fixed when they load', () {
    final e = Exercise.fromMap({'name': 'prone leg curl'});
    expect(e.name, 'Prone Leg Curl');
  });

  test('new exercises get different ids, even with the same name', () {
    final ids = {for (var i = 0; i < 100; i++) Exercise('Bench').id};
    expect(ids, hasLength(100));
  });

  test('a day id turns back into the same day', () {
    final day = DateTime(2026, 3, 7, 18, 30);
    expect(dayId(day), '2026-03-07');
    expect(DateTime.parse(dayId(day)), dayKey(day));
  });

  test('big numbers get commas', () {
    expect(formatNumber(950), '950');
    expect(formatNumber(7800.4), '7,800');
    expect(formatNumber(1234567), '1,234,567');
  });

  test('totals are compared to something heavy', () {
    expect(heavyComparison(500), isNull);
    expect(heavyComparison(1100), 'About 1 grand piano');
    expect(heavyComparison(156195), 'About 13 elephants');
  });

  test('times are shown as minutes and seconds', () {
    expect(formatSeconds(5), '0:05');
    expect(formatSeconds(95), '1:35');
  });

  test('weights only show decimals when they have them', () {
    expect(formatWeight(135), '135');
    expect(formatWeight(37.5), '37.5');
  });
}
