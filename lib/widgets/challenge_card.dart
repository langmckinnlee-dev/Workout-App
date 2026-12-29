import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models/challenge.dart';
import '../theme.dart';
import 'ui.dart';

IconData challengeIcon(ChallengeMetric metric) => switch (metric) {
      ChallengeMetric.weight => Icons.fitness_center,
      ChallengeMetric.heaviest => Icons.emoji_events,
      ChallengeMetric.sets => Icons.format_list_numbered,
      ChallengeMetric.reps => Icons.repeat,
      ChallengeMetric.days => Icons.calendar_month,
      ChallengeMetric.cardio => Icons.directions_run,
    };

/// A challenge the user is in, with everyone's place and score.
class ChallengeCard extends StatelessWidget {
  const ChallengeCard({
    super.key,
    required this.challenge,
    required this.me,
    required this.onLeave,
  });

  final Challenge challenge;

  /// The user's own id.
  final String me;
  final VoidCallback onLeave;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final over = challenge.isOver(now);
    final standings = challenge.standings;
    final top = standings.isEmpty ? 0.0 : standings.first.score;
    final waiting = [
      for (final uid in challenge.people)
        if (!challenge.joined.contains(uid)) challenge.nameOf(uid),
    ];

    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              IconBadge(challengeIcon(challenge.metric),
                  color: over ? kMuted : kOrange),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(challenge.title,
                        style: const TextStyle(
                            fontSize: 18, fontWeight: FontWeight.w800)),
                    Text(challenge.timeText(now),
                        style: const TextStyle(color: kMuted)),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close, size: 20, color: kMuted),
                tooltip: challenge.by == me
                    ? 'Delete challenge'
                    : 'Leave challenge',
                onPressed: onLeave,
              ),
            ],
          ),
          if (over && top > 0) ...[
            const SizedBox(height: 12),
            Text(
              _result(standings),
              style: const TextStyle(
                  color: kOrange, fontSize: 17, fontWeight: FontWeight.w800),
            ),
          ],
          for (final p in standings)
            Padding(
              padding: const EdgeInsets.only(top: 14),
              child: _place(p, top),
            ),
          if (waiting.isNotEmpty && !over) ...[
            const SizedBox(height: 14),
            Text('Waiting for ${waiting.join(', ')}',
                style: const TextStyle(color: kMuted, fontSize: 13)),
          ],
        ],
      ),
    );
  }

  String _result(List<({int place, String uid, double score})> standings) {
    final winners = [for (final p in standings) if (p.place == 1) p.uid];
    if (winners.length > 1) {
      return winners.contains(me) ? 'You tied for first!' : 'It was a tie';
    }
    return winners.single == me
        ? 'You won!'
        : '${challenge.nameOf(winners.single)} won';
  }

  Widget _place(({int place, String uid, double score}) p, double top) {
    final mine = p.uid == me;
    final first = p.place == 1 && p.score > 0;
    return MergeSemantics(
      child: Column(
        children: [
          Row(
            children: [
              SizedBox(
                width: 28,
                child: Text('${p.place}',
                    style: TextStyle(
                        color: first ? kOrange : kMuted,
                        fontSize: 17,
                        fontWeight: FontWeight.w900)),
              ),
              Expanded(
                child: Text(
                  mine ? 'You' : challenge.nameOf(p.uid),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: 16,
                      fontWeight: mine ? FontWeight.w800 : FontWeight.w600),
                ),
              ),
              const SizedBox(width: 10),
              Text(challenge.metric.format(p.score),
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w800)),
            ],
          ),
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.only(left: 28),
            child: ExcludeSemantics(
              child: LinearProgressIndicator(
                value: top <= 0 ? 0 : math.min(1, p.score / top),
                minHeight: 6,
                color: mine ? kBlue : const Color(0xFF64748B),
                backgroundColor: kSurfaceHigh,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
