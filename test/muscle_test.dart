import 'package:flutter_application_1/models/exercise_library.dart';
import 'package:flutter_application_1/models/muscle.dart';
import 'package:flutter_application_1/models/saved_muscles.dart';
import 'package:flutter_application_1/models/workout.dart';
import 'package:flutter_test/flutter_test.dart';

Exercise _chestLift(
  List<(double, int)> sets, {
  SetOutcome outcome = SetOutcome.completed,
  int intensity = 8,
}) =>
    Exercise(
      'Bench Press',
      primary: [MuscleGroup.lowerChest],
      secondary: [MuscleGroup.triceps],
      intensity: intensity,
    )..sets.addAll([
        for (final (w, r) in sets)
          SetEntry(weight: w, reps: r, outcome: outcome),
      ]);

double _chest(MuscleStats stats) => stats.scores[MuscleGroup.lowerChest] ?? 0;

void main() {
  group('guessing muscles from the name', () {
    test('specific names win over general ones', () {
      expect(muscleTargetFor('Leg Curl')!.primary, [MuscleGroup.hamstrings]);
      expect(muscleTargetFor('Barbell Curl')!.primary, [MuscleGroup.biceps]);
      expect(muscleTargetFor('Romanian Deadlift')!.primary,
          isNot(contains(MuscleGroup.lowerBack)));
      expect(muscleTargetFor('Deadlift')!.primary,
          contains(MuscleGroup.lowerBack));
    });

    test('tells the parts of a muscle apart', () {
      for (final (name, muscle) in [
        ('Smith Machine Incline Press', MuscleGroup.upperChest),
        ('Smith Machine Press', MuscleGroup.lowerChest),
        ('Cable Lateral Raises', MuscleGroup.sideDelts),
        ('Reverse Flies', MuscleGroup.rearDelts),
        ('Machine Shoulder Press', MuscleGroup.frontDelts),
        ('Wide Grip Pulldown', MuscleGroup.lats),
        ('Chest Supported Row', MuscleGroup.upperBack),
        ('Side Lying Leg Raise', MuscleGroup.abductors),
        ('Copenhagen Plank', MuscleGroup.adductors),
        ('Side Plank Dips', MuscleGroup.obliques),
        ('Weighted Sit-Ups', MuscleGroup.abs),
        ('Bench Dips', MuscleGroup.triceps),
        ('Leg Press Calf Raise', MuscleGroup.calves),
      ]) {
        expect(muscleTargetFor(name)!.primary.first, muscle, reason: name);
      }
    });

    test('an unknown name is reported instead of scored', () {
      final e = Exercise('Zzz')..sets.add(SetEntry(weight: 50, reps: 10));
      final stats = computeMuscleStats([e]);
      expect(stats.unmapped, ['Zzz']);
      expect(stats.scores, isEmpty);
    });

    test('cardio counts by time and effort', () {
      final run = Exercise('Running',
          cardio: true,
          primary: [MuscleGroup.quads],
          secondary: [MuscleGroup.glutes])
        ..sets.addAll([
          SetEntry.time(900),
          // 5.1 mph in all, which is 8.5 METs.
          SetEntry.time(300, pause: 60, meters: 1.7 * 1609.344),
        ]);
      final stats = computeMuscleStats([run]);
      expect(stats.setsPerWeek(MuscleGroup.quads), closeTo(2.125, 0.001));
      expect(stats.setsPerWeek(MuscleGroup.glutes), closeTo(1.0625, 0.001));
      expect(stats.intensity(MuscleGroup.quads), greaterThan(0));
    });

    test('cardio without muscles is not reported as unknown', () {
      final stats = computeMuscleStats([
        for (final e in [
          Exercise('Zumba', cardio: true),
          Exercise('Incline Walk'),
          Exercise('Treadmill'),
        ])
          e..sets.add(e.isTimed
              ? SetEntry.time(600)
              : SetEntry(weight: 0, reps: 10)),
      ]);
      expect(stats.unmapped, isEmpty);
      expect(stats.scores, isEmpty);
    });

    test('chosen muscles win over the name', () {
      final e = Exercise('Leg Curl', primary: [MuscleGroup.calves])
        ..sets.add(SetEntry(weight: 50, reps: 10));
      final stats = computeMuscleStats([e]);
      expect(stats.isWorked(MuscleGroup.calves), isTrue);
      expect(stats.isWorked(MuscleGroup.hamstrings), isFalse);
    });
  });

  group('workload', () {
    final history = [
      _chestLift([(200, 10)]),
    ];
    double score(Exercise e) =>
        _chest(computeMuscleStats([e], history: history));

    test('heavier sets count for more', () {
      expect(score(_chestLift([(190, 10)])),
          greaterThan(score(_chestLift([(130, 10)]))));
    });

    test('higher intensity and going to failure count for more', () {
      final normal = score(_chestLift([(200, 10)]));
      expect(score(_chestLift([(200, 10)], intensity: 10)),
          greaterThan(normal));
      expect(score(_chestLift([(200, 10)], outcome: SetOutcome.toFailure)),
          closeTo(normal * kFailureBonus, 1e-9));
    });

    test('logging weighted pull-ups does not wipe out bodyweight ones', () {
      double back(double added, double? bodyWeight) {
        Exercise pullUp(double w) => Exercise('Pull-Up',
            primary: [MuscleGroup.lats])
          ..sets.add(SetEntry(weight: w, reps: 10, bodyWeight: bodyWeight));
        final stats = computeMuscleStats([pullUp(0)],
            history: [pullUp(0), pullUp(added)]);
        return stats.scores[MuscleGroup.lats]!;
      }

      // Without a known body weight there's nothing to compare.
      expect(back(45, null), back(0, null));
      // With one, 180 lb is a bit easier than 225 lb.
      expect(back(45, 180) / back(0, 180), closeTo(0.75, 1e-9));
    });

    test('sets are only compared with the same equipment', () {
      Exercise pushdown(double w, Equipment equipment) =>
          _chestLift([(w, 10)])..equipment = equipment;
      final rope = pushdown(50, Equipment.cableRope);
      final heavierBar = pushdown(100, Equipment.cableStraightBar);
      final heavierRope = pushdown(100, Equipment.cableRope);

      double withHistory(Exercise other) =>
          _chest(computeMuscleStats([rope], history: [rope, other]));
      expect(withHistory(heavierBar), _chest(computeMuscleStats([rope])));
      expect(withHistory(heavierRope), lessThan(withHistory(heavierBar)));
    });

    test('a failed attempt is not a set or a new best', () {
      final attempt = _chestLift([(300, 0)], outcome: SetOutcome.missed);
      final alone = computeMuscleStats([attempt]);
      expect(alone.isWorked(MuscleGroup.lowerChest), isFalse);

      final normal = _chestLift([(200, 10)]);
      expect(_chest(computeMuscleStats([normal], history: [normal, attempt])),
          _chest(computeMuscleStats([normal])));
    });

    test('a set counts as half for helping muscles', () {
      final stats = computeMuscleStats([
        _chestLift([(200, 10), (200, 10), (200, 10)]),
      ], weeks: 2);
      expect(stats.scores[MuscleGroup.triceps],
          closeTo(_chest(stats) / 2, 1e-9));
      expect(stats.setsPerWeek(MuscleGroup.lowerChest), 1.5);
      expect(stats.setsPerWeek(MuscleGroup.triceps), 0.75);
    });

    test('a typo in the history does not make normal sets look light', () {
      final today = [
        _chestLift([(100, 10)]),
      ];
      final normal = _chestLift([(100, 10), (100, 10), (100, 10)]);
      final typo = _chestLift([(1000, 10)]);
      expect(_chest(computeMuscleStats(today, history: [normal, typo])),
          _chest(computeMuscleStats(today, history: [normal])));
    });

    test('is averaged over the weeks in the period', () {
      final e = [
        _chestLift([(200, 10)]),
      ];
      expect(_chest(computeMuscleStats(e, weeks: 4)),
          closeTo(_chest(computeMuscleStats(e)) / 4, 1e-9));
    });

    test('an exercise with no sets counts for nothing', () {
      expect(computeMuscleStats([_chestLift([])]).scores, isEmpty);
    });
  });

  group('heatmap colour', () {
    test('one set is not enough for full red, but plenty of work is', () {
      final one = computeMuscleStats([
        _chestLift([(200, 10)]),
      ]);
      final lots = computeMuscleStats([
        _chestLift(List.filled(25, (200.0, 10))),
      ]);
      expect(one.intensity(MuscleGroup.lowerChest), inExclusiveRange(0, 0.5));
      expect(lots.intensity(MuscleGroup.lowerChest), 1);
    });

    test('an untrained muscle has no colour', () {
      expect(computeMuscleStats([]).intensity(MuscleGroup.lowerChest), 0);
    });
  });

  group('muscles saved by older versions', () {
    MuscleTarget load(String name, List<String> main,
            [List<String> helping = const []]) =>
        parseSavedMuscles(name, main, helping);

    test('a preset gets its current muscles', () {
      final target = load('Lateral Raise', ['shoulders']);
      expect(target.primary, [MuscleGroup.sideDelts]);
    });

    test('a custom exercise is narrowed down by its name', () {
      final target = load('Smith Incline Press', ['chest'], ['shoulders']);
      expect(target.primary, [MuscleGroup.upperChest]);
      expect(target.secondary,
          unorderedEquals([MuscleGroup.lowerChest, MuscleGroup.frontDelts]));
    });

    test('a name that says nothing counts every part', () {
      final target = load('My Lift', ['back', 'biceps']);
      expect(target.primary,
          [MuscleGroup.lats, MuscleGroup.upperBack, MuscleGroup.biceps]);
    });

    test('muscles that still exist are kept as chosen', () {
      final target = load('Back Squat', ['hamstrings'], ['calves']);
      expect(target.primary, [MuscleGroup.hamstrings]);
      expect(target.secondary, [MuscleGroup.calves]);
    });

    test('names it does not know are skipped', () {
      expect(load('My Lift', ['wings', 'quads']).primary, [MuscleGroup.quads]);
    });
  });

  test('every muscle has a preset that targets it', () {
    final covered = {for (final p in kPresetExercises) ...p.primary};
    expect(covered, containsAll(MuscleGroup.values));
  });

  test('no preset lists a muscle twice', () {
    for (final p in kPresetExercises) {
      final all = [...p.primary, ...p.secondary];
      expect(all.toSet(), hasLength(all.length), reason: p.name);
    }
  });

  test('every preset has a unique name and a main muscle', () {
    final names = {for (final p in kPresetExercises) p.name.toLowerCase()};
    expect(names, hasLength(kPresetExercises.length));
    expect(kPresetExercises.where((p) => p.primary.isEmpty), isEmpty);
  });
}
