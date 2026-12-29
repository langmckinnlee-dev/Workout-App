import 'package:material_ui/material_ui.dart';

import '../models/duel.dart';
import '../models/workout.dart';
import '../theme.dart';
import 'goal_wheel.dart';
import 'ui.dart';

/// Slides up how every earlier week against a friend ended, newest first.
Future<void> showPastWeeks(BuildContext context, Duel duel, String me) =>
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      constraints: const BoxConstraints(maxWidth: 640),
      builder: (_) => _PastWeeks(duel, me),
    );

class _PastWeeks extends StatelessWidget {
  const _PastWeeks(this.duel, this.me);

  final Duel duel;
  final String me;

  @override
  Widget build(BuildContext context) {
    final them = duel.otherThan(me);
    final name = duel.nameOf(them);
    return ConstrainedBox(
      constraints:
          BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.88),
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
        children: [
          Text('You vs $name',
              style: Theme.of(context).textTheme.headlineMedium),
          for (final week in duel.history.reversed)
            Padding(
              padding: const EdgeInsets.only(top: 18),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  IconBadge(goalIcon(week.goal!),
                      color: week.winner == me ? kOrange : kMuted),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(week.resultFor(me),
                            style: TextStyle(
                                color: week.winner == me
                                    ? kOrange
                                    : Colors.white,
                                fontSize: 17,
                                fontWeight: FontWeight.w800)),
                        Text('You ${week.goal!.format(week.scoreFor(me))} · '
                            '$name ${week.goal!.format(week.scoreFor(them))}'),
                        Text(
                            'Week ${week.round} · ${week.goal!.title} · '
                            '${shortDate(week.end!)}',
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
}
