import 'exercise_library.dart';
import 'muscle_group.dart';

/// Which muscles an exercise works: the main targets, and the ones that help.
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
  // ---- Hips and core ----
  _Rule(['abduction', 'abductor', 'outer thigh', 'outer hip', 'clamshell', 'side leg raise', 'side lying leg raise', 'band walk', 'monster walk'], [MuscleGroup.abductors], [MuscleGroup.glutes]),
  _Rule(['adduction', 'adductor', 'inner thigh', 'copenhagen'], [MuscleGroup.adductors]),
  _Rule(['oblique', 'russian twist', 'twist', 'woodchop', 'wood chop', 'woodchopper', 'side plank', 'side bend', 'pallof', 'bicycle crunch'], [MuscleGroup.obliques], [MuscleGroup.abs]),

  // ---- Arms ----
  _Rule(['leg curl', 'hamstring', 'nordic'], [MuscleGroup.hamstrings]),
  _Rule(['reverse curl'], [MuscleGroup.forearms], [MuscleGroup.biceps]),
  _Rule(['wrist curl', 'wrist', 'forearm', 'farmer', 'dead hang'], [MuscleGroup.forearms]),
  _Rule(['straight arm'], [MuscleGroup.lats]),
  _Rule(['close grip bench', 'close grip press', 'bench dip', 'diamond push up', 'diamond pushup'], [MuscleGroup.triceps], [MuscleGroup.lowerChest, MuscleGroup.frontDelts]),
  _Rule(['tricep', 'skull crusher', 'skullcrusher', 'pushdown', 'push down', 'overhead extension', 'jm press'], [MuscleGroup.triceps]),
  _Rule(['bicep', 'curl'], [MuscleGroup.biceps], [MuscleGroup.forearms]),

  _Rule(['crunch', 'sit up', 'situp', 'plank', 'leg raise', 'knee raise', 'hanging raise', 'ab wheel', 'rollout', 'dead bug', 'toes to bar', 'ab', 'core'], [MuscleGroup.abs], [MuscleGroup.obliques]),

  // ---- Legs and lower back ----
  _Rule(['calf', 'calves'], [MuscleGroup.calves]),
  _Rule(['back extension', 'hyperextension', 'good morning', 'superman', 'lower back'], [MuscleGroup.lowerBack], [MuscleGroup.glutes, MuscleGroup.hamstrings]),
  _Rule(['romanian', 'rdl', 'stiff leg', 'single leg deadlift'], [MuscleGroup.hamstrings, MuscleGroup.glutes], [MuscleGroup.lowerBack]),
  _Rule(['sumo'], [MuscleGroup.glutes, MuscleGroup.adductors, MuscleGroup.quads], [MuscleGroup.hamstrings, MuscleGroup.lowerBack, MuscleGroup.traps]),
  _Rule(['deadlift', 'rack pull'], [MuscleGroup.hamstrings, MuscleGroup.glutes, MuscleGroup.lowerBack], [MuscleGroup.quads, MuscleGroup.traps, MuscleGroup.upperBack, MuscleGroup.forearms]),
  _Rule(['swing', 'pull through'], [MuscleGroup.glutes, MuscleGroup.hamstrings], [MuscleGroup.lowerBack]),
  _Rule(['hip thrust', 'glute bridge', 'glute', 'kickback'], [MuscleGroup.glutes], [MuscleGroup.hamstrings]),
  _Rule(['leg extension', 'sissy squat'], [MuscleGroup.quads]),
  _Rule(['leg press', 'hack squat', 'front squat', 'goblet', 'wall sit'], [MuscleGroup.quads], [MuscleGroup.glutes, MuscleGroup.adductors]),
  _Rule(['lunge', 'split squat', 'bulgarian', 'step up', 'pistol squat'], [MuscleGroup.quads, MuscleGroup.glutes], [MuscleGroup.adductors, MuscleGroup.abductors]),
  _Rule(['squat'], [MuscleGroup.quads, MuscleGroup.glutes], [MuscleGroup.adductors, MuscleGroup.lowerBack]),

  // ---- Shoulders ----
  _Rule(['shrug', 'trap'], [MuscleGroup.traps], [MuscleGroup.forearms]),
  _Rule(['rear delt', 'reverse fly', 'reverse flye', 'reverse flies', 'reverse pec deck', 'rear fly', 'face pull'], [MuscleGroup.rearDelts], [MuscleGroup.upperBack]),
  _Rule(['upright row'], [MuscleGroup.sideDelts], [MuscleGroup.traps, MuscleGroup.frontDelts]),
  _Rule(['lateral raise', 'lat raise', 'side raise', 'side delt'], [MuscleGroup.sideDelts]),
  _Rule(['front raise', 'front delt'], [MuscleGroup.frontDelts]),
  _Rule(['overhead press', 'shoulder press', 'military press', 'arnold', 'push press', 'ohp', 'strict press', 'handstand push up', 'shoulder'], [MuscleGroup.frontDelts], [MuscleGroup.sideDelts, MuscleGroup.triceps]),

  // ---- Back ----
  _Rule(['chin up', 'chinup'], [MuscleGroup.lats, MuscleGroup.biceps], [MuscleGroup.upperBack]),
  _Rule(['pullover'], [MuscleGroup.lats], [MuscleGroup.lowerChest]),
  _Rule(['pull up', 'pullup', 'pulldown', 'pull down', 'lat'], [MuscleGroup.lats], [MuscleGroup.upperBack, MuscleGroup.biceps]),
  _Rule(['row', 't bar', 'upper back'], [MuscleGroup.upperBack, MuscleGroup.lats], [MuscleGroup.biceps, MuscleGroup.rearDelts]),

  // ---- Chest ----
  _Rule(['incline fly', 'incline dumbbell fly', 'incline cable fly', 'low to high'], [MuscleGroup.upperChest], [MuscleGroup.lowerChest]),
  _Rule(['fly', 'flye', 'flies', 'pec', 'pec deck', 'crossover'], [MuscleGroup.lowerChest], [MuscleGroup.upperChest]),
  _Rule(['push up', 'pushup', 'dip'], [MuscleGroup.lowerChest], [MuscleGroup.upperChest, MuscleGroup.frontDelts, MuscleGroup.triceps]),
  _Rule(['incline', 'upper chest'], [MuscleGroup.upperChest], [MuscleGroup.lowerChest, MuscleGroup.frontDelts, MuscleGroup.triceps]),
  _Rule(['bench', 'chest', 'press'], [MuscleGroup.lowerChest], [MuscleGroup.upperChest, MuscleGroup.frontDelts, MuscleGroup.triceps]),
];

/// The muscles of the ready-made exercise with this name, if there is one.
///
/// Searches the list each time, because a map of it kept in memory would still
/// hold the old exercises after a hot reload.
MuscleTarget? presetTargetFor(String exerciseName) {
  final name = exerciseName.trim().toLowerCase();
  final preset = kPresetExercises
      .where((p) => p.name.toLowerCase() == name)
      .firstOrNull;
  return preset == null || preset.cardio
      ? null
      : MuscleTarget(preset.primary, preset.secondary);
}

/// The muscles an exercise works, or null if the name isn't recognised.
MuscleTarget? muscleTargetFor(String exerciseName) {
  final preset = presetTargetFor(exerciseName);
  if (preset != null) return preset;
  final name =
      exerciseName.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), ' ').trim();
  for (final rule in _rules) {
    if (rule.pattern.hasMatch(name)) return rule.target;
  }
  return null;
}
