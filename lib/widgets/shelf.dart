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
    return Stack(
      children: [
        Positioned(
          left: 0,
          top: 0,
          right: 0,
          height: above + itemSize + below,
          child: _stretched(kShelfPicture),
        ),
        Positioned.fill(
          top: above + itemSize + below,
          child: _stretched(kBoardPicture),
        ),
        // So that a tap shows on top of the wood
        Material(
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
      ],
    );
  }
}

/// Pictures of a [Shelf], see tool/draw_trophies.dart. Drawing the light and the
/// wood on the phone made it stop for a moment when they came into view.
///
/// This is the wall with the top of the board.
const kShelfPicture = 'assets/shelf.webp';

/// The front of the board.
const kBoardPicture = 'assets/board.webp';

Widget _stretched(String picture) => Image.asset(
      picture,
      fit: BoxFit.fill,
      excludeFromSemantics: true,
      gaplessPlayback: true,
    );
