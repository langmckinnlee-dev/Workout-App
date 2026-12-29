import 'package:flutter_application_1/data/set_drafts.dart';
import 'package:flutter_application_1/data/workout_timer.dart';
import 'package:flutter_application_1/models/workout.dart';
import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import 'confirm_dialog.dart';

class ExerciseCard extends StatefulWidget {
  const ExerciseCard({
    super.key,
    required this.exercise,
    required this.drafts,
    required this.onDeleteSet,
    required this.onDeleteExercise,
    this.bodyWeight,
    this.best,
    this.timer,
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

  /// Times sets and rests. Null hides the timer (for past workouts).
  final WorkoutTimer? timer;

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

  String _intensityLabel(int i) {
    if (i <= 3) return 'Easy';
    if (i <= 5) return 'Moderate';
    if (i <= 7) return 'Hard';
    if (i <= 9) return 'Very hard';
    return 'Max effort';
  }

  void _addSet() => setState(() => _drafts.add(SetDraft()));

  bool _isTiming(SetDraft d) => widget.timer?.isTiming(d) ?? false;

  /// Times the first set that hasn't been timed yet, adding one if needed.
  void _startSet() {
    var draft = _drafts.where((d) => d.setSeconds == null).firstOrNull;
    if (draft == null) _drafts.add(draft = SetDraft());
    widget.timer!.startSet(draft); // also rebuilds this card
  }

  void _removeDraft(SetDraft d) {
    if (_isTiming(d)) widget.timer!.stop();
    setState(() => _drafts.remove(d));
    WidgetsBinding.instance.addPostFrameCallback((_) => d.dispose());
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
    final unsaved = _drafts.where((d) => !d.isBlank).length;
    void delete() {
      if (_drafts.any(_isTiming)) widget.timer!.stop();
      widget.onDeleteExercise();
    }

    // Nothing would be lost, so there's no need to ask.
    if (saved + unsaved == 0) return delete();

    String count(int n, String kind) => '$n $kind${n == 1 ? '' : 's'}';
    final what = [
      if (saved > 0) count(saved, 'saved set'),
      if (unsaved > 0) count(unsaved, 'unsaved set'),
    ].join(' and ');
    final ok = await confirmDelete(
      context,
      title: 'Delete ${exercise.name}?',
      message: 'This also deletes $what.',
    );
    if (ok && mounted) delete();
  }

  /// Saves every filled-in set. Untouched blank ones stay on the card.
  void _save() {
    final saved = <SetDraft>[];
    final sets = <SetEntry>[];

    for (final d in _drafts) {
      final missed = d.outcome == SetOutcome.missed;
      if (d.isBlank && d.outcome == SetOutcome.completed) continue;

      // Null means the box isn't filled in properly.
      double? weightIn(TextEditingController c) {
        final text = c.text.trim();
        if (exercise.bodyweight && text.isEmpty) return 0; // nothing added
        final w = double.tryParse(text);
        return w == null || w < 0 ? null : w;
      }

      int? repsIn(TextEditingController c) {
        final text = c.text.trim();
        if (missed && text.isEmpty) return 0; // no rep went up
        final r = int.tryParse(text);
        return r == null || r < (missed ? 0 : 1) ? null : r;
      }

      final both = exercise.unilateral;
      final w = weightIn(d.weight);
      final r = repsIn(d.reps);
      final rw = both ? weightIn(d.rightWeight) : null;
      final rr = both ? repsIn(d.rightReps) : null;

      if (w == null || r == null || (both && (rw == null || rr == null))) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(missed
                ? 'Enter the weight you attempted, then save.'
                : 'Fill in every box in the set, then save.'),
          ),
        );
        return;
      }

      saved.add(d);
      sets.add(SetEntry(
        weight: w,
        reps: r,
        rightWeight: rw,
        rightReps: rr,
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
      SetOutcome.completed => (Icons.check, Colors.white54),
      SetOutcome.toFailure => (Icons.whatshot, Colors.orangeAccent),
      SetOutcome.missed => (Icons.block, Colors.redAccent),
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
                style: TextStyle(color: color, fontSize: 13),
              ),
            ),
            Icon(Icons.arrow_drop_down, size: 18, color: color),
          ],
        ),
      ),
    );
  }

  /// The blank box for one set that hasn't been saved.
  Widget _draftBox(int number, SetDraft d) {
    final both = exercise.unilateral;
    return Container(
      key: ObjectKey(d),
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.fromLTRB(12, 8, 0, 8),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.white24),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 14,
            backgroundColor: Colors.white24,
            foregroundColor: Colors.white,
            child: Text('$number'),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _inputLine(both ? 'Left' : '', d.weight, d.reps),
                if (both) _inputLine('Right', d.rightWeight, d.rightReps),
                _outcomeButton(
                  d.outcome,
                  (o) => setState(() => d.outcome = o),
                ),
                if (d.restSeconds != null) _timeText('Rest', d.restSeconds!),
                if (d.setSeconds != null) _timeText('Set', d.setSeconds!),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close, size: 18),
            tooltip: 'Remove blank set',
            onPressed: () => _removeDraft(d),
          ),
        ],
      ),
    );
  }

  /// One side's blank weight and reps boxes.
  Widget _inputLine(
    String side,
    TextEditingController weight,
    TextEditingController reps,
  ) {
    Widget box(TextEditingController c, String hint, bool decimal) => Expanded(
          child: TextField(
            controller: c,
            keyboardType: TextInputType.numberWithOptions(decimal: decimal),
            decoration: InputDecoration(
              isDense: true,
              labelText: hint,
              floatingLabelBehavior: FloatingLabelBehavior.auto,
            ),
          ),
        );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          if (side.isNotEmpty)
            SizedBox(
              width: 52,
              child: Text(side, style: const TextStyle(color: Colors.white70)),
            ),
          box(weight, exercise.bodyweight ? '+ lb' : 'lb', true),
          const SizedBox(width: 12),
          box(reps, 'reps', false),
        ],
      ),
    );
  }

  Widget _timeText(String label, int seconds) => Text(
        '$label ${formatSeconds(seconds)}',
        style: const TextStyle(color: Colors.white54, fontSize: 13),
      );

  /// "135 lb", or for bodyweight exercises "BW + 25 lb".
  String _loadText(double weight) {
    final lb = '${formatWeight(weight)} lb';
    if (!exercise.bodyweight) return lb;
    return weight == 0 ? 'BW' : 'BW + $lb';
  }

  /// One line of a set: side name (if any), weight, reps.
  Widget _setLine(String side, double weight, int reps) {
    const value = TextStyle(
      color: kGreen,
      fontSize: 15,
      fontWeight: FontWeight.w600,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          if (side.isNotEmpty)
            SizedBox(
              width: 52,
              child: Text(side, style: const TextStyle(color: Colors.white70)),
            ),
          Expanded(child: Text(_loadText(weight), style: value)),
          Expanded(child: Text('$reps reps', style: value)),
        ],
      ),
    );
  }

  /// A boxed row for one logged set.
  Widget _setBox(int i) {
    final s = exercise.sets[i];
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.fromLTRB(12, 8, 0, 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 14,
            backgroundColor: kBlue,
            foregroundColor: Colors.black,
            child: Text('${i + 1}'),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _setLine(s.isUnilateral ? 'Left' : '', s.weight, s.reps),
                if (s.isUnilateral) ...[
                  const Divider(height: 1, color: Colors.white12),
                  _setLine('Right', s.rightWeight!, s.rightReps!),
                ],
                _outcomeButton(
                  s.outcome,
                  (o) {
                    setState(() => s.outcome = o);
                    widget.onChanged?.call();
                  },
                  // A set with no reps can't have been completed.
                  missedOnly: !s.hasReps,
                ),
              ],
            ),
          ),
          if (s.setSeconds != null) ...[
            const Icon(Icons.timer_outlined, size: 14, color: Colors.white54),
            const SizedBox(width: 4),
            Text(
              formatSeconds(s.setSeconds!),
              style: const TextStyle(color: Colors.white54, fontSize: 13),
            ),
          ],
          IconButton(
            icon: const Icon(Icons.close, size: 18),
            tooltip: 'Delete set',
            onPressed: () => _deleteSet(i),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge([widget.timer]),
        builder: (context, _) => _buildCard(context),
      );

  Widget _buildCard(BuildContext context) {
    final best = widget.best;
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
                  onPressed: _deleteExercise,
                ),
              ],
            ),
            if (best != null)
              Text(
                'Personal best'
                '${exercise.equipment == null ? '' : ' (${exercise.equipment!.label})'}'
                ': ${_loadText(best.weight)} × ${best.reps}',
                style: const TextStyle(color: Colors.white54, fontSize: 13),
              ),
            for (final (i, s) in exercise.sets.indexed) ...[
              if (s.restSeconds != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Center(child: _timeText('Rest', s.restSeconds!)),
                ),
              _setBox(i),
            ],
            for (var i = 0; i < _drafts.length; i++)
              _draftBox(exercise.sets.length + i + 1, _drafts[i]),
            Wrap(
              spacing: 8,
              children: [
                TextButton.icon(
                  style: TextButton.styleFrom(foregroundColor: kBlue),
                  onPressed: _addSet,
                  icon: const Icon(Icons.add),
                  label: const Text('Add set'),
                ),
                if (widget.timer != null)
                  _drafts.any(_isTiming)
                      ? TextButton.icon(
                          style: TextButton.styleFrom(foregroundColor: kBlue),
                          onPressed: widget.timer!.finishSet,
                          icon: const Icon(Icons.stop),
                          label: const Text('Finish set'),
                        )
                      : TextButton.icon(
                          style: TextButton.styleFrom(foregroundColor: kBlue),
                          onPressed: _startSet,
                          icon: const Icon(Icons.timer_outlined),
                          label: const Text('Start set'),
                        ),
                TextButton.icon(
                  style: TextButton.styleFrom(foregroundColor: kGreen),
                  onPressed: _drafts.isEmpty ? null : _save,
                  icon: const Icon(Icons.check),
                  label: const Text('Save'),
                ),
              ],
            ),
            const Divider(height: 24),
            Row(
              children: [
                const Text('Equipment',
                    style: TextStyle(color: Colors.white70)),
                const SizedBox(width: 16),
                Expanded(
                  child: DropdownButton<Equipment?>(
                    value: exercise.equipment,
                    isExpanded: true,
                    underline: const SizedBox(),
                    dropdownColor: const Color(0xFF222222),
                    style: Theme.of(context)
                        .textTheme
                        .bodyMedium
                        ?.copyWith(color: kGreen),
                    items: [
                      for (final e in [null, ...Equipment.values])
                        DropdownMenuItem(
                          value: e,
                          alignment: AlignmentDirectional.centerEnd,
                          child: Text(e?.label ?? 'Not set'),
                        ),
                    ],
                    onChanged: (e) {
                      setState(() => exercise.equipment = e);
                      widget.onChanged?.call();
                    },
                  ),
                ),
              ],
            ),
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
              title: const Text('Bodyweight'),
              subtitle: Text(
                widget.bodyWeight == null
                    ? 'Set your body weight in Settings to count it in volume'
                    : 'Counts your ${formatWeight(widget.bodyWeight!)} lb, '
                        'plus any weight you add',
                style: const TextStyle(color: Colors.white54, fontSize: 12),
              ),
              value: exercise.bodyweight,
              // Locked once a set is logged, so the two styles don't mix.
              onChanged: exercise.sets.isEmpty
                  ? (v) {
                      setState(() => exercise.bodyweight = v ?? false);
                      widget.onChanged?.call();
                    }
                  : null,
            ),
            CheckboxListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              activeColor: kBlue,
              checkColor: Colors.black,
              title: const Text('Unilateral'),
              subtitle: const Text(
                'Log each side',
                style: TextStyle(color: Colors.white54, fontSize: 12),
              ),
              value: exercise.unilateral,
              // Locked once a set is logged, so the two styles don't mix.
              onChanged: exercise.sets.isEmpty
                  ? (v) {
                      setState(() => exercise.unilateral = v ?? false);
                      widget.onChanged?.call();
                    }
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}
