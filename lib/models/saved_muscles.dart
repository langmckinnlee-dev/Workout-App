import 'muscle_target.dart';
import 'muscle_group.dart';

/// Older versions of the app saved these broad groups. Each one is now split
/// into finer muscles.
const _oldGroups = {
  'chest': [MuscleGroup.lowerChest, MuscleGroup.upperChest],
  'shoulders': [
    MuscleGroup.frontDelts,
    MuscleGroup.sideDelts,
    MuscleGroup.rearDelts,
  ],
  'back': [MuscleGroup.lats, MuscleGroup.upperBack],
};

/// Turns the muscle names saved with an exercise back into muscles. Names the
/// app doesn't know are skipped.
///
/// An old broad group becomes the parts of it that [exerciseName] works, so a
/// saved "chest" is the upper chest for an incline press. If the name doesn't
/// say, all the parts count.
MuscleTarget parseSavedMuscles(
    String exerciseName, Object? primary, Object? secondary) {
  final main = [...?(primary as List?)?.whereType<String>()];
  final helping = [...?(secondary as List?)?.whereType<String>()];
  final hasOld = [...main, ...helping].any(_oldGroups.containsKey);

  if (hasOld) {
    final preset = presetTargetFor(exerciseName);
    if (preset != null) return preset;
  }
  final guess = hasOld ? muscleTargetFor(exerciseName) : null;

  final mainOut = <MuscleGroup>{};
  final helpingOut = <MuscleGroup>{};
  for (final (names, out) in [(main, mainOut), (helping, helpingOut)]) {
    for (final name in names) {
      final parts = _oldGroups[name];
      if (parts == null) {
        final muscle = MuscleGroup.values.asNameMap()[name];
        if (muscle != null) out.add(muscle);
        continue;
      }
      final hit = parts.where((m) => guess?.primary.contains(m) ?? false);
      final helped = parts.where((m) => guess?.secondary.contains(m) ?? false);
      if (hit.isEmpty && helped.isEmpty) {
        out.addAll(parts);
      } else if (hit.isEmpty) {
        out.addAll(helped);
      } else {
        out.addAll(hit);
        helpingOut.addAll(helped);
      }
    }
  }
  return MuscleTarget(
      mainOut.toList(), helpingOut.difference(mainOut).toList());
}
