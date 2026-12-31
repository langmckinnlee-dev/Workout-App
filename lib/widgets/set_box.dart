import 'package:material_ui/material_ui.dart';

import '../data/set_drafts.dart';
import '../models/workout.dart';
import '../theme.dart';
import 'set_fields.dart';

// The rows of an exercise card: sets that are saved, sets that aren't yet, and
// the rests between them.

/// A boxed row for one saved set.
class SetBox extends StatelessWidget {
  const SetBox({
    super.key,
    required this.number,
    required this.set,
    required this.exercise,
    required this.color,
    required this.isBest,
    required this.onEdit,
    required this.onDelete,
    required this.onOutcome,
  });

  final int number;
  final SetEntry set;
  final Exercise exercise;

  /// Of the badge with the number.
  final Color color;

  /// Whether it's the personal best.
  final bool isBest;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final ValueChanged<SetOutcome> onOutcome;

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(top: 10),
        padding: const EdgeInsets.fromLTRB(12, 10, 0, 6),
        decoration: BoxDecoration(
          color: kSurfaceHigh,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            _NumberBadge(number, color: color.withValues(alpha: 0.25)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [_numbers(), _result()],
              ),
            ),
            IconButton(
              icon: const Icon(Icons.close, size: 18, color: kMuted),
              tooltip: 'Delete set',
              onPressed: onDelete,
            ),
          ],
        ),
      );

  /// The weight and reps, which can be tapped to change them.
  Widget _numbers() => Row(
        children: [
          Expanded(
            child: Tooltip(
              message: 'Edit set',
              child: InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: onEdit,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      Flexible(
                        child: Column(
                          children: [
                            _line(set.isUnilateral ? 'Left' : '', set.weight,
                                set.amount),
                            if (set.isUnilateral)
                              _line(
                                  'Right', set.rightWeight!, set.rightAmount!),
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
      );

  /// E.g. "135 lb × 8", after the name of the side if there is one.
  Widget _line(String side, double weight, int amount) => Row(
        children: [
          if (side.isNotEmpty) SideName(side),
          Flexible(
            child: Text.rich(
              TextSpan(
                text: exercise.loadText(weight),
                children: [
                  TextSpan(
                      text: exercise.times,
                      style: const TextStyle(color: kMuted)),
                  TextSpan(text: exercise.amountText(amount)),
                ],
              ),
              style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      );

  Widget _result() => Row(
        children: [
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: _OutcomeButton(
                set.outcome,
                onOutcome,
                // A set with no reps can't have been completed.
                missedOnly: !set.hasWork,
              ),
            ),
          ),
          if (isBest)
            const Tooltip(
              message: 'Personal best',
              child: Icon(Icons.emoji_events, color: kOrange, size: 22),
            ),
          if (set.setSeconds != null) ...[
            const SizedBox(width: 8),
            const Icon(Icons.timer_outlined, size: 14, color: kMuted),
            const SizedBox(width: 4),
            Text(
              formatSeconds(set.setSeconds!),
              style: const TextStyle(color: kMuted, fontSize: 13),
            ),
          ],
        ],
      );
}

/// The blank box for one set that hasn't been saved.
class DraftBox extends StatelessWidget {
  const DraftBox({
    super.key,
    required this.number,
    required this.draft,
    required this.exercise,
    required this.isTiming,
    required this.onChanged,
    required this.onRemove,
  });

  final int number;
  final SetDraft draft;
  final Exercise exercise;
  final bool isTiming;

  /// Called after something in [draft] changed.
  final VoidCallback onChanged;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(top: 10),
        padding: const EdgeInsets.fromLTRB(12, 10, 0, 6),
        decoration: BoxDecoration(
          border: Border.all(color: isTiming ? kBlue : kLine, width: 2),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            _NumberBadge(number, color: kLine),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SetFields(
                    draft: draft,
                    bodyweight: exercise.bodyweight,
                    bothSides: exercise.unilateral,
                    hold: exercise.hold,
                    onChanged: onChanged,
                  ),
                  _OutcomeButton(draft.outcome, (outcome) {
                    draft
                      ..outcome = outcome
                      ..touched = true;
                    onChanged();
                  }),
                  if (draft.restSeconds != null)
                    _TimeText('Rest', draft.restSeconds!),
                  if (draft.setSeconds != null)
                    _TimeText('Set', draft.setSeconds!),
                ],
              ),
            ),
            IconButton(
              icon: const Icon(Icons.close, size: 18, color: kMuted),
              tooltip: 'Remove blank set',
              onPressed: onRemove,
            ),
          ],
        ),
      );
}

/// "Rest 1:30" with a line on each side, shown between two sets.
class RestLine extends StatelessWidget {
  const RestLine(this.seconds, {super.key});

  final int seconds;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Row(
          children: [
            const Expanded(child: Divider(height: 1)),
            const SizedBox(width: 10),
            _TimeText('Rest', seconds),
            const SizedBox(width: 10),
            const Expanded(child: Divider(height: 1)),
          ],
        ),
      );
}

class _TimeText extends StatelessWidget {
  const _TimeText(this.label, this.seconds);

  final String label;
  final int seconds;

  @override
  Widget build(BuildContext context) => Text(
        '$label ${formatSeconds(seconds)}',
        style: const TextStyle(color: kMuted, fontSize: 13),
      );
}

class _NumberBadge extends StatelessWidget {
  const _NumberBadge(this.number, {required this.color});

  final int number;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        width: 34,
        height: 34,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(11),
        ),
        child: Text('$number',
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
      );
}

/// Shows how a set ended. Tap it to change that.
class _OutcomeButton extends StatelessWidget {
  const _OutcomeButton(this.value, this.onSelected, {this.missedOnly = false});

  final SetOutcome value;
  final ValueChanged<SetOutcome> onSelected;
  final bool missedOnly;

  @override
  Widget build(BuildContext context) {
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
}
