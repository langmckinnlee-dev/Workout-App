import 'dart:math' as math;

import 'muscle.dart';
import 'workout.dart';

RegExp _words(List<String> words) =>
    RegExp(r'\b(?:' + words.map(RegExp.escape).join('|') + r')(?:s|es)?\b');

String _simple(String name) =>
    name.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), ' ').trim();

final _cardio = _words([
  'cardio', 'hiit', 'treadmill', 'run', 'running', 'jog', 'jogging', 'sprint',
  'bike', 'biking', 'cycling', 'elliptical', 'stairmaster', 'stair master',
  'stair climber', 'stair', 'rowing', 'rower', 'jump rope', 'swim', 'swimming',
  'hike', 'hiking', 'incline walk', 'treadmill walk', 'walking', 'walk',
]);

/// Walks that are strength exercises.
final _notCardio = _words(['lunge', 'farmer', 'band', 'monster']);

final _isolation = _words([
  'curl', 'extension', 'hyperextension', 'fly', 'flye', 'flies', 'raise',
  'pushdown', 'push down', 'kickback', 'shrug', 'calf', 'calves', 'crunch',
  'pec deck', 'face pull', 'pullover', 'straight arm', 'skull crusher',
  'crossover', 'abduction', 'adduction', 'plank', 'twist',
]);

final _compound = _words([
  'squat', 'deadlift', 'rdl', 'bench', 'press', 'row', 'pull up', 'pullup',
  'chin up', 'chinup', 'pulldown', 'pull down', 'dip', 'lunge', 'thrust',
  'clean', 'snatch', 'push up', 'pushup', 'step up', 'good morning',
]);

/// True for lifts that move more than one joint, like a squat or a row.
bool isCompound(String exerciseName) {
  final name = _simple(exerciseName);
  return !_isolation.hasMatch(name) && _compound.hasMatch(name);
}

bool _isCardio(String exerciseName) {
  final name = _simple(exerciseName);
  return _cardio.hasMatch(name) && !_notCardio.hasMatch(name);
}

/// The kinds of workout. Each has its own color in the calendar (theme.dart).
enum WorkoutType {
  push('Push'),
  pull('Pull'),
  legs('Legs'),
  lower('Lower'),
  upper('Upper'),
  chestAndBack('Chest & Back'),
  arms('Arms'),
  fullBody('Full body'),
  abs('Abs'),
  cardio('Cardio'),

  /// None of the exercises were recognised.
  other('Workout');

  const WorkoutType(this.label);

  final String label;
}

/// e.g. "Push" or "Legs + Abs"
String typeLabel(List<WorkoutType> types) =>
    types.map((t) => t.label).join(' + ');

/// What kind of workout it was. Usually one type, but a leg day with abs is
/// both. The main one comes first.
List<WorkoutType> workoutTypes(List<Exercise> exercises) {
  final anySets = exercises.any((e) => e.sets.isNotEmpty);
  var push = 0, pull = 0, legs = 0;
  var sideDelts = 0, lowerBack = 0; // these fit in with more than one type
  var abs = false, cardio = false;
  final byRegion = {for (final r in BodyRegion.values) r: 0};

  for (final e in exercises) {
    // Before anything is logged, go by the exercises alone.
    final sets = anySets ? e.sets.length : 1;
    if (sets == 0) continue;
    if (_isCardio(e.name)) {
      cardio = true;
      continue;
    }
    final target = targetOf(e);
    if (target == null || target.primary.isEmpty) continue;
    final main = target.primary.first;
    if (main.region == BodyRegion.core) {
      abs = true;
      continue;
    }
    final region = target.primary.contains(MuscleGroup.lowerBack)
        ? BodyRegion.back
        : main.region;
    byRegion[region] = byRegion[region]! + sets;
    if (target.primary.contains(MuscleGroup.lowerBack)) {
      lowerBack += sets;
    } else if (main == MuscleGroup.sideDelts) {
      sideDelts += sets;
    } else if (main.region == BodyRegion.legs) {
      legs += sets;
    } else if (main.region == BodyRegion.chest ||
        main == MuscleGroup.frontDelts ||
        main == MuscleGroup.triceps) {
      push += sets;
    } else {
      pull += sets;
    }
  }

  // Lateral raises go with whichever day they were done on, and so do
  // deadlifts and back extensions.
  if (pull > push) {
    pull += sideDelts;
  } else {
    push += sideDelts;
  }
  final backWithLegs = lowerBack > 0 && legs >= pull;
  if (backWithLegs) {
    legs += lowerBack;
  } else {
    pull += lowerBack;
  }

  // A few extra sets of something else don't change the type.
  bool enough(int sets, Iterable<int> all) =>
      sets > 0 && sets >= all.reduce(math.max) * 0.4;
  final hasPush = enough(push, [push, pull, legs]);
  final hasPull = enough(pull, [push, pull, legs]);
  final hasLegs = enough(legs, [push, pull, legs]);

  bool has(BodyRegion region) => enough(byRegion[region]!, byRegion.values);
  final onlyArms = byRegion[BodyRegion.arms]! > 0 &&
      byRegion[BodyRegion.arms] == push + pull + legs;
  final chestAndBack = has(BodyRegion.chest) &&
      has(BodyRegion.back) &&
      !has(BodyRegion.shoulders) &&
      !has(BodyRegion.arms);

  final types = [
    if (onlyArms)
      WorkoutType.arms
    else if (hasPush && hasPull && hasLegs)
      WorkoutType.fullBody
    else if (hasPush && hasPull)
      chestAndBack ? WorkoutType.chestAndBack : WorkoutType.upper
    else ...[
      if (hasPush) WorkoutType.push,
      if (hasPull) WorkoutType.pull,
      if (hasLegs) backWithLegs ? WorkoutType.lower : WorkoutType.legs,
    ],
    if (abs) WorkoutType.abs,
    if (cardio) WorkoutType.cardio,
  ];
  return types.isEmpty ? const [WorkoutType.other] : types;
}

/// The heaviest set of a compound lift, e.g. "Back Squat · 225 lb × 5", or
/// null if there wasn't one. Body weight counts for lifts like pull-ups.
String? topCompoundSet(List<Exercise> exercises) {
  String? top;
  var most = (-1.0, 0);
  for (final e in exercises) {
    if (!isCompound(e.name)) continue;
    for (final s in e.sets) {
      for (final (weight, reps) in [
        (s.weight, s.reps),
        (s.rightWeight ?? 0.0, s.rightReps ?? 0),
      ]) {
        if (reps <= 0) continue; // a failed attempt, or no right side
        final load = weight + (s.bodyWeight ?? 0);
        if (load > most.$1 || (load == most.$1 && reps > most.$2)) {
          most = (load, reps);
          top = '${e.name.trim()} · ${e.loadText(weight)} × $reps';
        }
      }
    }
  }
  return top;
}
