import 'package:flutter_application_1/data/app_store.dart';
import 'package:flutter_application_1/models/cardio_effort.dart';
import 'package:flutter_application_1/widgets/exercise_card.dart';
import 'package:flutter_application_1/models/workout.dart';
import 'package:material_ui/material_ui.dart';

import '../widgets/add_exercise_sheet.dart';
import '../widgets/cardio_dialog.dart';
import '../widgets/progress_sheet.dart';
import '../widgets/ui.dart';
import '../widgets/workout_timer_bar.dart';

import '../theme.dart';


/// Lets the user pick an exercise and adds it to the workout on [date]. False
/// if they closed the picker instead.
Future<bool> addExerciseTo(BuildContext context, DateTime date) async {
  final store = AppStore.instance;
  final exercise = await showAddExerciseSheet(context);
  if (exercise == null) return false;
  // Start with the same setup as last time.
  final last = store.lastLogged(exercise.name);
  if (last != null) {
    exercise.equipment = last.equipment;
    exercise.customEquipment = last.customEquipment;
    exercise.distanceUnit = last.distanceUnit;
    exercise.bodyweight = exercise.bodyweight || last.bodyweight;
    exercise.unilateral = exercise.unilateral || last.unilateral;
  }
  store.exercisesFor(date).add(exercise);
  store.saveDay(date);
  return true;
}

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

  void _showProgress(Exercise exercise) {
    final sessions = _store.sessionsOf(exercise);
    if (sessions.isNotEmpty) showProgressSheet(context, exercise, sessions);
  }

  /// Stops timing the cardio, then asks how far it was. Skipping that is fine,
  /// because the time is already saved.
  Future<void> _finishCardio() async {
    final id = _store.timer.cardioId;
    _store.timer.finish();
    final exercise = _store.exerciseById(widget.date, id);
    if (exercise == null || !cardioKind(exercise.name).hasDistance) return;
    final bout = cardioBouts(exercise).lastOrNull;
    if (bout == null || bout.meters != null) return;
    final entry =
        await showCardioDialog(context, exercise, seconds: bout.seconds);
    if (entry == null) return;
    _store.saveDistance(
        widget.date, exercise.id, bout.last, entry.meters, entry.unit);
  }

  @override
  Widget build(BuildContext context) {
    // Rebuilds automatically whenever the store changes.
    return ListenableBuilder(
      listenable: _store,
      builder: (context, _) {
        final exercises = _exercises;
        final sets = countSets(exercises);
        final volume = _store.volumeFor(widget.date);
        final cardio = cardioSeconds(exercises);
        final date = widget.date; // this page may be closed when a time ends

        return Scaffold(
          appBar: PageAppBar(
              _isToday ? "Today's workout" : shortDate(widget.date)),
          body: PageBody(
              child: Column(
            children: [
              if (exercises.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
                  child: Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: volume == 0 && cardio > 0
                            ? BigStat(formatMinutes(cardio), 'of cardio')
                            : BigStat('${formatNumber(volume)} lb',
                                'total volume'),
                      ),
                      Expanded(
                        child: BigStat('$sets', sets == 1 ? 'set' : 'sets'),
                      ),
                      Expanded(
                        child: volume > 0 && cardio > 0
                            ? BigStat(formatMinutes(cardio), 'cardio')
                            : BigStat(
                                '${exercises.length}',
                                exercises.length == 1
                                    ? 'exercise'
                                    : 'exercises'),
                      ),
                    ],
                  ),
                ),
              if (_timed)
                WorkoutTimerBar(
                    timer: _store.timer, onFinishCardio: _finishCardio),
              Expanded(
                child: exercises.isEmpty
                    ? const _EmptyWorkout()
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
                            last: _store.lastTime(e, widget.date),
                            onShowProgress: () => _showProgress(e),
                            customEquipment: _store.customEquipment,
                            timer: _timed ? _store.timer : null,
                            onTimed: (draft) => _store.saveTime(date, draft),
                            onDistance: (index, meters, unit) => _store
                                .saveDistance(date, e.id, index, meters, unit),
                            onFinishCardio: _finishCardio,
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
          )),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => addExerciseTo(context, widget.date),
            icon: const Icon(Icons.add),
            label: const Text('Exercise'),
          ),
        );
      },
    );
  }
}

class _EmptyWorkout extends StatelessWidget {
  const _EmptyWorkout();

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(32, 0, 32, 88),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const IconBadge(Icons.fitness_center, size: 96),
              const SizedBox(height: 22),
              Text("Let's get moving",
                  style: Theme.of(context).textTheme.headlineMedium),
              const SizedBox(height: 6),
              const Text(
                'Add your first exercise to start logging sets.',
                textAlign: TextAlign.center,
                style: TextStyle(color: kMuted, fontSize: 16),
              ),
            ],
          ),
        ),
      );
}
