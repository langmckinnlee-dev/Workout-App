import 'dart:math' as math;

import 'muscle.dart';
import 'recovery.dart';
import 'workout.dart';
import 'workout_summary.dart';

const _splits = {
  WorkoutType.push: [
    MuscleGroup.lowerChest,
    MuscleGroup.upperChest,
    MuscleGroup.frontDelts,
    MuscleGroup.triceps,
  ],
  WorkoutType.pull: [
    MuscleGroup.lats,
    MuscleGroup.upperBack,
    MuscleGroup.biceps,
  ],
  WorkoutType.legs: [
    MuscleGroup.quads,
    MuscleGroup.hamstrings,
    MuscleGroup.glutes,
  ],
};

/// What to train on [today]: push, pull or legs, whichever has rested enough
/// and waited longest. Null [type] means everything is still tired. Returns
/// null if there is too little to go on.
({WorkoutType? type, int daysAgo})? suggestWorkout(
    Map<DateTime, List<Exercise>> workouts, DateTime today) {
  final last = lastTrained(workouts, today);
  if (last.isEmpty) return null;
  final recovery = computeRecovery(workouts, today);
  ({WorkoutType? type, int daysAgo})? best;
  for (final MapEntry(key: type, value: muscles) in _splits.entries) {
    if (muscles.any((m) => !recovery[m]!.isReady)) continue;
    // Something never trained has waited longest.
    final ago = muscles
        .map((m) => last[m] == null ? 1000 : daysBetween(last[m]!, today))
        .reduce(math.min);
    if (best == null || ago > best.daysAgo) best = (type: type, daysAgo: ago);
  }
  return best ?? (type: null, daysAgo: 0);
}
