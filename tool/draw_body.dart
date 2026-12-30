import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter_application_1/models/muscle_group.dart';
import 'package:flutter_application_1/widgets/body_map.dart';
import 'package:flutter_application_1/widgets/body_shapes.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Draws the picture with the parts of the body map, and writes down where each
/// part is in it. Do this again after changing the shapes:
///
///     flutter test tool/draw_body.dart
///
/// Then save build/pictures/body.png as assets/body.webp, with a quality of 90.
void main() => test('draw the body', () async {
      const width = 1040.0, gap = 4.0;
      final parts = <_Part>[];
      final code = StringBuffer('''
// Made by tool/draw_body.dart.
import '../models/muscle_group.dart';

/// Where the parts of the body are in assets/body.webp, in the order to draw
/// them: left, top, width and height, and then where they belong on the body.
/// Without a muscle it is the body itself.
typedef BodyPart = (
  MuscleGroup? muscle,
  double left,
  double top,
  double width,
  double height,
  double x,
  double y,
  bool glow,
);
''');
      final white = Paint()..color = Colors.white;
      for (final front in [true, false]) {
        final shapes = BodyShapes.of(front: front);
        parts.add(_Part(front, null, Offset.zero & kBodySize, false,
            (canvas) => paintPlainBody(canvas, shapes)));
        for (final glow in [true, false]) {
          shapes.muscles.forEach((m, paths) {
            for (final path in paths) {
              final around = path.getBounds().inflate(glow ? 36 : 3);
              parts.add(_Part(
                front,
                m,
                Rect.fromLTRB(around.left.floorToDouble(),
                    around.top.floorToDouble(), around.right, around.bottom),
                glow,
                (canvas) => canvas.drawPath(
                    path,
                    glow
                        ? (Paint()
                          ..color = Colors.white
                          ..maskFilter =
                              const MaskFilter.blur(BlurStyle.normal, 12))
                        : white),
              ));
            }
          });
        }
      }

      // The highest ones first, so that little space is wasted.
      var x = 0.0, y = 0.0, high = 0.0;
      for (final part in [...parts]
        ..sort((a, b) => b.size.height.compareTo(a.size.height))) {
        if (x + part.size.width > width) {
          x = 0;
          y += high + gap;
          high = 0;
        }
        part.at = Offset(x, y);
        x += part.size.width + gap;
        high = math.max(high, part.size.height);
      }
      for (final front in [true, false]) {
        code.writeln('\nconst k${front ? 'Front' : 'Back'}Parts = <BodyPart>[');
        for (final p in parts.where((p) => p.front == front)) {
          code.writeln('  (${p.muscle == null ? null : 'MuscleGroup.${p.muscle!.name}'}, '
              '${[p.at.dx, p.at.dy, p.size.width, p.size.height].map((n) => n.toInt()).join(', ')}, '
              '${p.area.left.toInt()}, ${p.area.top.toInt()}, ${p.glow}),');
        }
        code.writeln('];');
      }

      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      for (final part in parts) {
        canvas
          ..save()
          ..clipRect(part.at & part.size)
          ..translate(part.at.dx, part.at.dy)
          ..scale(part.scale)
          ..translate(-part.area.left, -part.area.top);
        part.draw(canvas);
        canvas.restore();
      }
      final picture = await recorder
          .endRecording()
          .toImage(width.toInt(), (y + high).ceil());
      final png = await picture.toByteData(format: ui.ImageByteFormat.png);
      File('build/pictures/body.png')
        ..createSync(recursive: true)
        ..writeAsBytesSync(png!.buffer.asUint8List());
      File('lib/widgets/body_parts.dart').writeAsStringSync('$code');
      debugPrint('${parts.length} parts, ${picture.width} x ${picture.height}');
    });

class _Part {
  _Part(this.front, this.muscle, this.area, this.glow, this.draw);

  final bool front;
  final MuscleGroup? muscle;

  /// Where it is on the body.
  final Rect area;
  final bool glow;
  final void Function(Canvas canvas) draw;

  /// Where it is in the picture.
  late Offset at;

  double get scale => glow ? kGlowScale : kPartScale;
  Size get size => Size((area.width * scale).ceilToDouble(),
      (area.height * scale).ceilToDouble());
}
