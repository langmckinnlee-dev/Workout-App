import 'package:flutter_application_1/models/badges.dart';
import 'package:flutter_application_1/models/exercise_library.dart';
import 'package:flutter_application_1/models/muscle_group.dart';
import 'package:flutter_application_1/models/workout.dart';
import 'package:flutter_application_1/theme.dart';
import 'package:flutter_application_1/widgets/badges_panel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

typedef Log = Map<DateTime, List<Exercise>>;

void main() {
  Exercise preset(String name, [List<SetEntry>? sets]) =>
      kPresetExercises.firstWhere((p) => p.name == name).toExercise()
        ..sets.addAll(sets ?? [SetEntry(weight: 100, reps: 5)]);
  SetEntry set(double weight, int reps) =>
      SetEntry(weight: weight, reps: reps);
  Exercise lift(double weight, int reps) =>
      preset('Back Squat', [set(weight, reps)]);

  /// The badge called [title].
  WorkoutBadge badge(Log log, String title,
          {Map<DateTime, double> bodyWeights = const {}}) =>
      badgesFor(log, bodyWeights: bodyWeights)
          .singleWhere((b) => b.title == title);
  double value(Log log, String title) => badge(log, title).value;
  bool earned(Log log, String title) => badge(log, title).isEarned;

  final monday = DateTime(2026, 6, 1);
  Log on(List<Exercise> exercises) => {monday: exercises};

  final log = {
    // Four weeks in a row across a clock change, then a gap.
    for (final day in [18, 25]) DateTime(2026, 10, day): [lift(100, 5)],
    for (final day in [1, 8]) DateTime(2026, 11, day): [lift(230, 5)],
    DateTime(2026, 12, 1): [lift(405, 0), lift(135, 1)],
    DateTime(2026, 12, 2): [Exercise('Bench')], // nothing done
  };

  test('the list makes sense', () {
    final badges = badgesFor({});
    expect(badges.any((b) => b.isEarned), isFalse);
    expect(badges.map((b) => b.title.toLowerCase()).toSet(),
        hasLength(badges.length));
    expect(badges.map((b) => b.task).toSet(), hasLength(badges.length));
    expect(badges.map((b) => b.group).toSet(), BadgeGroup.values.toSet());
    expect(badges.singleWhere((b) => b.title == 'Full tour').target,
        MuscleGroup.values.length);
    // A number in the task is the one that counts.
    for (final b in badges) {
      if (b.progressText == null) continue;
      final numbers = RegExp(r'\d[\d,]*(\.\d+)?')
          .allMatches(b.task)
          .map((m) => double.parse(m[0]!.replaceAll(',', '')));
      if (numbers.isNotEmpty) {
        expect(numbers, contains(b.target), reason: b.title);
      }
    }
    // Every badge can be told apart by what it takes.
    expect(
        [
          for (final b in badges)
            if (b.group == BadgeGroup.plates) b.target,
        ],
        [135, 225, 255, 285, 315, 345, 375, 405, 435, 465, 495]);
  });

  test('counts only what was done', () {
    expect(value(log, 'First step'), 5);
    expect(value(log, 'One month strong'), 4);
    expect(value(log, 'One plate'), 230); // the failed 405 doesn't count
    expect(value(log, 'Curious'), 1);
    expect(value(log, 'Truckload'), 3435);
    expect(badge(log, 'Truckload').progressText, '3,435 of 50,000');
    expect(badge(log, 'First step').progressText, isNull);
  });

  test('big lifts need a barbell, and body weight from that time', () {
    final lifts = on([
      preset('Bench Press', [set(180, 1), set(300, 0)]),
      lift(270, 3),
      preset('Deadlift', [set(360, 1)])..equipment = Equipment.trapBar,
    ]);
    expect(value(lifts, 'Bench mark'), 180);
    expect(value(lifts, 'Big three'), 3);
    expect(value(lifts, 'Thousand-pound club'), 810);
    final weights = {
      DateTime(2026, 5, 1): 180.0,
      DateTime(2026, 7, 1): 250.0,
    };
    for (final title in ['Lifting myself', 'One and a half', 'Double up']) {
      expect(earned(lifts, title), isFalse); // not known
      expect(badge(lifts, title, bodyWeights: weights).isEarned, isTrue,
          reason: title);
    }
    // Only weighed later.
    expect(
        badge(lifts, 'Double up', bodyWeights: {DateTime(2026, 8): 240.0})
            .progressText,
        '75%');

    final smith = on([
      preset('Bench Press', [set(400, 1)])..equipment = Equipment.smithMachine,
      preset('Incline Bench Press', [set(400, 1)]),
    ]);
    expect(value(smith, 'Bench mark'), 0);
    expect(value(smith, 'Halfway to a thousand'), 0);
    expect(value(smith, 'One plate'), 400);
  });

  test('reps, sets and body weight exercises', () {
    final day = on([
      preset('Pull-Up', [set(0, 12), set(45, 1), set(90, 0)]),
      preset('Push-Up', [for (var i = 0; i < 4; i++) set(0, 25)]),
      Exercise('Assisted Pull-Up')..sets.add(set(60, 30)),
      Exercise('Tricep Pushdown')..sets.add(set(60, 40)),
      preset('Lateral Raise', [
        SetEntry(weight: 20, reps: 8, rightWeight: 25, rightReps: 10),
      ]),
      preset('Plank', [SetEntry(weight: 0, reps: 1, setSeconds: 75)]),
    ]);
    expect(value(day, 'Chin over bar'), 13);
    expect(value(day, 'Double digits'), 12);
    expect(value(day, 'Plate date'), 45);
    expect(value(day, 'Push-up pro'), 25);
    expect(value(day, 'A thousand push-ups'), 100);
    expect(value(day, 'Five by five'), 4);
    expect(value(day, 'Full shift'), 10);
    expect(value(day, 'Rep rookie'), 13 + 100 + 30 + 40 + 18 + 1);
    expect(value(day, 'One side at a time'), 1);
    expect(value(day, 'One plate'), 60);
    expect(earned(day, 'Steady as a plank'), isTrue);
  });

  test('cardio', () {
    Exercise cardio(String name, int minutes, [double meters = 0]) =>
        preset(name, [
          SetEntry.time(minutes * 30),
          SetEntry.time(minutes * 30, pause: 600, meters: meters),
        ]);
    final log = {
      monday: [cardio('Running', 30, 3.1 * 1609.344)],
      DateTime(2026, 6, 2): [cardio('Stationary Bike', 45, 20000)],
      DateTime(2026, 6, 3): [preset('Barbell Row')], // isn't rowing
      DateTime(2026, 6, 6): [cardio('Swimming', 60)],
      DateTime(2026, 6, 7): [cardio('Walking', 120, 12000)], // the next week
    };
    expect(value(log, 'Heart starter'), 4);
    expect(value(log, 'Hour of power'), 120);
    expect(value(log, 'Warm engine'), closeTo(4.25, 0.001));
    expect(value(log, 'Five K'), 5); // 3.1 miles, and walking isn't running
    expect(value(log, 'Hundred miler'), closeTo(22.98, 0.01));
    expect(badge(log, 'Marathon in pieces').progressText, '87%');
    expect(earned(log, 'Tri it'), isTrue);
    expect(value(log, 'Row your boat'), 0);
    expect(value(log, 'On the run'), 1);
  });

  test('muscles and kinds of workout', () {
    final log = {
      monday: [preset('Bench Press'), preset('Tricep Pushdown')],
      DateTime(2026, 6, 3): [preset('Barbell Row'), preset('Barbell Curl')],
      DateTime(2026, 6, 5): [
        preset('Back Squat'),
        preset('Standing Calf Raise'),
      ],
      DateTime(2026, 6, 8): [preset('Crunch'), preset('Lateral Raise')],
    };
    expect(earned(log, 'Push, pull, legs'), isTrue);
    expect(value(log, 'Head to toe'), 4); // the last day is another week
    expect(value(log, 'Friend of leg day'), 1);
    expect(value(log, 'Tree trunks'), 2);
    expect(value(log, 'Calf raiser'), 1);
    expect(earned(on([for (final p in kPresetExercises) preset(p.name)]),
        'Full tour'), isTrue);
  });

  test('trying things and habits', () {
    final log = on([
      preset('Bench Press')
        ..equipment = Equipment.barbell
        ..intensity = 5,
      preset('Dumbbell Row')
        ..equipment = Equipment.kettlebell
        ..note = 'Slow',
      Exercise('Tire Flip')
        ..equipment = Equipment.other
        ..customEquipment = 'Tire'
        ..note = ' '
        ..sets.add(SetEntry(weight: 200, reps: 3, restSeconds: 90)),
    ]);
    expect(value(log, 'Toolbox'), 3);
    expect(value(log, 'Mix master'), 3);
    expect(value(log, 'One of a kind'), 1);
    expect(value(log, 'Swing by'), 1);
    expect(value(log, 'Dear diary'), 1);
    expect(value(log, 'Easy does it'), 1);
    expect(value(log, 'Patience pays'), 1);
  });

  test('records', () {
    DateTime month(int m) => DateTime(2026, m, 10);
    final log = {
      // Out of order, like days that were added later.
      month(4): [lift(150, 5), preset('Bench Press', [set(100, 6)])],
      month(1): [
        lift(100, 5),
        preset('Bench Press', [set(100, 5)]),
        preset('Pull-Up', [set(10, 5)]),
      ],
      month(2): [
        lift(110, 5),
        preset('Pull-Up', [set(45, 5)]), // not 4 times as strong
        preset('Deadlift',
            [SetEntry(weight: 300, reps: 0, outcome: SetOutcome.missed)]),
      ],
      month(3): [lift(110, 6), preset('Deadlift', [set(300, 1)])],
    };
    expect(value(log, 'New best'), 5);
    expect(value(log, 'Triple threat'), 2);
    expect(value(log, 'Still climbing'), 3);
    expect(value(log, 'Double trouble'), 1.5);
    expect(badge(log, 'Double trouble').progressText, '75%');
    expect(earned(log, 'Unfinished business'), isTrue);
    expect(earned({month(2): log[month(2)]!}, 'Unfinished business'), isFalse);
  });

  test('special days', () {
    Log days(List<DateTime> all) => {for (final d in all) d: [lift(100, 5)]};
    expect(earned(days([DateTime(2026, 1, 1)]), "New Year's rep"), isTrue);
    expect(earned(days([DateTime(2026, 10, 31)]), 'Spooky sets'), isTrue);
    expect(earned(days([DateTime(2026, 11, 13)]), 'Lucky thirteen'), isTrue);
    expect(earned(days([DateTime(2026, 11, 14)]), 'Lucky thirteen'), isFalse);
    // Two weeks off are the 1st to the 14th.
    final start = DateTime(2026, 2, 28);
    expect(earned(days([start, DateTime(2026, 3, 14)]), 'Welcome back'), false);
    expect(earned(days([start, DateTime(2026, 3, 15)]), 'Welcome back'), true);
    // Saturday and Sunday are one weekend, though the week starts on Sunday.
    final two = days([
      for (final d in [6, 7, 13, 15]) DateTime(2026, 6, d),
    ]);
    expect(value(two, 'Weekend warrior'), 2);
    expect(value(two, 'Monday motivation'), 1);
    expect(value(two, 'Any day will do'), 3);
    final year = days([
      for (var m = 3; m <= 15; m++) DateTime(2026, m, 1),
    ]);
    expect(value(year, 'Twelve for twelve'), 10); // of one year
    expect(earned(year, 'Four seasons'), isTrue);
    expect(value(year, 'Liftiversary'), 365);
  });

  test('trophies change color with every step', () {
    for (final trophy in trophiesFor(badgesFor({}))) {
      final steps = [for (final c in TrophyColor.values) trophy.needed(c)];
      expect(trophy.color, isNull);
      expect(trophy.next, TrophyColor.gray);
      expect(steps.first, 1);
      expect(steps.last, trophy.badges.length);
      // No two colors at once.
      for (var i = 1; i < steps.length; i++) {
        expect(steps[i], greaterThan(steps[i - 1]), reason: trophy.group.title);
      }
    }
    Trophy trophy(Log log, BadgeGroup group) =>
        trophiesFor(badgesFor(log)).singleWhere((t) => t.group == group);
    // First step and High five.
    expect(trophy(log, BadgeGroup.days).color, TrophyColor.bronze);
    expect(trophy(log, BadgeGroup.days).next, TrophyColor.emerald);
    final strong = trophy(on([lift(495, 1)]), BadgeGroup.plates);
    expect(strong.color, TrophyColor.legend);
    expect(strong.next, isNull);
  });

  test('earning every badge again is worth a crown', () {
    Trophy plates(List<double> weights) => trophiesFor(badgesFor({
          for (final (i, w) in weights.indexed)
            DateTime(2026, 6, 1 + i): [lift(w, 1)],
        })).singleWhere((t) => t.group == BadgeGroup.plates);
    expect(plates([465]).legends, 0);
    expect(plates([465, 495]).legends, 1);
    expect(plates([465, 495]).crowns, 0);
    expect(plates([465, 495]).earnedAgain, 0);

    // On the way to the first crown it stays a legend.
    final onTheWay = plates([495, 230]);
    expect(onTheWay.color, TrophyColor.legend);
    expect(onTheWay.crowns, 0);
    expect(onTheWay.earnedAgain, 2);
    expect(onTheWay.badges.last.value, 495);
    expect(onTheWay.badges.last.againText, '230 of 495');

    expect(plates([495, 230, 500]).crowns, 1);
    expect(plates([495, 230, 500, 600, 100]).crowns, 2);

    // Totals start again from zero.
    Trophy sets(int days) => trophiesFor(badgesFor({
          for (var i = 0; i < days; i++)
            DateTime(2020, 1, 1 + i): [
              preset('Back Squat',
                  [for (var j = 0; j < 50; j++) set(100, 20)]),
            ],
        })).singleWhere((t) => t.group == BadgeGroup.reps);
    WorkoutBadge forLife(Trophy t) =>
        t.badges.singleWhere((b) => b.title == 'Set for life');
    expect(sets(99).legends, 0);
    expect(sets(100).legends, 1); // 5,000 sets and 100,000 reps
    expect(forLife(sets(150)).value, 7500);
    expect(forLife(sets(150)).againText, '2,500 of 5,000');
    expect(sets(199).crowns, 0);
    expect(sets(200).crowns, 1);
    expect(sets(300).crowns, 2);
  });

  test('Roman numerals', () {
    expect([for (final n in [1, 2, 4, 9, 14, 40, 99, 2026]) romanNumeral(n)],
        ['I', 'II', 'IV', 'IX', 'XIV', 'XL', 'XCIX', 'MMXXVI']);
  });

  for (final textSize in [1.0, 2.0]) {
    testWidgets('a trophy with a crown, text $textSize', (tester) async {
      tester.view.physicalSize = const Size(360, 9000);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = textSize;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(MaterialApp(
          theme: buildAppTheme(),
          home: Scaffold(
              body: SingleChildScrollView(
                  child: BadgesPanel(workouts: {
            for (final (i, w) in [495.0, 495.0, 230.0].indexed)
              DateTime(2026, 6, 1 + i): [lift(w, 1)],
          })))));
      expect(find.text('I'), findsOneWidget);
      await tester.tap(find.text('Trophies'));
      await tester.pumpAndSettle();
      expect(find.text('2 of 11 badges for Crown II'), findsOneWidget);
      await tester.tap(find.text('Legend · Crown I'));
      await tester.pumpAndSettle();
      expect(find.textContaining('again for Crown II'), findsOneWidget);
      expect(find.text('Crown II: done'), findsNWidgets(2));
      expect(find.text('Crown II: 230 of 495'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  for (final (name, width, textSize) in [
    ('phone', 360.0, 1.0),
    ('phone with large text', 360.0, 2.0),
    ('computer', 1200.0, 1.0),
  ]) {
    testWidgets('trophy case on a $name', (tester) async {
      tester.view.physicalSize = Size(width, 9000);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = textSize;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(MaterialApp(
          theme: buildAppTheme(),
          home: Scaffold(body: BadgesPanel(workouts: log))));
      final badges = badgesFor(log);
      final earned = badges.where((b) => b.isEarned).length;
      expect(find.text('$earned of ${badges.length} badges'), findsOneWidget);
      await tester.tap(find.text('Next: ${nextBadge(badges)!.title}'));
      await tester.pumpAndSettle();
      for (final group in BadgeGroup.values) {
        expect(find.text(group.title), findsOneWidget);
      }
      expect(find.text('Millionaire'), findsNothing);

      // 3,435 lb is worth two badges, and the next color takes three.
      final weight = find.text('Total weight');
      expect(find.text('Total weight'), findsOneWidget);
      await tester.tap(weight);
      await tester.pumpAndSettle();
      expect(find.text('Gray trophy'), findsOneWidget);
      expect(find.text('1 more badge for Bronze'), findsWidgets);
      expect(find.text('Legend'), findsOneWidget);
      expect(find.text('21 badges'), findsOneWidget);
      expect(find.text('2 of 21 badges'), findsOneWidget);
      // The badges are made when they come into view.
      await tester.scrollUntilVisible(
          find.text('3,435 of 1,000,000 · Hard'), 500,
          scrollable: find.byType(Scrollable).last);
      expect(tester.takeException(), isNull);
    });
  }
}
