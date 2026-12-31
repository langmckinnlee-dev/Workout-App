import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data/workout_timer.dart';
import '../models/workout.dart';
import '../theme.dart';

/// Shows the running set or rest time. Takes up no space when nothing is
/// being timed.
class WorkoutTimerBar extends StatefulWidget {
  const WorkoutTimerBar({
    super.key,
    required this.timer,
    this.onFinishCardio,
    this.restGoal,
    this.onRestGoal,
  });

  final WorkoutTimer timer;

  /// Ends the cardio being timed. If left out, that only stops the timer.
  final VoidCallback? onFinishCardio;

  /// Seconds of rest after which it's time for the next set. Null for no alert.
  final int? restGoal;

  /// Changes [restGoal]. Null hides the button for it.
  final ValueChanged<int?>? onRestGoal;

  @override
  State<WorkoutTimerBar> createState() => _WorkoutTimerBarState();
}

class _WorkoutTimerBarState extends State<WorkoutTimerBar> {
  static const _goals = [60, 90, 120, 180, 240, 300];

  late final Timer _tick;

  /// How long the rest or hold was at the last tick, or null if it was neither.
  int? _before;

  /// When to alert, and the time to beat for a hold. Null for no alert.
  int? get _goal => widget.timer.isTimingSet
      ? widget.timer.hold?.holdGoal
      : widget.timer.isCardioPaused
          ? null
          : widget.restGoal;

  @override
  void initState() {
    super.initState();
    var wasRunning = false;
    _tick = Timer.periodic(const Duration(milliseconds: 500), (_) {
      _alert();
      final running = widget.timer.isTimingSet || widget.timer.isResting;
      if (running || wasRunning) setState(() {});
      wasRunning = running;
    });
  }

  /// Vibrates and beeps at the moment the rest is long enough, or the hold as
  /// long as last time.
  void _alert() {
    final timer = widget.timer;
    final before = _before;
    final now = timer.hold != null ||
            (timer.isResting && !timer.isCardioPaused)
        ? timer.elapsed.inSeconds
        : null;
    _before = now;
    final goal = _goal;
    if (goal == null || before == null || now == null) return;
    if (before < goal && now >= goal) {
      HapticFeedback.vibrate();
      SystemSound.play(SystemSoundType.alert);
    }
  }

  Widget _goalButton() {
    final goal = widget.restGoal;
    return PopupMenuButton<int>(
      tooltip: 'Rest alert',
      initialValue: goal ?? 0,
      onSelected: (s) => widget.onRestGoal!(s == 0 ? null : s),
      itemBuilder: (_) => [
        const PopupMenuItem(value: 0, child: Text('No alert')),
        for (final s in _goals)
          PopupMenuItem(value: s, child: Text('After ${formatSeconds(s)}')),
      ],
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
                goal == null
                    ? Icons.notifications_none
                    : Icons.notifications_active,
                size: 18),
            const SizedBox(width: 6),
            Text(goal == null ? 'Alert' : formatSeconds(goal),
                style: const TextStyle(fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _tick.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: widget.timer,
        builder: (context, _) {
          final timer = widget.timer;
          if (!timer.isTimingSet && !timer.isResting) return const SizedBox();
          final cardio = timer.isTimingCardio || timer.isCardioPaused;
          final resting = !timer.isTimingSet && !cardio;
          final hold = timer.hold;
          final goal = _goal;
          final seconds = timer.elapsed.inSeconds;
          final go = goal != null && seconds >= goal;
          final (label, color) = switch ((timer.isTimingSet, cardio)) {
            (true, true) => ('Cardio', kBlue),
            (true, false) => hold == null
                ? ('Set', kBlue)
                : (hold.holdName, go ? kGreen : kBlue),
            (false, true) => ('Paused', kOrange),
            (false, false) => go ? ('Go!', kOrange) : ('Rest', kGreen),
          };
          final bar = Container(
            margin: const EdgeInsets.fromLTRB(16, 0, 16, 14),
            padding: const EdgeInsets.fromLTRB(18, 6, 6, 6),
            decoration: BoxDecoration(
              color: Color.alphaBlend(color.withValues(alpha: 0.16), kSurface),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              children: [
                Icon(Icons.timer_outlined, color: color),
                const SizedBox(width: 12),
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      text: '$label  ${formatSeconds(seconds)}',
                      children: [
                        if (hold != null && goal != null)
                          TextSpan(
                            text: '  / ${formatSeconds(goal)}',
                            semanticsLabel: ', to beat: ${formatSeconds(goal)}',
                            style: const TextStyle(color: kMuted, fontSize: 16),
                          ),
                      ],
                    ),
                    style: TextStyle(
                      color: color,
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      // Keeps the digits from jumping around.
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                if (resting && widget.onRestGoal != null) _goalButton(),
                if (timer.isTimingSet)
                  TextButton(
                    onPressed: timer.finishSet,
                    child: Text(cardio
                        ? 'Pause'
                        : hold == null
                            ? 'Finish set'
                            : 'Finish'),
                  ),
                IconButton(
                  icon: Icon(cardio ? Icons.check : Icons.close, size: 18),
                  tooltip: cardio ? 'Finish cardio' : 'Cancel timer',
                  // Cardio is always kept, so a long run can't be lost.
                  onPressed: cardio
                      ? widget.onFinishCardio ?? timer.finish
                      : timer.stop,
                ),
              ],
            ),
          );
          if (goal == null) return bar;
          return Stack(
            children: [
              bar,
              Positioned(
                left: 34,
                right: 34,
                bottom: 14,
                child: ExcludeSemantics(
                  child: LinearProgressIndicator(
                    value: (seconds / goal).clamp(0.0, 1.0),
                    minHeight: 4,
                    color: color,
                    backgroundColor: Colors.transparent,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
            ],
          );
        },
      );
}
