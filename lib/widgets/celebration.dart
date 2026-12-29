import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// Shows confetti and a message for a few seconds, over everything else. It
/// doesn't get in the way of tapping.
void celebrate(
  BuildContext context, {
  required String title,
  required String message,
  required String extra,
}) {
  _show(context, title: title, message: message, extra: extra);
}

/// Only the confetti.
void throwConfetti(BuildContext context) => _show(context);

void _show(BuildContext context,
    {String? title, String message = '', String extra = ''}) {
  HapticFeedback.heavyImpact();
  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => IgnorePointer(
      child: _Celebration(
        title: title,
        message: message,
        extra: extra,
        onDone: () => entry.remove(),
      ),
    ),
  );
  Overlay.of(context, rootOverlay: true).insert(entry);
}

class _Celebration extends StatefulWidget {
  const _Celebration({
    required this.title,
    required this.message,
    required this.extra,
    required this.onDone,
  });

  /// Null for only confetti.
  final String? title;
  final String message;
  final String extra;
  final VoidCallback onDone;

  @override
  State<_Celebration> createState() => _CelebrationState();
}

class _CelebrationState extends State<_Celebration>
    with SingleTickerProviderStateMixin {
  late final _time = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3600),
    // Keeps the message up long enough to read when animations are turned off.
    animationBehavior: AnimationBehavior.preserve,
  );

  static const _colors = [kOrange, kBlue, kGreen, kRed, Colors.white];

  late final _confetti = () {
    final random = math.Random();
    return [
      for (var i = 0; i < 90; i++)
        _Piece(
          color: _colors[i % _colors.length],
          angle: random.nextDouble() * 2 * math.pi,
          speed: 0.25 + random.nextDouble() * 0.75,
          spin: (random.nextDouble() - 0.5) * 16,
          size: 6 + random.nextDouble() * 6,
        ),
    ];
  }();

  @override
  void initState() {
    super.initState();
    _time.forward().whenComplete(widget.onDone);
  }

  @override
  void dispose() {
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    final title = widget.title;
    final banner = title == null ? const SizedBox() : _banner(title);
    return Stack(
      children: [
        if (!still)
          Positioned.fill(
            child: CustomPaint(painter: _ConfettiPainter(_confetti, _time)),
          ),
        SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: still
                  ? banner
                  : AnimatedBuilder(
                      animation: _time,
                      builder: (_, child) {
                        final shown = const Interval(0, 0.14,
                                curve: Curves.easeOutBack)
                            .transform(_time.value);
                        final gone = const Interval(0.9, 1)
                            .transform(_time.value);
                        return Opacity(
                          opacity: 1 - gone,
                          child: Transform.translate(
                            offset: Offset(0, -140 * (1 - shown)),
                            child: child,
                          ),
                        );
                      },
                      child: banner,
                    ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _banner(String title) => Semantics(
        liveRegion: true,
        container: true,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Material(
            color: kOrange,
            elevation: 12,
            borderRadius: BorderRadius.circular(22),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 18, 14),
              child: DefaultTextStyle.merge(
                style: const TextStyle(color: Colors.black),
                child: Row(
                  children: [
                    const Icon(Icons.emoji_events,
                        color: Colors.black, size: 44),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(title,
                              style: const TextStyle(
                                  fontSize: 20, fontWeight: FontWeight.w900)),
                          const SizedBox(height: 2),
                          Text(widget.message,
                              style: const TextStyle(
                                  fontSize: 15, fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(widget.extra,
                        style: const TextStyle(
                            fontSize: 20, fontWeight: FontWeight.w900)),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
}

class _Piece {
  const _Piece({
    required this.color,
    required this.angle,
    required this.speed,
    required this.spin,
    required this.size,
  });

  final Color color;

  /// The direction it flies off in.
  final double angle;
  final double speed;
  final double spin;
  final double size;
}

/// Pieces of paper that burst out from behind the message, then fall.
class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.pieces, this.time) : super(repaint: time);

  final List<_Piece> pieces;
  final Animation<double> time;

  @override
  void paint(Canvas canvas, Size size) {
    final t = time.value;
    final from = Offset(size.width / 2, 90);
    // Fast at first, then slowed by the air.
    final burst = 1 - math.pow(1 - math.min(t * 2, 1), 3).toDouble();
    final fade = t < 0.65 ? 1.0 : math.max(0.0, 1 - (t - 0.65) / 0.3);
    for (final p in pieces) {
      final reach = burst * p.speed * math.min(size.width, 700) * 0.6;
      final at = from +
          Offset(math.cos(p.angle), math.sin(p.angle) * 0.7) * reach +
          Offset(0, size.height * 0.9 * t * t);
      canvas
        ..save()
        ..translate(at.dx, at.dy)
        ..rotate(p.angle + p.spin * t)
        ..drawRect(
          Rect.fromCenter(
              center: Offset.zero, width: p.size, height: p.size * 0.6),
          Paint()..color = p.color.withValues(alpha: fade),
        )
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => true;
}
