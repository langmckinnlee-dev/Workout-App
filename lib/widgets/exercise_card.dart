import 'package:flutter_application_1/data/set_drafts.dart';
import 'package:flutter_application_1/data/workout_timer.dart';
import 'package:flutter_application_1/models/cardio.dart';
import 'package:flutter_application_1/models/cardio_effort.dart';
import 'package:flutter_application_1/models/history.dart';
import 'package:flutter_application_1/models/muscle.dart';
import 'package:flutter_application_1/models/plates.dart';
import 'package:flutter_application_1/models/workout.dart';
import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import 'cardio_log.dart';
import 'celebration.dart';
import 'confirm_dialog.dart';
import 'muscle_sheet.dart';
import 'plates_sheet.dart';
import 'set_fields.dart';
import 'ui.dart';

class ExerciseCard extends StatefulWidget {
  const ExerciseCard({
    super.key,
    required this.exercise,
    required this.drafts,
    required this.onDeleteSet,
    required this.onDeleteExercise,
    this.bodyWeight,
    this.best,
    this.last,
    this.onShowProgress,
    this.customEquipment = const [],
    this.timer,
    this.onTimed,
    this.onDistance,
    this.onFinishCardio,
    this.onChanged,
  });

  final Exercise exercise;

  /// Blank sets that have been added but not saved yet. The card adds to and
  /// removes from this list, but the page owns it.
  final List<SetDraft> drafts;

  /// What the user weighs, saved with each bodyweight set. Null if not set.
  final double? bodyWeight;

  /// The heaviest set so far with this equipment, if there is one.
  final ({double weight, int reps})? best;

  /// What was done last time with this equipment, if there was a last time.
  final Session? last;

  /// Opens the chart of this exercise.
  final VoidCallback? onShowProgress;

  /// Equipment names the user has typed before, offered in the menu.
  final List<String> customEquipment;

  /// Times sets and rests. Null hides the timer (for past workouts).
  final WorkoutTimer? timer;

  /// Saves a stretch of cardio once its time has been filled in.
  final void Function(SetDraft draft)? onTimed;

  /// Saves the distance of some cardio (see [CardioLog.onDistance]).
  final void Function(int index, double? meters, DistanceUnit unit)? onDistance;

  /// Ends the cardio being timed. If left out, that only stops the timer.
  final VoidCallback? onFinishCardio;

  final void Function(int index) onDeleteSet;
  final VoidCallback onDeleteExercise;

  /// Called after sets are saved, or after a set's result or one of the
  /// exercise's options changes, so the page can save.
  final VoidCallback? onChanged;

  @override
  State<ExerciseCard> createState() => _ExerciseCardState();
}

class _ExerciseCardState extends State<ExerciseCard> {
  Exercise get exercise => widget.exercise;
  List<SetDraft> get _drafts => widget.drafts;

  /// True while asking whether to delete this exercise.
  bool _askingToDelete = false;

  String _intensityLabel(int i) {
    if (i <= 3) return 'Easy';
    if (i <= 5) return 'Moderate';
    if (i <= 7) return 'Hard';
    if (i <= 9) return 'Very hard';
    return 'Max effort';
  }

  void _addSet() => setState(_newDraft);

  SetDraft _newDraft() {
    final draft = SetDraft();
    _drafts.add(draft);
    _suggest(draft);
    return draft;
  }

  /// Fills in the same set from last time. If there were fewer sets then, it
  /// repeats the set before this one.
  void _suggest(SetDraft draft) {
    final i = _drafts.indexOf(draft);
    void copy(SetEntry set) =>
        draft.suggest(set, bodyweight: exercise.bodyweight);

    final then = widget.last?.sets.elementAtOrNull(exercise.sets.length + i);
    final before = exercise.sets.lastOrNull;
    if (then != null && then.hasReps) {
      copy(then);
    } else if (i > 0) {
      draft.suggestSameAs(_drafts[i - 1]);
    } else if (before != null && before.hasReps) {
      copy(before);
    } else {
      draft.clear();
    }
  }

  /// Saves a change to the equipment or bodyweight. Last time's numbers are
  /// then different, so sets the user hasn't touched are filled in again.
  void _setupChanged() {
    widget.onChanged?.call();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _drafts.where((d) => !d.touched).forEach(_suggest);
    });
  }

  /// The sets that Save saves: every one up to the last the user did something
  /// with. Suggestions after that are for sets still to come. If they haven't
  /// touched any, it's the first one.
  List<SetDraft> get _toSave {
    final last = _drafts.lastIndexWhere(
        (d) => d.touched || d.setSeconds != null || _isTiming(d));
    return [
      for (final d in _drafts.take(last < 0 ? 1 : last + 1))
        if (!d.isBlank || d.outcome != SetOutcome.completed) d,
    ];
  }

  bool _isTiming(SetDraft d) => widget.timer?.isTiming(d) ?? false;

  /// Times the first set that hasn't been timed yet, adding one if needed.
  void _startSet() {
    var draft = _drafts.where((d) => d.setSeconds == null).firstOrNull;
    draft ??= _newDraft();
    widget.timer!.startSet(draft); // also rebuilds this card
  }

  void _removeDraft(SetDraft d) {
    if (_isTiming(d)) widget.timer!.stop();
    setState(() => _drafts.remove(d));
    WidgetsBinding.instance.addPostFrameCallback((_) => d.dispose());
  }

  Future<void> _editSet(int i) async {
    final numbers = await showEditSetDialog(
      context,
      title: 'Edit set ${i + 1}',
      set: exercise.sets[i],
      bodyweight: exercise.bodyweight,
    );
    // The sets may have been reloaded while the dialog was open.
    if (numbers == null || !mounted || i >= exercise.sets.length) return;
    setState(() => exercise.sets[i]
      ..weight = numbers.weight
      ..reps = numbers.reps
      ..rightWeight = numbers.rightWeight
      ..rightReps = numbers.rightReps);
    widget.onChanged?.call();
  }

  Future<void> _deleteSet(int i) async {
    final ok = await confirmDelete(
      context,
      title: 'Delete this set?',
      message: 'Set ${i + 1} of ${exercise.name} will be deleted.',
    );
    if (ok && mounted) widget.onDeleteSet(i);
  }

  Future<void> _deleteExercise() async {
    final saved = exercise.sets.length;
    final unsaved = _drafts
        .where((d) =>
            (d.touched && !d.isBlank) || (exercise.isTimed && _isTiming(d)))
        .length;
    void delete() {
      if (_drafts.any(_isTiming) ||
          (widget.timer?.isPaused(exercise.id) ?? false)) {
        widget.timer!.stop();
      }
      widget.onDeleteExercise();
    }

    String count(int n, String kind) => '$n $kind${n == 1 ? '' : 's'}';
    final what = <String>[
      if (saved > 0) count(saved, exercise.isTimed ? 'saved time' : 'saved set'),
      if (unsaved > 0)
        exercise.isTimed ? 'the running time' : count(unsaved, 'unsaved set'),
    ].join(' and ');
    setState(() => _askingToDelete = true);
    final ok = await confirmDelete(
      context,
      title: 'Do you want to delete this exercise?',
      item: DeleteItem(
        icon: _icon,
        color: _color,
        name: exercise.name,
        details: what.isEmpty ? 'Nothing logged yet' : what,
      ),
      message: what.isEmpty
          ? 'It will be removed from this workout.'
          : "Everything logged on it will be deleted too. This can't be "
              'undone.',
    );
    if (!mounted) return;
    setState(() => _askingToDelete = false);
    if (ok) delete();
  }

  /// Celebrates if one of [sets] beats the best so far. Not the first time an
  /// exercise is done, because then every heavier set would be a new best.
  void _celebrateBest(List<SetEntry> sets) {
    final old = widget.best;
    final top = heaviest(sets);
    if (widget.last == null || old == null || top == null) return;
    final pounds = top.weight - old.weight;
    final reps = top.reps - old.reps;
    if (pounds < 0 || (pounds == 0 && reps <= 0)) return;
    celebrate(
      context,
      title: 'New personal best!',
      message:
          '${exercise.name}: ${exercise.loadText(top.weight)} × ${top.reps}',
      extra: pounds > 0
          ? '+${formatWeight(double.parse(pounds.toStringAsFixed(2)))} lb'
          : '+$reps rep${reps == 1 ? '' : 's'}',
    );
  }

  /// Saves the sets in [_toSave]. The others stay on the card.
  void _save() {
    final saved = <SetDraft>[];
    final sets = <SetEntry>[];

    for (final d in _toSave) {
      final numbers = readSet(d,
          bodyweight: exercise.bodyweight, bothSides: exercise.unilateral);
      if (numbers == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(d.outcome == SetOutcome.missed
                ? 'Enter the weight you attempted, then save.'
                : 'Fill in every box in the set, then save.'),
          ),
        );
        return;
      }

      saved.add(d);
      sets.add(SetEntry(
        weight: numbers.weight,
        reps: numbers.reps,
        rightWeight: numbers.rightWeight,
        rightReps: numbers.rightReps,
        outcome: d.outcome,
        bodyWeight: exercise.bodyweight ? widget.bodyWeight : null,
        setSeconds:
            _isTiming(d) ? widget.timer!.elapsed.inSeconds : d.setSeconds,
        restSeconds: d.restSeconds,
      ));
    }
    if (sets.isEmpty) {
      if (_drafts.any((d) => d.setSeconds != null || _isTiming(d))) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Fill in the set you timed, then save.')),
        );
      }
      return;
    }

    final timer = widget.timer;
    if (timer != null) {
      if (saved.any(timer.isTiming)) {
        timer.finishSet();
      } else if (!timer.isTimingSet && saved.last.setSeconds == null) {
        timer.startRest(); // the set wasn't timed, so it ended about now
      }
    }

    _celebrateBest(sets);
    setState(() {
      exercise.sets.addAll(sets);
      _drafts.removeWhere(saved.contains);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      for (final d in saved) {
        d.dispose();
      }
    });
    FocusScope.of(context).unfocus();
    widget.onChanged?.call();
  }

  /// Shows how a set ended. Tap it to change that.
  Widget _outcomeButton(
    SetOutcome value,
    ValueChanged<SetOutcome> onSelected, {
    bool missedOnly = false,
  }) {
    final (icon, color) = switch (value) {
      SetOutcome.completed => (Icons.check, kMuted),
      SetOutcome.toFailure => (Icons.whatshot, kOrange),
      SetOutcome.missed => (Icons.block, kRed),
    };
    return PopupMenuButton<SetOutcome>(
      tooltip: 'Set result',
      initialValue: value,
      onSelected: onSelected,
      itemBuilder: (_) => [
        for (final o in SetOutcome.values)
          PopupMenuItem(
            value: o,
            enabled: !missedOnly || o == SetOutcome.missed,
            child: Text(o.label),
          ),
      ],
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                value.label,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    color: color, fontSize: 14, fontWeight: FontWeight.w500),
              ),
            ),
            Icon(Icons.arrow_drop_down, size: 18, color: color),
          ],
        ),
      ),
    );
  }

  Widget _numberBadge(int number, {required bool saved}) => Container(
        width: 34,
        height: 34,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: saved ? _color.withValues(alpha: 0.25) : kLine,
          borderRadius: BorderRadius.circular(11),
        ),
        child: Text('$number',
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
      );

  /// The blank box for one set that hasn't been saved.
  Widget _draftBox(int number, SetDraft d) {
    return Container(
      key: ObjectKey(d),
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.fromLTRB(12, 10, 0, 6),
      decoration: BoxDecoration(
        border: Border.all(color: _isTiming(d) ? kBlue : kLine, width: 2),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          _numberBadge(number, saved: false),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SetFields(
                  draft: d,
                  bodyweight: exercise.bodyweight,
                  bothSides: exercise.unilateral,
                  onChanged: () => setState(() {}),
                ),
                _outcomeButton(
                  d.outcome,
                  (o) => setState(() {
                    d.outcome = o;
                    d.touched = true;
                  }),
                ),
                if (d.restSeconds != null) _timeText('Rest', d.restSeconds!),
                if (d.setSeconds != null) _timeText('Set', d.setSeconds!),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close, size: 18, color: kMuted),
            tooltip: 'Remove blank set',
            onPressed: () => _removeDraft(d),
          ),
        ],
      ),
    );
  }

  Widget _timeText(String label, int seconds) => Text(
        '$label ${formatSeconds(seconds)}',
        style: const TextStyle(color: kMuted, fontSize: 13),
      );

  /// One line of a set, e.g. "135 lb × 8", after the side name if there is one.
  Widget _setLine(String side, double weight, int reps) => Row(
        children: [
          if (side.isNotEmpty) SideName(side),
          Flexible(
            child: Text.rich(
              TextSpan(
                text: exercise.loadText(weight),
                children: [
                  const TextSpan(text: ' × ', style: TextStyle(color: kMuted)),
                  TextSpan(text: '$reps'),
                ],
              ),
              style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      );

  /// A boxed row for one logged set.
  Widget _setBox(int i, {required bool isBest}) {
    final s = exercise.sets[i];
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.fromLTRB(12, 10, 0, 6),
      decoration: BoxDecoration(
        color: kSurfaceHigh,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          _numberBadge(i + 1, saved: true),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Tooltip(
                        message: 'Edit set',
                        child: InkWell(
                          borderRadius: BorderRadius.circular(8),
                          onTap: () => _editSet(i),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            child: Row(
                              children: [
                                Flexible(
                                  child: Column(
                                    children: [
                                      _setLine(s.isUnilateral ? 'Left' : '',
                                          s.weight, s.reps),
                                      if (s.isUnilateral)
                                        _setLine('Right', s.rightWeight!,
                                            s.rightReps!),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                const Icon(Icons.edit, size: 15, color: kMuted),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: _outcomeButton(
                          s.outcome,
                          (o) {
                            setState(() => s.outcome = o);
                            widget.onChanged?.call();
                          },
                          // A set with no reps can't have been completed.
                          missedOnly: !s.hasReps,
                        ),
                      ),
                    ),
                    if (isBest)
                      const Tooltip(
                        message: 'Personal best',
                        child:
                            Icon(Icons.emoji_events, color: kOrange, size: 22),
                      ),
                    if (s.setSeconds != null) ...[
                      const SizedBox(width: 8),
                      const Icon(Icons.timer_outlined, size: 14, color: kMuted),
                      const SizedBox(width: 4),
                      Text(
                        formatSeconds(s.setSeconds!),
                        style: const TextStyle(color: kMuted, fontSize: 13),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close, size: 18, color: kMuted),
            tooltip: 'Delete set',
            onPressed: () => _deleteSet(i),
          ),
        ],
      ),
    );
  }

  /// "Rest 1:30" with a line on each side, shown between two sets.
  Widget _restLine(int seconds) => Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Row(
          children: [
            const Expanded(child: Divider(height: 1)),
            const SizedBox(width: 10),
            _timeText('Rest', seconds),
            const SizedBox(width: 10),
            const Expanded(child: Divider(height: 1)),
          ],
        ),
      );

  /// The color of the body area this exercise mainly works, or of cardio.
  Color get _color => isCardio(exercise)
      ? kCardioColor
      : areaColor(targetOf(exercise)?.primary.firstOrNull, orElse: kBlue);

  IconData get _icon =>
      isCardio(exercise) ? Icons.directions_run : Icons.accessibility_new;

  /// The logged set that is the personal best, or -1 if it was another day.
  int get _bestIndex {
    final best = widget.best;
    if (best == null) return -1;
    return exercise.sets.indexWhere((s) =>
        (s.reps > 0 && (weight: s.weight, reps: s.reps) == best) ||
        (s.isUnilateral &&
            s.rightReps! > 0 &&
            (weight: s.rightWeight!, reps: s.rightReps!) == best));
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge([widget.timer]),
        builder: (context, _) => _buildCard(context),
      );

  Widget _buildCard(BuildContext context) {
    final bestIndex = _bestIndex;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
      child: Panel(
        padding: const EdgeInsets.all(16),
        outline: _askingToDelete ? kRed : null,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _header(),
            if (exercise.note != null) _note(),
            if (widget.best != null || widget.last != null) _history(),
            const SizedBox(height: 4),
            if (exercise.isTimed)
              CardioLog(
                exercise: exercise,
                drafts: _drafts,
                timer: widget.timer,
                onTimed: widget.onTimed ?? (_) {},
                onDistance: widget.onDistance ?? (_, _, _) {},
                onFinish:
                    widget.onFinishCardio ?? () => widget.timer?.finish(),
                onDelete: widget.onDeleteSet,
              )
            else ...[
              for (final (i, s) in exercise.sets.indexed) ...[
                if (s.restSeconds != null) _restLine(s.restSeconds!),
                _setBox(i, isBest: i == bestIndex),
              ],
              for (var i = 0; i < _drafts.length; i++)
                _draftBox(exercise.sets.length + i + 1, _drafts[i]),
              const SizedBox(height: 12),
              _actions(),
              const SizedBox(height: 18),
              _options(),
            ],
            const SizedBox(height: 14),
            _intensity(),
          ],
        ),
      ),
    );
  }

  Widget _note() => Padding(
        padding: const EdgeInsets.only(top: 12),
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: _editNote,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.sticky_note_2, color: kOrange, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(exercise.note!,
                    style: const TextStyle(fontSize: 15, height: 1.35)),
              ),
            ],
          ),
        ),
      );

  Future<void> _editNote() async {
    var text = exercise.note ?? '';
    final typed = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Note'),
        scrollable: true,
        content: TextFormField(
          initialValue: text,
          autofocus: true,
          minLines: 2,
          maxLines: 5,
          maxLength: 200,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            hintText: 'Seat on 4, elbows in...',
            helperText: 'Comes back the next time you do this exercise.',
            helperMaxLines: 3,
          ),
          onChanged: (v) => text = v,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (typed == null || !mounted) return;
    setState(() => exercise.note = typed.isEmpty ? null : typed);
    widget.onChanged?.call();
  }

  /// The best and the last time, which open the progress chart.
  Widget _history() {
    final equipment = exercise.equipmentName;
    const style = TextStyle(color: kMuted, fontSize: 13, height: 1.45);
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Tooltip(
        message: 'See progress',
        child: Material(
          color: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: kLine),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: widget.onShowProgress,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
              child: Row(
                children: [
                  const Icon(Icons.show_chart, color: kBlue, size: 22),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (widget.best case final best?)
                          Text(
                            'Personal best'
                            '${equipment == null ? '' : ' ($equipment)'}'
                            ': ${exercise.loadText(best.weight)}'
                            ' × ${best.reps}',
                            style: style,
                          ),
                        if (widget.last case final last?)
                          Text('Last time: ${setsText(exercise, last.sets)}',
                              style: style),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right, color: kMuted, size: 20),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _header() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Tooltip(
          message: 'Muscles worked',
          child: InkWell(
            borderRadius: BorderRadius.circular(13),
            onTap: () => showExerciseMuscles(context, exercise),
            child: IconBadge(_icon, color: _color),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(exercise.name,
                  style: const TextStyle(
                      fontSize: 20, fontWeight: FontWeight.w800)),
              Text(
                exercise.isTimed
                    ? _drafts.any(_isTiming)
                        ? 'In progress'
                        : [
                            '${formatSeconds(exercise.seconds)} total',
                            if (exercise.meters > 0)
                              formatDistance(
                                  exercise.meters, distanceUnitOf(exercise)),
                          ].join(' · ')
                    : '${formatNumber(exercise.volume)} lb total',
                style: const TextStyle(
                    color: kGreen, fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
        // Exercises with sets have it below, next to their options.
        if (exercise.note == null && exercise.isTimed)
          IconButton(
            icon: const Icon(Icons.note_add_outlined, color: kMuted),
            tooltip: 'Add note',
            onPressed: _editNote,
          ),
        IconButton(
          icon: const Icon(Icons.delete_outline, color: kMuted),
          tooltip: 'Remove exercise',
          onPressed: _deleteExercise,
        ),
      ],
    );
  }

  Widget _actions() {
    final timer = widget.timer;
    final timing = _drafts.any(_isTiming);
    final saving = _toSave;
    // Says which sets it saves if some would stay on the card.
    final saveLabel = saving.isEmpty || saving.length == _drafts.length
        ? 'Save'
        : saving.length > 1
            ? 'Save ${saving.length} sets'
            : 'Save set '
                '${exercise.sets.length + _drafts.indexOf(saving.single) + 1}';
    Widget button(String label, IconData icon, VoidCallback onPressed) =>
        Expanded(
          child: FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF17405A),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 8),
            ),
            onPressed: onPressed,
            icon: Icon(icon, size: 20),
            label: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            if (timer != null) ...[
              timing
                  ? button('Finish set', Icons.stop, timer.finishSet)
                  : button('Start set', Icons.timer_outlined, _startSet),
              const SizedBox(width: 10),
            ],
            button('Add set', Icons.add, _addSet),
          ],
        ),
        if (_drafts.isNotEmpty) ...[
          const SizedBox(height: 10),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: kGreen,
              foregroundColor: Colors.black,
            ),
            onPressed: _save,
            icon: const Icon(Icons.check),
            label: Text(saveLabel),
          ),
        ],
      ],
    );
  }

  Widget _options() {
    // The two styles of set don't mix, so these lock once one is logged.
    final locked = exercise.sets.isNotEmpty;
    const lockedTip = "Can't change after a set is logged";
    Widget toggle(String label, bool value, ValueChanged<bool> set) {
      if (locked && value) {
        return Tooltip(
          message: lockedTip,
          child: Chip(
            avatar: const Icon(Icons.lock, size: 16, color: kBlue),
            label: Text(label),
            labelStyle:
                const TextStyle(color: kBlue, fontWeight: FontWeight.w600),
          ),
        );
      }
      return FilterChip(
        label: Text(label),
        labelStyle: TextStyle(
          color: value ? Colors.black : Colors.white,
          fontWeight: FontWeight.w600,
        ),
        checkmarkColor: Colors.black,
        selected: value,
        tooltip: locked ? lockedTip : null,
        onSelected: locked
            ? null
            : (v) {
                setState(() => set(v));
                _setupChanged();
              },
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          children: [
            _equipmentChip(),
            toggle('Bodyweight', exercise.bodyweight,
                (v) => exercise.bodyweight = v),
            toggle('Left / right', exercise.unilateral,
                (v) => exercise.unilateral = v),
            if (exercise.note == null)
              ActionChip(
                avatar: const Icon(Icons.note_add_outlined,
                    size: 18, color: kBlue),
                label: const Text('Add note'),
                labelStyle: const TextStyle(
                    color: kBlue, fontWeight: FontWeight.w600),
                onPressed: _editNote,
              ),
            if (usesPlates(exercise))
              ActionChip(
                avatar: const Icon(Icons.calculate, size: 18, color: kBlue),
                label: const Text('Plates & warm-up'),
                labelStyle: const TextStyle(
                    color: kBlue, fontWeight: FontWeight.w600),
                onPressed: () => showPlatesSheet(context, weight: _nextWeight),
              ),
          ],
        ),
        if (exercise.bodyweight)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              widget.bodyWeight == null
                  ? 'Set your body weight in Settings to count it in volume.'
                  : 'Counts your ${formatWeight(widget.bodyWeight!)} lb, '
                      'plus any weight you add.',
              style: const TextStyle(color: kMuted, fontSize: 13),
            ),
          ),
      ],
    );
  }

  /// The weight they are most likely about to lift.
  double get _nextWeight =>
      double.tryParse(_drafts.firstOrNull?.weight.text.trim() ?? '') ??
      exercise.sets.lastOrNull?.weight ??
      heaviest(widget.last?.sets ?? const [])?.weight ??
      135;

  void _setEquipment(Equipment? equipment, [String? custom]) {
    setState(() {
      exercise.equipment = equipment;
      exercise.customEquipment = custom;
    });
    _setupChanged();
  }

  /// Asks for the name of equipment that isn't in the list.
  Future<void> _typeEquipment() async {
    var text = exercise.customEquipment ?? '';
    final typed = await showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final name = text.trim();
          void done() => Navigator.pop(ctx, name);
          return AlertDialog(
            title: const Text('Other equipment'),
            content: TextFormField(
              initialValue: text,
              autofocus: true,
              maxLength: 30,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Name'),
              onChanged: (v) => setDialogState(() => text = v),
              onFieldSubmitted: (_) => name.isEmpty ? null : done(),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: name.isEmpty ? null : done,
                child: const Text('Use'),
              ),
            ],
          );
        },
      ),
    );
    if (typed == null || !mounted) return;

    // Typing a name that already exists picks that one.
    bool same(String other) => other.toLowerCase() == typed.toLowerCase();
    final builtIn = Equipment.values.where((e) => same(e.label)).firstOrNull;
    if (builtIn != null) return _setEquipment(builtIn);
    _setEquipment(Equipment.other,
        widget.customEquipment.where(same).firstOrNull ?? typed);
  }

  Widget _equipmentChip() {
    final current = exercise.equipmentName;
    PopupMenuItem<void> item(String? name, VoidCallback onTap,
            {String? label}) =>
        PopupMenuItem(
          onTap: onTap,
          child: Text(
            label ?? name!,
            style: TextStyle(
                color: name == current ? kBlue : Colors.white,
                fontWeight: FontWeight.w600),
          ),
        );

    return PopupMenuButton<void>(
      tooltip: 'Choose equipment',
      itemBuilder: (_) => [
        item(null, () => _setEquipment(null), label: 'No equipment set'),
        for (final e in Equipment.values)
          if (e != Equipment.other) item(e.label, () => _setEquipment(e)),
        for (final name in widget.customEquipment)
          item(name, () => _setEquipment(Equipment.other, name)),
        item(Equipment.other.label, _typeEquipment, label: 'Other...'),
      ],
      child: Chip(
        label: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(current ?? 'Equipment',
                  overflow: TextOverflow.ellipsis),
            ),
            const Icon(Icons.arrow_drop_down, size: 20),
          ],
        ),
        labelStyle: const TextStyle(
            color: Colors.white, fontWeight: FontWeight.w600),
      ),
    );
  }

  Widget _intensity() {
    final value = exercise.intensity;
    final color = value <= 3
        ? kGreen
        : value <= 5
            ? kBlue
            : value <= 9
                ? kOrange
                : kRed;
    return Column(
      children: [
        Row(
          children: [
            const Expanded(
              child: Text('Intensity', style: TextStyle(color: kMuted)),
            ),
            Text(
              '$value / 10 · ${_intensityLabel(value)}',
              style: TextStyle(color: color, fontWeight: FontWeight.w700),
            ),
          ],
        ),
        Slider(
          value: value.toDouble(),
          min: 1,
          max: 10,
          divisions: 9,
          activeColor: color,
          inactiveColor: kSurfaceHigh,
          label: '$value',
          semanticFormatterCallback: (v) =>
              'Intensity ${v.round()} of 10, ${_intensityLabel(v.round())}',
          onChanged: (v) => setState(() => exercise.intensity = v.round()),
          onChangeEnd: (_) => widget.onChanged?.call(),
        ),
      ],
    );
  }
}
