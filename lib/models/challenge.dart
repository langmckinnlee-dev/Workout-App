import 'dart:math' as math;

import 'history.dart';
import 'workout.dart';

/// What a challenge counts.
enum ChallengeMetric {
  weight('Most weight', 'Weight × reps, added up'),
  heaviest('Heaviest rep', 'The most weight lifted for at least one rep'),
  sets('Most sets', 'Every set with at least one rep'),
  reps('Most reps', 'Left and right both count'),
  days('Most workouts', 'Days with something logged'),
  cardio('Most cardio', 'Minutes, without pauses');

  const ChallengeMetric(this.label, this.explanation);

  final String label;
  final String explanation;

  /// True if it can be about just one exercise, e.g. the heaviest bench press.
  bool get canPickExercise => this != days && this != cardio;

  String format(double score) => switch (this) {
        weight => '${formatNumber(score)} lb',
        heaviest => '${formatWeight(score)} lb',
        sets => _count(score, 'set'),
        reps => _count(score, 'rep'),
        days => _count(score, 'workout'),
        cardio => '${formatNumber(score)} min',
      };

  static String _count(double n, String thing) =>
      '${formatNumber(n)} $thing${n == 1 ? '' : 's'}';
}

/// Weight × reps without body weight, so nobody can work out what a friend
/// weighs.
double liftedWeight(Iterable<Exercise> exercises) => exercises.fold(
    0,
    (sum, e) => e.sets.fold(
        sum,
        (sum, s) =>
            sum +
            s.weight * s.reps +
            (s.rightWeight ?? 0) * (s.rightReps ?? 0)));

/// Sets with at least one rep.
int finishedSets(Iterable<Exercise> exercises) => exercises.fold(
    0, (sum, e) => sum + (e.isTimed ? 0 : e.sets.where((s) => s.hasReps).length));

/// A contest between friends over some days.
class Challenge {
  const Challenge({
    required this.id,
    required this.metric,
    required this.start,
    required this.end,
    required this.by,
    required this.people,
    required this.joined,
    required this.names,
    required this.scores,
    this.exercise,
  });

  final String id;
  final ChallengeMetric metric;

  /// The only exercise that counts, or null for all of them.
  final String? exercise;

  /// The first and last day that count.
  final DateTime start;
  final DateTime end;

  /// The user id of whoever made it.
  final String by;

  /// The ids of everyone who was invited, and of those who said yes.
  final List<String> people;
  final List<String> joined;
  final Map<String, String> names;
  final Map<String, double> scores;

  String get title =>
      exercise == null ? metric.label : '${metric.label}: $exercise';

  String nameOf(String uid) => names[uid] ?? 'Someone';

  bool isOver(DateTime now) => dayKey(now).isAfter(end);

  String timeText(DateTime now) {
    if (isOver(now)) return 'Ended ${shortDate(end)}';
    final left = daysBetween(now, end);
    return switch (left) {
      0 => 'Ends today',
      1 => 'Ends tomorrow',
      _ => '$left days left',
    };
  }

  /// Everyone who joined, best first. People with the same score share a place.
  List<({int place, String uid, double score})> get standings {
    final sorted = [
      for (final uid in joined) (uid: uid, score: scores[uid] ?? 0.0),
    ]..sort((a, b) {
        final byScore = b.score.compareTo(a.score);
        return byScore != 0 ? byScore : nameOf(a.uid).compareTo(nameOf(b.uid));
      });
    return [
      for (final p in sorted)
        (
          place: 1 + sorted.where((o) => o.score > p.score).length,
          uid: p.uid,
          score: p.score,
        ),
    ];
  }

  /// The score for a log.
  double scoreOf(Map<DateTime, List<Exercise>> workouts) {
    final name = exercise?.trim().toLowerCase();
    final days = [
      for (final MapEntry(key: day, value: exercises) in workouts.entries)
        if (!day.isBefore(start) && !day.isAfter(end))
          [
            for (final e in exercises)
              if (e.isDone &&
                  (name == null || e.name.trim().toLowerCase() == name))
                e,
          ],
    ];
    final all = days.expand((d) => d);
    return switch (metric) {
      ChallengeMetric.weight => liftedWeight(all),
      ChallengeMetric.heaviest =>
        heaviest(all.expand((e) => e.sets))?.weight ?? 0,
      ChallengeMetric.sets => finishedSets(all).toDouble(),
      ChallengeMetric.reps => all
          .expand((e) => e.sets)
          .fold(0, (sum, s) => sum + s.reps + (s.rightReps ?? 0)),
      ChallengeMetric.days =>
        days.where((d) => d.isNotEmpty).length.toDouble(),
      ChallengeMetric.cardio => (cardioSeconds(all) / 60).roundToDouble(),
    };
  }

  Map<String, dynamic> toMap() => {
        'metric': metric.name,
        'exercise': exercise,
        'start': dayId(start),
        'end': dayId(end),
        'by': by,
        'people': people,
        'joined': joined,
        'names': names,
        'scores': scores,
      };

  /// Null if it can't be read, e.g. because it's from a newer version.
  static Challenge? fromMap(String id, Map<String, dynamic> m) {
    try {
      return Challenge(
        id: id,
        metric: ChallengeMetric.values.byName(m['metric'] as String),
        exercise: m['exercise'] as String?,
        start: DateTime.parse(m['start'] as String),
        end: DateTime.parse(m['end'] as String),
        by: m['by'] as String,
        people: (m['people'] as List).cast<String>().toList(),
        joined: (m['joined'] as List).cast<String>().toList(),
        names: {
          for (final MapEntry(:key, :value) in (m['names'] as Map).entries)
            key as String: value as String,
        },
        scores: {
          for (final MapEntry(:key, :value) in (m['scores'] as Map).entries)
            if ((value as num).isFinite)
              key as String: math.max(0, value.toDouble()),
        },
      );
    } catch (_) {
      return null;
    }
  }
}
