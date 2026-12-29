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

  /// Called after a unilateral set is added, or after "unilateral",
  /// "to failure" or intensity changes, so the page can save.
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

  /// Blank sets that have been added but not saved yet.
  final List<_Draft> _drafts = [];

  @override
  void dispose() {
    for (final d in _drafts) {
      d.dispose();
    }
    super.dispose();
  }

  void _addSet() => setState(() => _drafts.add(_Draft()));

  void _removeDraft(_Draft d) {
    setState(() => _drafts.remove(d));
    WidgetsBinding.instance.addPostFrameCallback((_) => d.dispose());
  }

  /// Saves every filled-in set. Untouched blank ones stay on the card.
  void _save() {
    final saved = <_Draft>[];
    final sets = <SetEntry>[];

    for (final d in _drafts) {
      final used = [
        d.weight,
        d.reps,
        if (exercise.unilateral) ...[d.rightWeight, d.rightReps],
      ];
      if (used.every((c) => c.text.isEmpty)) continue;

      final w = double.tryParse(d.weight.text);
      final r = int.tryParse(d.reps.text);
      final rw =
          exercise.unilateral ? double.tryParse(d.rightWeight.text) : null;
      final rr = exercise.unilateral ? int.tryParse(d.rightReps.text) : null;

      final leftBad = w == null || w < 0 || r == null || r <= 0;
      final rightBad = exercise.unilateral &&
          (rw == null || rw < 0 || rr == null || rr <= 0);
      if (leftBad || rightBad) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Fill in every box in the set, then save.'),
          ),
        );
        return;
      }

      saved.add(d);
      sets.add(SetEntry(weight: w, reps: r, rightWeight: rw, rightReps: rr));
    }
    if (sets.isEmpty) return;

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

  /// The blank box for one set that hasn't been saved.
  Widget _draftBox(int number, _Draft d) {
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
              children: [
                _inputLine(both ? 'Left' : '', d.weight, d.reps),
                if (both) _inputLine('Right', d.rightWeight, d.rightReps),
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
          box(weight, 'lb', true),
          const SizedBox(width: 12),
          box(reps, 'reps', false),
        ],
      ),
    );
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
          Expanded(child: Text('${formatWeight(weight)} lb', style: value)),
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
            child: s.isUnilateral
                ? Column(
                    children: [
                      _setLine('Left', s.weight, s.reps),
                      const Divider(height: 1, color: Colors.white12),
                      _setLine('Right', s.rightWeight!, s.rightReps!),
                    ],
                  )
                : _setLine('', s.weight, s.reps),
          ),
          IconButton(
            icon: const Icon(Icons.close, size: 18),
            tooltip: 'Delete set',
            onPressed: () => widget.onDeleteSet(i),
          ),
        ],
      ),
    );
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
            for (var i = 0; i < exercise.sets.length; i++) _setBox(i),
            for (var i = 0; i < _drafts.length; i++)
              _draftBox(exercise.sets.length + i + 1, _drafts[i]),
            Row(
              children: [
                TextButton.icon(
                  style: TextButton.styleFrom(foregroundColor: kBlue),
                  onPressed: _addSet,
                  icon: const Icon(Icons.add),
                  label: const Text('Add set'),
                ),
                const SizedBox(width: 8),
                TextButton.icon(
                  style: TextButton.styleFrom(foregroundColor: kGreen),
                  onPressed: _drafts.isEmpty ? null : _save,
                  icon: const Icon(Icons.check),
                  label: const Text('Save'),
                ),
              ],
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

/// Text typed into one unsaved set.
class _Draft {
  final weight = TextEditingController();
  final reps = TextEditingController();
  final rightWeight = TextEditingController();
  final rightReps = TextEditingController();

  void dispose() {
    weight.dispose();
    reps.dispose();
    rightWeight.dispose();
    rightReps.dispose();
  }
}