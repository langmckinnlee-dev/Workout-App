import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../data/set_drafts.dart';
import '../data/workout_timer.dart';
import '../models/workout.dart';
import '../theme.dart';
import 'confirm_dialog.dart';

/// Logs a cardio exercise by time. Each stretch between two pauses is saved as
/// soon as it ends. It belongs inside something that rebuilds when [timer]
/// changes.
class CardioLog extends StatelessWidget {
  const CardioLog({
    super.key,
    required this.exercise,
    required this.drafts,
    required this.timer,
    required this.onTimed,
    required this.onDelete,
    this.onChanged,
  });

  final Exercise exercise;
  final List<SetDraft> drafts;

  /// Null for past workouts, where times can only be typed in.
  final WorkoutTimer? timer;

  /// Saves a stretch of time once the timer has filled it in.
  final void Function(SetDraft draft) onTimed;
  final void Function(int index) onDelete;
  final VoidCallback? onChanged;

  void _start() {
    final draft = SetDraft(cardioId: exercise.id, onFinished: onTimed);
    drafts.add(draft);
    timer!.startSet(draft);
  }

  /// For time that wasn't tracked with the timer.
  Future<void> _addTime(BuildContext context) async {
    var text = '';
    final minutes = await showDialog<double>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final typed = double.tryParse(text.trim());
          final valid =
              typed != null && typed * 60 >= 1 && typed <= 24 * 60;
          return AlertDialog(
            title: const Text('Add time'),
            content: TextFormField(
              autofocus: true,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Minutes'),
              onChanged: (v) => setDialogState(() => text = v),
              onFieldSubmitted: (_) =>
                  valid ? Navigator.pop(ctx, typed) : null,
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: valid ? () => Navigator.pop(ctx, typed) : null,
                child: const Text('Add'),
              ),
            ],
          );
        },
      ),
    );
    if (minutes == null) return;
    exercise.sets.add(SetEntry.time((minutes * 60).round()));
    onChanged?.call();
  }

  Future<void> _delete(BuildContext context, int i) async {
    final ok = await confirmDelete(
      context,
      title: 'Delete this time?',
      message: '${formatSeconds(exercise.sets[i].setSeconds ?? 0)} of '
          '${exercise.name} will be deleted.',
    );
    if (ok) onDelete(i);
  }

  @override
  Widget build(BuildContext context) {
    final timer = this.timer;
    final running = timer != null && drafts.any(timer.isTiming);
    final paused = timer != null && timer.isPaused(exercise.id);

    Widget button(String label, IconData icon, VoidCallback onPressed,
            {bool main = false}) =>
        Expanded(
          child: FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: main ? kGreen : const Color(0xFF17405A),
              foregroundColor: main ? Colors.black : Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 8),
            ),
            onPressed: onPressed,
            icon: Icon(icon, size: 20),
            label: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, s) in exercise.sets.indexed) ...[
          if (s.restSeconds != null)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Row(
                children: [
                  const Expanded(child: Divider(height: 1)),
                  const SizedBox(width: 10),
                  Text('Paused ${formatSeconds(s.restSeconds!)}',
                      style: const TextStyle(color: kMuted, fontSize: 13)),
                  const SizedBox(width: 10),
                  const Expanded(child: Divider(height: 1)),
                ],
              ),
            ),
          Container(
            margin: const EdgeInsets.only(top: 10),
            padding: const EdgeInsets.fromLTRB(14, 4, 0, 4),
            decoration: BoxDecoration(
              color: kSurfaceHigh,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                const Icon(Icons.timer_outlined, color: kMuted, size: 20),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    formatSeconds(s.setSeconds ?? 0),
                    style: const TextStyle(
                        fontSize: 19, fontWeight: FontWeight.w800),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, size: 18, color: kMuted),
                  tooltip: 'Delete time',
                  onPressed: () => _delete(context, i),
                ),
              ],
            ),
          ),
        ],
        if (running || paused) ...[
          const SizedBox(height: 14),
          _Clock(
            timer: timer,
            label: running ? 'Total time' : 'Paused',
            color: running ? kBlue : kOrange,
            // Time before the last pause counts too.
            before: running ? exercise.seconds : 0,
          ),
        ],
        const SizedBox(height: 14),
        Row(
          children: [
            if (running) ...[
              button('Pause', Icons.pause, timer.finishSet),
              const SizedBox(width: 10),
              button('Finish', Icons.check, timer.finish, main: true),
            ] else if (paused) ...[
              button('Resume', Icons.play_arrow, _start),
              const SizedBox(width: 10),
              button('Finish', Icons.check, timer.finish, main: true),
            ] else ...[
              if (timer != null) ...[
                button(exercise.sets.isEmpty ? 'Start' : 'Start again',
                    Icons.play_arrow, _start),
                const SizedBox(width: 10),
              ],
              button('Add time', Icons.add, () => _addTime(context)),
            ],
          ],
        ),
      ],
    );
  }
}

/// A big clock that counts up.
class _Clock extends StatefulWidget {
  const _Clock({
    required this.timer,
    required this.label,
    required this.color,
    required this.before,
  });

  final WorkoutTimer timer;
  final String label;
  final Color color;

  /// Seconds to add to the running time.
  final int before;

  @override
  State<_Clock> createState() => _ClockState();
}

class _ClockState extends State<_Clock> {
  late final Timer _tick;

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(
        const Duration(milliseconds: 500), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _tick.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
        children: [
          Text(
            formatSeconds(widget.before + widget.timer.elapsed.inSeconds),
            style: TextStyle(
              color: widget.color,
              fontSize: 44,
              fontWeight: FontWeight.w900,
              // Keeps the digits from jumping around.
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          Text(widget.label, style: const TextStyle(color: kMuted)),
        ],
      );
}
