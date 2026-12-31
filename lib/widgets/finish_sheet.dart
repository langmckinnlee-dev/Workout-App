import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/duel.dart';
import '../models/history.dart';
import '../models/workout.dart';
import '../models/workout_summary.dart';
import '../theme.dart';
import 'celebration.dart';
import 'ui.dart';

/// The workout as text to send to someone. Leaves out body weight.
String workoutText(List<Exercise> exercises, DateTime day) {
  final done = [for (final e in exercises) if (e.isDone) e];
  return [
    '${typeLabel(workoutTypes(done))} · ${shortDate(day)}',
    for (final e in done) '${e.name}: ${setsText(e, e.sets)}',
    'Logged with LiftLog',
  ].join('\n');
}

/// Slides up what was done in a workout. [before] is everything from earlier
/// days, to find new records. [unsaved] is how many sets still aren't saved.
Future<void> showFinishSheet(
  BuildContext context, {
  required DateTime day,
  required List<Exercise> exercises,
  required List<Exercise> before,
  int unsaved = 0,
}) {
  throwConfetti(context);
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    constraints: const BoxConstraints(maxWidth: 640),
    builder: (_) => _FinishSheet(day, exercises, before, unsaved),
  );
}

class _FinishSheet extends StatelessWidget {
  const _FinishSheet(this.day, this.exercises, this.before, this.unsaved);

  final DateTime day;
  final List<Exercise> exercises;
  final List<Exercise> before;
  final int unsaved;

  Future<void> _copy(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    await Clipboard.setData(
        ClipboardData(text: workoutText(exercises, day)));
    if (context.mounted) Navigator.pop(context);
    messenger.showSnackBar(const SnackBar(
        content: Text('Copied. Paste it in a message to share it.')));
  }

  @override
  Widget build(BuildContext context) {
    final done = [for (final e in exercises) if (e.isDone) e];
    final records = newRecords(before, done);
    final sets = finishedSets(done);
    final cardio = cardioSeconds(done);
    final held = heldSeconds(done);
    final volume = done.fold<double>(0, (sum, e) => sum + e.volume);
    return ConstrainedBox(
      constraints:
          BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.88),
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
        children: [
          Text('Nice work!', style: Theme.of(context).textTheme.headlineMedium),
          Text('${typeLabel(workoutTypes(done))} · ${shortDate(day)}',
              style: const TextStyle(color: kMuted, fontSize: 16)),
          const SizedBox(height: 18),
          Row(
            children: [
              if (volume > 0)
                Expanded(
                    flex: 2,
                    child:
                        BigStat('${formatNumber(volume)} lb', 'total volume')),
              if (sets > 0)
                Expanded(child: BigStat('$sets', sets == 1 ? 'set' : 'sets')),
              if (held > 0)
                Expanded(child: BigStat(formatSeconds(held), 'held')),
              if (cardio > 0)
                Expanded(child: BigStat(formatMinutes(cardio), 'cardio')),
            ],
          ),
          if (records > 0) ...[
            const SizedBox(height: 16),
            Row(
              children: [
                const Icon(Icons.emoji_events, color: kOrange),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    records == 1
                        ? 'A new personal best!'
                        : 'New personal bests in $records exercises!',
                    style: const TextStyle(
                        color: kOrange,
                        fontSize: 16,
                        fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
          ],
          if (unsaved > 0) ...[
            const SizedBox(height: 16),
            Text(
              "$unsaved set${unsaved == 1 ? " isn't" : "s aren't"} saved yet. "
              'Close this and tap Save to count ${unsaved == 1 ? 'it' : 'them'}.',
              style: const TextStyle(color: kRed, fontWeight: FontWeight.w600),
            ),
          ],
          const SizedBox(height: 10),
          for (final e in done)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(e.name,
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w700)),
                  Text(setsText(e, e.sets),
                      style: const TextStyle(color: kMuted)),
                ],
              ),
            ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: () => _copy(context),
            icon: const Icon(Icons.copy, size: 20),
            label: const Text('Copy to share'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}
