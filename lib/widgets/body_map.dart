import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../models/muscle_group.dart';
import '../theme.dart';
import 'body_parts.dart';
import 'body_shapes.dart';

/// Muscles without any color.
const kPlainMuscle = Color(0xFF364452);

/// Colors along a scale from 0 to 1.
class ColorRamp {
  const ColorRamp(this.stops);

  final List<(double, Color)> stops;

  Color at(double t) {
    for (var i = 1; i < stops.length; i++) {
      final (t0, c0) = stops[i - 1];
      final (t1, c1) = stops[i];
      if (t <= t1) return Color.lerp(c0, c1, (t - t0) / (t1 - t0))!;
    }
    return stops.last.$2;
  }

  LinearGradient get gradient => LinearGradient(
        colors: [for (final (_, color) in stops) color],
        stops: [for (final (stop, _) in stops) stop],
      );
}

/// How much a muscle was trained: gray is a little, yellow is medium and red is
/// the most. The gray is lighter than [kPlainMuscle], so a muscle with only a
/// few sets still looks different from one with none.
const kHeat = ColorRamp([
  (0.00, Color(0xFF7F8B98)),
  (0.50, Color(0xFFFFD43B)),
  (1.00, Color(0xFFE5302B)),
]);

/// How rested a muscle is: red is tired, green is ready.
const kRest = ColorRamp([
  (0.00, Color(0xFFE5302B)),
  (0.45, Color(0xFFFFB02E)),
  (0.80, Color(0xFF5FA653)),
  (1.00, Color(0xFF2F9E5B)),
]);

/// The front and back of the body, with each muscle in the color from
/// [colorOf] (null leaves it plain).
class BodyMap extends StatelessWidget {
  const BodyMap({
    super.key,
    required this.colorOf,
    required this.describe,
    this.glows,
    this.selected,
    this.onTap,
    this.maxWidth = 460,
  });

  final Color? Function(MuscleGroup) colorOf;

  /// Says in words what the colors show, given the muscles on one side. For
  /// people who can't see the picture.
  final String Function(Iterable<MuscleGroup>) describe;

  /// Which muscles get a soft glow around them.
  final bool Function(MuscleGroup)? glows;
  final MuscleGroup? selected;
  final ValueChanged<MuscleGroup>? onTap;
  final double maxWidth;

  @override
  Widget build(BuildContext context) => Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: Row(
            children: [
              Expanded(child: _side('Front', front: true)),
              const SizedBox(width: 8),
              Expanded(child: _side('Back', front: false)),
            ],
          ),
        ),
      );

  Widget _side(String label, {required bool front}) {
    final shapes = BodyShapes.of(front: front);
    return Column(
      children: [
        AspectRatio(
          aspectRatio: kBodySize.aspectRatio,
          child: Semantics(
            image: true,
            label: '$label of the body. ${describe(shapes.muscles.keys)}',
            child: LayoutBuilder(builder: (context, box) {
              final scale = box.maxWidth / kBodySize.width;
              return GestureDetector(
                // Every muscle is also a button in the list below the picture.
                excludeFromSemantics: true,
                behavior: HitTestBehavior.opaque,
                onTapUp: onTap == null
                    ? null
                    : (tap) {
                        final muscle = shapes.hitTest(
                            tap.localPosition / scale,
                            reach: 12 / scale);
                        if (muscle != null) onTap!(muscle);
                      },
                child: CustomPaint(
                  painter: _BodyPainter(
                    front,
                    {for (final m in shapes.muscles.keys) m: colorOf(m)},
                    {
                      for (final m in shapes.muscles.keys)
                        if (glows?.call(m) ?? false) m,
                    },
                    selected,
                  ),
                  child: const SizedBox.expand(),
                ),
              );
            }),
          ),
        ),
        const SizedBox(height: 6),
        Text(label, style: const TextStyle(color: kMuted, fontSize: 13)),
      ],
    );
  }
}

/// How big the parts are in the picture, compared to [kBodySize]. The glows are
/// blurry anyway.
const kPartScale = 0.8;
const kGlowScale = 0.25;

/// The body without any muscles.
void paintPlainBody(Canvas canvas, BodyShapes shapes) {
  canvas.drawPath(shapes.outline, Paint()..color = const Color(0xFF232D38));
  final other = Paint()..color = const Color(0xFF2B3642);
  for (final path in shapes.other) {
    canvas.drawPath(path, other);
  }
}

/// All parts of the body, see tool/draw_body.dart.
const kBodyPicture = 'assets/body.webp';

/// Puts the body together from the parts in a picture, each in its own color.
/// Drawing all shapes and glows on the phone made scrolling slow.
class _BodyPainter extends CustomPainter {
  _BodyPainter(this.front, this.colors, this.glowing, this.selected)
      : super(repaint: _picture);

  final bool front;
  final Map<MuscleGroup, Color?> colors;
  final Set<MuscleGroup> glowing;
  final MuscleGroup? selected;

  static final _picture = _loadPicture();

  static ValueNotifier<ui.Image?> _loadPicture() {
    final picture = ValueNotifier<ui.Image?>(null);
    const AssetImage(kBodyPicture).resolve(ImageConfiguration.empty)
        .addListener(ImageStreamListener(
          (info, _) => picture.value = info.image,
          onError: (_, _) {}, // then the shapes are used
        ));
    return picture;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / kBodySize.width;
    if (_picture.value case final picture?) {
      _paintParts(canvas, picture, scale);
      canvas.scale(scale);
    } else {
      canvas.scale(scale);
      _paintShapes(canvas);
    }
    if (selected == null) return;
    final outline = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..strokeJoin = StrokeJoin.round
      ..color = Colors.white;
    for (final path
        in BodyShapes.of(front: front).muscles[selected] ?? const <Path>[]) {
      canvas.drawPath(path, outline);
    }
  }

  void _paintParts(Canvas canvas, ui.Image picture, double scale) {
    final places = <RSTransform>[];
    final parts = <Rect>[];
    final tints = <Color>[];
    for (final (muscle, left, top, width, height, x, y, glow)
        in front ? kFrontParts : kBackParts) {
      if (glow && !glowing.contains(muscle)) continue;
      places.add(RSTransform(
          scale / (glow ? kGlowScale : kPartScale), 0, x * scale, y * scale));
      parts.add(Rect.fromLTWH(left, top, width, height));
      tints.add(muscle == null
          ? Colors.white
          : glow
              ? colors[muscle]!.withValues(alpha: 0.45)
              : colors[muscle] ?? kPlainMuscle);
    }
    canvas.drawAtlas(picture, places, parts, tints, BlendMode.modulate, null,
        Paint()..filterQuality = FilterQuality.medium);
  }

  /// The same, until the picture has loaded.
  void _paintShapes(Canvas canvas) {
    final shapes = BodyShapes.of(front: front);
    paintPlainBody(canvas, shapes);
    shapes.muscles.forEach((m, paths) {
      final fill = Paint()..color = colors[m] ?? kPlainMuscle;
      for (final path in paths) {
        canvas.drawPath(path, fill);
      }
    });
  }

  @override
  bool shouldRepaint(_BodyPainter old) =>
      front != old.front ||
      selected != old.selected ||
      !mapEquals(colors, old.colors) ||
      !setEquals(glowing, old.glowing);
}

/// A color scale with a label at each of [ticks] (0 to 1).
class RampLegend extends StatelessWidget {
  const RampLegend(this.ramp, {super.key, required this.ticks});

  final ColorRamp ramp;
  final List<(double, String)> ticks;

  @override
  Widget build(BuildContext context) => Column(
        children: [
          Container(
            height: 10,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(5),
              gradient: ramp.gradient,
            ),
          ),
          const SizedBox(height: 5),
          SizedBox(
            height: 18,
            child: Stack(
              children: [
                for (final (at, label) in ticks)
                  Align(
                    alignment: Alignment(at * 2 - 1, 0),
                    child: Text(label,
                        style: const TextStyle(color: kMuted, fontSize: 12)),
                  ),
              ],
            ),
          ),
        ],
      );
}
