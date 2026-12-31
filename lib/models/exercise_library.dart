import 'muscle_group.dart';
import 'workout.dart';

/// A ready-made exercise and the muscles it works.
///   primary   = the main muscles (each set counts as 1)
///   secondary = helper muscles (each set counts as ½)
class PresetExercise {
  const PresetExercise(
    this.name,
    this.category,
    this.primary, [
    this.secondary = const [],
    this.cardio = false,
    this.hold = false,
  ]);

  /// One where you hold still, logged by how long.
  const PresetExercise.hold(this.name, this.category, this.primary,
      [this.secondary = const []])
      : cardio = false,
        hold = true;

  final String name;
  final String category;
  final List<MuscleGroup> primary;
  final List<MuscleGroup> secondary;

  /// Logged by time instead of sets.
  final bool cardio;

  /// An isometric hold. Sets have a time instead of reps.
  final bool hold;

  Exercise toExercise() => Exercise(
        name,
        primary: primary,
        secondary: secondary,
        // Most holds are, and it can be turned off.
        bodyweight: hold || _bodyweightNames.contains(name),
        unilateral: _oneSideNames.contains(name),
        hold: hold,
        cardio: cardio,
      );
}

/// Exercises that lift your whole body, so they start with "Bodyweight" on.
const _bodyweightNames = {'Push-Up', 'Chest Dip', 'Pull-Up', 'Chin-Up'};

/// Exercises that can only be done one side at a time, so they start with
/// "Left / right" on.
const _oneSideNames = {'Side Plank', 'Copenhagen Plank', 'Split Squat Hold'};

/// To add your own preset, copy a line, change the name and muscles.
/// Keep presets of the same category together (the picker groups by category).
const List<PresetExercise> kPresetExercises = [
  // ---- Chest ----
  PresetExercise('Bench Press', 'Chest', [MuscleGroup.lowerChest], [MuscleGroup.upperChest, MuscleGroup.frontDelts, MuscleGroup.triceps]),
  PresetExercise('Incline Bench Press', 'Chest', [MuscleGroup.upperChest], [MuscleGroup.lowerChest, MuscleGroup.frontDelts, MuscleGroup.triceps]),
  PresetExercise('Decline Bench Press', 'Chest', [MuscleGroup.lowerChest], [MuscleGroup.frontDelts, MuscleGroup.triceps]),
  PresetExercise('Dumbbell Bench Press', 'Chest', [MuscleGroup.lowerChest], [MuscleGroup.upperChest, MuscleGroup.frontDelts, MuscleGroup.triceps]),
  PresetExercise('Incline Dumbbell Press', 'Chest', [MuscleGroup.upperChest], [MuscleGroup.lowerChest, MuscleGroup.frontDelts, MuscleGroup.triceps]),
  PresetExercise('Machine Chest Press', 'Chest', [MuscleGroup.lowerChest], [MuscleGroup.upperChest, MuscleGroup.frontDelts, MuscleGroup.triceps]),
  PresetExercise('Dumbbell Fly', 'Chest', [MuscleGroup.lowerChest], [MuscleGroup.upperChest]),
  PresetExercise('Incline Dumbbell Fly', 'Chest', [MuscleGroup.upperChest], [MuscleGroup.lowerChest]),
  PresetExercise('Cable Crossover', 'Chest', [MuscleGroup.lowerChest], [MuscleGroup.upperChest]),
  PresetExercise('Pec Deck', 'Chest', [MuscleGroup.lowerChest], [MuscleGroup.upperChest]),
  PresetExercise('Push-Up', 'Chest', [MuscleGroup.lowerChest], [MuscleGroup.upperChest, MuscleGroup.frontDelts, MuscleGroup.triceps]),
  PresetExercise('Chest Dip', 'Chest', [MuscleGroup.lowerChest], [MuscleGroup.frontDelts, MuscleGroup.triceps]),
  PresetExercise.hold('Push-Up Hold', 'Chest', [MuscleGroup.lowerChest], [MuscleGroup.frontDelts, MuscleGroup.triceps, MuscleGroup.abs]),

  // ---- Back ----
  PresetExercise('Deadlift', 'Back', [MuscleGroup.hamstrings, MuscleGroup.glutes, MuscleGroup.lowerBack], [MuscleGroup.quads, MuscleGroup.traps, MuscleGroup.upperBack, MuscleGroup.forearms]),
  PresetExercise('Pull-Up', 'Back', [MuscleGroup.lats], [MuscleGroup.upperBack, MuscleGroup.biceps]),
  PresetExercise('Chin-Up', 'Back', [MuscleGroup.lats, MuscleGroup.biceps], [MuscleGroup.upperBack]),
  PresetExercise('Lat Pulldown', 'Back', [MuscleGroup.lats], [MuscleGroup.upperBack, MuscleGroup.biceps]),
  PresetExercise('Straight-Arm Pulldown', 'Back', [MuscleGroup.lats]),
  PresetExercise('Barbell Row', 'Back', [MuscleGroup.upperBack, MuscleGroup.lats], [MuscleGroup.biceps, MuscleGroup.rearDelts, MuscleGroup.lowerBack]),
  PresetExercise('Dumbbell Row', 'Back', [MuscleGroup.lats, MuscleGroup.upperBack], [MuscleGroup.biceps, MuscleGroup.rearDelts]),
  PresetExercise('Seated Cable Row', 'Back', [MuscleGroup.upperBack, MuscleGroup.lats], [MuscleGroup.biceps, MuscleGroup.rearDelts]),
  PresetExercise('T-Bar Row', 'Back', [MuscleGroup.upperBack, MuscleGroup.lats], [MuscleGroup.biceps, MuscleGroup.rearDelts]),
  PresetExercise('Shrug', 'Back', [MuscleGroup.traps], [MuscleGroup.forearms]),
  PresetExercise('Back Extension', 'Back', [MuscleGroup.lowerBack], [MuscleGroup.glutes, MuscleGroup.hamstrings]),
  PresetExercise.hold('Chin-Up Hold', 'Back', [MuscleGroup.lats, MuscleGroup.biceps], [MuscleGroup.upperBack, MuscleGroup.forearms]),
  PresetExercise.hold('Superman Hold', 'Back', [MuscleGroup.lowerBack], [MuscleGroup.glutes]),

  // ---- Shoulders ----
  PresetExercise('Overhead Press', 'Shoulders', [MuscleGroup.frontDelts], [MuscleGroup.sideDelts, MuscleGroup.triceps]),
  PresetExercise('Dumbbell Shoulder Press', 'Shoulders', [MuscleGroup.frontDelts], [MuscleGroup.sideDelts, MuscleGroup.triceps]),
  PresetExercise('Lateral Raise', 'Shoulders', [MuscleGroup.sideDelts]),
  PresetExercise('Front Raise', 'Shoulders', [MuscleGroup.frontDelts]),
  PresetExercise('Upright Row', 'Shoulders', [MuscleGroup.sideDelts], [MuscleGroup.traps, MuscleGroup.frontDelts]),
  PresetExercise('Rear Delt Fly', 'Shoulders', [MuscleGroup.rearDelts], [MuscleGroup.upperBack]),
  PresetExercise('Face Pull', 'Shoulders', [MuscleGroup.rearDelts], [MuscleGroup.upperBack, MuscleGroup.traps]),
  PresetExercise.hold('Handstand Hold', 'Shoulders', [MuscleGroup.frontDelts], [MuscleGroup.sideDelts, MuscleGroup.triceps, MuscleGroup.traps]),

  // ---- Arms ----
  PresetExercise('Barbell Curl', 'Arms', [MuscleGroup.biceps], [MuscleGroup.forearms]),
  PresetExercise('Dumbbell Curl', 'Arms', [MuscleGroup.biceps], [MuscleGroup.forearms]),
  PresetExercise('Hammer Curl', 'Arms', [MuscleGroup.biceps], [MuscleGroup.forearms]),
  PresetExercise('Preacher Curl', 'Arms', [MuscleGroup.biceps]),
  PresetExercise('Tricep Pushdown', 'Arms', [MuscleGroup.triceps]),
  PresetExercise('Skull Crusher', 'Arms', [MuscleGroup.triceps]),
  PresetExercise('Overhead Tricep Extension', 'Arms', [MuscleGroup.triceps]),
  PresetExercise('Close-Grip Bench Press', 'Arms', [MuscleGroup.triceps], [MuscleGroup.lowerChest, MuscleGroup.frontDelts]),
  PresetExercise('Wrist Curl', 'Arms', [MuscleGroup.forearms]),
  PresetExercise('Reverse Curl', 'Arms', [MuscleGroup.forearms], [MuscleGroup.biceps]),
  PresetExercise.hold('Dead Hang', 'Arms', [MuscleGroup.forearms], [MuscleGroup.lats]),

  // ---- Legs ----
  PresetExercise('Back Squat', 'Legs', [MuscleGroup.quads, MuscleGroup.glutes], [MuscleGroup.adductors, MuscleGroup.lowerBack]),
  PresetExercise('Front Squat', 'Legs', [MuscleGroup.quads], [MuscleGroup.glutes, MuscleGroup.adductors]),
  PresetExercise('Leg Press', 'Legs', [MuscleGroup.quads], [MuscleGroup.glutes, MuscleGroup.adductors]),
  PresetExercise('Lunge', 'Legs', [MuscleGroup.quads, MuscleGroup.glutes], [MuscleGroup.adductors, MuscleGroup.abductors]),
  PresetExercise('Bulgarian Split Squat', 'Legs', [MuscleGroup.quads, MuscleGroup.glutes], [MuscleGroup.adductors, MuscleGroup.abductors]),
  PresetExercise('Romanian Deadlift', 'Legs', [MuscleGroup.hamstrings, MuscleGroup.glutes], [MuscleGroup.lowerBack]),
  PresetExercise('Sumo Deadlift', 'Legs', [MuscleGroup.glutes, MuscleGroup.adductors, MuscleGroup.quads], [MuscleGroup.hamstrings, MuscleGroup.lowerBack, MuscleGroup.traps]),
  PresetExercise('Leg Curl', 'Legs', [MuscleGroup.hamstrings]),
  PresetExercise('Leg Extension', 'Legs', [MuscleGroup.quads]),
  PresetExercise('Hip Thrust', 'Legs', [MuscleGroup.glutes], [MuscleGroup.hamstrings]),
  PresetExercise('Hip Abduction', 'Legs', [MuscleGroup.abductors], [MuscleGroup.glutes]),
  PresetExercise('Hip Adduction', 'Legs', [MuscleGroup.adductors]),
  PresetExercise('Standing Calf Raise', 'Legs', [MuscleGroup.calves]),
  PresetExercise('Seated Calf Raise', 'Legs', [MuscleGroup.calves]),
  PresetExercise.hold('Wall Sit', 'Legs', [MuscleGroup.quads], [MuscleGroup.glutes, MuscleGroup.adductors]),
  PresetExercise.hold('Split Squat Hold', 'Legs', [MuscleGroup.quads, MuscleGroup.glutes], [MuscleGroup.adductors, MuscleGroup.abductors]),
  PresetExercise.hold('Glute Bridge Hold', 'Legs', [MuscleGroup.glutes], [MuscleGroup.hamstrings]),
  PresetExercise.hold('Calf Raise Hold', 'Legs', [MuscleGroup.calves]),
  PresetExercise.hold('Copenhagen Plank', 'Legs', [MuscleGroup.adductors], [MuscleGroup.obliques]),

  // ---- Core ----
  PresetExercise('Crunch', 'Core', [MuscleGroup.abs]),
  PresetExercise('Hanging Leg Raise', 'Core', [MuscleGroup.abs], [MuscleGroup.obliques]),
  PresetExercise.hold('Plank', 'Core', [MuscleGroup.abs], [MuscleGroup.obliques]),
  PresetExercise.hold('Side Plank', 'Core', [MuscleGroup.obliques], [MuscleGroup.abs]),
  PresetExercise.hold('Hollow Hold', 'Core', [MuscleGroup.abs], [MuscleGroup.obliques]),
  PresetExercise.hold('L-Sit', 'Core', [MuscleGroup.abs], [MuscleGroup.quads, MuscleGroup.triceps]),
  PresetExercise('Russian Twist', 'Core', [MuscleGroup.obliques], [MuscleGroup.abs]),
  PresetExercise('Cable Wood Chop', 'Core', [MuscleGroup.obliques], [MuscleGroup.abs]),
  PresetExercise('Ab Wheel Rollout', 'Core', [MuscleGroup.abs], [MuscleGroup.obliques]),

  // ---- Cardio (the last value makes it cardio) ----
  PresetExercise('Treadmill', 'Cardio', [MuscleGroup.quads, MuscleGroup.calves], [MuscleGroup.glutes, MuscleGroup.hamstrings], true),
  PresetExercise('Running', 'Cardio', [MuscleGroup.quads, MuscleGroup.calves], [MuscleGroup.glutes, MuscleGroup.hamstrings], true),
  PresetExercise('Walking', 'Cardio', [MuscleGroup.calves], [MuscleGroup.quads, MuscleGroup.glutes], true),
  PresetExercise('Stationary Bike', 'Cardio', [MuscleGroup.quads], [MuscleGroup.glutes, MuscleGroup.hamstrings, MuscleGroup.calves], true),
  PresetExercise('Elliptical', 'Cardio', [MuscleGroup.quads, MuscleGroup.glutes], [MuscleGroup.hamstrings, MuscleGroup.calves], true),
  PresetExercise('Stair Climber', 'Cardio', [MuscleGroup.glutes, MuscleGroup.quads], [MuscleGroup.hamstrings, MuscleGroup.calves], true),
  PresetExercise('Rowing Machine', 'Cardio', [MuscleGroup.upperBack, MuscleGroup.quads], [MuscleGroup.lats, MuscleGroup.glutes, MuscleGroup.hamstrings, MuscleGroup.biceps], true),
  PresetExercise('Swimming', 'Cardio', [MuscleGroup.lats], [MuscleGroup.upperBack, MuscleGroup.frontDelts, MuscleGroup.triceps], true),
  PresetExercise('Jump Rope', 'Cardio', [MuscleGroup.calves], [MuscleGroup.quads, MuscleGroup.forearms], true),
];
