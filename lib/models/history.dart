import 'cardio_effort.dart';
import 'workout.dart';

/// True if the numbers for [a] and [b] can be compared: the same exercise, done
/// with the same equipment.
bool _comparable(Exercise a, Exercise b) =>
    a.key == b.key &&
    a.equipmentKey == b.equipmentKey &&
    a.bodyweight == b.bodyweight &&
    a.hold == b.hold &&
    a.isTimed == b.isTimed;

typedef ComparableKey = ({
  String name,
  String? equipment,
  bool bodyweight,
  bool hold,
  bool cardio,
});

/// The same for exercises whose numbers can be compared.
ComparableKey comparableKey(Exercise e) => (
      name: e.key,
      equipment: e.equipmentKey,
      bodyweight: e.bodyweight,
      hold: e.hold,
      cardio: e.isTimed,
    );

/// Everything finished for one exercise on one day.
typedef Session = ({DateTime day, List<SetEntry> sets});

/// Each day [exercise] was done with the same equipment, oldest first.
List<Session> sessionsOf(
        Map<DateTime, List<Exercise>> workouts, Exercise exercise) =>
    [
      for (final MapEntry(key: day, value: exercises) in workouts.entries)
        if (exercises.where((e) => e.isDone && _comparable(e, exercise))
            case final done when done.isNotEmpty)
          (day: day, sets: [for (final e in done) ...e.sets]),
    ]..sort((a, b) => a.day.compareTo(b.day));

/// One of each exercise that was ever finished, the most recent first. Doing it
/// with other equipment makes it another one, like in [sessionsOf].
List<Exercise> exercisesDone(Map<DateTime, List<Exercise>> workouts) {
  final days = workouts.keys.toList()..sort((a, b) => b.compareTo(a));
  final seen = <Object>{};
  return [
    for (final day in days)
      for (final e in workouts[day]!)
        if (e.isDone && seen.add(comparableKey(e))) e,
  ];
}

/// The newest session of [exercise] from before [day], or null.
Session? lastTime(Map<DateTime, List<Exercise>> workouts, Exercise exercise,
        DateTime day) =>
    sessionsOf(workouts, exercise)
        .where((s) => s.day.isBefore(dayKey(day)))
        .lastOrNull;

/// What was done, e.g. "135 lb × 8, 8 · 145 lb × 6", or "BW for 1:00, 0:45" for
/// holds. Left and right are split with a slash. Attempts without a single rep
/// are left out.
String setsText(Exercise exercise, List<SetEntry> sets) {
  if (exercise.isTimed) {
    final seconds = sets.fold(0, (sum, s) => sum + (s.setSeconds ?? 0));
    final meters = sets.fold(0.0, (sum, s) => sum + (s.meters ?? 0));
    return [
      formatSeconds(seconds),
      if (meters > 0) formatDistance(meters, distanceUnitOf(exercise)),
    ].join(' · ');
  }
  final groups = <(String, List<String>)>[];
  for (final s in sets) {
    if (!s.hasWork) continue;
    final load = [
      exercise.loadText(s.weight),
      if (s.isUnilateral && s.rightWeight != s.weight)
        exercise.loadText(s.rightWeight!),
    ].join(' / ');
    if (groups.lastOrNull?.$1 != load) groups.add((load, []));
    groups.last.$2.add([s.amount, ?s.rightAmount]
        .map(exercise.amountText)
        .join('/'));
  }
  return [
    for (final (load, amounts) in groups)
      '$load${exercise.times}${amounts.join(', ')}',
  ].join(' · ');
}

/// The heaviest set finished for [exercise] with the same equipment (more reps
/// wins a tie), or null if there isn't one. For bodyweight exercises the
/// weight is what was added. Either side of a unilateral set can be the best.
/// For holds, the reps here are seconds.
({double weight, int reps})? personalBest(
    Iterable<Exercise> history, Exercise exercise) {
  return heaviest([
    for (final e in history)
      if (_comparable(e, exercise)) ...e.sets,
  ]);
}

/// More weight, or more reps with the same weight.
bool isHeavier(({double weight, int reps}) a, ({double weight, int reps}) b) =>
    a.weight > b.weight || (a.weight == b.weight && a.reps > b.reps);

/// The heaviest side of any of [sets] with at least one rep, or a second held.
({double weight, int reps})? heaviest(Iterable<SetEntry> sets) {
  ({double weight, int reps})? best;
  for (final s in sets) {
    for (final (weight, reps) in [
      (s.weight, s.amount),
      (s.rightWeight ?? 0.0, s.rightAmount ?? 0),
    ]) {
      if (reps <= 0) continue; // a failed attempt, or no right side
      final side = (weight: weight, reps: reps);
      if (best == null || isHeavier(side, best)) best = side;
    }
  }
  return best;
}

/// The equipment names the user typed themselves, A to Z, without repeats.
List<String> customEquipment(Iterable<Exercise> history) {
  final names = <String, String>{
    for (final e in history)
      if (e.equipment == Equipment.other && e.customEquipment != null)
        e.equipmentKey!: e.customEquipment!,
  };
  return [for (final key in names.keys.toList()..sort()) names[key]!];
}

/// The most recent exercise called [name], or null if it was never logged.
Exercise? lastLogged(Map<DateTime, List<Exercise>> workouts, String name) {
  final key = name.trim().toLowerCase();
  final days = workouts.keys.toList()..sort((a, b) => b.compareTo(a));
  for (final day in days) {
    for (final e in workouts[day]!.reversed) {
      if (e.key == key) return e;
    }
  }
  return null;
}

/// In how many exercises something in [now] beats the best from [before]. The
/// first time an exercise is done doesn't count.
int newRecords(List<Exercise> before, List<Exercise> now) {
  final counted = <Exercise>[];
  var records = 0;
  for (final e in now) {
    if (counted.any((c) => _comparable(c, e))) continue;
    counted.add(e);
    final old = personalBest(before, e);
    final best = personalBest(now, e);
    if (old == null || best == null) continue;
    if (isHeavier(best, old)) records++;
  }
  return records;
}
