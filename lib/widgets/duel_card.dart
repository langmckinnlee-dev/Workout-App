import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models/duel.dart';
import '../theme.dart';
import 'friend_actions.dart';
import 'goal_wheel.dart';
import 'ui.dart';

/// The weekly challenge with one friend: an invitation, this week's goal, or
/// who won and who spins next.
class DuelCard extends StatelessWidget {
  const DuelCard({
    super.key,
    required this.duel,
    required this.me,
    required this.onSpin,
    required this.onEnd,
  });

  final Duel duel;

  /// The user's own id.
  final String me;
  final VoidCallback onSpin;

  /// Ends the challenge, or turns it down.
  final VoidCallback onEnd;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final over = duel.isOver(now);
    final myTurn = duel.spinner == me && duel.canSpin(now);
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
                    Text(
                      goal == null
                          ? 'New challenge'
                          : 'Week ${duel.round} · Wins: ${wins[0]} – ${wins[1]}',
                      style: const TextStyle(color: kMuted),
                    ),
                  ],
                ),
              ),
              if (goal != null || !myTurn)
                IconButton(
                  icon: const Icon(Icons.close, size: 20, color: kMuted),
                  tooltip: 'End challenge',
                  onPressed: onEnd,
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
            if (over) ...[
              const SizedBox(height: 16),
              Text(_result(name),
                  style: const TextStyle(
                      color: kOrange,
                      fontSize: 18,
                      fontWeight: FontWeight.w800)),
              if (!myTurn)
                Text('$name spins for the next week.',
                    style: const TextStyle(color: kMuted)),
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
                      onPressed: onEnd,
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
                  Text(time, style: const TextStyle(color: kMuted)),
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
    if (winner == me) return 'You won the week!';
    if (winner != null) return '$name won the week';
    return duel.people.any(duel.completed)
        ? "It's a tie"
        : 'Nobody reached the goal';
  }
}
