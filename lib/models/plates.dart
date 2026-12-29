import 'workout.dart';

/// Plates in most gyms, in lb, heaviest first.
const kPlates = [45.0, 35.0, 25.0, 10.0, 5.0, 2.5];

/// Bars to pick from, in lb.
const kBars = [45.0, 35.0, 25.0, 15.0];

/// Whether [exercise] is loaded with plates on a bar, as far as we know.
bool usesPlates(Exercise exercise) =>
    !exercise.isTimed &&
    !exercise.bodyweight &&
    const {
      Equipment.barbell,
      Equipment.ezBar,
      Equipment.trapBar,
      Equipment.smithMachine,
    }.contains(exercise.equipment);

/// The plates for each side to get as close to [total] as possible without
/// going over, and what that weighs.
({List<double> perSide, double loaded}) platesFor(double total, double bar) {
  var left = (total - bar) / 2;
  final perSide = <double>[];
  for (final plate in kPlates) {
    while (left >= plate) {
      perSide.add(plate);
      left -= plate;
    }
  }
  return (
    perSide: perSide,
    loaded: bar + 2 * perSide.fold(0.0, (sum, p) => sum + p),
  );
}

/// Lighter sets to do before the first one with [weight]: the empty bar, then
/// about 50, 70 and 85 percent. They only include weights that can be loaded.
List<({double weight, int reps})> warmUpSets(double weight, double bar) {
  final sets = <({double weight, int reps})>[];
  for (final (part, reps) in [(0.0, 10), (0.5, 5), (0.7, 3), (0.85, 2)]) {
    final load = platesFor(weight * part, bar).loaded;
    if (load < weight && (sets.isEmpty || load > sets.last.weight)) {
      sets.add((weight: load, reps: reps));
    }
  }
  return sets;
}

/// "45 + 25", or "just the bar"
String platesText(List<double> perSide) => perSide.isEmpty
    ? 'just the bar'
    : perSide.map(formatWeight).join(' + ');
