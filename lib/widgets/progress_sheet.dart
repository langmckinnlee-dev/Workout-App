import 'package:material_ui/material_ui.dart';

import '../models/history.dart';
import '../models/progress.dart';
import '../models/workout.dart';
import '../theme.dart';
import 'line_chart.dart';

/// Slides up a chart of how [exercise] has gone, and every time it was done.
/// [sessions] is oldest first and can't be empty.
Future<void> showProgressSheet(
        BuildContext context, Exercise exercise, List<Session> sessions) =>
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      constraints: const BoxConstraints(maxWidth: 640),
      builder: (_) => _ProgressSheet(exercise, sessions),
    );

class _ProgressSheet extends StatefulWidget {
  const _ProgressSheet(this.exercise, this.sessions);

  final Exercise exercise;
  final List<Session> sessions;

  @override
  State<_ProgressSheet> createState() => _ProgressSheetState();
}

class _ProgressSheetState extends State<_ProgressSheet> {
  late final _metrics = metricsFor(widget.exercise, widget.sessions);
  late ProgressMetric _metric = _metrics.first;
  late int _selected = widget.sessions.length - 1;

  static String _date(DateTime day) =>
      '${shortDate(day)}${day.year == DateTime.now().year ? '' : ', ${day.year}'}';

  double _value(int i) =>
      _metric.valueOf(widget.exercise, widget.sessions[i].sets);

  String _format(double value) => _metric.format(widget.exercise, value);

  /// Today's workout may not be over yet, so its numbers can still go up.
  late final _endsToday =
      dayKey(widget.sessions.last.day) == dayKey(DateTime.now());

  bool _isToday(int i) => _endsToday && i == widget.sessions.length - 1;

  @override
  Widget build(BuildContext context) {
    final sessions = widget.sessions;
    final exercise = widget.exercise;
    final when = _isToday(_selected)
        ? 'so far today'
        : 'on ${_date(sessions[_selected].day)}';
    return ConstrainedBox(
      constraints:
          BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.88),
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
        children: [
          Text(exercise.name,
              style: Theme.of(context).textTheme.headlineMedium),
          if (exercise.equipmentName case final equipment?)
            Text(equipment, style: const TextStyle(color: kMuted)),
          const SizedBox(height: 16),
          if (_metrics.length > 1) ...[
            SegmentedButton<ProgressMetric>(
              showSelectedIcon: false,
              segments: [
                for (final m in _metrics)
                  ButtonSegment(
                    value: m,
                    label: FittedBox(
                        fit: BoxFit.scaleDown, child: Text(m.label)),
                  ),
              ],
              selected: {_metric},
              onSelectionChanged: (s) => setState(() => _metric = s.single),
            ),
            const SizedBox(height: 18),
          ],
          Text(_format(_value(_selected)),
              style:
                  const TextStyle(fontSize: 38, fontWeight: FontWeight.w900)),
          Text('${_metric.label} $when',
              style: const TextStyle(color: kMuted)),
          if (_metric == ProgressMetric.oneRep)
            const Text(
                'About what you could lift once, going by your best set of 12 '
                'reps or fewer. Only an estimate.',
                style: TextStyle(color: kMuted, fontSize: 13)),
          const SizedBox(height: 6),
          _change(),
          const SizedBox(height: 14),
          LineChart(
            points: [
              for (var i = 0; i < sessions.length; i++)
                (sessions[i].day, _value(i)),
            ],
            selected: _selected,
            onSelect: (i) {
              if (i != _selected) setState(() => _selected = i);
            },
            lastIsUnfinished: _endsToday,
            formatTick: _metric.formatTick,
            label: '${_metric.label} over time',
            describe: (i) =>
                '${_date(sessions[i].day)}: ${_format(_value(i))}',
          ),
          const SizedBox(height: 24),
          Text('Every time you did it',
              style: Theme.of(context).textTheme.titleMedium),
          for (final s in sessions.reversed)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_date(s.day),
                      style: const TextStyle(color: kMuted, fontSize: 13)),
                  Text(setsText(exercise, s.sets),
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w600)),
                ],
              ),
            ),
        ],
      ),
    );
  }

  /// How the newest session compares with the first one. Today only counts if
  /// it's already ahead, or halfway through a workout it would look like a drop.
  Widget _change() {
    if (widget.sessions.length == 1) {
      return const Text('Log it on another day to see your progress as a line.');
    }
    var newest = widget.sessions.length - 1;
    if (_endsToday && _value(newest) < _value(newest - 1)) newest--;
    if (newest == 0) return const SizedBox();
    final change = _value(newest) - _value(0);
    final since = _date(widget.sessions.first.day);
    final (icon, color, text) = change.abs() < 0.005
        ? (Icons.trending_flat, kMuted, 'Same now as on $since')
        : change > 0
            ? (Icons.trending_up, kGreen, 'Up ${_format(change)} since $since')
            : (
                Icons.trending_down,
                kOrange,
                'Down ${_format(-change)} since $since'
              );
    return Row(
      children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(width: 8),
        Expanded(
          child: Text(text,
              style: const TextStyle(fontWeight: FontWeight.w600)),
        ),
      ],
    );
  }
}
