import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models/duel.dart';
import '../theme.dart';

IconData goalIcon(WeeklyGoal goal) => switch (goal) {
      WeeklyGoal.workouts => Icons.calendar_month,
      WeeklyGoal.legs => Icons.directions_walk,
      WeeklyGoal.cardio => Icons.directions_run,
      WeeklyGoal.back => Icons.rowing,
      WeeklyGoal.weight => Icons.fitness_center,
      WeeklyGoal.core => Icons.self_improvement,
      WeeklyGoal.records => Icons.emoji_events,
      WeeklyGoal.chest => Icons.accessibility_new,
      WeeklyGoal.reps => Icons.repeat,
      WeeklyGoal.arms => Icons.sports_gymnastics,
      WeeklyGoal.shoulders => Icons.sports_handball,
      WeeklyGoal.variety => Icons.shuffle,
      WeeklyGoal.bigDay => Icons.whatshot,
      WeeklyGoal.muscles => Icons.accessibility,
    };

/// Neighbors on the wheel are easy to tell apart, and each has its name on it.
Color goalColor(WeeklyGoal goal) => switch (goal) {
      WeeklyGoal.workouts => const Color(0xFF3987E5),
      WeeklyGoal.legs => const Color(0xFFFFB454),
      WeeklyGoal.cardio => const Color(0xFFD40D14),
      WeeklyGoal.back => const Color(0xFF62DAFF),
      WeeklyGoal.weight => const Color(0xFF8948C0),
      WeeklyGoal.core => const Color(0xFF4EB86B),
      WeeklyGoal.records => const Color(0xFFECCD48),
      WeeklyGoal.chest => const Color(0xFF1D5FA8),
      WeeklyGoal.reps => const Color(0xFFFF7D18),
      WeeklyGoal.arms => const Color(0xFFE382CD),
      WeeklyGoal.shoulders => const Color(0xFF0F7A5A),
      WeeklyGoal.variety => const Color(0xFFF5F5F5),
      WeeklyGoal.bigDay => const Color(0xFF5B4BD6),
      WeeklyGoal.muscles => const Color(0xFFA4776C),
    };

/// How far the wheel has to turn, in radians, to stop at [goal]. [within] is
/// where in the slice, from -1 to 1.
double turnTo(WeeklyGoal goal, {int fullTurns = 0, double within = 0}) {
  final slice = 2 * math.pi / WeeklyGoal.values.length;
  return fullTurns * 2 * math.pi - (goal.index + within * 0.4) * slice;
}

/// The goal under the pointer after turning by [turn].
WeeklyGoal goalAt(double turn) {
  final count = WeeklyGoal.values.length;
  final slice = 2 * math.pi / count;
  return WeeklyGoal.values[(-turn / slice).round() % count];
}

/// The wheel, turned by [turn] radians. The pointer is at the top.
class GoalWheel extends StatelessWidget {
  const GoalWheel({super.key, required this.turn});

  final double turn;

  @override
  Widget build(BuildContext context) => Semantics(
        label: 'A wheel with ${WeeklyGoal.values.length} goals: '
            '${[for (final g in WeeklyGoal.values) g.short].join(', ')}',
        child: AspectRatio(
          aspectRatio: 1,
          child: CustomPaint(
            painter: _WheelPainter(
              turn,
              DefaultTextStyle.of(context)
                  .style
                  .copyWith(fontWeight: FontWeight.w800),
            ),
          ),
        ),
      );
}

class _WheelPainter extends CustomPainter {
  const _WheelPainter(this.turn, this.style);

  final double turn;
  final TextStyle style;

  @override
  void paint(Canvas canvas, Size size) {
    const goals = WeeklyGoal.values;
    final slice = 2 * math.pi / goals.length;
    final center = size.center(Offset.zero);
    final radius = size.width / 2 - 6;
    final circle = Rect.fromCircle(center: Offset.zero, radius: radius);
    final gap = Paint()
      ..color = kBackground
      ..strokeWidth = 3;

    canvas
      ..save()
      ..translate(center.dx, center.dy)
      ..drawCircle(Offset.zero, radius + 6, Paint()..color = kLine)
      ..rotate(turn - math.pi / 2); // slice 0 is at the top
    for (final goal in goals) {
      final color = goalColor(goal);
      canvas
        ..save()
        ..rotate(goal.index * slice)
        ..drawArc(circle, -slice / 2, slice, true, Paint()..color = color);
      final text = TextPainter(
        text: TextSpan(
            text: goal.short,
            style: style.copyWith(
                color: textOn(color), fontSize: size.width * 0.05)),
        textDirection: TextDirection.ltr,
        maxLines: 1,
      )..layout();
      // Reads from the middle to the edge.
      text.paint(canvas, Offset(radius * 0.84 - text.width, -text.height / 2));
      canvas.restore();
    }
    for (final goal in goals) {
      final angle = (goal.index + 0.5) * slice;
      canvas.drawLine(
          Offset.zero,
          Offset(math.cos(angle) * radius, math.sin(angle) * radius),
          gap);
    }
    canvas
      ..drawCircle(Offset.zero, radius * 0.17, Paint()..color = kBackground)
      ..drawCircle(Offset.zero, radius * 0.12, Paint()..color = Colors.white)
      ..restore();

    // The pointer.
    final tip = Offset(center.dx, size.width * 0.085);
    final w = size.width * 0.045;
    final pointer = Path()
      ..moveTo(tip.dx, tip.dy)
      ..lineTo(tip.dx - w, 0)
      ..lineTo(tip.dx + w, 0)
      ..close();
    canvas
      ..drawPath(
          pointer,
          Paint()
            ..color = kBackground
            ..style = PaintingStyle.stroke
            ..strokeJoin = StrokeJoin.round
            ..strokeWidth = 6)
      ..drawPath(pointer, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(_WheelPainter old) => old.turn != turn;
}
