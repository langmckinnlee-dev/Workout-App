import 'package:material_ui/material_ui.dart';

import '../data/set_drafts.dart';
import '../models/workout.dart';
import '../theme.dart';

typedef SetNumbers = ({
  double weight,
  int reps,
  double? rightWeight,
  int? rightReps,
});

/// The numbers typed in [draft], or null if a box isn't filled in properly.
SetNumbers? readSet(SetDraft draft,
    {required bool bodyweight, required bool bothSides}) {
  final missed = draft.outcome == SetOutcome.missed;

  double? weightIn(TextEditingController c) {
    final text = c.text.trim();
    if (bodyweight && text.isEmpty) return 0; // nothing added
    final w = double.tryParse(text);
    return w == null || !w.isFinite || w < 0 ? null : w;
  }

  int? repsIn(TextEditingController c) {
    final text = c.text.trim();
    if (missed && text.isEmpty) return 0; // no rep went up
    final r = int.tryParse(text);
    return r == null || r < (missed ? 0 : 1) ? null : r;
  }

  final weight = weightIn(draft.weight);
  final reps = repsIn(draft.reps);
  final rightWeight = bothSides ? weightIn(draft.rightWeight) : null;
  final rightReps = bothSides ? repsIn(draft.rightReps) : null;
  if (weight == null || reps == null) return null;
  if (bothSides && (rightWeight == null || rightReps == null)) return null;
  return (
    weight: weight,
    reps: reps,
    rightWeight: rightWeight,
    rightReps: rightReps,
  );
}

/// The weight and reps boxes of one set, with a line for each side if
/// [bothSides]. The first tap selects what is there, so typing replaces it.
class SetFields extends StatelessWidget {
  const SetFields({
    super.key,
    required this.draft,
    required this.bodyweight,
    required this.bothSides,
    required this.onChanged,
    this.suggested = true,
  });

  final SetDraft draft;

  /// Shows numbers in gray until the user changes something, because they are
  /// only a suggestion.
  final bool suggested;
  final bool bodyweight;
  final bool bothSides;

  /// Called after the user types something.
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _line(bothSides ? 'Left' : null, draft.weight, draft.reps),
          if (bothSides)
            _line('Right', draft.rightWeight, draft.rightReps),
        ],
      );

  Widget _line(String? side, TextEditingController weight,
          TextEditingController reps) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            if (side != null) SideName(side),
            _box(weight, bodyweight ? '+ lb' : 'lb', decimal: true),
            const SizedBox(width: 8),
            _box(reps, 'reps', decimal: false),
          ],
        ),
      );

  Widget _box(TextEditingController c, String label, {required bool decimal}) =>
      Expanded(
        child: TextField(
          controller: c,
          keyboardType: TextInputType.numberWithOptions(decimal: decimal),
          style: TextStyle(
            color: draft.touched || !suggested ? Colors.white : kMuted,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
          decoration: InputDecoration(isDense: true, labelText: label),
          onTap: () {
            if (draft.touched) return;
            c.selection =
                TextSelection(baseOffset: 0, extentOffset: c.text.length);
          },
          onChanged: (_) {
            draft.touched = true;
            onChanged();
          },
        ),
      );
}

/// "Left" or "Right" in front of one side's numbers.
class SideName extends StatelessWidget {
  const SideName(this.name, {super.key});

  final String name;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 46,
        child: Text(name, style: const TextStyle(color: kMuted)),
      );
}

/// Asks for new numbers for a saved [set]. Null if the user cancels.
Future<SetNumbers?> showEditSetDialog(
  BuildContext context, {
  required String title,
  required SetEntry set,
  required bool bodyweight,
}) =>
    showDialog<SetNumbers>(
      context: context,
      builder: (_) => _EditSetDialog(title, set, bodyweight),
    );

class _EditSetDialog extends StatefulWidget {
  const _EditSetDialog(this.title, this.set, this.bodyweight);

  final String title;
  final SetEntry set;
  final bool bodyweight;

  @override
  State<_EditSetDialog> createState() => _EditSetDialogState();
}

class _EditSetDialogState extends State<_EditSetDialog> {
  late final _draft = SetDraft()
    ..suggest(widget.set, bodyweight: widget.bodyweight)
    ..outcome = widget.set.outcome;

  @override
  void dispose() {
    _draft.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final numbers = readSet(_draft,
        bodyweight: widget.bodyweight, bothSides: widget.set.isUnilateral);
    return AlertDialog(
      title: Text(widget.title),
      scrollable: true,
      content: SetFields(
        draft: _draft,
        suggested: false,
        bodyweight: widget.bodyweight,
        bothSides: widget.set.isUnilateral,
        onChanged: () => setState(() {}),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed:
              numbers == null ? null : () => Navigator.pop(context, numbers),
          child: const Text('Save'),
        ),
      ],
    );
  }
}
