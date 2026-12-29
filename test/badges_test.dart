import 'package:flutter_application_1/models/badges.dart';
import 'package:flutter_application_1/models/workout.dart';
import 'package:flutter_application_1/theme.dart';
import 'package:flutter_application_1/widgets/badges_panel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Exercise lift(double weight, int reps) =>
      Exercise('Squat')..sets.add(SetEntry(weight: weight, reps: reps));
  final log = {
    // Four weeks in a row across a clock change, then a gap.
    for (final day in [18, 25]) DateTime(2026, 10, day): [lift(100, 5)],
    for (final day in [1, 8]) DateTime(2026, 11, day): [lift(230, 5)],
    DateTime(2026, 12, 1): [lift(405, 0), lift(135, 1)],
    DateTime(2026, 12, 2): [Exercise('Bench')], // nothing done
  };

  test('counts only what was done', () {
    final badges = badgesFor(log);
    double value(BadgeKind kind) =>
        badges.firstWhere((b) => b.kind == kind).value;
    expect(value(BadgeKind.workouts), 5);
    expect(value(BadgeKind.weeks), 4);
    expect(value(BadgeKind.heaviest), 230); // the failed 405 doesn't count
    expect(value(BadgeKind.exercises), 1);
    expect(value(BadgeKind.weight), 3435);
    expect([for (final b in badges) if (b.isEarned) b.title],
        ['First step', 'One month strong', 'One plate', 'Two plates']);
    expect(nextBadge(badges)!.title, 'Three plates');
    expect(badgesFor({}).any((b) => b.isEarned), isFalse);
  });

  testWidgets('shows the next one, then all of them', (tester) async {
    tester.view.physicalSize = const Size(520, 2600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
        theme: buildAppTheme(),
        home: Scaffold(body: BadgesPanel(workouts: log))));
    expect(find.text('4 of 19'), findsOneWidget);
    await tester.tap(find.text('Next: Three plates'));
    await tester.pumpAndSettle();
    expect(find.text('Millionaire'), findsOneWidget);
    expect(find.text('3,435 of 1,000,000'), findsOneWidget);
  });
}
