import 'cardio.dart';
import 'workout.dart';

// How hard cardio is, in METs: how many times more energy it takes than sitting
// still. The numbers come from the 2024 Adult Compendium of Physical Activities
// (pacompendium.com). A range of speeds there is one point in its middle here.

typedef _Curve = List<(double, double)>;

/// Miles an hour -> METs. Around 4 to 5 mph people either walk or run, so those
/// are in between the two.
const _Curve _onFoot = [
  (1.5, 2.3), (2.2, 2.8), (2.5, 3.0), (3.1, 3.8), (3.7, 4.8), (4.2, 6.0),
  (4.7, 7.4), (5.1, 8.5), (5.6, 9.0), (6.1, 9.3), (6.7, 10.5), (7.0, 11.0),
  (7.5, 11.8), (8.0, 12.0), (8.6, 12.5), (9.0, 13.0), (10.0, 14.8),
  (11.0, 16.8), (12.0, 18.5),
];
const _Curve _byBike = [
  (5.5, 3.5), (9.4, 5.8), (11, 6.8), (13, 8.0), (15, 10.0), (17.5, 12.0),
  (20, 16.8),
];

/// Yards a minute -> METs, for the front crawl.
const _Curve _bySwimming = [(37.5, 5.8), (50, 8.0), (75, 10.5), (90, 14.5)];

/// Watts -> METs, for a rowing machine.
const _Curve _byRowing = [(75, 5.0), (125, 7.5), (175, 11.0), (225, 14.0)];

/// The value of [curve] at [x], in a straight line between its points. Ends at
/// the first and last point, so a typo can't give a huge effort.
double _at(_Curve curve, double x) {
  if (x <= curve.first.$1) return curve.first.$2;
  for (var i = 1; i < curve.length; i++) {
    final (x0, y0) = curve[i - 1];
    final (x1, y1) = curve[i];
    if (x <= x1) return y0 + (y1 - y0) * (x - x0) / (x1 - x0);
  }
  return curve.last.$2;
}

/// The kinds of cardio, with the METs of a moderate and a vigorous session.
/// Those are used when there is no speed to go by.
enum CardioKind {
  jumpRope(9.0, 11.0, ['jump rope', 'rope', 'skipping']),

  /// The Compendium only has the vigorous value; the other is an estimate.
  stairs(6.5, 9.3, ['stair', 'stairmaster', 'stair master', 'stepper']),
  elliptical(5.0, 9.0, ['elliptical', 'cross trainer']),
  rowing(5.0, 7.5, ['rowing', 'rower', 'row', 'erg']),
  swimming(5.8, 9.8, ['swim', 'swimming']),
  cycling(6.0, 9.0, ['bike', 'biking', 'cycling', 'cycle', 'bicycle', 'spin',
    'spinning']),
  walking(3.8, 5.5, ['walk', 'walking', 'hike', 'hiking']),
  running(7.5, 10.5, ['run', 'running', 'jog', 'jogging', 'sprint']),
  treadmill(4.8, 9.3, ['treadmill']),
  other(5.0, 7.5, []);

  const CardioKind(this.moderate, this.vigorous, this.words);

  final double moderate;
  final double vigorous;

  /// Words in the exercise's name that mean this kind.
  final List<String> words;

  bool get isOnFoot =>
      this == walking || this == running || this == treadmill;

  /// Whether it's normal to measure a distance.
  bool get hasDistance => this != jumpRope && this != stairs;

  /// The unit to start with. The user can choose another.
  DistanceUnit get usualUnit => switch (this) {
        rowing => DistanceUnit.meters,
        swimming => DistanceUnit.yards,
        _ => DistanceUnit.miles,
      };

  /// METs at this speed, or null if speed doesn't say how hard this is (an
  /// elliptical's "distance" is different on every machine).
  double? metsAt(double metersPerSecond) {
    final mph = metersPerSecond * 3600 / DistanceUnit.miles.inMeters;
    return switch (this) {
      walking || running || treadmill => _at(_onFoot, mph),
      cycling => _at(_byBike, mph),
      swimming => _at(
          _bySwimming, metersPerSecond * 60 / DistanceUnit.yards.inMeters),
      // Concept2's formula for turning a pace into watts.
      rowing => _at(_byRowing,
          2.8 * metersPerSecond * metersPerSecond * metersPerSecond),
      _ => null,
    };
  }

  /// METs going by how hard it felt: 5 is moderate and 8 is vigorous.
  double metsFelt(int intensity) {
    final mets = moderate + (vigorous - moderate) * (intensity - 5) / 3;
    return mets < moderate / 2 ? moderate / 2 : mets;
  }
}

CardioKind cardioKind(String exerciseName) {
  final name = simpleName(exerciseName);
  return CardioKind.values.firstWhere(
    (k) => k.words.isNotEmpty && wordPattern(k.words).hasMatch(name),
    orElse: () => CardioKind.other,
  );
}

/// The unit [e]'s distances are shown in.
DistanceUnit distanceUnitOf(Exercise e) =>
    e.distanceUnit ?? cardioKind(e.name).usualUnit;

/// One go at a cardio exercise: the stretches of time with only pauses between
/// them. They share one distance, because that's what a machine or watch shows
/// at the end.
class CardioBout {
  const CardioBout(this.first, this.last, this.seconds, this.meters);

  /// Where its stretches are in [Exercise.sets].
  final int first;
  final int last;

  /// Without the pauses.
  final int seconds;

  /// Null if no distance was entered.
  final double? meters;

  /// METs from the speed, or null if that isn't known.
  double? metsBySpeed(CardioKind kind) {
    final meters = this.meters;
    return meters == null || seconds <= 0 ? null : kind.metsAt(meters / seconds);
  }
}

List<CardioBout> cardioBouts(Exercise e) {
  final bouts = <CardioBout>[];
  if (!e.isTimed) return bouts;
  for (final (i, s) in e.sets.indexed) {
    final before =
        i > 0 && s.restSeconds != null ? bouts.removeLast() : null;
    final meters = (before?.meters ?? 0) + (s.meters ?? 0);
    bouts.add(CardioBout(before?.first ?? i, i,
        (before?.seconds ?? 0) + (s.setSeconds ?? 0), meters > 0 ? meters : null));
  }
  return bouts;
}

/// The METs of all of [e] together, or null if nothing is logged.
double? cardioMets(Exercise e) {
  if (e.seconds <= 0) return null;
  final kind = cardioKind(e.name);
  final felt = kind.metsFelt(e.intensity);
  return cardioBouts(e).fold<double>(
          0, (sum, b) => sum + b.seconds * (b.metsBySpeed(kind) ?? felt)) /
      e.seconds;
}

/// How fast it was, the way it's usually given for this kind of cardio:
/// "6.0 mph · 10:00 /mi", "2:05 /500 m" or "1:50 /100 yd".
String speedText(
    CardioKind kind, double meters, int seconds, DistanceUnit unit) {
  String pace(int per) =>
      formatSeconds((seconds * per * unit.inMeters / meters).round());
  if (unit.isShort) {
    final per = kind == CardioKind.rowing ? 500 : 100;
    return '${pace(per)} /$per ${unit.label}';
  }
  final speed = meters / unit.inMeters / (seconds / 3600);
  return [
    '${speed.toStringAsFixed(1)} '
        '${unit == DistanceUnit.miles ? 'mph' : 'km/h'}',
    if (kind.isOnFoot) '${pace(1)} /${unit.label}',
  ].join(' · ');
}
