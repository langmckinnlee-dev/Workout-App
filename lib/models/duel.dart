import 'dart:math' as math;

import 'history.dart';
import 'muscle.dart';
import 'workout.dart';

/// What the wheel can land on. Everyone's effort counts the same way, and most
/// goals don't depend on how strong someone is.
enum WeeklyGoal {
  workouts('Workouts', 'Show Up', 4),
  legs('Legs', 'Leg Day', 20),
  cardio('Cardio', 'Cardio Rush', 60),
  back('Back', 'Back Attack', 15),
  weight('Weight', 'Heavy Lifting', 20000),
  core('Core', 'Core Crusher', 12),
  records('Records', 'Record Breaker', 1),
  chest('Chest', 'Chest Pump', 15),
  reps('Reps', 'Rep Machine', 300),
  arms('Arms', 'Arms Race', 15),
  shoulders('Shoulders', 'Boulder Shoulders', 12),
  variety('Variety', 'Mix It Up', 12),
  bigDay('Big Day', 'One Big Day', 20),
  muscles('Muscles', 'All-Rounder', 10);

  const WeeklyGoal(this.short, this.title, this.target);

  /// The word on the wheel.
  final String short;
  final String title;

  /// What it takes to complete it.
  final double target;

  /// What to do, e.g. "Do 20 sets for your legs".
  String describe(double target) {
    final n = formatNumber(target);
    return switch (this) {
      workouts => 'Work out on $n days',
      legs => 'Do $n sets for your legs',
      cardio => 'Do $n minutes of cardio',
      back => 'Do $n sets for your back',
      weight => 'Lift $n lb in total, without body weight',
      core => 'Do $n sets for your core',
      records => target == 1
          ? 'Set a new personal best'
          : 'Set new personal bests in $n exercises',
      chest => 'Do $n sets for your chest',
      reps => 'Do $n reps of anything',
      arms => 'Do $n sets for your arms',
      shoulders => 'Do $n sets for your shoulders',
      variety => 'Do $n different exercises',
      bigDay => 'Do $n sets in a single workout',
      muscles => 'Train $n different muscles',
    };
  }

  /// The small print, so nobody has to guess why a set didn't count.
  String get whatCounts => switch (this) {
        workouts => 'Any day with a finished set or some cardio counts.',
        legs || back || core || chest || arms || shoulders =>
          'Counts every set of an exercise that mainly works your $name.',
        cardio => 'Pauses don\'t count.',
        weight => 'Weight times reps, added up over every set.',
        records => 'Beat your heaviest set or longest hold in an exercise you '
            'did before.',
        reps => 'Left and right both count.',
        variety => 'Each exercise counts once a week, cardio too.',
        bigDay => 'Only your best day counts, so you can try again.',
        muscles => 'Counts the main muscles of every exercise you do.',
      };

  String format(double score) {
    final n = formatNumber(score);
    String count(String thing) => '$n $thing${score == 1 ? '' : 's'}';
    return switch (this) {
      workouts => count('workout'),
      legs || back || core || chest || arms || shoulders || bigDay =>
        count('set'),
      variety => count('exercise'),
      muscles => count('muscle'),
      cardio => '$n min',
      weight => '$n lb',
      records => count('record'),
      reps => count('rep'),
    };
  }

  /// The score for the days from [start] to [end].
  double scoreOf(
      Map<DateTime, List<Exercise>> workouts, DateTime start, DateTime end) {
    final days = [
      for (final MapEntry(key: day, value: exercises) in workouts.entries)
        if (!day.isBefore(start) && !day.isAfter(end))
          [for (final e in exercises) if (e.isDone) e],
    ];
    final all = [for (final d in days) ...d];
    double setsFor(BodyRegion region) => finishedSets(all.where((e) =>
        targetOf(e)?.primary.any((m) => m.region == region) ??
        false)).toDouble();
    return switch (this) {
      WeeklyGoal.workouts => days.where((d) => d.isNotEmpty).length.toDouble(),
      legs => setsFor(BodyRegion.legs),
      cardio => (cardioSeconds(all) / 60).floorToDouble(),
      back => setsFor(BodyRegion.back),
      weight => liftedWeight(all),
      core => setsFor(BodyRegion.core),
      records => newRecords(
          [
            for (final MapEntry(key: day, value: exercises)
                in workouts.entries)
              if (day.isBefore(start)) ...exercises,
          ],
          all,
        ).toDouble(),
      chest => setsFor(BodyRegion.chest),
      reps => all
          .expand((e) => e.sets)
          .fold(0, (sum, s) => sum + s.reps + (s.rightReps ?? 0)),
      arms => setsFor(BodyRegion.arms),
      shoulders => setsFor(BodyRegion.shoulders),
      variety =>
        {for (final e in all) e.key}.length.toDouble(),
      bigDay => days.map(finishedSets).fold(0, math.max).toDouble(),
      muscles => {for (final e in all) ...?targetOf(e)?.primary}
          .length
          .toDouble(),
    };
  }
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

/// Sets with at least one rep, or a second held.
int finishedSets(Iterable<Exercise> exercises) => exercises.fold(
    0, (sum, e) => sum + (e.isTimed ? 0 : e.sets.where((s) => s.hasWork).length));

/// Weekly contests between two friends, with a running score. Once it has
/// started, it stays for as long as they are friends.
///
/// The challenged person spins the wheel first, which starts the first week.
/// After each week the other one spins. Giving up ends a week early.
class Duel {
  const Duel({
    required this.id,
    required this.people,
    required this.names,
    required this.spinner,
    this.round = 0,
    this.goal,
    this.target = 0,
    this.start,
    this.end,
    this.until,
    this.scores = const {},
    this.wins = const {},
    this.gaveUp,
    this.history = const [],
  });

  /// The same as the id of their friendship.
  final String id;

  /// The ids of both people.
  final List<String> people;
  final Map<String, String> names;

  /// Who spins next.
  final String spinner;

  /// The number of the week, or 0 if the wheel hasn't been spun yet.
  final int round;

  // About this week. Null before the first one.
  final WeeklyGoal? goal;
  final double target;
  final DateTime? start;
  final DateTime? end;

  /// The moment the last day ends.
  final DateTime? until;
  final Map<String, double> scores;

  /// Weeks won before this one.
  final Map<String, int> wins;

  /// The id of who gave up this week, or null.
  final String? gaveUp;

  /// The weeks before this one, oldest first. Empty for challenges from before
  /// they were kept.
  final List<Duel> history;

  bool get hasStarted => goal != null;

  /// True once the wheel can be spun, for the first or the next week.
  bool canSpin(DateTime now) =>
      until == null || gaveUp != null || !now.isBefore(until!);

  /// When both can spin, because the one whose turn it is hasn't.
  DateTime? get anyoneCanSpinFrom => until?.add(const Duration(days: 3));

  bool isTurnOf(String uid, DateTime now) =>
      canSpin(now) &&
      (spinner == uid ||
          (anyoneCanSpinFrom != null && !now.isBefore(anyoneCanSpinFrom!)));

  bool isOver(DateTime now) => hasStarted && canSpin(now);

  String otherThan(String uid) => people.firstWhere((p) => p != uid);
  String nameOf(String uid) => names[uid] ?? 'Someone';
  double scoreFor(String uid) => scores[uid] ?? 0;
  bool completed(String uid) => hasStarted && scoreFor(uid) >= target;

  /// Who is winning this week, or won it: the one with the highest score, if
  /// that reaches the goal. Null if nobody does, or for a tie. If someone gave
  /// up, it's the other one.
  String? get winner {
    if (gaveUp != null) return otherThan(gaveUp!);
    final [a, b] = people;
    if (scoreFor(a) == scoreFor(b)) return null;
    final best = scoreFor(a) > scoreFor(b) ? a : b;
    return completed(best) ? best : null;
  }

  /// How this week is going for [me], and what to do about it.
  String standing(String me) {
    final them = otherThan(me);
    final mine = scoreFor(me);
    final theirs = scoreFor(them);
    final lead = goal!.format((mine - theirs).abs());
    if (mine == 0 && theirs == 0) return 'Nobody has scored yet. Go first!';
    if (winner == me) return "You're winning by $lead. Keep it up!";
    if (mine > theirs) {
      return "You're ahead by $lead. You need ${_more(target - mine)} to reach "
          'the goal.';
    }
    return '${mine == theirs ? "You're tied" : '${nameOf(them)} is ahead by $lead'}. '
        'You need ${_more(math.max(target - mine, theirs - mine + 1))} to take '
        'the lead.';
  }

  /// "3 more sets"
  String _more(double score) =>
      goal!.format(score.ceilToDouble()).replaceFirst(' ', ' more ');

  /// How the week ended, told to [me].
  String resultFor(String me) {
    final name = nameOf(otherThan(me));
    if (gaveUp == me) return 'You gave up. $name won the week';
    if (gaveUp != null) return '$name gave up. You won the week!';
    if (winner == me) return 'You won the week!';
    if (winner != null) return '$name won the week';
    return people.any(completed) ? "It's a tie" : 'Nobody reached the goal';
  }

  /// Weeks won, with this one if it's over.
  int winsOf(String uid, {required bool withThisWeek}) =>
      (wins[uid] ?? 0) + (withThisWeek && winner == uid ? 1 : 0);

  String timeText(DateTime now) => switch (daysBetween(now, end!)) {
        < 0 => 'Ended ${shortDate(end!)}',
        0 => 'Ends today',
        1 => 'Ends tomorrow',
        final left => '$left days left',
      };

  /// Null if it can't be read, e.g. because it's from a newer version.
  static Duel? fromMap(String id, Map<String, dynamic> m) {
    try {
      DateTime? day(Object? text) =>
          text == null ? null : DateTime.parse(text as String);
      final goal = m['goal'] as String?;
      final target = (m['target'] as num?)?.toDouble() ?? 0;
      // It can come from someone else, and this couldn't be shown.
      if (!target.isFinite) return null;
      final duel = Duel(
        id: id,
        people: (m['people'] as List).cast<String>().toList(),
        names: {
          for (final MapEntry(:key, :value) in (m['names'] as Map).entries)
            key as String: value as String,
        },
        spinner: m['spinner'] as String,
        round: (m['round'] as num).toInt(),
        goal: goal == null ? null : WeeklyGoal.values.byName(goal),
        target: target,
        start: day(m['start']),
        end: day(m['end']),
        until: m['until'] as DateTime?,
        scores: {
          for (final MapEntry(:key, :value) in (m['scores'] as Map).entries)
            if ((value as num).isFinite)
              key as String: math.max(0, value.toDouble()),
        },
        wins: {
          for (final MapEntry(:key, :value) in (m['wins'] as Map).entries)
            key as String: (value as num).toInt(),
        },
        gaveUp: switch (m['gaveUp']) {
          final String who when who.isNotEmpty => who,
          _ => null,
        },
        history: [
          for (final week in (m['history'] as List?) ?? const [])
            ?_pastWeek(id, m, week as Map),
        ],
      );
      final complete = [duel.start, duel.end, duel.until]
          .every((d) => (d != null) == duel.hasStarted);
      return duel.people.length == 2 && complete ? duel : null;
    } catch (_) {
      return null;
    }
  }

  static Duel? _pastWeek(String id, Map<String, dynamic> now, Map week) {
    final end = DateTime.tryParse('${week['end']}');
    if (end == null) return null;
    return fromMap(id, {
      'people': now['people'],
      'names': now['names'],
      'spinner': now['spinner'],
      'wins': const {},
      ...week,
      'start': dayId(DateTime(end.year, end.month, end.day - 6)),
      'until': DateTime(end.year, end.month, end.day + 1),
    });
  }

  /// Without the history, which only spinning adds to.
  Map<String, dynamic> toMap() => {
        'people': people,
        'names': names,
        'spinner': spinner,
        'round': round,
        'goal': ?goal?.name,
        if (hasStarted) 'target': target,
        if (start != null) 'start': dayId(start!),
        if (end != null) 'end': dayId(end!),
        'until': ?until,
        'scores': scores,
        'wins': wins,
        'gaveUp': ?gaveUp,
      };
}
