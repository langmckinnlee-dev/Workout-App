import 'package:flutter/services.dart';
import 'package:flutter_application_1/models/history.dart';
import 'package:flutter_application_1/models/progress.dart';
import 'package:flutter_application_1/models/workout.dart';
import 'package:flutter_application_1/widgets/line_chart.dart';
import 'package:flutter_application_1/widgets/progress_sheet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Session session(int day, List<SetEntry> sets) =>
      (day: DateTime(2026, 12, day), sets: sets);

  test('the chart shows what fits the exercise', () {
    final pullUps = Exercise('Pull-Up', bodyweight: true);
    final run = Exercise('Treadmill', cardio: true);
    expect(
        metricsFor(Exercise('Bench'), [
          session(1, [SetEntry(weight: 135, reps: 8)])
        ]),
        [ProgressMetric.weight, ProgressMetric.oneRep, ProgressMetric.volume]);
    // Nothing added, so the weight would always be 0.
    expect(
        metricsFor(pullUps, [
          session(1, [SetEntry(weight: 0, reps: 8, bodyWeight: 180)])
        ]),
        [ProgressMetric.reps, ProgressMetric.volume]);
    expect(metricsFor(run, [session(1, [SetEntry.time(600)])]),
        [ProgressMetric.time]);
    expect(
        ProgressMetric.distance
            .valueOf(run, [SetEntry.time(600, meters: 3218.688)]),
        closeTo(2, 0.001));
    expect(ProgressMetric.time.format(run, 12.5), '12:30 min');
  });

  test('estimates the most for one rep', () {
    expect(
        estimatedMax([
          SetEntry(weight: 200, reps: 3), // 220
          SetEntry(weight: 180, reps: 10), // 240
          SetEntry(weight: 170, reps: 20), // too many reps
        ]),
        closeTo(240, 0.01));
    expect(estimatedMax([SetEntry(weight: 225, reps: 1)]), 225);
    expect(
        estimatedMax([
          SetEntry(weight: 300, reps: 0, outcome: SetOutcome.missed),
        ]),
        0);
  });

  test('a failed attempt is not the heaviest', () {
    expect(
        ProgressMetric.weight.valueOf(Exercise('Bench'), [
          SetEntry(weight: 205, reps: 3),
          SetEntry(weight: 225, reps: 0, outcome: SetOutcome.missed),
        ]),
        205);
  });

  test('the side of the chart has a few round numbers', () {
    expect(chartTicks([137.5, 185]), [120, 140, 160, 180, 200]);
    expect(chartTicks([8, 9]), containsAllInOrder([8, 9]));
    for (final values in [
      [0.0],
      [135.0],
      [1.0, 1.5],
      [0.02, 3.1],
      [100.0, 200.0],
      [12000.0, 13950.0],
      [5.0, 98765.0],
    ]) {
      final ticks = chartTicks(values);
      expect(ticks.length, inInclusiveRange(3, 6), reason: '$values $ticks');
      expect(ticks.first, lessThanOrEqualTo(values.first + 1e-6));
      expect(ticks.last, greaterThanOrEqualTo(values.last - 1e-6));
      expect(ticks.first, greaterThanOrEqualTo(0));
    }
  });

  Future<void> open(WidgetTester tester, List<Session> sessions) async {
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () =>
              showProgressSheet(context, Exercise('Bench'), sessions),
          child: const Text('open'),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  testWidgets('tapping the chart shows that day', (tester) async {
    await open(tester, [
      session(1, [SetEntry(weight: 135, reps: 8)]),
      session(8, [SetEntry(weight: 145, reps: 8)]),
      session(15, [SetEntry(weight: 155, reps: 6)]),
    ]);
    expect(find.text('155 lb'), findsOneWidget);
    expect(find.textContaining('Up 20 lb since'), findsOneWidget);

    await tester.tapAt(
        tester.getTopLeft(find.byType(LineChart)) + const Offset(60, 80));
    await tester.pump();
    expect(find.text('135 lb'), findsOneWidget);
    expect(find.textContaining('Heaviest on Tue, Dec 1'), findsOneWidget);

    await tester.tap(find.text('Total'));
    await tester.pumpAndSettle();
    expect(find.text('1,080 lb'), findsOneWidget);
    expect(find.textContaining('Down 150 lb since'), findsOneWidget);
  });

  testWidgets('the arrow keys move along the chart', (tester) async {
    await open(tester, [
      session(1, [SetEntry(weight: 135, reps: 8)]),
      session(8, [SetEntry(weight: 145, reps: 8)]),
    ]);
    Focus.of(tester.element(find.descendant(
            of: find.byType(LineChart), matching: find.byType(LayoutBuilder))))
        .requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pump();
    expect(find.text('135 lb'), findsOneWidget);
  });

  testWidgets('an unfinished workout does not look like a drop',
      (tester) async {
    final today = dayKey(DateTime.now());
    DateTime ago(int days) => DateTime(today.year, today.month, today.day - days);
    await open(tester, [
      (day: ago(14), sets: [SetEntry(weight: 135, reps: 8)]),
      (day: ago(7), sets: [SetEntry(weight: 155, reps: 8)]),
      (day: today, sets: [SetEntry(weight: 95, reps: 8)]),
    ]);
    expect(find.text('Heaviest so far today'), findsOneWidget);
    expect(find.textContaining('Up 20 lb since'), findsOneWidget);
  });

  testWidgets('one day is not a line yet', (tester) async {
    await open(tester, [
      session(1, [SetEntry(weight: 135, reps: 8)]),
    ]);
    expect(find.textContaining('Log it on another day'), findsOneWidget);
  });
}
