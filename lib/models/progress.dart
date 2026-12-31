import 'dart:math' as math;

import 'cardio_effort.dart';
import 'history.dart';
import 'workout.dart';

/// What the progress chart can show for an exercise.
enum ProgressMetric {
  weight('Heaviest'),
  oneRep('Est. max'),
  reps('Most reps'),
  volume('Total'),
  longest('Longest'),
  held('Total time'),
  time('Time'),
  distance('Distance');

  const ProgressMetric(this.label);

  final String label;

  /// The number to draw for one session: pounds, reps, minutes (seconds for
  /// holds), or the exercise's distance unit.
  double valueOf(Exercise exercise, List<SetEntry> sets) => switch (this) {
        weight => heaviest(sets)?.weight ?? 0,
        oneRep => estimatedMax(sets),
        reps => sets.fold(
            0, (most, s) => math.max(most, math.max(s.reps, s.rightReps ?? 0).toDouble())),
        volume => sets.fold(0, (sum, s) => sum + s.volume),
        longest => sets.fold(
            0,
            (most, s) => math.max(
                most,
                math.max(s.holdSeconds ?? 0, s.rightHoldSeconds ?? 0)
                    .toDouble())),
        held => sets.fold(0, (sum, s) => sum + s.heldSeconds),
        time => sets.fold(0, (sum, s) => sum + (s.setSeconds ?? 0)) / 60,
        distance => sets.fold(0.0, (sum, s) => sum + (s.meters ?? 0)) /
            distanceUnitOf(exercise).inMeters,
      };

  /// A value with its unit, e.g. "185 lb".
  String format(Exercise exercise, double value) => switch (this) {
        weight => '${_short(value)} lb',
        oneRep || volume => '${formatNumber(value)} lb',
        reps => '${_short(value)} rep${value == 1 ? '' : 's'}',
        longest || held => formatSeconds(value.round()),
        time => '${formatSeconds((value * 60).round())} min',
        distance => '${_short(value)} ${distanceUnitOf(exercise).label}',
      };

  /// A round number for the side of the chart.
  String formatTick(double value) => this == longest || this == held
      ? formatSeconds(value.round())
      : value >= 1000
          ? formatNumber(value)
          : _short(value);

  static String _short(double value) =>
      formatWeight(double.parse(value.toStringAsFixed(2)));
}

/// What someone could probably lift once, going by their best set (the Epley
/// formula). Sets of more than 12 reps say too little about that.
double estimatedMax(List<SetEntry> sets) {
  double of(double weight, int reps) => reps < 1 || reps > 12
      ? 0
      : reps == 1
          ? weight
          : weight * (1 + reps / 30);
  return sets.fold(
      0,
      (most, s) => math.max(
          most,
          math.max(of(s.weight, s.reps),
              of(s.rightWeight ?? 0, s.rightReps ?? 0))));
}

/// The metrics that say something about [exercise], the best one first.
List<ProgressMetric> metricsFor(Exercise exercise, List<Session> sessions) {
  bool any(ProgressMetric m) =>
      sessions.any((s) => m.valueOf(exercise, s.sets) > 0);
  if (exercise.isTimed) {
    return [
      ProgressMetric.time,
      if (any(ProgressMetric.distance)) ProgressMetric.distance,
    ];
  }
  final weighted = any(ProgressMetric.weight);
  if (exercise.hold) {
    return [
      ProgressMetric.longest,
      ProgressMetric.held,
      if (weighted) ProgressMetric.weight,
    ];
  }
  return [
    if (weighted) ProgressMetric.weight,
    if (!exercise.bodyweight && any(ProgressMetric.oneRep))
      ProgressMetric.oneRep,
    if (exercise.bodyweight || !weighted) ProgressMetric.reps,
    if (any(ProgressMetric.volume)) ProgressMetric.volume,
  ];
}

/// Three to six round numbers that [values] fit between, lowest first.
List<double> chartTicks(Iterable<double> values) {
  final low = values.reduce(math.min);
  final high = values.reduce(math.max);
  final span = high > low ? high - low : math.max(high * 0.2, 1);
  final power =
      math.pow(10, (math.log(span / 3) / math.ln10).floor()).toDouble();
  final step = [1, 2, 5, 10].map((n) => n * power).firstWhere(
        (s) => s * 3 >= span * 0.999,
        orElse: () => 10 * power,
      );
  var first = (low / step + 1e-9).floor();
  var last = (high / step - 1e-9).ceil();
  while (last - first < 2) {
    last++;
    if (last - first < 2 && first > 0) first--;
  }
  return [for (var i = first; i <= last; i++) i * step];
}
