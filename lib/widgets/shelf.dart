import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Something that stands on a [Shelf].
typedef ShelfItem = ({
  Widget child,

  /// Shown on the front of the board, below the [child].
  Widget? label,
  VoidCallback? onTap,
});

/// A wooden cabinet. Every row stands on its own shelf.
class Shelves extends StatelessWidget {
  const Shelves(this.rows, {super.key, required this.itemSize});

  final List<List<ShelfItem>> rows;

  /// How high the things on the shelves are.
  final double itemSize;

  @override
  Widget build(BuildContext context) => Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(math.min(20, itemSize * 0.3)),
        ),
        foregroundDecoration: BoxDecoration(
          borderRadius: BorderRadius.circular(math.min(20, itemSize * 0.3)),
          border: Border.all(
              color: _frame, width: (itemSize * 0.06).clamp(3, 7).toDouble()),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [for (final row in rows) _Shelf(row, itemSize)],
        ),
      );
}

const _frame = Color(0xFF5B3D2B);

class _Shelf extends StatelessWidget {
  const _Shelf(this.items, this.itemSize);

  final List<ShelfItem> items;
  final double itemSize;

  @override
  Widget build(BuildContext context) {
    final above = itemSize * 0.2, below = itemSize * 0.05;
    final hasLabels = items.any((i) => i.label != null);
    return CustomPaint(
      painter: _ShelfPainter(
          boardTop: above + itemSize * 0.86,
          boardFront: above + itemSize + below),
      // So that a tap shows on top of the wood
      child: Material(
        type: MaterialType.transparency,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (:child, :label, :onTap) in items)
                Expanded(
                  child: InkWell(
                    onTap: onTap,
                    child: Column(
                      children: [
                        SizedBox(height: above),
                        child,
                        SizedBox(height: below),
                        if (label != null)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(12, 12, 12, 16),
                            child: label,
                          )
                        else if (!hasLabels)
                          SizedBox(height: math.max(7, itemSize * 0.09)),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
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
