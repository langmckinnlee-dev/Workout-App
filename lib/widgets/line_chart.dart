import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/progress.dart';
import '../models/workout.dart';
import '../theme.dart';

/// One line over time. Tap it, drag along it or use the arrow keys to pick a
/// point; the page shows the numbers of the [selected] one.
class LineChart extends StatelessWidget {
  const LineChart({
    super.key,
    required this.points,
    required this.selected,
    required this.onSelect,
    required this.formatTick,
    required this.label,
    required this.describe,
    this.lastIsUnfinished = false,
  });

  /// Oldest first, and at least one.
  final List<(DateTime, double)> points;
  final int selected;
  final ValueChanged<int> onSelect;
  final String Function(double value) formatTick;

  /// What the line is, for screen readers.
  final String label;

  /// A point in words, for screen readers.
  final String Function(int index) describe;

  /// Draws the way to the last point in gray, because it can still change.
  final bool lastIsUnfinished;

  void _move(int by) {
    final to = selected + by;
    if (to >= 0 && to < points.length) onSelect(to);
  }

  @override
  Widget build(BuildContext context) {
    final chart = LayoutBuilder(
      builder: (context, constraints) {
        final painter = _LinePainter(
          points: points,
          selected: selected,
          formatTick: formatTick,
          lastIsUnfinished: lastIsUnfinished,
          textStyle: DefaultTextStyle.of(context)
              .style
              .copyWith(color: kMuted, fontSize: 12),
          textScaler: MediaQuery.textScalerOf(context)
              .clamp(maxScaleFactor: 1.4),
        );
        void pick(Offset at) =>
            onSelect(painter.nearest(at.dx, constraints.maxWidth));
        return MouseRegion(
          onHover: (e) => pick(e.localPosition),
          child: GestureDetector(
            onTapDown: (d) => pick(d.localPosition),
            onHorizontalDragUpdate: (d) => pick(d.localPosition),
            child: CustomPaint(
              painter: painter,
              size: Size(constraints.maxWidth, 210),
            ),
          ),
        );
      },
    );
    return Semantics(
      label: label,
      value: describe(selected),
      increasedValue:
          selected + 1 < points.length ? describe(selected + 1) : null,
      decreasedValue: selected > 0 ? describe(selected - 1) : null,
      onIncrease: selected + 1 < points.length ? () => _move(1) : null,
      onDecrease: selected > 0 ? () => _move(-1) : null,
      child: Focus(
        onKeyEvent: (_, event) {
          if (event is KeyUpEvent) return KeyEventResult.ignored;
          final by = switch (event.logicalKey) {
            LogicalKeyboardKey.arrowRight => 1,
            LogicalKeyboardKey.arrowLeft => -1,
            _ => 0,
          };
          if (by == 0) return KeyEventResult.ignored;
          _move(by);
          return KeyEventResult.handled;
        },
        child: Builder(
          builder: (context) => DecoratedBox(
            position: DecorationPosition.foreground,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: Focus.of(context).hasPrimaryFocus
                  ? Border.all(color: Colors.white, width: 2)
                  : null,
            ),
            child: chart,
          ),
        ),
      ),
    );
  }
}

class _LinePainter extends CustomPainter {
  _LinePainter({
    required this.points,
    required this.selected,
    required this.formatTick,
    required this.lastIsUnfinished,
    required this.textStyle,
    required this.textScaler,
  }) : ticks = chartTicks([for (final (_, value) in points) value]) {
    tickLabels = [for (final t in ticks) _text(formatTick(t))];
    left = tickLabels.map((t) => t.width).reduce((a, b) => a > b ? a : b) + 10;
  }

  final List<(DateTime, double)> points;
  final int selected;
  final String Function(double) formatTick;
  final bool lastIsUnfinished;
  final TextStyle textStyle;
  final TextScaler textScaler;
  final List<double> ticks;
  late final List<TextPainter> tickLabels;

  /// Where the lines start, right of the numbers.
  late final double left;
  static const _right = 10.0;

  TextPainter _text(String text) => TextPainter(
        text: TextSpan(text: text, style: textStyle),
        textDirection: TextDirection.ltr,
        textScaler: textScaler,
      )..layout();

  double _x(int i, double width) {
    final from = left + 8;
    final to = width - _right;
    if (points.length == 1) return (from + to) / 2;
    final days = daysBetween(points.first.$1, points.last.$1);
    return from +
        (to - from) * daysBetween(points.first.$1, points[i].$1) / days;
  }

  int nearest(double x, double width) {
    var best = 0;
    for (var i = 1; i < points.length; i++) {
      if ((_x(i, width) - x).abs() < (_x(best, width) - x).abs()) best = i;
    }
    return best;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final first = _text(shortDate(points.first.$1));
    final top = first.height / 2 + 4;
    final bottom = size.height - first.height - 10;
    double y(double value) =>
        bottom -
        (bottom - top) * (value - ticks.first) / (ticks.last - ticks.first);
    Offset at(int i) => Offset(_x(i, size.width), y(points[i].$2));

    final grid = Paint()
      ..color = kLine
      ..strokeWidth = 1;
    for (final (i, tick) in ticks.indexed) {
      canvas.drawLine(Offset(left, y(tick)), Offset(size.width, y(tick)), grid);
      final label = tickLabels[i];
      label.paint(canvas,
          Offset(left - 10 - label.width, y(tick) - label.height / 2));
    }

    // The first and last day, under their points.
    final dateY = size.height - first.height;
    if (points.length == 1) {
      first.paint(canvas, Offset(at(0).dx - first.width / 2, dateY));
    } else {
      final last = _text(shortDate(points.last.$1));
      first.paint(canvas, Offset(left, dateY));
      last.paint(canvas, Offset(size.width - last.width, dateY));
    }

    final chosen = at(selected);
    canvas.drawLine(Offset(chosen.dx, top), Offset(chosen.dx, bottom),
        Paint()..color = kMuted);

    final line = Paint()
      ..color = kBlue
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final last = points.length - 1;
    final finished = lastIsUnfinished ? last - 1 : last;
    if (finished < last && last > 0) {
      canvas.drawLine(at(last - 1), at(last), Paint.from(line)..color = kMuted);
    }
    final path = Path()..moveTo(at(0).dx, at(0).dy);
    for (var i = 1; i <= finished; i++) {
      path.lineTo(at(i).dx, at(i).dy);
    }
    canvas.drawPath(path, line);

    void dot(int i, double radius, Color color) {
      canvas.drawCircle(at(i), radius + 2, Paint()..color = kSurface);
      canvas.drawCircle(at(i), radius, Paint()..color = color);
    }

    // With many workouts the dots would hide the line.
    if (points.length <= 20) {
      for (var i = 0; i < points.length; i++) {
        dot(i, 4, i > finished ? kMuted : kBlue);
      }
    }
    dot(selected, 6, Colors.white);
  }

  @override
  bool shouldRepaint(_LinePainter old) => true;
}
