import 'workout.dart';

/// How many days of workouts friends can see, counting today.
const kSharedDays = 30;

/// The part of a day that friends can see, or null if nothing was finished.
/// Leaves out body weight, water, notes and how hard it felt.
Map<String, dynamic>? sharedDay(List<Exercise> exercises) {
  final done = [
    for (final e in exercises)
      if (e.isDone)
        e.toMap()
          ..remove('id')
          ..remove('intensity')
          ..remove('note')
          ..['sets'] = [
            for (final s in e.sets) s.toMap()..remove('bodyWeight'),
          ],
  ];
  return done.isEmpty ? null : {'exercises': done};
}

/// More than anyone does in a day.
const _maxExercises = 100;

/// False for numbers and names that no real workout has. Showing them could
/// break or freeze the page.
bool _canShow(Exercise e) {
  bool fine(double? n) => n == null || (n.isFinite && n.abs() < 1e6);
  return e.name.length <= 200 &&
      (e.customEquipment?.length ?? 0) <= 200 &&
      e.sets.length <= 200 &&
      e.sets.every((s) =>
          fine(s.weight) &&
          fine(s.rightWeight) &&
          fine(s.bodyWeight) &&
          fine(s.meters) &&
          s.reps.abs() < 1e6 &&
          (s.rightReps ?? 0).abs() < 1e6 &&
          (s.holdSeconds ?? 0).abs() < 1e6 &&
          (s.rightHoldSeconds ?? 0).abs() < 1e6);
}

/// Reads what [sharedDay] made. Skips anything that can't be read, because it
/// comes from someone else.
List<Exercise> readSharedDay(Map<String, dynamic> data) {
  final exercises = <Exercise>[];
  final list = data['exercises'];
  for (final (i, e)
      in (list is List ? list : const []).take(_maxExercises).indexed) {
    try {
      final exercise =
          Exercise.fromMap(Map<String, dynamic>.from(e as Map), index: i);
      if (_canShow(exercise)) exercises.add(exercise);
    } catch (_) {}
  }
  return exercises;
}

/// The same text for the same data, whatever order the server returns it in.
String fingerprint(Object? data) => switch (data) {
      Map() => '{${[
          for (final key in data.keys.cast<String>().toList()..sort())
            '$key:${fingerprint(data[key])}',
        ].join(',')}}',
      List() => '[${data.map(fingerprint).join(',')}]',
      num() => '${data.toDouble()}',
      _ => '"$data"',
    };
