import 'package:material_ui/material_ui.dart';

import '../models/badges.dart';
import '../models/workout.dart';
import '../theme.dart';
import 'ui.dart';

IconData _icon(BadgeKind kind) => switch (kind) {
      BadgeKind.workouts => Icons.calendar_month,
      BadgeKind.weeks => Icons.local_fire_department,
      BadgeKind.weight => Icons.fitness_center,
      BadgeKind.heaviest => Icons.trending_up,
      BadgeKind.exercises => Icons.explore,
    };

/// How many badges are earned and which one is next. Tap it to see them all.
class BadgesPanel extends StatelessWidget {
  const BadgesPanel({super.key, required this.workouts});

  final Map<DateTime, List<Exercise>> workouts;

  @override
  Widget build(BuildContext context) {
    final badges = badgesFor(workouts);
    final earned = badges.where((b) => b.isEarned).length;
    final next = nextBadge(badges);
    return Panel(
      onTap: () => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        constraints: const BoxConstraints(maxWidth: 640),
        builder: (_) => _AllBadges(badges),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text('Badges',
                    style: Theme.of(context).textTheme.titleLarge),
              ),
              Text('$earned of ${badges.length}',
                  style: const TextStyle(
                      color: kOrange, fontWeight: FontWeight.w800)),
              const Icon(Icons.chevron_right, color: kMuted),
            ],
          ),
          const SizedBox(height: 12),
          if (next == null)
            const Text('You earned every badge. Incredible!')
          else
            _BadgeRow(next, label: 'Next: ${next.title}'),
        ],
      ),
    );
  }
}

class _AllBadges extends StatelessWidget {
  const _AllBadges(this.badges);

  final List<WorkoutBadge> badges;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
        constraints:
            BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.88),
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
          children: [
            Text('Badges', style: Theme.of(context).textTheme.headlineMedium),
            for (final b in badges)
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: _BadgeRow(b),
              ),
          ],
        ),
      );
}

class _BadgeRow extends StatelessWidget {
  const _BadgeRow(this.badge, {this.label});

  final WorkoutBadge badge;
  final String? label;

  @override
  Widget build(BuildContext context) => MergeSemantics(
        child: Row(
          children: [
            IconBadge(_icon(badge.kind),
                color: badge.isEarned ? kOrange : kMuted, size: 48),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(label ?? badge.title,
                      style: const TextStyle(
                          fontSize: 17, fontWeight: FontWeight.w800)),
                  Text(badge.task, style: const TextStyle(color: kMuted)),
                  if (!badge.isEarned) ...[
                    const SizedBox(height: 6),
                    ExcludeSemantics(
                      child: LinearProgressIndicator(
                        value: badge.progress,
                        minHeight: 6,
                        color: kOrange,
                        backgroundColor: kSurfaceHigh,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(badge.progressText,
                        style: const TextStyle(color: kMuted, fontSize: 13)),
                  ],
                ],
              ),
            ),
            if (badge.isEarned) ...[
              const SizedBox(width: 10),
              const Icon(Icons.check_circle,
                  color: kGreen, semanticLabel: 'Earned'),
            ],
          ],
        ),
      );
}
