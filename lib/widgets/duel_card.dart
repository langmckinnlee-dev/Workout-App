import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models/duel.dart';
import '../models/workout.dart';
import '../theme.dart';
import 'friend_actions.dart';
import 'goal_wheel.dart';
import 'ui.dart';

/// The weekly challenges with one friend: the running score, and an invitation,
/// this week's goal, or who won and who spins next.
class DuelCard extends StatelessWidget {
  const DuelCard({
    super.key,
    required this.duel,
    required this.me,
    required this.onSpin,
    required this.onGiveUp,
    required this.onCancel,
    this.onLog,
  });

  final Duel duel;

  /// The user's own id.
  final String me;
  final VoidCallback onSpin;

  /// Hands this week to the friend.
  final VoidCallback onGiveUp;

  /// Turns down or takes back a challenge that hasn't started.
  final VoidCallback onCancel;

  /// Opens today's workout.
  final VoidCallback? onLog;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final over = duel.isOver(now);
    final myTurn = duel.isTurnOf(me, now);
    final them = duel.otherThan(me);
    final name = duel.nameOf(them);
    final goal = duel.goal;
    final wins = [
      for (final p in [me, them]) duel.winsOf(p, withThisWeek: over),
    ];

    return Panel(
      outline: myTurn ? kBlue : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              FriendBadge(name),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('You vs $name',
                        style: const TextStyle(
                            fontSize: 18, fontWeight: FontWeight.w800)),
                    Text(goal == null ? 'New challenge' : 'Week ${duel.round}',
                        style: const TextStyle(color: kMuted)),
                  ],
                ),
              ),
              if (goal != null)
                Semantics(
                  label: 'Weeks won: you ${wins[0]}, $name ${wins[1]}',
                  excludeSemantics: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text('${wins[0]} – ${wins[1]}',
                          style: const TextStyle(
                              fontSize: 26,
                              height: 1.1,
                              fontWeight: FontWeight.w900)),
                      const Text('weeks won',
                          style: TextStyle(color: kMuted, fontSize: 13)),
                    ],
                  ),
                )
              else if (!myTurn)
                IconButton(
                  icon: const Icon(Icons.close, size: 20, color: kMuted),
                  tooltip: 'Take back challenge',
                  onPressed: onCancel,
                ),
            ],
          ),
          const SizedBox(height: 16),
          if (goal == null)
            Text(
              myTurn
                  ? '$name challenges you! Spin the wheel to find out what '
                      "you'll both do this week."
                  : 'Waiting for $name to spin the wheel.',
              style: TextStyle(
                  fontSize: 16, color: myTurn ? Colors.white : kMuted),
            )
          else ...[
            _goal(goal, over ? 'Ended' : duel.timeText(now)),
            const SizedBox(height: 16),
            _score(goal, me, 'You', kBlue),
            const SizedBox(height: 14),
            _score(goal, them, name, const Color(0xFF8593A6)),
            if (!over) ...[
              const SizedBox(height: 16),
              Text(duel.standing(me),
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w700)),
            ],
            if (over) ...[
              const SizedBox(height: 16),
              Text(_result(name),
                  style: const TextStyle(
                      color: kOrange,
                      fontSize: 18,
                      fontWeight: FontWeight.w800)),
              if (!myTurn)
                Text(
                    '$name spins for the next week. If they don\'t, you can from '
                    '${shortDate(duel.anyoneCanSpinFrom!)}.',
                    style: const TextStyle(color: kMuted)),
            ] else ...[
              const SizedBox(height: 14),
              FilledButton.icon(
                onPressed: onLog,
                icon: const Icon(Icons.fitness_center, size: 20),
                label: const Text('Log a workout'),
              ),
              const SizedBox(height: 4),
              TextButton(
                style: TextButton.styleFrom(foregroundColor: kMuted),
                onPressed: onGiveUp,
                child: const Text('Give up this week'),
              ),
            ],
          ],
          if (myTurn) ...[
            const SizedBox(height: 16),
            Row(
              children: [
                if (goal == null) ...[
                  Expanded(
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: kSurfaceHigh,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                      ),
                      onPressed: onCancel,
                      child: const Text('No thanks'),
                    ),
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 8)),
                    onPressed: onSpin,
                    child:
                        Text(goal == null ? 'Spin' : 'Spin for the next week'),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _goal(WeeklyGoal goal, String time) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: kSurfaceHigh,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Icon(goalIcon(goal), color: kOrange, size: 30),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(goal.title,
                      style: const TextStyle(
                          fontSize: 19, fontWeight: FontWeight.w900)),
                  Text(goal.describe(duel.target)),
                  Text(goal.whatCounts,
                      style: const TextStyle(color: kMuted, fontSize: 13)),
                  const SizedBox(height: 4),
                  Text(time,
                      style: const TextStyle(
                          color: kOrange, fontWeight: FontWeight.w700)),
                ],
              ),
            ),
          ],
        ),
      );

  Widget _score(WeeklyGoal goal, String uid, String name, Color color) {
    final score = duel.scoreFor(uid);
    final done = duel.completed(uid);
    // A full bar is the goal, or the best score if that's more.
    final full = [duel.target, ...duel.people.map(duel.scoreFor)]
        .reduce(math.max);
    return MergeSemantics(
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w700)),
              ),
              if (done) ...[
                const Icon(Icons.check_circle,
                    color: kGreen, size: 18, semanticLabel: 'Goal reached'),
                const SizedBox(width: 6),
              ],
              Text(goal.format(score),
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w800)),
            ],
          ),
          const SizedBox(height: 6),
          ExcludeSemantics(
            child: LinearProgressIndicator(
              value: score / full,
              minHeight: 10,
              color: color,
              backgroundColor: kSurfaceHigh,
              borderRadius: BorderRadius.circular(5),
            ),
          ),
        ],
      ),
    );
  }

  String _result(String name) {
    final winner = duel.winner;
    if (duel.gaveUp == me) return 'You gave up. $name won the week';
    if (duel.gaveUp != null) return '$name gave up. You won the week!';
    if (winner == me) return 'You won the week!';
    if (winner != null) return '$name won the week';
    return duel.people.any(duel.completed)
        ? "It's a tie"
        : 'Nobody reached the goal';
  }
}
