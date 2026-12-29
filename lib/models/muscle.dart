import 'dart:math' as math;

import 'muscle_group.dart';
import 'workout.dart';

export 'muscle_group.dart';

/// Which muscles an exercise works. Primary muscles get the main share of
/// credit, secondary muscles get a smaller, muscle-specific share.
class MuscleTarget {
  const MuscleTarget(this.primary, [this.secondary = const []]);

  final List<MuscleGroup> primary;
  final List<MuscleGroup> secondary;
}

class _Rule {
  _Rule(List<String> keywords, List<MuscleGroup> primary,
      [List<MuscleGroup> secondary = const []])
      : target = MuscleTarget(primary, secondary),
        pattern = RegExp(
          r'\b(?:' + keywords.map(RegExp.escape).join('|') + r')(?:s|es)?\b',
        );

  final MuscleTarget target;
  final RegExp pattern;
}


/// Exercise names are free text, so we guess the muscles from keywords in the
/// name. The FIRST matching rule wins, so specific rules go before general ones
/// (e.g. "leg curl" before "curl", "romanian deadlift" before "deadlift").
/// To teach the app a new exercise, add a keyword here.
final List<_Rule> _rules = [
  _Rule(['leg curl', 'hamstring', 'nordic'], [MuscleGroup.hamstrings]),
  _Rule(['wrist curl', 'forearm', 'farmer'], [MuscleGroup.forearms]),
  _Rule(['tricep', 'skull crusher', 'pushdown', 'push down', 'close grip bench', 'jm press'], [MuscleGroup.triceps]),
  _Rule(['bicep', 'curl'], [MuscleGroup.biceps], [MuscleGroup.forearms]),
  _Rule(['crunch', 'sit up', 'situp', 'plank', 'leg raise', 'hanging raise', 'ab wheel', 'russian twist', 'woodchop', 'ab', 'core'], [MuscleGroup.abs]),
  _Rule(['calf', 'calves'], [MuscleGroup.calves]),
  _Rule(['back extension', 'hyperextension', 'good morning'], [MuscleGroup.lowerBack], [MuscleGroup.glutes, MuscleGroup.hamstrings]),
  _Rule(['romanian', 'rdl', 'stiff leg'], [MuscleGroup.hamstrings, MuscleGroup.glutes], [MuscleGroup.lowerBack]),
  _Rule(['deadlift'], [MuscleGroup.hamstrings, MuscleGroup.glutes, MuscleGroup.lowerBack], [MuscleGroup.back, MuscleGroup.traps, MuscleGroup.forearms]),
  _Rule(['hip thrust', 'glute bridge', 'glute', 'kickback', 'hip abduction'], [MuscleGroup.glutes], [MuscleGroup.hamstrings]),
  _Rule(['leg extension'], [MuscleGroup.quads]),
  _Rule(['leg press', 'hack squat', 'sissy squat'], [MuscleGroup.quads], [MuscleGroup.glutes]),
  _Rule(['squat', 'lunge', 'step up', 'bulgarian', 'goblet'], [MuscleGroup.quads, MuscleGroup.glutes], [MuscleGroup.hamstrings]),
  _Rule(['shrug', 'trap'], [MuscleGroup.traps], [MuscleGroup.forearms]),
  _Rule(['overhead press', 'shoulder press', 'military press', 'arnold', 'push press', 'ohp', 'lateral raise', 'side raise', 'front raise', 'upright row', 'rear delt', 'face pull', 'reverse fly', 'shoulder'], [MuscleGroup.shoulders], [MuscleGroup.triceps, MuscleGroup.traps]),
  _Rule(['pull up', 'pullup', 'chin up', 'chinup', 'pulldown', 'pull down', 'lat', 'row', 'pullover', 't bar'], [MuscleGroup.back], [MuscleGroup.biceps, MuscleGroup.traps]),
  _Rule(['bench', 'chest', 'push up', 'pushup', 'fly', 'flies', 'pec', 'pec deck', 'crossover', 'dip', 'press'], [MuscleGroup.chest], [MuscleGroup.shoulders, MuscleGroup.triceps]),
];

/// The muscles an exercise works, or null if the name isn't recognised.
MuscleTarget? muscleTargetFor(String exerciseName) {
  final name =
      exerciseName.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), ' ').trim();
  for (final rule in _rules) {
    if (rule.pattern.hasMatch(name)) return rule.target;
  }
  return null;
}

// ---- scoring knobs (tweak these) -------------------------------------------

/// A muscle needs about this much "workload" to reach full red. This stops a
/// single easy set from showing up bright red just because it's all you did.
const double kFullRedScore = 10.0;

/// A very light set still counts for this much of a hard set.
const double kMinEffort = 0.2;

/// Sets with no known weight at all count as this much of a hard set.
const double kBodyweightEffort = 0.8;

/// Going to failure (or missing a rep) multiplies the set's workload by this.
const double kFailureBonus = 1.15;

/// Compound lifts (squat, bench, row...) work more muscle and more total
/// load than isolation lifts, so their workload is multiplied by this.
const double kCompoundBonus = 1.25;

const _isolationWords = [
  'curl', 'extension', 'fly', 'flies', 'raise', 'pushdown', 'push down',
  'kickback', 'shrug', 'calf', 'calves', 'crunch', 'pec deck', 'face pull',
  'pullover', 'skull crusher', 'wrist', 'crossover',
];

const _compoundWords = [
  'squat', 'deadlift', 'bench', 'press', 'row', 'pull up', 'pullup',
  'chin up', 'chinup', 'pulldown', 'pull down', 'dip', 'lunge', 'thrust',
  'clean', 'snatch', 'push up', 'pushup', 'step up', 'good morning',
];

/// Compound = works several muscles across more than one joint. We check the
/// name first (isolation words win), then fall back to how many muscles the
/// exercise targets, which also covers custom exercises with unusual names.
bool _isCompound(Exercise e, MuscleTarget target) {
  final name =
      e.name.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), ' ').trim();
  if (_isolationWords.any(name.contains)) return false;
  if (_compoundWords.any(name.contains)) return true;
  final muscles = {...target.primary, ...target.secondary};
  return muscles.length >= 3;
}

/// How much of a primary's workload a helping muscle gets. Depends on the
/// muscle: triceps help a lot on pressing, calves barely help on anything.
double _secondaryShare(MuscleGroup m) {
  switch (m) {
    case MuscleGroup.triceps:
    case MuscleGroup.biceps:
    case MuscleGroup.glutes:
      return 0.6;
    case MuscleGroup.hamstrings:
      return 0.5;
    case MuscleGroup.shoulders:
    case MuscleGroup.back:
    case MuscleGroup.traps:
    case MuscleGroup.lowerBack:
      return 0.4;
    case MuscleGroup.quads:
      return 0.35;
    case MuscleGroup.abs:
    case MuscleGroup.forearms:
      return 0.25;
    case MuscleGroup.calves:
      return 0.2;
    default:
      return 0.35;
  }
}

/// Sets are only compared with others that share this key. Different equipment
/// isn't comparable, and sets that include your body weight are kept apart from
/// ones that only list the added weight.
typedef _LiftKey = (String name, String? equipment, bool withBodyWeight);

_LiftKey _key(Exercise e, SetEntry s) =>
    (e.name.trim().toLowerCase(), e.equipmentKey, s.bodyWeight != null);

/// Estimated one-rep max for a set (Epley formula). 0 if no weight was used.
double _e1rm(SetEntry s) => (s.totalLoad <= 0 || s.reps <= 0)
    ? 0
    : s.totalLoad * (1 + s.reps / 30);

/// Your best estimated max for each exercise and equipment across [history].
/// Absurd outliers (like a typo of 1000 lb) are ignored so they can't make
/// every normal set look light.
Map<_LiftKey, double> _referenceMaxes(Iterable<Exercise> history) {
  final byLift = <_LiftKey, List<double>>{};
  for (final e in history) {
    for (final s in e.sets) {
      final v = _e1rm(s);
      if (v > 0) (byLift[_key(e, s)] ??= []).add(v);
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
  // Nothing to compare, e.g. a plank or a pull-up without your body weight.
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

/// Per-muscle "how hard was it worked" scores, plus primary / secondary set
/// counts. The counts are only for the text details; the diagram colour comes
/// purely from the workload scores.
class MuscleStats {
  MuscleStats(this.primarySets, this.secondarySets, this.unmapped, this.scores,
      [this.fullRed = kFullRedScore]);

  /// Workload needed for full red in this view.
  final double fullRed;

  /// Sets where the muscle was a main target of the exercise.
  final Map<MuscleGroup, int> primarySets;

  /// Sets where the muscle only helped out.
  final Map<MuscleGroup, int> secondarySets;

  /// Exercise names we couldn't match to any muscle.
  final List<String> unmapped;

  /// Workload per muscle (load x reps x intensity x failure x compound),
  /// used for colour.
  final Map<MuscleGroup, double> scores;

  int primaryFor(MuscleGroup m) => primarySets[m] ?? 0;
  int secondaryFor(MuscleGroup m) => secondarySets[m] ?? 0;
  bool isWorked(MuscleGroup m) => primaryFor(m) + secondaryFor(m) > 0;

  double _score(MuscleGroup m) => scores[m] ?? 0;


  
  double get _maxScore =>
      MuscleGroup.values.fold<double>(0, (a, m) => math.max(a, _score(m)));

  /// 0 = not worked, otherwise 0.08 .. 1.0 relative to your most-worked muscle
  /// (but never "full red" until a muscle has about [kFullRedScore] workload).
  double intensity(MuscleGroup m) {
    final v = _score(m);
    if (v <= 0) return 0;
    final denom = math.max(_maxScore, fullRed);
    return (v / denom).clamp(0.08, 1.0).toDouble();
  }
}

/// [exercises] are the ones to colour (e.g. the last 7 days). [history] is
/// everything you've ever logged, used to judge how heavy each set was
/// compared to your own best. If omitted, [exercises] is used.
MuscleStats computeMuscleStats(
  Iterable<Exercise> exercises, {
  Iterable<Exercise>? history,
  double divisor = 1,
  double fullRed = kFullRedScore,
}) {
  final list = exercises.toList();
  final refs = _referenceMaxes(history ?? list);

  final primary = <MuscleGroup, int>{};
  final secondary = <MuscleGroup, int>{};
  final scores = <MuscleGroup, double>{};
  final unmapped = <String>{};

  for (final e in list) {
    // Attempts without a finished rep are logged but aren't training volume.
    final sets = e.sets.where((s) => s.hasReps).toList();
    if (sets.isEmpty) continue;
    // Muscles chosen from a preset (or picked by the user) win; older
    // exercises without any fall back to guessing from the name.
    final target = e.primary.isNotEmpty
        ? MuscleTarget(e.primary, e.secondary)
        : muscleTargetFor(e.name);
    if (target == null) {
      unmapped.add(e.name);
      continue;
    }

    final n = sets.length;
    for (final m in target.primary) {
      primary[m] = (primary[m] ?? 0) + n;
    }
    for (final m in target.secondary) {
      secondary[m] = (secondary[m] ?? 0) + n;
    }

    // Workload for this exercise: each set = how heavy it was compared to
    // your best, times a rep-range factor, plus a bonus for going to failure.
    // Then the whole exercise is scaled by its intensity rating and whether
    // it's a compound lift.
    var workload = 0.0;
    for (final s in sets) {
      final bonus = s.outcome == SetOutcome.completed ? 1.0 : kFailureBonus;
      workload +=
          _loadEffort(s, refs[_key(e, s)]) * _repFactor(s.reps) * bonus;
    }
    workload *= _exerciseMultiplier(e);
    if (_isCompound(e, target)) workload *= kCompoundBonus;

    // Several primary muscles share the credit, so a compound lift isn't
    // counted triple, but it isn't halved either.
    if (target.primary.isNotEmpty) {
      final share = 1 / math.sqrt(target.primary.length);
      for (final m in target.primary) {
        scores[m] = (scores[m] ?? 0) + workload * share;
      }
    }
    // Helpers get a muscle-specific share; a long helper list is scaled down
    // so it doesn't light up the whole body.
    final scale =
        target.secondary.length <= 2 ? 1.0 : 2.0 / target.secondary.length;
    for (final m in target.secondary) {
      scores[m] = (scores[m] ?? 0) + workload * _secondaryShare(m) * scale;
    }
  }
    // Colour = average workload per day over the selected period.
  final d = divisor < 1 ? 1.0 : divisor;
  final perDay = scores.map((m, v) => MapEntry(m, v / d));
    return MuscleStats(primary, secondary, unmapped.toList(), perDay, fullRed);
}