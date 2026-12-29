import 'package:flutter/services.dart';
import 'package:flutter_application_1/data/set_drafts.dart';
import 'package:flutter_application_1/data/workout_timer.dart';
import 'package:flutter_application_1/widgets/workout_timer_bar.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  late DateTime now;
  late WorkoutTimer timer;
  setUp(() {
    now = DateTime(2026, 12, 14, 18);
    timer = WorkoutTimer(now: () => now);
  });
  void wait(Duration time) => now = now.add(time);

  test('a rest of over an hour is not recorded', () {
    timer.startRest();
    wait(const Duration(hours: 2));
    expect(timer.isResting, isFalse);
    final next = SetDraft();
    timer.startSet(next);
    expect(next.restSeconds, isNull);
  });

  test('cancelling a set records no time', () {
    final draft = SetDraft();
    timer.startSet(draft);
    wait(const Duration(seconds: 20));
    timer.stop();
    expect(draft.setSeconds, isNull);
    expect(timer.isResting, isFalse);
  });

  test('starting another set ends the first one without a rest', () {
    final first = SetDraft(), second = SetDraft();
    timer.startSet(first);
    wait(const Duration(seconds: 20));
    timer.startSet(second);
    expect(first.setSeconds, 20);
    expect(second.restSeconds, isNull);
    expect(timer.isTiming(second), isTrue);
  });

  testWidgets('says to go, once, when the rest was long enough',
      (tester) async {
    var alerts = 0;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform, (call) async {
      if (call.method == 'HapticFeedback.vibrate') alerts++;
      return null;
    });
    int? goal = 90;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: StatefulBuilder(
                builder: (_, setState) => WorkoutTimerBar(
                    timer: timer,
                    restGoal: goal,
                    onRestGoal: (g) => setState(() => goal = g))))));
    timer.startRest();
    Future<void> tick(int seconds) async {
      wait(Duration(seconds: seconds));
      await tester.pump(const Duration(milliseconds: 500));
    }

    await tick(80);
    expect(find.text('Rest  1:20'), findsOneWidget);
    expect(alerts, 0);
    await tick(10);
    expect(find.text('Go!  1:30'), findsOneWidget);
    await tick(10);
    expect(alerts, 1);

    await tester.tap(find.byTooltip('Rest alert'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('No alert'));
    await tester.pumpAndSettle();
    expect(goal, isNull);
    expect(find.text('Rest  1:40'), findsOneWidget);
  });

  testWidgets('the bar counts up, then switches to rest', (tester) async {
    await tester.pumpWidget(
        MaterialApp(home: Scaffold(body: WorkoutTimerBar(timer: timer))));
    expect(find.byType(Text), findsNothing);

    timer.startSet(SetDraft());
    await tester.pump();
    expect(find.text('Set  0:00'), findsOneWidget);
    wait(const Duration(seconds: 65));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Set  1:05'), findsOneWidget);

    await tester.tap(find.text('Finish set'));
    await tester.pump();
    expect(find.text('Rest  0:00'), findsOneWidget);

    await tester.tap(find.byTooltip('Cancel timer'));
    await tester.pump();
    expect(find.byType(Text), findsNothing);
  });
}
