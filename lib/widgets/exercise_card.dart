import 'package:flutter_application_1/models/workout.dart';
import 'package:material_ui/material_ui.dart';

import '../theme.dart';

class ExerciseCard extends StatefulWidget {
  const ExerciseCard({
    super.key,
    required this.exercise,
    required this.onAddSet,
    required this.onDeleteSet,
    required this.onDeleteExercise,
    this.onChanged,
  });

  final Exercise exercise;
  final VoidCallback onAddSet;
  final void Function(int index) onDeleteSet;
  final VoidCallback onDeleteExercise;

  /// Called after "to failure" or intensity changes, so the page can save.
  final VoidCallback? onChanged;

  @override
  State<ExerciseCard> createState() => _ExerciseCardState();
}

class _ExerciseCardState extends State<ExerciseCard> {
  Exercise get exercise => widget.exercise;

  String _intensityLabel(int i) {
    if (i <= 3) return 'Easy';
    if (i <= 5) return 'Moderate';
    if (i <= 7) return 'Hard';
    if (i <= 9) return 'Very hard';
    return 'Max effort';
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    exercise.name,
                    style: Theme.of(context)
                        .textTheme
                        .titleLarge
                        ?.copyWith(color: kBlue),
                  ),
                ),
                Text(
                  '${exercise.volume.toStringAsFixed(0)} lb',
                  style: const TextStyle(color: kGreen),
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline),
                  tooltip: 'Remove exercise',
                  onPressed: widget.onDeleteExercise,
                ),
              ],
            ),
            for (var i = 0; i < exercise.sets.length; i++)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(
                  radius: 14,
                  backgroundColor: kBlue,
                  foregroundColor: Colors.black,
                  child: Text('${i + 1}'),
                ),
                title: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: '${formatWeight(exercise.sets[i].weight)} lb',
                        style: const TextStyle(color: kGreen),
                      ),
                      const TextSpan(text: '  ×  '),
                      TextSpan(
                        text: '${exercise.sets[i].reps} reps',
                        style: const TextStyle(color: kGreen),
                      ),
                    ],
                  ),
                ),
                trailing: IconButton(
                  icon: const Icon(Icons.close, size: 18),
                  tooltip: 'Delete set',
                  onPressed: () => widget.onDeleteSet(i),
                ),
              ),
            TextButton.icon(
              style: TextButton.styleFrom(foregroundColor: kBlue),
              onPressed: widget.onAddSet,
              icon: const Icon(Icons.add),
              label: const Text('Add set'),
            ),
            const Divider(height: 24),
            // ---- how hard was it? ----
            Row(
              children: [
                const Text('Intensity',
                    style: TextStyle(color: Colors.white70)),
                const Spacer(),
                Text(
                  '${exercise.intensity} / 10 · ${_intensityLabel(exercise.intensity)}',
                  style: const TextStyle(color: kGreen),
                ),
              ],
            ),
            Slider(
              value: exercise.intensity.toDouble(),
              min: 1,
              max: 10,
              divisions: 9,
              activeColor: kBlue,
              label: '${exercise.intensity}',
              onChanged: (v) => setState(() => exercise.intensity = v.round()),
              onChangeEnd: (_) => widget.onChanged?.call(),
            ),
            CheckboxListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              activeColor: kBlue,
              checkColor: Colors.black,
              title: const Text('Taken to failure'),
              subtitle: const Text(
                "Couldn't do another rep",
                style: TextStyle(color: Colors.white54, fontSize: 12),
              ),
              value: exercise.toFailure,
              onChanged: (v) {
                setState(() => exercise.toFailure = v ?? false);
                widget.onChanged?.call();
              },
            ),
          ],
        ),
      ),
    );
  }
}