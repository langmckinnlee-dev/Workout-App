import 'package:material_ui/material_ui.dart';

import '../models/muscle.dart';
import '../theme.dart';
import 'body_shapes.dart';

const _kUntrained = Color(0xFF2B2B2B);

/// Colour for a muscle: grey (not worked) -> slight green -> orange -> red (worked the most).
Color heatColor(double t) {
  if (t <= 0) return _kUntrained;
  const stops = <(double, Color)>[
    (0.00, Color(0xFF3A3A3A)), // barely worked: gray
    (0.25, Color(0xFF5E8F72)), // light work: slightly green
    (0.55, Color(0xFFFF9800)), // medium: orange
    (1.00, Color(0xFFE53935)), // most worked: red
  ];
  t = t.clamp(0.0, 1.0);
  for (var i = 1; i < stops.length; i++) {
    if (t <= stops[i].$1) {
      final (t0, c0) = stops[i - 1];
      final (t1, c1) = stops[i];
      return Color.lerp(c0, c1, (t - t0) / (t1 - t0))!;
    }
  }
  return stops.last.$2;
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
/// Tap a muscle (or a chip) to see its numbers.
class MuscleDiagram extends StatefulWidget {
  const MuscleDiagram({super.key, required this.stats});

  final MuscleStats stats;

  @override
  State<MuscleDiagram> createState() => _MuscleDiagramState();
}

class _MuscleDiagramState extends State<MuscleDiagram> {
  MuscleGroup? _selected;

  void _select(MuscleGroup? m) {
    setState(() => _selected = (m == _selected) ? null : m);
  }

  @override
  Widget build(BuildContext context) {
    final stats = widget.stats;
    // Worked muscles, most primary sets first, then most secondary sets.
    final worked = [
      for (final m in MuscleGroup.values)
        if (stats.isWorked(m)) m,
    ]..sort((a, b) {
        final byPrimary = stats.primaryFor(b).compareTo(stats.primaryFor(a));
        if (byPrimary != 0) return byPrimary;
        return stats.secondaryFor(b).compareTo(stats.secondaryFor(a));
      });
    final selected = _selected;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: _BodyView(
                  front: true,
                  stats: stats,
                  selected: selected,
                  onSelect: _select),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _BodyView(
                  front: false,
                  stats: stats,
                  selected: selected,
                  onSelect: _select),
            ),
          ],
        ),
        const SizedBox(height: 4),
        const Row(
          children: [
            Expanded(
              child: Center(
                child: Text('Front', style: TextStyle(color: Colors.white54)),
              ),
            ),
            SizedBox(width: 12),
            Expanded(
              child: Center(
                child: Text('Back', style: TextStyle(color: Colors.white54)),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        const _Legend(),
        const SizedBox(height: 12),
        Text(
          selected == null
              ? 'Tap a muscle for details'
              : '${selected.label}: ${_setSummary(stats, selected)}',
          textAlign: TextAlign.center,
          style: TextStyle(color: selected == null ? Colors.white54 : kGreen),
        ),
        const SizedBox(height: 8),
        if (worked.isEmpty)
          const Text(
            'No sets logged in this period yet. Log a workout and the muscles you trained will light up.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white54),
          )
        else
          Wrap(
            spacing: 8,
            runSpacing: 4,
            alignment: WrapAlignment.center,
            children: [
              for (final m in worked)
                ChoiceChip(
                  label: Text('${m.label} · ${_setSummary(stats, m)}'),
                  selected: m == selected,
                  selectedColor: kBlue,
                  labelStyle: TextStyle(
                    color: m == selected ? Colors.black : Colors.white,
                  ),
                  onSelected: (_) => _select(m),
                ),
            ],
          ),
        if (worked.isNotEmpty) ...[
          const SizedBox(height: 8),
          const Text(
            'Primary = main muscle targeted · Secondary = helping muscle',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white38, fontSize: 12),
          ),
        ],
        if (stats.unmapped.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(
            'Not counted (muscle unknown): ${stats.unmapped.join(', ')}',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white38, fontSize: 12),
          ),
        ],
      ],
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

    final bodyPaint = Paint()..color = const Color(0xFF1C1C1C);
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
            gradient: const LinearGradient(
              colors: [
                Color(0xFF3A3A3A),
                Color(0xFF5E8F72),
                Color(0xFFFF9800),
                Color(0xFFE53935),
              ],
              stops: [0.0, 0.25, 0.55, 1.0],
            ),
          ),
        ),
        const SizedBox(height: 4),
        const Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Lightly worked',
                style: TextStyle(color: Colors.white54, fontSize: 12)),
            Text('Heavily worked',
                style: TextStyle(color: Colors.white54, fontSize: 12)),
          ],
        ),
      ],
    );
  }
}