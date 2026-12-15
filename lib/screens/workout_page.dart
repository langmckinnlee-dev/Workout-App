import 'package:flutter_application_1/data/app_store.dart';
import 'package:flutter_application_1/widgets/exercise_card.dart';
import 'package:flutter_application_1/models/workout.dart';
import 'package:material_ui/material_ui.dart';

import '../theme.dart';


/// The workout for one specific day. Pass in the date you want to view.
class WorkoutPage extends StatefulWidget {
  const WorkoutPage({super.key, required this.date});

  final DateTime date;

  @override
  State<WorkoutPage> createState() => _WorkoutPageState();
}

class _WorkoutPageState extends State<WorkoutPage> {
  final _store = AppStore.instance;

  List<Exercise> get _exercises => _store.exercisesFor(widget.date);

  bool get _isToday => dayKey(widget.date) == dayKey(DateTime.now());

  Future<void> _addExercise() async {
    var name = '';

    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('New exercise'),
        content: TextField(
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(hintText: 'e.g. Back Squat'),
          onChanged: (value) => name = value,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, name.trim()),
            child: const Text('Add'),
          ),
        ],
      ),
    );

    if (!mounted) return;
    if (result != null && result.isNotEmpty) {
      _exercises.add(Exercise(result));
      _store.saveDay(widget.date);
    }
  }

  Future<void> _addSet(Exercise exercise) async {
    var weightText = '';
    var repsText = '';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Add set: ${exercise.name}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              autofocus: true,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Weight (lb)'),
              onChanged: (value) => weightText = value,
            ),
            TextField(
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Reps'),
              onChanged: (value) => repsText = value,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Add'),
          ),
        ],
      ),
    );

    if (!mounted) return;
    if (confirmed == true) {
      final weight = double.tryParse(weightText);
      final reps = int.tryParse(repsText);
      if (weight != null && reps != null) {
        exercise.sets.add(SetEntry(weight: weight, reps: reps));
        _store.saveDay(widget.date);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Rebuilds automatically whenever the store changes.
    return ListenableBuilder(
      listenable: _store,
      builder: (context, _) {
        final exercises = _exercises;
        final totalVolume = _store.volumeFor(widget.date);

        return Scaffold(
          appBar: AppBar(
            title: Text(
              _isToday ? "Today's Workout" : shortDate(widget.date),
              style: const TextStyle(color: kBlue, fontWeight: FontWeight.bold),
            ),
          ),
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Total volume',
                        style: Theme.of(context).textTheme.titleMedium),
                    Text(
                      '${totalVolume.toStringAsFixed(0)} lb',
                      style: Theme.of(context)
                          .textTheme
                          .headlineSmall
                          ?.copyWith(color: kGreen),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: exercises.isEmpty
                    ? const Center(
                        child: Text('Tap "Exercise" to start your workout'))
                    : ListView.builder(
                        padding: const EdgeInsets.only(bottom: 88),
                        itemCount: exercises.length,
                        itemBuilder: (context, i) {
                          final e = exercises[i];
                          return ExerciseCard(
                            exercise: e,
                            onAddSet: () => _addSet(e),
                            onDeleteSet: (index) {
                              e.sets.removeAt(index);
                              _store.saveDay(widget.date);
                            },
                            onDeleteExercise: () {
                              exercises.remove(e);
                              _store.saveDay(widget.date);
                            },
                          );
                        },
                      ),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            backgroundColor: kBlue,
            foregroundColor: Colors.black,
            onPressed: _addExercise,
            icon: const Icon(Icons.add),
            label: const Text('Exercise'),
          ),
        );
      },
    );
  }
}
