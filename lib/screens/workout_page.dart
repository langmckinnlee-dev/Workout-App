import 'package:flutter_application_1/data/app_store.dart';
import 'package:flutter_application_1/models/cardio_effort.dart';
import 'package:flutter_application_1/widgets/exercise_card.dart';
import 'package:flutter_application_1/models/routine.dart';
import 'package:flutter_application_1/models/workout.dart';
import 'package:flutter_application_1/models/workout_summary.dart';
import 'package:material_ui/material_ui.dart';

import '../widgets/add_exercise_sheet.dart';
import '../widgets/cardio_dialog.dart';
import '../widgets/confirm_dialog.dart';
import '../widgets/finish_sheet.dart';
import '../widgets/friend_actions.dart';
import '../widgets/progress_sheet.dart';
import '../widgets/reorder_sheet.dart';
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
    exercise.note = last.note;
    exercise.bodyweight = exercise.bodyweight || last.bodyweight;
    exercise.unilateral = exercise.unilateral || last.unilateral;
  }
  store.exercisesFor(date).add(exercise);
  store.saveDay(date);
  return true;
}

/// The workout for one specific day. Pass in the date you want to view.
class WorkoutPage extends StatefulWidget {
  const WorkoutPage(
      {super.key, required this.date, this.inTab = false, this.onOpenToday});

  final DateTime date;

  /// On the Workout tab, where the plus button in the bar adds exercises.
  final bool inTab;

  /// Opens today's workout after this one was repeated.
  final VoidCallback? onOpenToday;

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
    _timed = _isToday || widget.inTab;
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

  /// Below the last exercise, once something is logged.
  Widget _finishButton() => !_exercises.any((e) => e.isDone)
      ? const SizedBox()
      : Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
          child: FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: kGreen,
              foregroundColor: Colors.black,
            ),
            onPressed: _finish,
            icon: const Icon(Icons.flag),
            label: Text(_isToday ? 'Finish workout' : 'See summary'),
          ),
        );

  void _finish() {
    final day = dayKey(widget.date);
    final timer = _store.timer;
    // A set or cardio that is still being timed goes on.
    if (_timed && timer.isResting && !timer.isCardioPaused) timer.stop();
    showFinishSheet(
      context,
      day: day,
      exercises: _exercises,
      before: [
        for (final MapEntry(key: other, value: done) in _store.workouts.entries)
          if (other.isBefore(day)) ...done,
      ],
      unsaved: [
        for (final e in _exercises)
          ..._store.drafts.of(day, e).where((d) => d.touched && !d.isBlank),
      ].length,
    );
  }

  Future<void> _saveRoutine() async {
    final messenger = ScaffoldMessenger.of(context);
    final saved = await askForText(
      context,
      title: 'Save as routine',
      help: 'Next time, start with these ${_exercises.length} exercises in one '
          'tap. Using the name of another routine replaces it.',
      label: 'Name',
      button: 'Save',
      initial: typeLabel(workoutTypes(_exercises)),
      maxLength: 30,
      onDone: (name) async => _store.saveRoutine(name, _exercises),
    );
    if (saved) {
      messenger.showSnackBar(const SnackBar(
          content: Text('Saved. You can pick it on any empty workout.')));
    }
  }

  /// Adds these exercises to today's workout and opens it.
  void _repeatToday() {
    final today = DateTime.now();
    _store.addAgain(today, _exercises);
    if (widget.onOpenToday != null) {
      Navigator.pop(context);
      return widget.onOpenToday!();
    }
    Navigator.pushReplacement(
        context, MaterialPageRoute(builder: (_) => WorkoutPage(date: today)));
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
              _isToday ? "Today's workout" : shortDate(widget.date),
              actions: [
                if (exercises.length > 1)
                  IconButton(
                    icon: const Icon(Icons.swap_vert),
                    tooltip: 'Change the order',
                    onPressed: () => showReorderSheet(context, widget.date),
                  ),
                if (exercises.isNotEmpty)
                  IconButton(
                    icon: const Icon(Icons.bookmark_add_outlined),
                    tooltip: 'Save as routine',
                    onPressed: _saveRoutine,
                  ),
                if (!_isToday && !widget.inTab && exercises.isNotEmpty)
                  IconButton(
                    icon: const Icon(Icons.replay),
                    tooltip: 'Do this workout today',
                    onPressed: _repeatToday,
                  ),
              ]),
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
                  timer: _store.timer,
                  onFinishCardio: _finishCardio,
                  restGoal: _store.restGoal,
                  onRestGoal: _store.setRestGoal,
                ),
              Expanded(
                child: exercises.isEmpty
                    ? _EmptyWorkout(date: widget.date)
                    : ListView.builder(
                        // Remembers the position when switching tabs.
                        key: PageStorageKey(dayId(widget.date)),
                        padding:
                            EdgeInsets.only(bottom: widget.inTab ? 16 : 88),
                        itemCount: exercises.length + 1,
                        itemBuilder: (context, i) {
                          if (i == exercises.length) return _finishButton();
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
          floatingActionButton: widget.inTab
              ? null
              : FloatingActionButton.extended(
                  onPressed: () => addExerciseTo(context, widget.date),
                  icon: const Icon(Icons.add),
                  label: const Text('Exercise'),
                ),
        );
      },
    );
  }
}

/// Offers to repeat an earlier workout, so nobody has to add the same exercises
/// one by one.
class _EmptyWorkout extends StatelessWidget {
  const _EmptyWorkout({required this.date});

  final DateTime date;

  Future<void> _delete(BuildContext context, Routine routine) async {
    final count = routine.exercises.length;
    final ok = await confirmDelete(
      context,
      title: 'Delete this routine?',
      item: DeleteItem(
        icon: Icons.bookmark,
        color: kBlue,
        name: routine.name,
        details: '$count exercise${count == 1 ? '' : 's'}',
      ),
      message: 'Workouts you did with it stay.',
    );
    if (ok) AppStore.instance.deleteRoutine(routine);
  }

  @override
  Widget build(BuildContext context) {
    final store = AppStore.instance;
    final days = workoutsToRepeat(store.workouts, date);
    return Center(
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
        children: [
          Column(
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
          if (store.routines.isNotEmpty) ...[
            const SizedBox(height: 28),
            Text('Your routines',
                style: Theme.of(context).textTheme.titleLarge),
          ],
          for (final r in store.routines)
            _StartFrom(
              icon: Icons.bookmark,
              title: r.name,
              exercises: r.exercises,
              onTap: () => store.addAgain(date, r.exercises),
              onDelete: () => _delete(context, r),
            ),
          if (days.isNotEmpty) ...[
            const SizedBox(height: 28),
            Text('Or do one again',
                style: Theme.of(context).textTheme.titleLarge),
          ],
          for (final day in days)
            _StartFrom(
              title: typeLabel(workoutTypes(store.exercisesFor(day))),
              detail: shortDate(day),
              exercises: store.exercisesFor(day),
              onTap: () => store.addAgain(date, store.exercisesFor(day)),
            ),
          // Until they have done a few workouts of their own.
          if (store.routines.isEmpty && store.workoutDays().length < 3) ...[
            const SizedBox(height: 28),
            Text('New here? Try one of these',
                style: Theme.of(context).textTheme.titleLarge),
            for (final r in starterRoutines())
              _StartFrom(
                icon: Icons.fitness_center,
                title: r.name,
                exercises: r.exercises,
                onTap: () => store.addAgain(date, r.exercises),
              ),
          ],
        ],
      ),
    );
  }
}

/// A list of exercises to start a workout with.
class _StartFrom extends StatelessWidget {
  const _StartFrom({
    required this.title,
    required this.exercises,
    required this.onTap,
    this.icon = Icons.replay,
    this.detail,
    this.onDelete,
  });

  final IconData icon;
  final String title;
  final String? detail;
  final VoidCallback? onDelete;
  final List<Exercise> exercises;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Panel(
          padding: const EdgeInsets.all(14),
          onTap: onTap,
          child: Row(
            children: [
              IconBadge(icon),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: const TextStyle(
                            fontSize: 17, fontWeight: FontWeight.w800)),
                    Text(exercises.map((e) => e.name).join(', '),
                        maxLines: 2, overflow: TextOverflow.ellipsis),
                    if (detail != null)
                      Text(detail!, style: const TextStyle(color: kMuted)),
                  ],
                ),
              ),
              if (onDelete != null)
                IconButton(
                  icon: const Icon(Icons.delete_outline, color: kMuted),
                  tooltip: 'Delete routine',
                  onPressed: onDelete,
                ),
            ],
          ),
        ),
      );
}
