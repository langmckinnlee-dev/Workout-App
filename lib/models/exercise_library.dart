import 'muscle_group.dart';
import 'workout.dart';

/// A ready-made exercise and the muscles it works.
///   primary   = the main muscles (full credit per set on the body diagram)
///   secondary = helper muscles (half credit)
class PresetExercise {
  const PresetExercise(
    this.name,
    this.category,
    this.primary, [
    this.secondary = const [],
  ]);

  final String name;
  final String category;
  final List<MuscleGroup> primary;
  final List<MuscleGroup> secondary;

  Exercise toExercise() => Exercise(
        name,
        primary: primary,
        secondary: secondary,
        bodyweight: _bodyweightNames.contains(name),
      );
}

/// Exercises that lift your whole body, so they start with "Bodyweight" on.
const _bodyweightNames = {'Push-Up', 'Chest Dip', 'Pull-Up', 'Chin-Up'};

/// To add your own preset, copy a line, change the name and muscles.
/// Keep presets of the same category together (the picker groups by category).
const List<PresetExercise> kPresetExercises = [
  // ---- Chest ----
  PresetExercise('Bench Press', 'Chest', [MuscleGroup.chest], [MuscleGroup.triceps]),
  PresetExercise('Incline Bench Press', 'Chest', [MuscleGroup.chest], [MuscleGroup.shoulders, MuscleGroup.triceps]),
  PresetExercise('Dumbbell Bench Press', 'Chest', [MuscleGroup.chest], [MuscleGroup.triceps]),
  PresetExercise('Incline Dumbbell Press', 'Chest', [MuscleGroup.chest], [MuscleGroup.shoulders, MuscleGroup.triceps]),
  PresetExercise('Dumbbell Fly', 'Chest', [MuscleGroup.chest]),
  PresetExercise('Cable Crossover', 'Chest', [MuscleGroup.chest]),
  PresetExercise('Push-Up', 'Chest', [MuscleGroup.chest], [MuscleGroup.triceps]),
  PresetExercise('Chest Dip', 'Chest', [MuscleGroup.chest], [MuscleGroup.triceps]),

  // ---- Back ----
  PresetExercise('Deadlift', 'Back', [MuscleGroup.hamstrings, MuscleGroup.glutes, MuscleGroup.lowerBack], [MuscleGroup.back, MuscleGroup.traps]),
  PresetExercise('Pull-Up', 'Back', [MuscleGroup.back], [MuscleGroup.biceps]),
  PresetExercise('Chin-Up', 'Back', [MuscleGroup.back, MuscleGroup.biceps]),
  PresetExercise('Lat Pulldown', 'Back', [MuscleGroup.back], [MuscleGroup.biceps]),
  PresetExercise('Barbell Row', 'Back', [MuscleGroup.back], [MuscleGroup.biceps, MuscleGroup.traps]),
  PresetExercise('Dumbbell Row', 'Back', [MuscleGroup.back], [MuscleGroup.biceps]),
  PresetExercise('Seated Cable Row', 'Back', [MuscleGroup.back], [MuscleGroup.biceps]),
  PresetExercise('Back Extension', 'Back', [MuscleGroup.lowerBack], [MuscleGroup.glutes, MuscleGroup.hamstrings]),

  // ---- Shoulders ----
  PresetExercise('Overhead Press', 'Shoulders', [MuscleGroup.shoulders], [MuscleGroup.triceps]),
  PresetExercise('Dumbbell Shoulder Press', 'Shoulders', [MuscleGroup.shoulders], [MuscleGroup.triceps]),
  PresetExercise('Lateral Raise', 'Shoulders', [MuscleGroup.shoulders]),
  PresetExercise('Front Raise', 'Shoulders', [MuscleGroup.shoulders]),
  PresetExercise('Rear Delt Fly', 'Shoulders', [MuscleGroup.shoulders], [MuscleGroup.traps]),
  PresetExercise('Face Pull', 'Shoulders', [MuscleGroup.shoulders], [MuscleGroup.traps]),
  PresetExercise('Shrug', 'Shoulders', [MuscleGroup.traps], [MuscleGroup.forearms]),

  // ---- Arms ----
  PresetExercise('Barbell Curl', 'Arms', [MuscleGroup.biceps], [MuscleGroup.forearms]),
  PresetExercise('Dumbbell Curl', 'Arms', [MuscleGroup.biceps], [MuscleGroup.forearms]),
  PresetExercise('Hammer Curl', 'Arms', [MuscleGroup.biceps], [MuscleGroup.forearms]),
  PresetExercise('Preacher Curl', 'Arms', [MuscleGroup.biceps]),
  PresetExercise('Tricep Pushdown', 'Arms', [MuscleGroup.triceps]),
  PresetExercise('Skull Crusher', 'Arms', [MuscleGroup.triceps]),
  PresetExercise('Overhead Tricep Extension', 'Arms', [MuscleGroup.triceps]),
  PresetExercise('Close-Grip Bench Press', 'Arms', [MuscleGroup.triceps], [MuscleGroup.chest]),
  PresetExercise('Wrist Curl', 'Arms', [MuscleGroup.forearms]),

  // ---- Legs ----
  PresetExercise('Back Squat', 'Legs', [MuscleGroup.quads, MuscleGroup.glutes], [MuscleGroup.hamstrings]),
  PresetExercise('Front Squat', 'Legs', [MuscleGroup.quads], [MuscleGroup.glutes]),
  PresetExercise('Leg Press', 'Legs', [MuscleGroup.quads], [MuscleGroup.glutes]),
  PresetExercise('Lunge', 'Legs', [MuscleGroup.quads, MuscleGroup.glutes], [MuscleGroup.hamstrings]),
  PresetExercise('Romanian Deadlift', 'Legs', [MuscleGroup.hamstrings, MuscleGroup.glutes], [MuscleGroup.lowerBack]),
  PresetExercise('Leg Curl', 'Legs', [MuscleGroup.hamstrings]),
  PresetExercise('Leg Extension', 'Legs', [MuscleGroup.quads]),
  PresetExercise('Hip Thrust', 'Legs', [MuscleGroup.glutes], [MuscleGroup.hamstrings]),
  PresetExercise('Standing Calf Raise', 'Legs', [MuscleGroup.calves]),
  PresetExercise('Seated Calf Raise', 'Legs', [MuscleGroup.calves]),

  // ---- Core ----
  PresetExercise('Crunch', 'Core', [MuscleGroup.abs]),
  PresetExercise('Hanging Leg Raise', 'Core', [MuscleGroup.abs]),
  PresetExercise('Plank', 'Core', [MuscleGroup.abs]),
  PresetExercise('Russian Twist', 'Core', [MuscleGroup.abs]),
  PresetExercise('Ab Wheel Rollout', 'Core', [MuscleGroup.abs]),
];