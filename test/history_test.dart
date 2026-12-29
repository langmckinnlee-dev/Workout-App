import 'package:flutter_application_1/models/history.dart';
import 'package:flutter_application_1/models/workout.dart';
import 'package:flutter_test/flutter_test.dart';

Exercise _bench(List<SetEntry> sets, {Equipment? equipment}) =>
    Exercise('Bench Press', equipment: equipment)..sets.addAll(sets);

void main() {
  group('personal best', () {
    test('is the heaviest finished set, then the most reps', () {
      final history = [
        _bench([
          SetEntry(weight: 185, reps: 8),
          SetEntry(weight: 205, reps: 2),
        ]),
        _bench([
          SetEntry(weight: 205, reps: 3),
          SetEntry(weight: 225, reps: 0, outcome: SetOutcome.missed),
        ]),
      ];
      expect(personalBest(history, _bench([])), (weight: 205.0, reps: 3));
    });

    test('is separate for each piece of equipment', () {
      final history = [
        _bench([SetEntry(weight: 205, reps: 3)], equipment: Equipment.barbell),
        _bench([SetEntry(weight: 80, reps: 8)], equipment: Equipment.dumbbell),
      ];
      expect(personalBest(history, _bench([], equipment: Equipment.dumbbell)),
          (weight: 80.0, reps: 8));
      expect(personalBest(history, _bench([])), isNull);
    });

    test('is separate for each custom equipment name', () {
      Exercise other(String name, List<SetEntry> sets) =>
          _bench(sets, equipment: Equipment.other)..customEquipment = name;
      final history = [
        other('Axle bar', [SetEntry(weight: 150, reps: 5)]),
        other('Swiss bar', [SetEntry(weight: 170, reps: 5)]),
      ];
      expect(personalBest(history, other('axle bar', [])),
          (weight: 150.0, reps: 5));
      expect(customEquipment([...history, other('axle bar', [])]),
          ['axle bar', 'Swiss bar']);
    });

    test('can come from the right side', () {
      final history = [
        _bench([
          SetEntry(weight: 40, reps: 8, rightWeight: 45, rightReps: 6),
        ]),
      ];
      expect(personalBest(history, _bench([])), (weight: 45.0, reps: 6));
    });
  });

  test('last logged finds the newest day, whatever the map order', () {
    final workouts = {
      DateTime(2026, 12, 10): [_bench([], equipment: Equipment.dumbbell)],
      DateTime(2026, 12, 20): [_bench([], equipment: Equipment.barbell)],
      DateTime(2026, 12, 1): [_bench([])],
    };
    expect(lastLogged(workouts, ' bench press ')!.equipment,
        Equipment.barbell);
    expect(lastLogged(workouts, 'Squat'), isNull);
  });
}
