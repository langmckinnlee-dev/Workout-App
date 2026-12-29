import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../data/app_store.dart';
import '../theme.dart';
import '../widgets/ui.dart';

class WaterPage extends StatelessWidget {
  const WaterPage({super.key});

  static String _message(int glasses, int goal) {
    final left = goal - glasses;
    if (left <= 0) return 'Goal reached. Nice work!';
    if (glasses == 0) return 'Start with your first glass';
    if (left == 1) return 'Just one more to go!';
    if (glasses * 2 >= goal) return 'Over halfway, $left to go';
    return '$left to go';
  }

  @override
  Widget build(BuildContext context) {
    final store = AppStore.instance;

    return Scaffold(
      appBar: const PageAppBar('Water'),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final today = DateTime.now();
          final glasses = store.waterFor(today);
          final goal = store.waterGoal;

          return PageBody(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              children: [
                Center(child: _Tank(glasses: glasses, goal: goal)),
                const SizedBox(height: 24),
                Text(
                  _message(glasses, goal),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: glasses >= goal ? kGreen : Colors.white),
                ),
                const SizedBox(height: 20),
                Panel(
                  child: ExcludeSemantics(
                    child: Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (var i = 0; i < goal; i++)
                          Icon(Icons.local_drink,
                              size: 30, color: i < glasses ? kBlue : kLine),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    IconButton.filledTonal(
                      tooltip: 'Remove a glass',
                      style: IconButton.styleFrom(
                        minimumSize: const Size(56, 56),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14)),
                      ),
                      onPressed:
                          glasses == 0 ? null : () => store.addWater(today, -1),
                      icon: const Icon(Icons.remove),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                            minimumSize: const Size.fromHeight(56)),
                        onPressed: () => store.addWater(today, 1),
                        icon: const Icon(Icons.add),
                        label: const Text('Add a glass'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// A round tank that fills up as you drink.
class _Tank extends StatelessWidget {
  const _Tank({required this.glasses, required this.goal});

  final int glasses;
  final int goal;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: (glasses / goal).clamp(0.0, 1.0)),
        duration: const Duration(milliseconds: 900),
        curve: Curves.easeOutCubic,
        builder: (context, level, child) => CustomPaint(
          painter: _WavePainter(level),
          child: child,
        ),
        child: SizedBox.square(
          dimension: 250,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '$glasses',
                style: const TextStyle(
                    fontSize: 76, height: 1, fontWeight: FontWeight.w900),
              ),
              Text(
                'of $goal glasses',
                style:
                    const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
      );
}

class _WavePainter extends CustomPainter {
  _WavePainter(this.level);

  /// 0 = empty, 1 = full.
  final double level;

  @override
  void paint(Canvas canvas, Size size) {
    final circle = Offset.zero & size;
    canvas.save();
    canvas.clipPath(Path()..addOval(circle));
    canvas.drawRect(circle, Paint()..color = kSurface);
    if (level > 0) {
      _wave(canvas, size, 0, const Color(0xFF0E4A73));
      _wave(canvas, size, math.pi, const Color(0xFF0F6FAE));
    }
    canvas.restore();
    canvas.drawOval(
      circle.deflate(2),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..color = level >= 1 ? kGreen : kLine,
    );
  }

  void _wave(Canvas canvas, Size size, double shift, Color color) {
    // Flat when full, so the water reaches the top.
    final wave = level >= 1 ? 0.0 : 7.0;
    final top = size.height * (1 - level);
    final path = Path()..moveTo(0, size.height);
    for (var x = 0.0; x <= size.width; x += 2) {
      // The wave slides sideways while the level changes.
      final angle = x / size.width * 2 * math.pi + shift + level * 9;
      path.lineTo(x, top + math.sin(angle) * wave);
    }
    path
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_WavePainter old) => old.level != level;
}
