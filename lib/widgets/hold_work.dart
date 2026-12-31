import 'package:material_ui/material_ui.dart';

import '../models/muscle.dart';
import '../models/workout.dart';
import '../theme.dart';
import 'body_map.dart';
import 'muscle_sheet.dart';

/// How hard the holds of an exercise were on its muscles, worked out from the
/// time and weight. Takes the place of the intensity slider.
class HoldWork extends StatelessWidget {
  const HoldWork(this.exercise, {super.key, required this.heaviest});

  final Exercise exercise;

  /// See [holdSets].
  final double heaviest;

  /// This many hard sets are plenty for one exercise.
  static const _fullBar = 4.0;

  @override
  Widget build(BuildContext context) {
    final sets = holdSets(exercise, heaviest: heaviest);
    final text = formatSets(sets);
    final color = sets == 0 ? kMuted : kHeat.at((sets / _fullBar).clamp(0, 1));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text('Muscle work', style: TextStyle(color: kMuted)),
            ),
            Text(
              sets == 0
                  ? 'Hold to fill this'
                  : 'Like $text hard set${text == '1' ? '' : 's'}',
              style: TextStyle(color: color, fontWeight: FontWeight.w700),
            ),
          ],
        ),
        const SizedBox(height: 10),
        ExcludeSemantics(
          child: LinearProgressIndicator(
            value: (sets / _fullBar).clamp(0, 1),
            minHeight: 8,
            color: color,
            backgroundColor: kSurfaceHigh,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Worked out from your time and weight. $kHoldSecondsPerSet seconds '
          'count like one hard set.',
          style: TextStyle(color: kMuted, fontSize: 13),
        ),
      ],
    );
  }
}
