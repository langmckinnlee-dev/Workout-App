import 'package:material_ui/material_ui.dart';

import '../models/plates.dart';
import '../models/workout.dart';
import '../theme.dart';

/// Slides up which plates to put on the bar, and what to warm up with.
Future<void> showPlatesSheet(BuildContext context, {required double weight}) =>
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      constraints: const BoxConstraints(maxWidth: 640),
      builder: (_) => _PlatesSheet(weight),
    );

class _PlatesSheet extends StatefulWidget {
  const _PlatesSheet(this.weight);

  final double weight;

  @override
  State<_PlatesSheet> createState() => _PlatesSheetState();
}

class _PlatesSheetState extends State<_PlatesSheet> {
  late final _text = TextEditingController(text: formatWeight(widget.weight));
  double _bar = kBars.first;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _add(double change) {
    final weight = (double.tryParse(_text.text) ?? _bar) + change;
    setState(() => _text.text = formatWeight(weight.clamp(_bar, 2000)));
  }

  @override
  Widget build(BuildContext context) {
    final typed = double.tryParse(_text.text.trim());
    final weight =
        typed != null && typed.isFinite && typed <= 2000 ? typed : null;
    return ConstrainedBox(
      constraints:
          BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.88),
      child: ListView(
        shrinkWrap: true,
        padding: EdgeInsets.fromLTRB(
            20, 0, 20, 28 + MediaQuery.viewInsetsOf(context).bottom),
        children: [
          Text('Plates and warm-up',
              style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 16),
          Row(
            children: [
              IconButton.filledTonal(
                icon: const Icon(Icons.remove),
                tooltip: '5 lb less',
                onPressed: () => _add(-5),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _text,
                  textAlign: TextAlign.center,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  style: const TextStyle(
                      fontSize: 24, fontWeight: FontWeight.w800),
                  decoration:
                      const InputDecoration(labelText: 'Total weight (lb)'),
                  onChanged: (_) => setState(() {}),
                ),
              ),
              const SizedBox(width: 10),
              IconButton.filledTonal(
                icon: const Icon(Icons.add),
                tooltip: '5 lb more',
                onPressed: () => _add(5),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            children: [
              for (final bar in kBars)
                ChoiceChip(
                  label: Text('${formatWeight(bar)} lb bar'),
                  labelStyle: TextStyle(
                      color: bar == _bar ? Colors.black : Colors.white,
                      fontWeight: FontWeight.w600),
                  showCheckmark: false,
                  selected: bar == _bar,
                  onSelected: (_) => setState(() => _bar = bar),
                ),
            ],
          ),
          const SizedBox(height: 18),
          if (weight == null || weight < _bar)
            Text('Enter at least ${formatWeight(_bar)} lb, the weight of the bar.',
                style: const TextStyle(color: kMuted))
          else
            ..._answer(context, weight),
        ],
      ),
    );
  }

  List<Widget> _answer(BuildContext context, double weight) {
    final (:perSide, :loaded) = platesFor(weight, _bar);
    final warmUps = warmUpSets(weight, _bar);
    return [
      _Bar(perSide),
      const SizedBox(height: 12),
      Text(
        perSide.isEmpty
            ? 'Just the bar'
            : 'Each side: ${platesText(perSide)}',
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
      ),
      if (loaded != weight)
        Text(
          'That is ${formatWeight(loaded)} lb, the closest without going over.',
          textAlign: TextAlign.center,
          style: const TextStyle(color: kOrange),
        ),
      if (warmUps.isNotEmpty) ...[
        const SizedBox(height: 26),
        Text('Warm up first', style: Theme.of(context).textTheme.titleLarge),
        const Text('A suggestion. These sets are not logged.',
            style: TextStyle(color: kMuted)),
        for (final s in warmUps)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Row(
              children: [
                Expanded(
                  child: Text('${formatWeight(s.weight)} lb × ${s.reps}',
                      style: const TextStyle(
                          fontSize: 17, fontWeight: FontWeight.w700)),
                ),
                Expanded(
                  child: Text(platesText(platesFor(s.weight, _bar).perSide),
                      textAlign: TextAlign.end,
                      style: const TextStyle(color: kMuted)),
                ),
              ],
            ),
          ),
      ],
    ];
  }
}

/// One end of the bar with its plates, the biggest one on the inside.
class _Bar extends StatelessWidget {
  const _Bar(this.perSide);

  final List<double> perSide;

  static (double, Color) _look(double plate) => switch (plate) {
        45 => (110, const Color(0xFF3987E5)),
        35 => (94, const Color(0xFFECCD48)),
        25 => (78, const Color(0xFF4EB86B)),
        10 => (60, const Color(0xFFF5F5F5)),
        5 => (48, const Color(0xFFFF7D18)),
        _ => (38, const Color(0xFFE382CD)),
      };

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: SizedBox(
          height: 114,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              children: [
                Container(width: 60, height: 10, color: kMuted),
                Container(width: 8, height: 26, color: kMuted),
                for (final plate in perSide)
                  Container(
                    width: 30,
                    height: _look(plate).$1,
                    margin: const EdgeInsets.only(left: 2),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: _look(plate).$2,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      formatWeight(plate),
                      style: TextStyle(
                          color: textOn(_look(plate).$2),
                          fontSize: 13,
                          fontWeight: FontWeight.w800),
                    ),
                  ),
                Container(width: 40, height: 16, color: kMuted),
              ],
            ),
          ),
        ),
      );
}
