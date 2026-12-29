import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models/duel.dart';
import '../theme.dart';
import '../widgets/celebration.dart';
import '../widgets/friend_actions.dart';
import '../widgets/goal_wheel.dart';
import '../widgets/ui.dart';

/// Spins the wheel that decides this week's goal for both people.
class WheelPage extends StatefulWidget {
  const WheelPage({super.key, required this.friendName, required this.spin});

  final String friendName;

  /// Picks and saves the goal. The wheel then turns to it.
  final Future<WeeklyGoal> Function() spin;

  @override
  State<WheelPage> createState() => _WheelPageState();
}

class _WheelPageState extends State<WheelPage>
    with SingleTickerProviderStateMixin {
  late final _spinning = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 4500));
  double _to = 0;
  bool _busy = false;
  WeeklyGoal? _goal;

  @override
  void dispose() {
    _spinning.dispose();
    super.dispose();
  }

  Future<void> _spin() async {
    setState(() => _busy = true);
    WeeklyGoal? goal;
    final ok =
        await doWithFriends(context, () async => goal = await widget.spin());
    if (!mounted) return;
    if (!ok) return setState(() => _busy = false);

    _to = turnTo(goal!,
        fullTurns: 6, within: math.Random().nextDouble() * 2 - 1);
    if (MediaQuery.disableAnimationsOf(context)) {
      _spinning.value = 1;
    } else {
      await _spinning.forward().orCancel.catchError((_) {});
    }
    if (!mounted) return;
    setState(() => _goal = goal);
    throwConfetti(context);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: const PageAppBar('Spin the wheel'),
        body: PageBody(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
            children: [
              Text(
                'It picks one goal for you and ${widget.friendName} for the '
                'next 7 days. Today counts.',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 16),
              ),
              const SizedBox(height: 22),
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 360),
                  child: AnimatedBuilder(
                    animation: _spinning,
                    builder: (_, _) => GoalWheel(
                      turn: _to *
                          Curves.easeOutQuart.transform(_spinning.value),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 26),
              if (_goal case final goal?) ...[
                _Result(goal),
                const SizedBox(height: 14),
                FilledButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text("Let's go"),
                ),
              ] else
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(56)),
                  onPressed: _busy ? null : _spin,
                  icon: const Icon(Icons.casino),
                  label: Text(_busy ? 'Spinning...' : 'Spin'),
                ),
            ],
          ),
        ),
      );
}

class _Result extends StatelessWidget {
  const _Result(this.goal);

  final WeeklyGoal goal;

  @override
  Widget build(BuildContext context) => Semantics(
        liveRegion: true,
        child: Panel(
          outline: kOrange,
          child: Row(
            children: [
              IconBadge(goalIcon(goal), color: kOrange, size: 56),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(goal.title,
                        style: const TextStyle(
                            fontSize: 24, fontWeight: FontWeight.w900)),
                    Text('${goal.describe(goal.target)} this week.',
                        style: const TextStyle(fontSize: 16)),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
}
