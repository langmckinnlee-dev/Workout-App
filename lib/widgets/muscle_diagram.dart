import 'package:material_ui/material_ui.dart';

import '../models/muscle.dart';
import '../theme.dart';
import 'body_shapes.dart';

const _kUntrained = Color(0xFF2C3743);

/// The heatmap colours and how hard a muscle was worked (0 to 1) for each.
const _heat = <(double, Color)>[
  (0.00, Color(0xFF3F4C58)), // barely worked: gray
  (0.25, Color(0xFF4FA57A)), // light work: slightly green
  (0.55, Color(0xFFFFA726)), // medium: orange
  (1.00, Color(0xFFF0483E)), // most worked: red
];

/// Colour for a muscle: grey (not worked) -> slight green -> orange -> red (worked the most).
Color heatColor(double t) {
  if (t <= 0) return _kUntrained;
  t = t.clamp(0.0, 1.0);
  for (var i = 1; i < _heat.length; i++) {
    if (t <= _heat[i].$1) {
      final (t0, c0) = _heat[i - 1];
      final (t1, c1) = _heat[i];
      return Color.lerp(c0, c1, (t - t0) / (t1 - t0))!;
    }
  }
  return _heat.last.$2;
}

/// e.g. "3 primary · 1 secondary" (parts with zero sets are left out).
String _setSummary(MuscleStats stats, MuscleGroup m) {
  final parts = <String>[
    if (stats.primaryFor(m) > 0) '${stats.primaryFor(m)} primary',
    if (stats.secondaryFor(m) > 0) '${stats.secondaryFor(m)} secondary',
  ];
  return parts.isEmpty ? 'not worked' : parts.join(' · ');
}

/// Front and back body views, coloured by how hard each muscle was worked.
/// Tap a muscle to see its numbers, or read them all in the list below.
class MuscleDiagram extends StatefulWidget {
  const MuscleDiagram({super.key, required this.stats});

  final MuscleStats stats;

  @override
  State<MuscleDiagram> createState() => _MuscleDiagramState();
}

class _MuscleDiagramState extends State<MuscleDiagram> {
  static const _shortList = 5;

  MuscleGroup? _selected;
  bool _showAll = false;

  void _select(MuscleGroup? m) {
    setState(() => _selected = (m == _selected) ? null : m);
  }

  @override
  Widget build(BuildContext context) {
    final stats = widget.stats;
    // Worked muscles, hardest worked first.
    final worked = [
      for (final m in MuscleGroup.values)
        if (stats.isWorked(m)) m,
    ]..sort((a, b) => stats.intensity(b).compareTo(stats.intensity(a)));
    final shown = _showAll ? worked : worked.take(_shortList);
    final selected = _selected;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 380),
            child: Row(
              children: [
                Expanded(child: _body('Front', front: true)),
                const SizedBox(width: 12),
                Expanded(child: _body('Back', front: false)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        const _Legend(),
        const SizedBox(height: 12),
        Text(
          selected == null
              ? 'Tap a muscle for details'
              : '${selected.label}: ${_setSummary(stats, selected)}',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: selected == null ? kMuted : Colors.white,
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 12),
        if (worked.isEmpty)
          const Text(
            'No sets logged in this period yet. Log a workout and the muscles you trained will light up.',
            textAlign: TextAlign.center,
            style: TextStyle(color: kMuted),
          )
        else ...[
          for (final m in shown) _muscleRow(m, isSelected: m == selected),
          if (worked.length > _shortList)
            TextButton(
              onPressed: () => setState(() => _showAll = !_showAll),
              child: Text(
                  _showAll ? 'Show less' : 'Show all ${worked.length} muscles'),
            ),
          const SizedBox(height: 4),
          const Text(
            'Sets where the muscle was the main target (primary) or helped '
            '(secondary)',
            textAlign: TextAlign.center,
            style: TextStyle(color: kMuted, fontSize: 13),
          ),
        ],
        if (stats.unmapped.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(
            'Not counted (muscle unknown): ${stats.unmapped.join(', ')}',
            textAlign: TextAlign.center,
            style: const TextStyle(color: kMuted, fontSize: 13),
          ),
        ],
      ],
    );
  }

  Widget _body(String label, {required bool front}) => Column(
        children: [
          _BodyView(
            front: front,
            stats: widget.stats,
            selected: _selected,
            onSelect: _select,
          ),
          const SizedBox(height: 4),
          Text(label, style: const TextStyle(color: kMuted)),
        ],
      );

  /// The muscle's name and sets, over a bar for how hard it was worked.
  Widget _muscleRow(MuscleGroup m, {required bool isSelected}) {
    final level = widget.stats.intensity(m);
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => _select(m),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: isSelected ? kSurfaceHigh : null,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(m.label,
                      style: const TextStyle(
                          fontSize: 15, fontWeight: FontWeight.w700)),
                ),
                Text(_setSummary(widget.stats, m),
                    style: const TextStyle(color: kMuted, fontSize: 13)),
              ],
            ),
            const SizedBox(height: 7),
            LinearProgressIndicator(
              value: level,
              minHeight: 8,
              borderRadius: BorderRadius.circular(4),
              color: heatColor(level),
              backgroundColor: isSelected ? kLine : kSurfaceHigh,
            ),
          ],
        ),
      ),
    );
  }
}

class _BodyView extends StatelessWidget {
  const _BodyView({
    required this.front,
    required this.stats,
    required this.selected,
    required this.onSelect,
  });

  final bool front;
  final MuscleStats stats;
  final MuscleGroup? selected;
  final ValueChanged<MuscleGroup?> onSelect;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: kBodyW / kBodyH,
      child: LayoutBuilder(
        builder: (context, c) {
          final scale = c.maxWidth / kBodyW;
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            // Convert the tap from screen pixels into the 200 x 420 drawing space.
            onTapDown: (d) =>
                onSelect(BodyShapes.hitTest(front, d.localPosition / scale)),
            child: CustomPaint(
              size: Size(c.maxWidth, c.maxHeight),
              painter: _BodyPainter(
                  front: front, stats: stats, selected: selected),
            ),
          );
        },
      ),
    );
  }
}

class _BodyPainter extends CustomPainter {
  _BodyPainter({
    required this.front,
    required this.stats,
    required this.selected,
  });

  final bool front;
  final MuscleStats stats;
  final MuscleGroup? selected;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / kBodyW);

    final bodyPaint = Paint()..color = const Color(0xFF212A34);
    for (final path in BodyShapes.silhouette) {
      canvas.drawPath(path, bodyPaint);
    }

    for (final entry in BodyShapes.of(front).entries) {
      final isSelected = entry.key == selected;
      final fill = Paint()..color = heatColor(stats.intensity(entry.key));
      final outline = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = isSelected ? 2.0 : 0.8
        ..color = isSelected ? Colors.white : Colors.white24;
      for (final path in entry.value) {
        canvas.drawPath(path, fill);
        canvas.drawPath(path, outline);
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_BodyPainter old) =>
      old.front != front || old.stats != stats || old.selected != selected;
}

class _Legend extends StatelessWidget {
  const _Legend();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          height: 8,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(4),
            gradient: LinearGradient(
              colors: [for (final (_, color) in _heat) color],
              stops: [for (final (stop, _) in _heat) stop],
            ),
          ),
        ),
        const SizedBox(height: 4),
        const Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Lightly worked',
                style: TextStyle(color: kMuted, fontSize: 12)),
            Text('Heavily worked',
                style: TextStyle(color: kMuted, fontSize: 12)),
          ],
        ),
      ],
    );
  }
}