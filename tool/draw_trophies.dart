import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter_application_1/models/badges.dart';
import 'package:flutter_application_1/widgets/shelf.dart';
import 'package:flutter_application_1/widgets/trophy.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Draws the pictures of the trophies and their shelves in assets/. Do this
/// again after changing [CupPainter], [MedalPainter] or [_ShelfPainter]:
///
///     flutter test tool/draw_trophies.dart
///
/// Then save the .png files in build/pictures as .webp in assets/, with a
/// quality of 90. As .png they are three times as big.
void main() => test('draw the trophies', () async {
      const cups = [null, ...TrophyColor.values];
      for (final MapEntry(key: name, value: size) in kTrophyPictures.entries) {
        await _save(name, Size(size.toDouble() * cups.length, size.toDouble()),
            (canvas) {
          for (final (i, color) in cups.indexed) {
            canvas
              ..save()
              ..translate(i * size.toDouble(), 0)
              ..clipRect(Offset.zero & Size.square(size.toDouble()));
            CupPainter(color).paint(canvas, Size.square(size.toDouble()));
            canvas.restore();
          }
        });
      }

      for (final color in cups) {
        final size = Size.square(kBigCupSize.toDouble());
        await _save(
            bigCup(color), size, (canvas) => CupPainter(color).paint(canvas, size));
      }
      await _save(
          kMedals,
          Size(kMedalSize.toDouble() * TrophyColor.values.length,
              kMedalSize.toDouble()), (canvas) {
        for (final color in TrophyColor.values) {
          MedalPainter(color).paint(canvas, Size.square(kMedalSize.toDouble()));
          canvas.translate(kMedalSize.toDouble(), 0);
        }
      });

      // As in the trophy case on a phone, where things are 104 high.
      const wide = 340.0, wall = 104 * 1.06, front = 104 * 1.25, high = 250.0;
      void shelf(Canvas canvas) =>
          const _ShelfPainter(boardTop: wall, boardFront: front)
              .paint(canvas, const Size(wide, high));
      await _save(kShelfPicture, const Size(wide * 2, front * 2), (canvas) {
        canvas.scale(2);
        shelf(canvas);
      });
      await _save(kBoardPicture, const Size(wide * 2, (high - front) * 2),
          (canvas) {
        canvas
          ..scale(2)
          ..translate(0, -front);
        shelf(canvas);
      });
    });

Future<void> _save(
    String name, Size size, void Function(Canvas canvas) draw) async {
  final recorder = ui.PictureRecorder();
  draw(Canvas(recorder));
  final picture = await recorder
      .endRecording()
      .toImage(size.width.round(), size.height.round());
  final png = await picture.toByteData(format: ui.ImageByteFormat.png);
  File('build/pictures/${name.split('/').last.replaceFirst('.webp', '.png')}')
    ..createSync(recursive: true)
    ..writeAsBytesSync(png!.buffer.asUint8List());
}

/// The wall with a warm light on it, and a thick board seen a little from above.
class _ShelfPainter extends CustomPainter {
  const _ShelfPainter({required this.boardTop, required this.boardFront});

  /// Where the board begins at the wall, and where its front edge is.
  final double boardTop;
  final double boardFront;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    Paint down(Rect box, List<Color> colors, [List<double>? stops]) => Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: colors,
        stops: stops,
      ).createShader(box);

    final wall = Rect.fromLTRB(0, 0, w, boardTop);
    canvas
      ..drawRect(
          wall, down(wall, const [Color(0xFF1C1310), Color(0xFF3A2820)]))
      ..drawRect(
          wall,
          Paint()
            ..shader = const RadialGradient(
              center: Alignment(0, -0.5),
              radius: 1.1,
              colors: [Color(0x38FFD49A), Color(0x00FFD49A)],
            ).createShader(wall));
    // The shelf above throws a shadow.
    final shadow = Rect.fromLTRB(0, 0, w, boardTop * 0.2);
    canvas.drawRect(
        shadow, down(shadow, const [Color(0x99000000), Color(0x00000000)]));

    final top = Rect.fromLTRB(0, boardTop, w, boardFront);
    canvas.drawRect(
        top,
        down(top, const [Color(0xFF4A3021), Color(0xFF8A6044)],
            const [0, 0.85]));

    final front = Rect.fromLTRB(0, boardFront, w, size.height);
    canvas
      ..drawRect(
          front, down(front, const [Color(0xFF50362A), Color(0xFF35231B)]))
      ..save()
      ..clipRect(front);
    // The grain of the wood
    final grain = Paint()
      ..style = PaintingStyle.stroke
      ..color = const Color(0x1F000000);
    for (var y = boardFront + 6, i = 0; y < size.height; y += 9, i++) {
      final wave = 2.5 * math.sin(i * 2.1);
      canvas.drawPath(
          Path()
            ..moveTo(0, y)
            ..cubicTo(w * 0.3, y + wave, w * 0.6, y - wave * 1.6, w, y + wave),
          grain);
    }
    canvas
      ..restore()
      // Light on the front edge
      ..drawRect(Rect.fromLTWH(0, boardFront - 0.5, w, 1.5),
          Paint()..color = const Color(0xFFB98A66));
  }

  @override
  bool shouldRepaint(_ShelfPainter old) =>
      old.boardTop != boardTop || old.boardFront != boardFront;
}
