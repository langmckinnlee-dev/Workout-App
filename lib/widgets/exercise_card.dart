import 'package:flutter_application_1/models/workout.dart';
import 'package:material_ui/material_ui.dart';


import '../theme.dart';

class ExerciseCard extends StatelessWidget {
  const ExerciseCard({
    super.key,
    required this.exercise,
    required this.onAddSet,
    required this.onDeleteSet,
    required this.onDeleteExercise,
  });

  final Exercise exercise;
  final VoidCallback onAddSet;
  final void Function(int index) onDeleteSet;
  final VoidCallback onDeleteExercise;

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
                  onPressed: onDeleteExercise,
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
                  onPressed: () => onDeleteSet(i),
                ),
              ),
            TextButton.icon(
              style: TextButton.styleFrom(foregroundColor: kBlue),
              onPressed: onAddSet,
              icon: const Icon(Icons.add),
              label: const Text('Add set'),
            ),
          ],
        ),
      ),
    );
  }
}
