import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../data/workout_timer.dart';
import '../models/workout.dart';
import '../theme.dart';

/// Shows the running set or rest time. Takes up no space when nothing is
/// being timed.
class WorkoutTimerBar extends StatefulWidget {
  const WorkoutTimerBar({super.key, required this.timer});

  final WorkoutTimer timer;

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
          final color = timer.isTimingSet ? kBlue : kGreen;
          return Container(
            color: const Color(0xFF111111),
            padding: const EdgeInsets.fromLTRB(16, 4, 4, 4),
            child: Row(
              children: [
                Icon(Icons.timer_outlined, color: color),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    '${timer.isTimingSet ? 'Set' : 'Rest'}  '
                    '${formatSeconds(timer.elapsed.inSeconds)}',
                    style: TextStyle(
                      color: color,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                if (timer.isTimingSet)
                  TextButton(
                    onPressed: timer.finishSet,
                    child: const Text('Finish set'),
                  ),
                IconButton(
                  icon: const Icon(Icons.close, size: 18),
                  tooltip: 'Cancel timer',
                  onPressed: timer.stop,
                ),
              ],
            ),
          );
        },
      );
}
