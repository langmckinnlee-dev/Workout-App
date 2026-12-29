import 'package:material_ui/material_ui.dart';

import '../models/workout.dart';

/// Text typed into one set that hasn't been saved yet.
class SetDraft {
  SetDraft({this.cardioId, this.onFinished});

  /// The id of the cardio exercise this times, or null for a normal set.
  final String? cardioId;

  /// Called when the timer has filled in [setSeconds].
  final void Function(SetDraft draft)? onFinished;

  final weight = TextEditingController();
  final reps = TextEditingController();
  final rightWeight = TextEditingController();
  final rightReps = TextEditingController();
  SetOutcome outcome = SetOutcome.completed;

  /// How long the set took and the rest before it, if they were timed.
  int? setSeconds;
  int? restSeconds;

  /// How far it was, for cardio that is typed in.
  double? meters;
  DistanceUnit? distanceUnit;

  /// True if nothing has been typed in any box.
  bool get isBlank => [weight, reps, rightWeight, rightReps]
      .every((c) => c.text.trim().isEmpty);

  void dispose() {
    weight.dispose();
    reps.dispose();
    rightWeight.dispose();
    rightReps.dispose();
  }
}

/// Unsaved sets, kept outside the exercise cards so they survive scrolling and
/// leaving the workout page. They are only in memory: closing the app or
/// signing out clears them.
class SetDrafts {
  final Map<(DateTime, String), List<SetDraft>> _byExercise = {};

  /// The unsaved sets for one exercise. Add to or remove from this list
  /// directly.
  List<SetDraft> of(DateTime day, Exercise exercise) =>
      _byExercise.putIfAbsent((dayKey(day), exercise.id), () => []);

  // The two methods below don't dispose the drafts, because a card that is
  // still on screen may be using them for one more frame.

  /// Forget an exercise's unsaved sets (when the exercise is deleted).
  void remove(DateTime day, Exercise exercise) =>
      _byExercise.remove((dayKey(day), exercise.id));

  /// Forget everything (when the signed-in user changes).
  void clear() => _byExercise.clear();
}
