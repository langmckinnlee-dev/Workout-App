import 'package:material_ui/material_ui.dart';

import '../models/workout.dart';
import '../theme.dart';

/// One bar per day for the volume lifted, oldest first. The last day is today.
/// Tap a bar to see its number.
class WeekBars extends StatelessWidget {
  const WeekBars({super.key, required this.days});

  final List<({DateTime day, double volume, bool trained})> days;

  @override
  Widget build(BuildContext context) {
    final most = days.fold<double>(0, (m, d) => d.volume > m ? d.volume : m);
    return Row(
      children: [
        for (final (i, d) in days.indexed)
          Expanded(child: _Bar(d, most, isToday: i == days.length - 1)),
      ],
    );
  }
}

class _Bar extends StatefulWidget {
  const _Bar(this.d, this.most, {required this.isToday});

  final ({DateTime day, double volume, bool trained}) d;

  /// The highest volume of all the days.
  final double most;
  final bool isToday;

  @override
  State<_Bar> createState() => _BarState();
}

class _BarState extends State<_Bar> {
  static const _height = 84.0;
  static const _letters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  final _tip = GlobalKey<TooltipState>();

  @override
  Widget build(BuildContext context) {
    final _Bar(:d, :most, :isToday) = widget;
    // A workout without any weight still gets a visible bar.
    final height = !d.trained
        ? 4.0
        : (most == 0 ? 12.0 : (_height * d.volume / most).clamp(12.0, _height));
    final text = '${shortDate(d.day)}: '
        '${d.trained ? '${formatNumber(d.volume)} lb' : 'rest day'}';
    final bar = Tooltip(
      key: _tip,
      triggerMode: TooltipTriggerMode.tap,
      message: text,
      child: Column(
        children: [
          Container(
            height: _height,
            alignment: Alignment.bottomCenter,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 400),
              curve: Curves.easeOutCubic,
              width: 24,
              height: height,
              decoration: BoxDecoration(
                color: !d.trained
                    ? kLine
                    : (isToday ? kBlue : kBlue.withValues(alpha: 0.5)),
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(6)),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _letters[d.day.weekday - 1],
            style: TextStyle(
              color: isToday ? Colors.white : kMuted,
              fontWeight: isToday ? FontWeight.w800 : FontWeight.w500,
            ),
          ),
        ],
      ),
    );
    return Semantics(
      label: text,
      excludeSemantics: true,
      // With a keyboard, moving to a bar shows its number.
      child: Focus(
        onFocusChange: (focused) => focused
            ? _tip.currentState?.ensureTooltipVisible()
            : Tooltip.dismissAllToolTips(),
        child: bar,
      ),
    );
  }
}
