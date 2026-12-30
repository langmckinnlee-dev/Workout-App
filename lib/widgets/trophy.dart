import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models/badges.dart';
import '../theme.dart';

/// The light, main and dark shade of a trophy.
typedef TrophyShades = ({Color light, Color main, Color dark});

TrophyShades trophyShades(TrophyColor color) {
  final (light, main, dark) = switch (color) {
    TrophyColor.gray => (0xFFA9B0B8, 0xFF6F7780, 0xFF3C434B),
    TrophyColor.bronze => (0xFFF3B27C, 0xFFB8692C, 0xFF643111),
    TrophyColor.emerald => (0xFF86F5BC, 0xFF14A862, 0xFF06502F),
    TrophyColor.silver => (0xFFFFFFFF, 0xFFBAC6D2, 0xFF66727F),
    TrophyColor.gold => (0xFFFFF2A8, 0xFFF5BA1A, 0xFF956200),
    TrophyColor.sapphire => (0xFF8DB4FF, 0xFF2560EE, 0xFF0C2478),
    TrophyColor.ruby => (0xFFFF98A4, 0xFFDC1838, 0xFF6C0618),
    TrophyColor.platinum => (0xFFFFFFFF, 0xFFDCD2F2, 0xFF8878B0),
    TrophyColor.diamond => (0xFFFFFFFF, 0xFF86E6FF, 0xFF2394C6),
    TrophyColor.legend => (0xFFE3B0FF, 0xFF9A2EF0, 0xFF430A80),
  };
  return (light: Color(light), main: Color(main), dark: Color(dark));
}

bool _isGem(TrophyColor color) => switch (color) {
      TrophyColor.emerald ||
      TrophyColor.sapphire ||
      TrophyColor.ruby ||
      TrophyColor.diamond ||
      TrophyColor.legend =>
        true,
      _ => false,
    };

/// The shades of a trophy that isn't earned yet.
const TrophyShades _unearned = (
  light: Color(0xFF465260),
  main: Color(0xFF323D4A),
  dark: Color(0xFF1C242D),
);

/// The icon looks pressed into the metal: a light edge shows below it.
class _PressedIcon extends StatelessWidget {
  const _PressedIcon(this.icon, this.shades,
      {required this.size, this.opacity = 1});

  final IconData icon;
  final TrophyShades shades;
  final double size;
  final double opacity;

  @override
  Widget build(BuildContext context) => Icon(
        icon,
        size: size,
        color: Color.lerp(shades.dark, Colors.black, 0.4)!
            .withValues(alpha: opacity),
        shadows: [
          Shadow(
              color: shades.light.withValues(alpha: 0.8 * opacity),
              offset: Offset(size * 0.03, size * 0.05)),
        ],
      );
}

/// Pictures of all cups next to each other: first the one that isn't earned,
/// then one of each [TrophyColor]. Drawing them on the phone made scrolling slow.
/// The number is how many pixels wide a cup is. See tool/draw_trophies.dart.
const kTrophyPictures = {kSmallCups: 132, kLargeCups: 360};
const kSmallCups = 'assets/trophies_small.webp';
const kLargeCups = 'assets/trophies_large.webp';

/// A single sharp cup, for where a trophy is shown on its own.
String bigCup(TrophyColor? color) =>
    'assets/trophy_${color?.name ?? 'unearned'}.webp';
const kBigCupSize = 504;

/// A medal in each [TrophyColor], next to each other.
const kMedals = 'assets/medals.webp';
const kMedalSize = 168;

/// The cup without its icon.
class _Cup extends StatelessWidget {
  const _Cup(this.color, this.size, this.opacity);

  final TrophyColor? color;
  final double size;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    final i = color == null ? 0 : color!.index + 1;
    Widget oneOf(String cups, [Widget? meanwhile]) =>
        _oneOf(cups, i, TrophyColor.values.length + 1, opacity, meanwhile);
    // The small ones are already there while the larger ones load.
    final small = oneOf(kSmallCups);
    if (size <= 60) return small;
    final large = oneOf(kLargeCups, small);
    if (size <= 120) return large;
    return _oneOf(bigCup(color), 0, 1, opacity, large);
  }
}

/// Number [i] of the [count] things next to each other in a [picture]. Until it
/// has loaded, [meanwhile] shows.
Widget _oneOf(String picture, int i, int count,
        [double opacity = 1, Widget? meanwhile]) =>
    Image.asset(
      picture,
      frameBuilder: meanwhile == null
          ? null
          : (_, loaded, frame, _) => frame == null ? meanwhile : loaded,
      fit: BoxFit.fitHeight,
      alignment: Alignment(count == 1 ? 0 : i / (count - 1) * 2 - 1, 0),
      filterQuality: FilterQuality.medium,
      // Much less work than an Opacity around it.
      opacity: opacity == 1 ? null : AlwaysStoppedAnimation(opacity),
      excludeFromSemantics: true,
      gaplessPlayback: true,
    );

/// A cup with an icon on it. Without a [color] it is only a dark shape.
class TrophyCup extends StatelessWidget {
  const TrophyCup(this.icon,
      {super.key,
      this.color,
      this.crowns = 0,
      this.size = 88,
      this.opacity = 1});

  final IconData icon;
  final TrophyColor? color;

  /// The number on its crown, which sticks out at the top. No crown for 0.
  final int crowns;
  final double size;
  final double opacity;

  @override
  Widget build(BuildContext context) => SizedBox.square(
        dimension: size,
        child: Stack(
          clipBehavior: Clip.none,
          fit: StackFit.expand,
          children: [
            _Cup(color, size, opacity),
            Align(
              alignment: const Alignment(0, -0.33),
              child: color == null
                  ? Icon(icon, size: size * 0.18, color: kMuted)
                  : _PressedIcon(icon, trophyShades(color!),
                      size: size * 0.18, opacity: opacity),
            ),
            if (crowns > 0)
              Positioned(
                left: size * 0.24,
                top: size * -0.16,
                width: size * 0.52,
                height: size * 0.32,
                child: _Crown(crowns),
              ),
          ],
        ),
      );
}

/// A golden crown with a Roman numeral on it.
class _Crown extends StatelessWidget {
  const _Crown(this.number);

  final int number;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: CustomPaint(
          painter: const _CrownPainter(),
          child: LayoutBuilder(
            builder: (context, box) => Padding(
              padding: EdgeInsets.fromLTRB(
                  box.maxWidth * 0.16,
                  box.maxHeight * 0.5,
                  box.maxWidth * 0.16,
                  box.maxHeight * 0.1),
              child: FittedBox(
                child: Text(romanNumeral(number),
                    textScaler: TextScaler.noScaling,
                    style: const TextStyle(
                        color: Color(0xFF4A2A00),
                        height: 1,
                        fontWeight: FontWeight.w900)),
              ),
            ),
          ),
        ),
      );
}

class _CrownPainter extends CustomPainter {
  const _CrownPainter();

  // Everything is drawn on 52 by 32.
  static final _shape = Path()
    ..moveTo(6, 28)
    ..lineTo(2, 8)
    ..lineTo(14, 16)
    ..lineTo(26, 3)
    ..lineTo(38, 16)
    ..lineTo(50, 8)
    ..lineTo(46, 28)
    ..quadraticBezierTo(26, 34, 6, 28)
    ..close();
  static const _tips = [Offset(2.5, 7), Offset(26, 3), Offset(49.5, 7)];

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 52, size.height / 32);
    final (:light, :main, :dark) = trophyShades(TrophyColor.gold);
    const box = Rect.fromLTWH(0, 0, 52, 32);
    canvas
      ..drawPath(_shape.shift(const Offset(0.6, 1.4)),
          Paint()..color = const Color(0x80000000))
      ..drawPath(
          _shape,
          Paint()
            ..shader = LinearGradient(
              colors: [main, light, main, dark],
              stops: const [0, 0.25, 0.65, 1],
            ).createShader(box))
      ..drawPath(
          _shape,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2
            ..strokeJoin = StrokeJoin.round
            ..color = dark);
    for (final tip in _tips) {
      canvas
        ..drawCircle(tip, 2.8, Paint()..color = dark)
        ..drawCircle(tip, 2.1, Paint()..color = light);
    }
  }

  @override
  bool shouldRepaint(_CrownPainter old) => false;
}

/// Draws the cup as if it stood in front of you, a little below your eyes, with
/// a lamp at the top left.
class CupPainter extends CustomPainter {
  const CupPainter(this.color);

  final TrophyColor? color;

  // Everything is drawn on a square of 100 by 100.
  static final _cup = Path()
    ..moveTo(26, 16)
    ..cubicTo(26, 42, 34, 57, 50, 62)
    ..cubicTo(66, 57, 74, 42, 74, 16)
    ..close();
  static final _handles = Path()
    ..moveTo(27, 22)
    ..cubicTo(7, 17, 9, 45, 34, 48)
    ..moveTo(73, 22)
    ..cubicTo(93, 17, 91, 45, 66, 48);
  static final _stem = Path()
    ..moveTo(45, 58)
    ..lineTo(55, 58)
    ..cubicTo(52, 67, 54, 72, 62, 77)
    ..lineTo(38, 77)
    ..cubicTo(46, 72, 48, 67, 45, 58)
    ..close();

  /// Where the lamp shines on the cup, and the side it doesn't reach.
  static final _shine = Path()
    ..moveTo(30.5, 24)
    ..cubicTo(31, 38, 34, 47, 40, 53)
    ..cubicTo(36.5, 45, 35, 36, 35, 24.8)
    ..close();
  static final _shade = Path()
    ..moveTo(75, 16)
    ..cubicTo(75, 43, 67, 58, 50, 63)
    ..cubicTo(60, 53, 65, 40, 65, 16)
    ..close();

  // The cut sides of a gem: the light ones and the dark ones.
  static final _lightFacets = Path()
    ..addPolygon(const [Offset(26, 20), Offset(42, 23), Offset(33, 37)], true)
    ..addPolygon(const [Offset(42, 23), Offset(58, 23), Offset(50, 34)], true)
    ..addPolygon(const [Offset(33, 37), Offset(50, 34), Offset(50, 62)], true);
  static final _darkFacets = Path()
    ..addPolygon(const [Offset(58, 23), Offset(74, 20), Offset(67, 37)], true)
    ..addPolygon(const [Offset(67, 37), Offset(75, 22), Offset(50, 62)], true);

  static const _sparkles = [
    (Offset(84, 10), 8.0),
    (Offset(14, 58), 6.0),
    (Offset(86, 60), 5.0),
    (Offset(13, 10), 5.0),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 100, size.height / 100);
    final color = this.color;
    final shades = color == null ? _unearned : trophyShades(color);
    final (:light, :main, :dark) = shades;
    final deep = Color.lerp(dark, Colors.black, 0.35)!;
    const box = Rect.fromLTWH(0, 0, 100, 100);

    // The rarest ones glow.
    if (color != null && color.index >= TrophyColor.gold.index) {
      canvas.drawRect(
          box,
          Paint()
            ..shader = RadialGradient(colors: [
              main.withValues(alpha: 0.12 + 0.05 * (color.index - 4)),
              main.withValues(alpha: 0),
            ]).createShader(box));
    }

    /// Something round, seen from the side.
    Paint round(double left, double right) => Paint()
      ..shader = LinearGradient(
        colors: [main, light, main, dark, deep],
        stops: const [0, 0.2, 0.45, 0.85, 1],
      ).createShader(Rect.fromLTRB(left, 0, right, 100));
    Rect oval(double y, double rx, double ry) => Rect.fromCenter(
        center: Offset(50, y), width: rx * 2, height: ry * 2);

    /// A round slab with its top showing.
    void slab(double top, double bottom, double rx, double ry) {
      canvas
        ..drawPath(
            Path()
              ..moveTo(50 - rx, top)
              ..lineTo(50 - rx, bottom)
              ..arcTo(oval(bottom, rx, ry), math.pi, -math.pi, false)
              ..lineTo(50 + rx, top)
              ..close(),
            round(50 - rx, 50 + rx))
        ..drawOval(
            oval(top, rx, ry),
            Paint()
              ..shader = LinearGradient(colors: [light, main, dark])
                  .createShader(oval(top, rx, ry)));
    }

    // The shadow on the ground
    canvas.drawOval(oval(93, 33, 5),
        Paint()..color = Colors.black.withValues(alpha: 0.35));
    slab(83, 91, 25, 4.5);
    slab(77, 81, 17, 3.2);
    canvas
      ..drawPath(_stem, round(41, 59))
      ..drawOval(oval(64, 6.5, 2.8), round(43, 57));

    // The handles are round too: dark below, light on top.
    canvas
      ..drawPath(_handles, _line(6.5, deep))
      ..drawPath(_handles, _line(4.6, main))
      ..save()
      ..translate(-0.7, -0.8)
      ..drawPath(_handles, _line(1.3, light))
      ..restore();

    canvas
      ..drawPath(_cup, round(22, 78))
      ..save()
      ..clipPath(_cup);
    if (color != null && _isGem(color)) {
      canvas
        ..drawPath(
            _lightFacets, Paint()..color = Colors.white.withValues(alpha: 0.22))
        ..drawPath(_darkFacets, Paint()..color = dark.withValues(alpha: 0.4));
    }
    canvas
      ..drawPath(_shade, Paint()..color = deep.withValues(alpha: 0.35))
      // The rim throws a shadow on the cup.
      ..drawOval(oval(18.5, 25, 6.5), Paint()..color = deep.withValues(alpha: 0.5))
      ..restore()
      ..drawPath(_shine,
          Paint()..color = Colors.white.withValues(alpha: color == null ? 0.08 : 0.55));

    // The rim, and the inside of the cup
    slab(14, 16, 26, 6);
    canvas.drawOval(
        oval(14.3, 22.5, 4.3),
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [deep, dark, main],
          ).createShader(oval(14.3, 22.5, 4.3)));

    _drawCoin(canvas, const Offset(50, 36), 12.5, shades);

    if (color == null || color.index < TrophyColor.silver.index) return;
    for (final (at, r) in _sparkles.take((color.index - 1) ~/ 2)) {
      canvas.drawPath(
          Path()
            ..moveTo(at.dx, at.dy - r)
            ..quadraticBezierTo(at.dx, at.dy, at.dx + r, at.dy)
            ..quadraticBezierTo(at.dx, at.dy, at.dx, at.dy + r)
            ..quadraticBezierTo(at.dx, at.dy, at.dx - r, at.dy)
            ..quadraticBezierTo(at.dx, at.dy, at.dx, at.dy - r),
          Paint()..color = Color.lerp(light, Colors.white, 0.5)!);
    }
  }

  static Paint _line(double width, Color color) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round
    ..color = color;

  @override
  bool shouldRepaint(CupPainter old) => old.color != color;
}

/// A thick coin with a raised edge.
void _drawCoin(Canvas canvas, Offset mid, double r, TrophyShades shades) {
  final (:light, :main, :dark) = shades;
  final box = Rect.fromCircle(center: mid, radius: r);
  Paint slope(List<Color> colors) => Paint()
    ..shader = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: colors,
    ).createShader(box);
  canvas
    ..drawCircle(mid + Offset(r * 0.06, r * 0.13), r,
        Paint()..color = Color.lerp(dark, Colors.black, 0.35)!)
    ..drawCircle(mid, r, slope([light, main, dark]))
    // The other way around, so that the middle looks lower.
    ..drawCircle(mid, r * 0.84, slope([dark, main, light]))
    ..drawCircle(mid + Offset(r * 0.02, r * 0.03), r * 0.79,
        slope([Color.lerp(main, light, 0.45)!, main]));
}

class MedalPainter extends CustomPainter {
  const MedalPainter(this.color);

  final TrophyColor color;

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.shortestSide / 2;
    _drawCoin(canvas, Offset(r, r * 0.94), r * 0.92, trophyShades(color));
  }

  @override
  bool shouldRepaint(MedalPainter old) => old.color != color;
}

/// A round medal for one badge. Until it is earned, a ring shows how far along
/// it is.
class BadgeMedal extends StatelessWidget {
  const BadgeMedal(this.badge, this.icon,
      {super.key, required this.color, this.size = 56});

  final WorkoutBadge badge;
  final IconData icon;

  /// The color of the trophy it belongs to.
  final TrophyColor? color;
  final double size;

  @override
  Widget build(BuildContext context) {
    if (badge.isEarned && color != null) {
      return SizedBox.square(
        dimension: size,
        child: Stack(
          fit: StackFit.expand,
          children: [
            _oneOf(kMedals, color!.index, TrophyColor.values.length),
            Align(
              alignment: const Alignment(0, -0.1),
              child:
                  _PressedIcon(icon, trophyShades(color!), size: size * 0.44),
            ),
          ],
        ),
      );
    }
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: size,
        child: Stack(
          fit: StackFit.expand,
          children: [
            CircularProgressIndicator(
              value: badge.progress,
              strokeWidth: 4,
              color: kOrange,
              backgroundColor: kLine,
            ),
            Icon(icon, size: size * 0.46, color: kMuted),
          ],
        ),
      ),
    );
  }
}
