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

/// Reads what [sharedDay] made. Skips anything that can't be read, because it
/// comes from someone else.
List<Exercise> readSharedDay(Map<String, dynamic> data) {
  final exercises = <Exercise>[];
  final list = data['exercises'];
  for (final (i, e) in (list is List ? list : const []).indexed) {
    try {
      exercises
          .add(Exercise.fromMap(Map<String, dynamic>.from(e as Map), index: i));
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
