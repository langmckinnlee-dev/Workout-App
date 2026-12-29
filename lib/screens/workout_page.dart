import 'package:flutter_application_1/data/app_store.dart';
import 'package:flutter_application_1/widgets/exercise_card.dart';
import 'package:flutter_application_1/models/workout.dart';
import 'package:material_ui/material_ui.dart';

import '../widgets/add_exercise_sheet.dart';
import '../widgets/workout_timer_bar.dart';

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

  /// Timing only makes sense for today's workout, not when filling in an old
  /// one. Decided once, so it doesn't vanish if you train past midnight.
  late final bool _timed;

  @override
  void initState() {
    super.initState();
    _timed = _isToday;
  }

  Future<void> _addExercise() async {
    final exercise = await showAddExerciseSheet(context);
    if (!mounted) return;
    if (exercise != null) {
      // Start with the same setup as last time.
      final last = _store.lastLogged(exercise.name);
      if (last != null) {
        exercise.equipment = last.equipment;
        exercise.bodyweight = exercise.bodyweight || last.bodyweight;
      }
      _exercises.add(exercise);
      _store.saveDay(widget.date);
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
              if (_timed) WorkoutTimerBar(timer: _store.timer),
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
                            // Keeps each card with its own exercise when
                            // another one is deleted.
                            key: ValueKey(e.id),
                            exercise: e,
                            drafts: _store.drafts.of(widget.date, e),
                            bodyWeight: _store.bodyWeight,
                            best: _store.personalBest(e),
                            timer: _timed ? _store.timer : null,
                            onDeleteSet: (index) {
                              e.sets.removeAt(index);
                              _store.saveDay(widget.date);
                            },
                            onDeleteExercise: () {
                              exercises.remove(e);
                              _store.drafts.remove(widget.date, e);
                              _store.saveDay(widget.date);
                            },
                            // Saves new sets and changes to the options.
                            onChanged: () => _store.saveDay(widget.date),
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