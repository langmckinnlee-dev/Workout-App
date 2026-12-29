import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../data/set_drafts.dart';
import '../data/workout_timer.dart';
import '../models/cardio_effort.dart';
import '../models/workout.dart';
import '../theme.dart';
import 'cardio_dialog.dart';
import 'confirm_dialog.dart';

/// Logs a cardio exercise by time and distance. Each stretch between two pauses
/// is saved as soon as it ends. It belongs inside something that rebuilds when
/// [timer] changes.
class CardioLog extends StatelessWidget {
  const CardioLog({
    super.key,
    required this.exercise,
    required this.drafts,
    required this.timer,
    required this.onTimed,
    required this.onDistance,
    required this.onFinish,
    required this.onDelete,
  });

  final Exercise exercise;
  final List<SetDraft> drafts;

  /// Null for past workouts, where times can only be typed in.
  final WorkoutTimer? timer;

  /// Saves a stretch of time once it has been filled in.
  final void Function(SetDraft draft) onTimed;

  /// Saves how far the go that ended with the stretch at [index] was.
  final void Function(int index, double? meters, DistanceUnit unit) onDistance;

  /// Ends the cardio that is running or paused.
  final VoidCallback onFinish;
  final void Function(int index) onDelete;

  void _start() {
    final draft = SetDraft(cardioId: exercise.id, onFinished: onTimed);
    drafts.add(draft);
    timer!.startSet(draft);
  }

  /// For time that wasn't tracked with the timer.
  Future<void> _addTime(BuildContext context) async {
    final entry = await showCardioDialog(context, exercise);
    if (entry == null) return;
    onTimed(SetDraft(cardioId: exercise.id)
      ..setSeconds = entry.seconds
      ..meters = entry.meters
      ..distanceUnit = entry.unit);
  }

  Future<void> _editDistance(BuildContext context, CardioBout bout) async {
    final entry = await showCardioDialog(context, exercise,
        seconds: bout.seconds, meters: bout.meters);
    if (entry != null) onDistance(bout.last, entry.meters, entry.unit);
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
    final current =
        timer == null ? null : drafts.where(timer.isTiming).firstOrNull;
    final running = timer != null && current != null;
    final paused = timer != null && timer.isPaused(exercise.id);

    // The last go isn't over yet if it's paused or running again, so its
    // distance can't be known.
    final unfinished = paused || current?.restSeconds != null;
    final boutEnding = {
      for (final b in cardioBouts(exercise))
        if (!unfinished || b.last < exercise.sets.length - 1) b.last: b,
    };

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
          if (boutEnding[i] case final bout?) _distance(context, bout),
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
              button('Finish', Icons.check, onFinish, main: true),
            ] else if (paused) ...[
              button('Resume', Icons.play_arrow, _start),
              const SizedBox(width: 10),
              button('Finish', Icons.check, onFinish, main: true),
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

extension on CardioLog {
  /// How far and how fast one go was. Tap it to change that.
  Widget _distance(BuildContext context, CardioBout bout) {
    final meters = bout.meters;
    final unit = distanceUnitOf(exercise);
    return Align(
      alignment: Alignment.centerLeft,
      child: TextButton.icon(
        onPressed: () => _editDistance(context, bout),
        icon: Icon(meters == null ? Icons.add : Icons.edit, size: 16),
        label: Text(meters == null
            ? 'Add distance'
            : '${formatDistance(meters, unit)} · '
                '${speedText(cardioKind(exercise.name), meters, bout.seconds, unit)}'),
      ),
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
