import 'package:flutter_application_1/models/muscle.dart';
import 'package:flutter_application_1/models/recovery.dart';
import 'package:flutter_application_1/models/workout.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final today = DateTime(2026, 3, 9); // the day after US clocks change

  Exercise lift(int sets, {int reps = 10}) => Exercise(
        'Test lift',
        primary: [MuscleGroup.quads, MuscleGroup.calves],
        secondary: [MuscleGroup.abs],
      )..sets.addAll([
          for (var i = 0; i < sets; i++) SetEntry(weight: 100, reps: reps),
        ]);

  Map<MuscleGroup, Recovery> after(int days, Exercise e) => computeRecovery({
        DateTime(today.year, today.month, today.day - days): [e],
      }, today);

  test('a muscle that was not trained is rested', () {
    final recovery = computeRecovery({}, today);
    expect(recovery.keys, containsAll(MuscleGroup.values));
    expect(recovery.values.every((r) => r.isReady && r.rested == 1), isTrue);
  });

  test('a hard session wears a muscle out, and big muscles need longer', () {
    final r = after(0, lift(10));
    expect(r[MuscleGroup.quads]!.rested, 0);
    expect(r[MuscleGroup.quads]!.daysUntilReady, 3);
    expect(r[MuscleGroup.calves]!.daysUntilReady, 2);
  });

  test('helping muscles tire less', () {
    final r = after(0, lift(6));
    expect(r[MuscleGroup.abs]!.rested,
        greaterThan(r[MuscleGroup.calves]!.rested));
  });

  test('it gets better every day', () {
    final rested = [
      for (var d = 0; d < 4; d++) after(d, lift(10))[MuscleGroup.quads]!.rested,
    ];
    expect(rested, [0, closeTo(1 / 3, 1e-9), closeTo(2 / 3, 1e-9), 1]);
  });

  test('one light set does not need any rest', () {
    expect(after(0, lift(1))[MuscleGroup.quads]!.isReady, isTrue);
  });

  test('knows when each muscle was last trained', () {
    final last = lastTrained({
      DateTime(2026, 3, 1): [lift(3)],
      DateTime(2026, 3, 5): [lift(3)],
      DateTime(2026, 3, 8): [lift(3, reps: 0)], // only failed attempts
    }, today);
    expect(last[MuscleGroup.quads], DateTime(2026, 3, 5));
    expect(last[MuscleGroup.abs], DateTime(2026, 3, 5));
    expect(last.containsKey(MuscleGroup.lats), isFalse);
  });

  test('days are counted right across a clock change', () {
    expect(daysBetween(DateTime(2026, 3, 7), today), 2);
    expect(daysBetween(DateTime(2026, 10, 31), DateTime(2026, 11, 2, 23)), 2);
  });
}
