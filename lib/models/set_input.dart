import 'package:material_ui/material_ui.dart';

import 'workout.dart';

/// Checkbox plus weight/reps boxes for adding a set to an exercise.
class SetInput extends StatefulWidget {
  const SetInput({super.key, required this.exercise, required this.onAdd});

  final Exercise exercise;

  /// Called with the new set. Add it to the exercise and save here.
  final ValueChanged<SetEntry> onAdd;

  @override
  State<SetInput> createState() => _SetInputState();
}

class _SetInputState extends State<SetInput> {
  final _weight = TextEditingController();
  final _reps = TextEditingController();
  final _rightWeight = TextEditingController();
  final _rightReps = TextEditingController();

  @override
  void dispose() {
    for (final c in [_weight, _reps, _rightWeight, _rightReps]) {
      c.dispose();
    }
    super.dispose();
  }

  void _add() {
    final both = widget.exercise.unilateral;
    final w = double.tryParse(_weight.text);
    final r = int.tryParse(_reps.text);
    final rw = both ? double.tryParse(_rightWeight.text) : null;
    final rr = both ? int.tryParse(_rightReps.text) : null;

    final leftBad = w == null || w < 0 || r == null || r <= 0;
    final rightBad = both && (rw == null || rw < 0 || rr == null || rr <= 0);
    if (leftBad || rightBad) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a weight and reps in every box.')),
      );
      return;
    }

    widget.onAdd(
      SetEntry(weight: w, reps: r, rightWeight: rw, rightReps: rr),
    );
  }

  Widget _row(String side, TextEditingController w, TextEditingController r) {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: w,
            keyboardType:
                const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(labelText: '${side}Weight'),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: TextField(
            controller: r,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(labelText: '${side}Reps'),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final both = widget.exercise.unilateral;
    return Column(
      children: [
        CheckboxListTile(
          title: const Text('Unilateral (log each side)'),
          value: both,
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          // Locked after the first set so one exercise isn't a mix.
          onChanged: widget.exercise.sets.isEmpty
              ? (v) => setState(() => widget.exercise.unilateral = v ?? false)
              : null,
        ),
        _row(both ? 'Left ' : '', _weight, _reps),
        if (both) _row('Right ', _rightWeight, _rightReps),
        const SizedBox(height: 8),
        FilledButton(onPressed: _add, child: const Text('Add set')),
      ],
    );
  }
}
