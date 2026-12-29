import 'package:material_ui/material_ui.dart';

import '../models/duel.dart';
import '../theme.dart';
import 'goal_wheel.dart';
import 'ui.dart';

/// Slides up how challenges work, and everything the wheel can land on.
Future<void> showChallengeGuide(BuildContext context) => showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      constraints: const BoxConstraints(maxWidth: 640),
      builder: (_) => const _ChallengeGuide(),
    );

class _ChallengeGuide extends StatelessWidget {
  const _ChallengeGuide();

  static const _steps = [
    'Challenge a friend. They spin the wheel, which picks one goal for both '
        'of you for 7 days.',
    'Log your workouts like always. Your score fills in by itself.',
    'To win the week, reach the goal and beat your friend.',
    'The other person spins next, and the app keeps score of the weeks you '
        'each won.',
  ];

  @override
  Widget build(BuildContext context) => ConstrainedBox(
        constraints:
            BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.88),
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
          children: [
            Text('How challenges work',
                style: Theme.of(context).textTheme.headlineMedium),
            for (final (i, step) in _steps.indexed)
              Padding(
                padding: const EdgeInsets.only(top: 14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CircleAvatar(
                      radius: 14,
                      backgroundColor: kBlue,
                      foregroundColor: Colors.black,
                      child: Text('${i + 1}',
                          style: const TextStyle(fontWeight: FontWeight.w800)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(step,
                          style: const TextStyle(fontSize: 16, height: 1.35)),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 26),
            Text('What the wheel can pick',
                style: Theme.of(context).textTheme.titleLarge),
            for (final goal in WeeklyGoal.values)
              Padding(
                padding: const EdgeInsets.only(top: 14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    IconBadge(goalIcon(goal), color: goalColor(goal)),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(goal.title,
                              style: const TextStyle(
                                  fontSize: 17, fontWeight: FontWeight.w800)),
                          Text(goal.describe(goal.target)),
                          Text(goal.whatCounts,
                              style: const TextStyle(color: kMuted)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      );
}
