import 'dart:math' as math;

import 'cardio.dart';
import 'cardio_effort.dart';
import 'muscle_target.dart';
import 'muscle_group.dart';
import 'workout.dart';

export 'muscle_group.dart';
export 'muscle_target.dart';

// ---- scoring knobs (tweak these) -------------------------------------------

/// Hard sets a week that give a muscle the brightest colour. Around 10 to 20 is
/// a common target, and more than that adds little.
const double kFullSetsWeek = 20;

/// The same for a single day.
const double kFullSetsDay = 8;

/// Cardio work is minutes x METs, and this much of it counts as one set for the
/// muscles it works. That is 10 minutes of slow running (8 METs), or about 20
/// of easy walking. There is no agreed way to compare cardio with lifting, so
/// this is a choice.
const double kCardioWorkPerSet = 80;

/// How many sets the cardio in [e] counts as.
double cardioSets(Exercise e) =>
    e.seconds / 60 * (cardioMets(e) ?? 0) / kCardioWorkPerSet;

/// The same, but with how hard it felt included for every part. The METs of a
/// part without a known speed already come from that, so it isn't used twice.
double _hardCardioSets(Exercise e) {
  final kind = cardioKind(e.name);
  final felt = kind.metsFelt(e.intensity);
  return cardioBouts(e).fold(0, (sum, bout) {
    final bySpeed = bout.metsBySpeed(kind);
    final mets = bySpeed == null ? felt : bySpeed * _exerciseMultiplier(e);
    return sum + bout.seconds / 60 * mets / kCardioWorkPerSet;
  });
}

/// A hold of this many seconds counts as one hard set. A normal set of 10 reps
/// keeps a muscle working for about as long, and 3 to 5 of these holds are the
/// 80 to 150 seconds a session that Lum and Barbosa (2019) suggest for building
/// muscle. There is no exact way to compare the two, so this is a choice.
const int kHoldSecondsPerSet = 30;

/// One hold never counts as more than this many sets (reached at 3 minutes).
const double kMaxHoldSets = 2;

/// How many hard sets a hold of [seconds] counts as. Up to 30 seconds every
/// second counts the same. After that they add as little as extra reps do in
/// [_repFactor], because a hold that can go on for so long is an easy one.
double holdCredit(num seconds) {
  final sets = seconds / kHoldSecondsPerSet;
  return sets <= 1
      ? math.max(0, sets.toDouble())
      : math.min(kMaxHoldSets, 1 + 0.2 * (sets - 1));
}

/// The same for a whole set. Two sides count as the average of both, because
/// each of them only worked its own muscles.
double _holdFactor(SetEntry s) => s.isUnilateral
    ? (holdCredit(s.holdSeconds ?? 0) + holdCredit(s.rightHoldSeconds ?? 0)) / 2
    : holdCredit(s.holdSeconds ?? 0);

double _bonus(SetEntry s) =>
    s.outcome == SetOutcome.completed ? 1.0 : kFailureBonus;

/// How many hard sets the holds in [e] count as. [heaviest] is the most weight
/// (added weight, for bodyweight exercises) you ever held in this exercise.
///
/// It only goes by the time, the weight and whether it was to failure, so there
/// is no intensity to rate.
double holdSets(Exercise e, {double heaviest = 0}) => e.sets.fold(
    0,
    (sum, s) =>
        sum +
        _holdLoad(e, s, heaviest + (s.bodyWeight ?? 0)) *
            _holdFactor(s) *
            _bonus(s));

/// The weight of a hold compared with the [heaviest]: half of that is half the
/// work. 1 if they can't be compared, e.g. without knowing your body weight.
double _holdLoad(Exercise e, SetEntry s, double? heaviest) =>
    heaviest == null ||
            heaviest <= 0 ||
            (e.bodyweight && s.bodyWeight == null)
        ? 1
        : (s.totalLoad / heaviest).clamp(kMinEffort, 1.0);

/// A set counts as this much for the muscles that only help.
const double kHelpingShare = 0.5;

/// A very light set still counts for this much of a hard set.
const double kMinEffort = 0.2;

/// Sets with no known weight at all count as this much of a hard set.
const double kBodyweightEffort = 0.8;

/// Going to failure (or missing a rep) multiplies the set's workload by this.
const double kFailureBonus = 1.15;

/// Sets are only compared with others that share this key. Different equipment
/// isn't comparable, and neither are holds and reps. Sets that include your body
/// weight are kept apart from ones that only list the added weight.
typedef _LiftKey = (
  String name,
  String? equipment,
  bool withBodyWeight,
  bool hold,
);

_LiftKey _key(Exercise e, String? equipment, SetEntry s) =>
    (e.key, equipment, s.bodyWeight != null, s.isHold);

/// Estimated one-rep max for a set (Epley formula), or just the weight for a
/// hold. 0 if no weight was used.
double _e1rm(SetEntry s) => (s.totalLoad <= 0 || s.amount <= 0)
    ? 0
    : s.isHold
        ? s.totalLoad
        : s.totalLoad * (1 + s.reps / 30);

typedef ReferenceMaxes = Map<_LiftKey, double>;

/// Your best estimated max for each exercise and equipment across [history].
/// Absurd outliers (like a typo of 1000 lb) are ignored so they can't make
/// every normal set look light.
ReferenceMaxes referenceMaxes(Iterable<Exercise> history) {
  final byLift = <_LiftKey, List<double>>{};
  for (final e in history) {
    final equipment = e.equipmentKey;
    for (final s in e.sets) {
      final v = _e1rm(s);
      if (v > 0) (byLift[_key(e, equipment, s)] ??= []).add(v);
    }
  }
  final refs = <_LiftKey, double>{};
  byLift.forEach((lift, values) {
    values.sort();
    final median = values[values.length ~/ 2];
    final cap = values.length >= 3 ? median * 1.6 : double.infinity;
    refs[lift] = values.where((v) => v <= cap).last;
  });
  return refs;
}

/// How heavy one set was, 0.2 .. 1.0, compared to your best on that exercise.
/// At or above ~90% of your best = full credit, ~50% or lower = minimum.
double _loadEffort(SetEntry s, double? reference) {
  // Nothing to compare, e.g. a pull-up without your body weight.
  if (reference == null || s.totalLoad <= 0) return kBodyweightEffort;
  final r = _e1rm(s) / reference;
  return ((r - 0.5) / 0.4).clamp(kMinEffort, 1.0).toDouble();
}

/// Rep range factor. The 6-15 range is the normal muscle-building zone, and
/// more reps inside it (and beyond) means more total work for the muscle.
///   1-5 reps  : 0.60 .. 0.92  (heavy and low-rep: less total work)
///   6-15 reps : 1.00 .. 1.20  (the normal range, rising with reps)
///   16+ reps  : keeps rising at the same pace (30 reps = 1.4, 60 reps = 1.8)
double _repFactor(int reps) {
  if (reps <= 0) return 0;
  if (reps <= 5) return 0.6 + 0.08 * (reps - 1);
  if (reps <= 15) return 1.0 + 0.2 * (reps - 6) / 9;
  return 1.2 + 0.2 * (reps - 15) / 15;
}

/// Multiplier for the whole exercise from its intensity (1-10).
/// Intensity 8 = 1.0, 10 = 1.12, 5 = 0.82, 1 = 0.58.
double _exerciseMultiplier(Exercise e) =>
    0.52 + 0.06 * e.intensity.clamp(1, 10);

/// How much each muscle was worked over a period.
class MuscleStats {
  MuscleStats({
    required this.primarySets,
    required this.secondarySets,
    required this.unmapped,
    required this.scores,
    required this.weeks,
    required this.full,
  });

  /// Sets where the muscle was a main target of the exercise.
  final Map<MuscleGroup, double> primarySets;

  /// Sets where the muscle only helped out.
  final Map<MuscleGroup, double> secondarySets;

  /// Exercise names we couldn't match to any muscle.
  final List<String> unmapped;

  /// Hard sets a week for each muscle, used for colour. A set counts for less
  /// if it was light or easy, and a bit more if it was taken to failure.
  final Map<MuscleGroup, double> scores;

  /// How many weeks the sets are averaged over.
  final double weeks;

  /// Hard sets a week that give the brightest colour.
  final double full;

  double primaryFor(MuscleGroup m) => primarySets[m] ?? 0;
  double secondaryFor(MuscleGroup m) => secondarySets[m] ?? 0;
  bool isWorked(MuscleGroup m) => primaryFor(m) + secondaryFor(m) > 0;

  /// Sets a week, counting helping sets as half.
  double setsPerWeek(MuscleGroup m) =>
      (primaryFor(m) + secondaryFor(m) * kHelpingShare) / weeks;

  /// 0 = not worked, otherwise 0.04 .. 1.0 for the colour.
  double intensity(MuscleGroup m) {
    final score = scores[m] ?? 0;
    return score <= 0 ? 0 : (score / full).clamp(0.04, 1.0);
  }
}

/// [exercises] are the ones to count (e.g. the last 7 days), averaged over
/// [weeks]. [history] is everything you've ever logged, used to judge how heavy
/// each set was compared to your own best. If omitted, [exercises] is used. To
/// compare several times, pass its [maxes] instead, so they're worked out once.
MuscleStats computeMuscleStats(
  Iterable<Exercise> exercises, {
  Iterable<Exercise>? history,
  ReferenceMaxes? maxes,
  double weeks = 1,
  double full = kFullSetsWeek,
}) {
  final list = exercises.toList();
  final refs = maxes ?? referenceMaxes(history ?? list);

  final primary = <MuscleGroup, double>{};
  final secondary = <MuscleGroup, double>{};
  final scores = <MuscleGroup, double>{};
  final unmapped = <String>{};

  for (final e in list) {
    // Attempts without a finished rep are logged but aren't training volume.
    final sets = e.sets.where((s) => s.hasWork).toList();
    if (!e.isDone) continue;
    final target = targetOf(e);
    if (target == null) {
      if (!isCardio(e)) unmapped.add(e.name);
      continue;
    }

    // Each set = how heavy it was compared to your best, times a rep-range
    // factor, plus a bonus for going to failure. Then the whole exercise is
    // scaled by its intensity rating.
    final count = e.isTimed ? cardioSets(e) : sets.length.toDouble();
    var hardSets = 0.0;
    final equipment = e.equipmentKey;
    for (final s in sets) {
      final best = refs[_key(e, equipment, s)];
      hardSets += _bonus(s) *
          (s.isHold
              ? _holdLoad(e, s, best) * _holdFactor(s)
              : _loadEffort(s, best) * _repFactor(s.reps));
    }
    // A hold's time and weight already say how hard it was.
    hardSets = e.isTimed
        ? _hardCardioSets(e)
        : e.hold
            ? hardSets
            : hardSets * _exerciseMultiplier(e);

    for (final m in target.primary) {
      primary[m] = (primary[m] ?? 0) + count;
      scores[m] = (scores[m] ?? 0) + hardSets / weeks;
    }
    for (final m in target.secondary) {
      secondary[m] = (secondary[m] ?? 0) + count;
      scores[m] = (scores[m] ?? 0) + hardSets * kHelpingShare / weeks;
    }
  }
  return MuscleStats(
    primarySets: primary,
    secondarySets: secondary,
    unmapped: unmapped.toList(),
    scores: scores,
    weeks: weeks,
    full: full,
  );
}

/// The muscles [e] works. Muscles chosen from a preset (or picked by the user)
/// win; older exercises without any fall back to guessing from the name. Null if
/// the name isn't recognised, or for cardio without any muscles.
MuscleTarget? targetOf(Exercise e) {
  if (e.primary.isNotEmpty) return MuscleTarget(e.primary, e.secondary);
  return isCardio(e) ? null : muscleTargetFor(e.name);
}
