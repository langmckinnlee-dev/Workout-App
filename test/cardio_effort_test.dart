import 'package:flutter_application_1/models/cardio_effort.dart';
import 'package:flutter_application_1/models/muscle.dart';
import 'package:flutter_application_1/models/workout.dart';
import 'package:flutter_test/flutter_test.dart';

const _mile = 1609.344;

Exercise _cardio(String name, List<SetEntry> sets, {int intensity = 8}) =>
    Exercise(name,
        cardio: true,
        intensity: intensity,
        primary: [MuscleGroup.quads],
        secondary: [MuscleGroup.glutes])
      ..sets.addAll(sets);

/// An hour at [mph].
double _mets(String name, double mph) =>
    cardioMets(_cardio(name, [SetEntry.time(3600, meters: mph * _mile)]))!;

void main() {
  test('speed gives the published effort', () {
    expect(_mets('Treadmill', 3.1), closeTo(3.8, 0.01));
    expect(_mets('Running', 6.1), closeTo(9.3, 0.01));
    expect(_mets('Stationary Bike', 13), closeTo(8, 0.01));
    // 50 yards a minute.
    expect(
        cardioMets(_cardio(
            'Swimming', [SetEntry.time(600, meters: 500 * 0.9144)])),
        closeTo(8, 0.01));
    // 2:21 per 500 m is about 125 watts.
    expect(cardioMets(_cardio('Rowing Machine', [SetEntry.time(141, meters: 500)])),
        closeTo(7.5, 0.1));
  });

  test('faster is never easier, and a typo has a limit', () {
    for (final name in ['Running', 'Bike', 'Swimming', 'Rowing Machine']) {
      var before = 0.0;
      for (var mph = 0.5; mph < 30; mph += 0.25) {
        final mets = _mets(name, mph);
        expect(mets, greaterThanOrEqualTo(before), reason: '$name $mph');
        before = mets;
      }
      expect(_mets(name, 600), before);
    }
  });

  test('without a distance it goes by the intensity rating', () {
    double felt(String name, int intensity) => cardioMets(
        _cardio(name, [SetEntry.time(600)], intensity: intensity))!;
    expect(felt('Elliptical', 5), 5);
    expect(felt('Elliptical', 8), 9);
    expect(felt('Zumba', 5), 5);
    for (final kind in CardioKind.values) {
      for (var i = 1; i < 10; i++) {
        expect(kind.metsFelt(i), greaterThan(1));
        expect(kind.metsFelt(i + 1), greaterThanOrEqualTo(kind.metsFelt(i)));
      }
    }
  });

  test('the distance of an elliptical does not change its effort', () {
    final near = _cardio('Elliptical', [SetEntry.time(600, meters: 500)]);
    final far = _cardio('Elliptical', [SetEntry.time(600, meters: 5000)]);
    expect(cardioMets(near), cardioMets(far));
  });

  test('recognises the kind of cardio', () {
    expect({
      for (final n in [
        'Treadmill', 'Incline Walk', 'Rowing Machine', 'Jump Rope',
        'Stair Climber', 'Stationary Bike', 'Zumba', 'Trail Run',
      ])
        n: cardioKind(n),
    }, {
      'Treadmill': CardioKind.treadmill,
      'Incline Walk': CardioKind.walking,
      'Rowing Machine': CardioKind.rowing,
      'Jump Rope': CardioKind.jumpRope,
      'Stair Climber': CardioKind.stairs,
      'Stationary Bike': CardioKind.cycling,
      'Zumba': CardioKind.other,
      'Trail Run': CardioKind.running,
    });
  });

  test('stretches with pauses between them share a distance', () {
    final e = _cardio('Running', [
      SetEntry.time(600),
      SetEntry.time(600, pause: 60, meters: 2 * _mile),
      SetEntry.time(1200, meters: 2 * _mile),
    ]);
    final bouts = cardioBouts(e);
    expect([for (final b in bouts) (b.first, b.last, b.seconds)],
        [(0, 1, 1200), (2, 2, 1200)]);
    expect(bouts.first.metsBySpeed(CardioKind.running),
        bouts.last.metsBySpeed(CardioKind.running));
    expect(e.meters, 4 * _mile);
  });

  group('muscles', () {
    double score(Exercise e, [MuscleGroup m = MuscleGroup.quads]) =>
        computeMuscleStats([e]).scores[m]!;
    Exercise run(double miles, {int minutes = 30, int intensity = 8}) =>
        _cardio('Running', [SetEntry.time(minutes * 60, meters: miles * _mile)],
            intensity: intensity);

    test('work is time times effort, and half for helping muscles', () {
      final e = run(3.05); // 6.1 mph, 9.3 METs
      final stats = computeMuscleStats([e]);
      expect(stats.setsPerWeek(MuscleGroup.quads), closeTo(3.49, 0.01));
      expect(stats.setsPerWeek(MuscleGroup.glutes), closeTo(1.74, 0.01));
      expect(score(e), closeTo(3.49, 0.01));
      expect(score(e, MuscleGroup.glutes), closeTo(1.74, 0.01));
    });

    test('faster, longer or harder all count for more', () {
      expect(score(run(4)), greaterThan(score(run(3))));
      expect(score(run(4, minutes: 40)), greaterThan(score(run(3))));
      expect(score(run(3, intensity: 10)), greaterThan(score(run(3))));
    });

    test('the rating is only used once without a distance', () {
      final e = _cardio('Elliptical', [SetEntry.time(960)], intensity: 5);
      expect(score(e), closeTo(1, 0.001)); // 16 min x 5 METs
    });
  });

  test('distance is written in its unit', () {
    expect(formatDistance(3.1 * _mile, DistanceUnit.miles), '3.1 mi');
    expect(formatDistance(10 * _mile, DistanceUnit.miles), '10 mi');
    expect(formatDistance(5000, DistanceUnit.kilometers), '5 km');
    expect(formatDistance(2000, DistanceUnit.meters), '2000 m');
    expect(speedText(CardioKind.running, _mile, 600, DistanceUnit.miles),
        '6.0 mph · 10:00 /mi');
    expect(speedText(CardioKind.cycling, 5000, 600, DistanceUnit.kilometers),
        '30.0 km/h');
    expect(speedText(CardioKind.rowing, 2000, 500, DistanceUnit.meters),
        '2:05 /500 m');
    expect(
        speedText(CardioKind.swimming, 500 * 0.9144, 600, DistanceUnit.yards),
        '2:00 /100 yd');
  });

  test('distance and unit are kept when saved', () {
    final e = _cardio('Running', [SetEntry.time(600, meters: 1500)])
      ..distanceUnit = DistanceUnit.kilometers;
    final loaded = Exercise.fromMap(e.toMap());
    expect(loaded.meters, 1500);
    expect(loaded.distanceUnit, DistanceUnit.kilometers);
    expect(Exercise.fromMap(_cardio('Running', [SetEntry.time(5)]).toMap())
        .distanceUnit, isNull);
  });
}
