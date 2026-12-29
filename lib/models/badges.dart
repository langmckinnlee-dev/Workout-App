import 'dart:math' as math;

import 'streak.dart';
import 'workout.dart';

/// What a badge is for.
enum BadgeKind { workouts, weeks, weight, heaviest, exercises }

/// Something to reach. [value] is how far the user is.
class WorkoutBadge {
  const WorkoutBadge(this.kind, this.title, this.target, this.value);

  final BadgeKind kind;
  final String title;
  final double target;
  final double value;

  bool get isEarned => value >= target;
  double get progress => (value / target).clamp(0, 1);

  /// What to do for it, e.g. "Work out on 10 days".
  String get task {
    final n = formatNumber(target);
    return switch (kind) {
      BadgeKind.workouts =>
        target == 1 ? 'Log your first workout' : 'Work out on $n days',
      BadgeKind.weeks => 'Work out $n weeks in a row',
      BadgeKind.weight => 'Lift $n lb in total',
      BadgeKind.heaviest => 'Lift $n lb in one rep of anything',
      BadgeKind.exercises => 'Try $n different exercises',
    };
  }

  /// "37 of 50"
  String get progressText =>
      '${formatNumber(value.floor())} of ${formatNumber(target)}';
}

const _badges = {
  BadgeKind.workouts: [
    ('First step', 1.0),
    ('Getting going', 10.0),
    ('Regular', 50.0),
    ('Hundred club', 100.0),
    ('Part of the furniture', 250.0),
  ],
  BadgeKind.weeks: [
    ('One month strong', 4.0),
    ('Habit formed', 12.0),
    ('Half a year', 26.0),
    ('Whole year', 52.0),
  ],
  BadgeKind.heaviest: [
    ('One plate', 135.0),
    ('Two plates', 225.0),
    ('Three plates', 315.0),
    ('Four plates', 405.0),
  ],
  BadgeKind.weight: [
    ('Truckload', 50000.0),
    ('Whale lifter', 300000.0),
    ('Millionaire', 1000000.0),
  ],
  BadgeKind.exercises: [
    ('Curious', 10.0),
    ('Explorer', 25.0),
    ('Seen it all', 50.0),
  ],
};

/// Every badge, worked out from the log. They can be lost again only by
/// deleting workouts.
List<WorkoutBadge> badgesFor(Map<DateTime, List<Exercise>> workouts) {
  final days = {
    for (final MapEntry(key: day, value: exercises) in workouts.entries)
      if (exercises.any((e) => e.isDone)) day,
  };
  final done = [
    for (final day in days)
      for (final e in workouts[day]!)
        if (e.isDone) e,
  ];

  final weeks = {for (final d in days) weekStart(d)}.toList()..sort();
  var run = 0, longest = 0;
  for (final (i, week) in weeks.indexed) {
    run = i > 0 && daysBetween(weeks[i - 1], week) == 7 ? run + 1 : 1;
    longest = math.max(longest, run);
  }

  var heaviest = 0.0;
  for (final s in done.expand((e) => e.sets)) {
    if (s.reps > 0) heaviest = math.max(heaviest, s.weight);
    if ((s.rightReps ?? 0) > 0) heaviest = math.max(heaviest, s.rightWeight!);
  }

  double valueOf(BadgeKind kind) => switch (kind) {
        BadgeKind.workouts => days.length.toDouble(),
        BadgeKind.weeks => longest.toDouble(),
        BadgeKind.weight => done.fold(0, (sum, e) => sum + e.volume),
        BadgeKind.heaviest => heaviest,
        BadgeKind.exercises => {
            for (final e in done) e.name.trim().toLowerCase(),
          }.length.toDouble(),
      };
  return [
    for (final MapEntry(key: kind, value: all) in _badges.entries)
      for (final (title, target) in all)
        WorkoutBadge(kind, title, target, valueOf(kind)),
  ];
}

/// The one that is closest, or null if all are earned.
WorkoutBadge? nextBadge(List<WorkoutBadge> badges) {
  final left = badges.where((b) => !b.isEarned);
  return left.isEmpty
      ? null
      : left.reduce((a, b) => b.progress > a.progress ? b : a);
}
