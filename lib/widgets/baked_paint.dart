import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

/// A [CustomPaint] for detailed drawings that rarely change. It draws them only
/// once and then shows a picture of that, because browsers would otherwise work
/// out every curve and glow again in each frame, which makes scrolling slow.
///
/// The [painter] needs an `==` that is true for the same drawing.
class BakedPaint extends StatefulWidget {
  const BakedPaint({super.key, required this.painter, this.child});

  final CustomPainter painter;
  final Widget? child;

  static final _all = <_BakedPaintState>{};

  /// Draws some of the pictures that haven't been on screen yet, like those
  /// further down the page. False when there are none left.
  static bool prepare() {
    final time = Stopwatch()..start();
    var drew = false;
    for (final state in _all) {
      if (!state._prepare()) continue;
      drew = true;
      if (time.elapsedMilliseconds > 8) break;
    }
    return drew;
  }

  @override
  State<BakedPaint> createState() => _BakedPaintState();
}

class _BakedPaintState extends State<BakedPaint> {
  late _BakedPainter _painter;

  /// What was prepared last. Its picture isn't made again before it's shown,
  /// even when there was no room to keep it.
  _BakedPainter? _prepared;

  bool _prepare() {
    final box = context.findRenderObject();
    if (_prepared == _painter || box is! RenderBox || !box.hasSize) {
      return false;
    }
    _prepared = _painter;
    return !box.size.isEmpty && _painter.prepare(box.size);
  }

  @override
  void initState() {
    super.initState();
    BakedPaint._all.add(this);
  }

  @override
  void dispose() {
    BakedPaint._all.remove(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CustomPaint(
        painter: _painter = _BakedPainter(
            widget.painter, MediaQuery.devicePixelRatioOf(context)),
        child: widget.child,
      );
}

typedef _Key = (CustomPainter, int, int);

class _BakedPainter extends CustomPainter {
  const _BakedPainter(this.painter, this.pixelRatio);

  final CustomPainter painter;
  final double pixelRatio;

  /// The pictures that were used last are at the end.
  static final _pictures = <_Key, ui.Image>{};

  /// About 40 MB, as phones don't have much memory for a website.
  static const _mostPixels = 10000000;
  static var _pixels = 0;

  _Key _keyOf(Size size) => (
        painter,
        (size.width * pixelRatio).ceil(),
        (size.height * pixelRatio).ceil(),
      );

  /// Whether it had to be drawn.
  bool prepare(Size size) {
    if (_pictures.containsKey(_keyOf(size))) return false;
    _pictureOf(size);
    return true;
  }

  ui.Image _pictureOf(Size size) {
    final key = _keyOf(size);
    final (_, width, height) = key;
    var picture = _pictures.remove(key);
    if (picture == null) {
      picture = _draw(size, width, height);
      _pixels += width * height;
      while (_pixels > _mostPixels && _pictures.isNotEmpty) {
        final oldest = _pictures.remove(_pictures.keys.first)!;
        _pixels -= oldest.width * oldest.height;
        oldest.dispose();
      }
    }
    return _pictures[key] = picture;
  }

  ui.Image _draw(Size size, int width, int height) {
    final recorder = ui.PictureRecorder();
    painter.paint(
        Canvas(recorder)..scale(width / size.width, height / size.height),
        size);
    final drawing = recorder.endRecording();
    final picture = drawing.toImageSync(width, height);
    drawing.dispose();
    return picture;
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final picture = _pictureOf(size);
    canvas.drawImageRect(
        picture,
        Rect.fromLTWH(
            0, 0, picture.width.toDouble(), picture.height.toDouble()),
        Offset.zero & size,
        Paint()..filterQuality = FilterQuality.low);
  }

  @override
  bool shouldRepaint(_BakedPainter old) => old != this;

  @override
  bool operator ==(Object other) =>
      other is _BakedPainter &&
      other.painter == painter &&
      other.pixelRatio == pixelRatio;

  @override
  int get hashCode => Object.hash(painter, pixelRatio);
}
