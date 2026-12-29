import 'package:material_ui/material_ui.dart';

import '../models/cardio_effort.dart';
import '../models/workout.dart';
import '../theme.dart';

typedef CardioEntry = ({int seconds, double? meters, DistanceUnit unit});

/// Asks how long and how far [exercise] was. With [seconds], the time is
/// already known and only the distance is asked. Null if the user cancels.
Future<CardioEntry?> showCardioDialog(
  BuildContext context,
  Exercise exercise, {
  int? seconds,
  double? meters,
}) =>
    showDialog<CardioEntry>(
      context: context,
      builder: (_) => _CardioDialog(exercise, seconds, meters),
    );

class _CardioDialog extends StatefulWidget {
  const _CardioDialog(this.exercise, this.seconds, this.meters);

  final Exercise exercise;
  final int? seconds;
  final double? meters;

  @override
  State<_CardioDialog> createState() => _CardioDialogState();
}

class _CardioDialogState extends State<_CardioDialog> {
  late DistanceUnit _unit = distanceUnitOf(widget.exercise);
  late final _distance = TextEditingController(
      text: widget.meters == null ? '' : distanceNumber(widget.meters!, _unit));
  final _minutes = TextEditingController();

  @override
  void dispose() {
    _distance.dispose();
    _minutes.dispose();
    super.dispose();
  }

  /// Null if it isn't filled in properly.
  int? get _seconds {
    if (widget.seconds != null) return widget.seconds;
    final minutes = double.tryParse(_minutes.text.trim());
    if (minutes == null || minutes * 60 < 1 || minutes > 24 * 60) return null;
    return (minutes * 60).round();
  }

  double? get _meters {
    final typed = double.tryParse(_distance.text.trim());
    if (typed == null || typed <= 0) return null;
    final meters = typed * _unit.inMeters;
    return meters <= 1000 * 1000 ? meters : null;
  }

  bool get _valid {
    if (_seconds == null) return false;
    if (_meters != null) return true;
    // Empty is fine, unless there would be nothing to save.
    return _distance.text.trim().isEmpty &&
        (widget.seconds == null || widget.meters != null);
  }

  void _save() => Navigator.pop(
      context, (seconds: _seconds!, meters: _meters, unit: _unit));

  @override
  Widget build(BuildContext context) {
    final seconds = _seconds;
    final meters = _meters;
    final askTime = widget.seconds == null;
    const numbers = TextInputType.numberWithOptions(decimal: true);
    void changed(String _) => setState(() {});
    void submitted(String _) => _valid ? _save() : null;

    return AlertDialog(
      title: Text(askTime ? 'Add time' : 'How far did you go?'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (askTime) ...[
              TextField(
                controller: _minutes,
                autofocus: true,
                keyboardType: numbers,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(labelText: 'Minutes'),
                onChanged: changed,
              ),
              const SizedBox(height: 14),
            ] else ...[
              Text('${widget.exercise.name}, ${formatSeconds(seconds!)}',
                  style: const TextStyle(color: kMuted)),
              const SizedBox(height: 14),
            ],
            TextField(
              controller: _distance,
              autofocus: !askTime,
              keyboardType: numbers,
              decoration: InputDecoration(
                labelText: askTime ? 'Distance (optional)' : 'Distance',
                suffixText: _unit.label,
              ),
              onChanged: changed,
              onSubmitted: submitted,
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              children: [
                for (final unit in DistanceUnit.values)
                  ChoiceChip(
                    label: Text(unit.label),
                    labelStyle: TextStyle(
                      color: unit == _unit ? Colors.black : Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                    selectedColor: kBlue,
                    showCheckmark: false,
                    selected: unit == _unit,
                    onSelected: (_) => setState(() => _unit = unit),
                  ),
              ],
            ),
            // Keeps its space, so the buttons don't jump while typing.
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                seconds == null || meters == null
                    ? ''
                    : speedText(cardioKind(widget.exercise.name), meters,
                        seconds, _unit),
                style:
                    const TextStyle(color: kBlue, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(askTime || widget.meters != null ? 'Cancel' : 'Skip'),
        ),
        FilledButton(
          onPressed: _valid ? _save : null,
          child: Text(askTime ? 'Add' : 'Save'),
        ),
      ],
    );
  }
}
