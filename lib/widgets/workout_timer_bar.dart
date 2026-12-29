import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../data/workout_timer.dart';
import '../models/workout.dart';
import '../theme.dart';

/// Shows the running set or rest time. Takes up no space when nothing is
/// being timed.
class WorkoutTimerBar extends StatefulWidget {
  const WorkoutTimerBar({super.key, required this.timer, this.onFinishCardio});

  final WorkoutTimer timer;

  /// Ends the cardio being timed. If left out, that only stops the timer.
  final VoidCallback? onFinishCardio;

  @override
  State<WorkoutTimerBar> createState() => _WorkoutTimerBarState();
}

class _WorkoutTimerBarState extends State<WorkoutTimerBar> {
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
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: widget.timer,
        builder: (context, _) {
          final timer = widget.timer;
          if (!timer.isTimingSet && !timer.isResting) return const SizedBox();
          final cardio = timer.isTimingCardio || timer.isCardioPaused;
          final color = timer.isTimingSet
              ? kBlue
              : cardio
                  ? kOrange
                  : kGreen;
          final label = switch ((timer.isTimingSet, cardio)) {
            (true, true) => 'Cardio',
            (true, false) => 'Set',
            (false, true) => 'Paused',
            (false, false) => 'Rest',
          };
          return Container(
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
                  child: Text(
                    '$label  '
                    '${formatSeconds(timer.elapsed.inSeconds)}',
                    style: TextStyle(
                      color: color,
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      // Keeps the digits from jumping around.
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                if (timer.isTimingSet)
                  TextButton(
                    onPressed: timer.finishSet,
                    child: Text(cardio ? 'Pause' : 'Finish set'),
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
        },
      );
}
