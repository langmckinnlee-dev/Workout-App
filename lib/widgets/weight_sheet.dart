import 'package:material_ui/material_ui.dart';

import '../data/app_store.dart';
import '../models/workout.dart';
import '../theme.dart';
import 'confirm_dialog.dart';
import 'line_chart.dart';

/// Slides up how the user's body weight has changed. [onUpdate] asks for
/// today's weight.
Future<void> showWeightSheet(
        BuildContext context, Future<void> Function() onUpdate) =>
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      constraints: const BoxConstraints(maxWidth: 640),
      builder: (_) => _WeightSheet(onUpdate),
    );

class _WeightSheet extends StatefulWidget {
  const _WeightSheet(this.onUpdate);

  final Future<void> Function() onUpdate;

  @override
  State<_WeightSheet> createState() => _WeightSheetState();
}

class _WeightSheetState extends State<_WeightSheet> {
  /// The picked day, or null for the newest.
  DateTime? _day;

  static String _date(DateTime day) =>
      '${shortDate(day)}${day.year == DateTime.now().year ? '' : ', ${day.year}'}';

  static String _lb(double weight) =>
      '${formatWeight(double.parse(weight.toStringAsFixed(1)))} lb';

  Future<void> _delete(DateTime day, double weight) async {
    final ok = await confirmDelete(
      context,
      title: 'Delete this weight?',
      message: '${_lb(weight)} on ${_date(day)}.',
    );
    if (ok) AppStore.instance.deleteWeight(day);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: AppStore.instance,
        builder: (context, _) {
          final days = AppStore.instance.weightLog.entries.toList()
            ..sort((a, b) => a.key.compareTo(b.key));
          final picked = days.indexWhere((d) => d.key == _day);
          final selected = picked < 0 ? days.length - 1 : picked;
          return ConstrainedBox(
            constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(context).height * 0.88),
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
              children: [
                Text('Body weight',
                    style: Theme.of(context).textTheme.headlineMedium),
                const SizedBox(height: 14),
                if (days.isEmpty)
                  const Text('Nothing here yet.',
                      style: TextStyle(color: kMuted))
                else ...[
                  Text(_lb(days[selected].value),
                      style: const TextStyle(
                          fontSize: 38, fontWeight: FontWeight.w900)),
                  Text('on ${_date(days[selected].key)}',
                      style: const TextStyle(color: kMuted)),
                  if (days.length > 1) ...[
                    const SizedBox(height: 4),
                    Text(_change(days.first, days.last),
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                  ],
                  const SizedBox(height: 14),
                  LineChart(
                    points: [for (final d in days) (d.key, d.value)],
                    selected: selected,
                    onSelect: (i) => setState(() => _day = days[i].key),
                    formatTick: formatWeight,
                    label: 'Body weight over time',
                    describe: (i) =>
                        '${_date(days[i].key)}: ${_lb(days[i].value)}',
                  ),
                ],
                const SizedBox(height: 18),
                FilledButton.icon(
                  onPressed: widget.onUpdate,
                  icon: const Icon(Icons.add),
                  label: const Text("Enter today's weight"),
                ),
                const SizedBox(height: 8),
                for (final d in days.reversed)
                  Row(
                    children: [
                      Expanded(
                        child: Text(_date(d.key),
                            style: const TextStyle(color: kMuted)),
                      ),
                      Text(_lb(d.value),
                          style: const TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w700)),
                      IconButton(
                        icon: const Icon(Icons.close, size: 18, color: kMuted),
                        tooltip: 'Delete weight',
                        onPressed: () => _delete(d.key, d.value),
                      ),
                    ],
                  ),
              ],
            ),
          );
        },
      );

  /// Neutral on purpose: going up is the goal for some and down for others.
  static String _change(
      MapEntry<DateTime, double> first, MapEntry<DateTime, double> last) {
    final change = last.value - first.value;
    return change.abs() < 0.05
        ? 'Same as on ${_date(first.key)}'
        : '${change > 0 ? 'Up' : 'Down'} ${_lb(change.abs())} since '
            '${_date(first.key)}';
  }
}
