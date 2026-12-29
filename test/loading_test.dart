import 'package:flutter/services.dart';
import 'package:flutter_application_1/data/app_store.dart';
import 'package:flutter_application_1/data/friends_store.dart';
import 'package:flutter_application_1/models/duel.dart';
import 'package:flutter_application_1/models/shared_workout.dart';
import 'package:flutter_application_1/models/workout.dart';
import 'package:flutter_application_1/screens/home_shell.dart';
import 'package:flutter_application_1/theme.dart';
import 'package:flutter_application_1/widgets/live_builder.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Loading, keeping up with changes, and data from someone else that is broken.
void main() {
  final store = AppStore.instance;
  final today = dayKey(DateTime.now());
  final before = DateTime(today.year, today.month, today.day - 3);

  Exercise bench() =>
      Exercise('Bench Press')..sets.add(SetEntry(weight: 135, reps: 10));

  setUp(() {
    FriendsStore.instance.show();
    store.loadDays({});
  });
  tearDown(() {
    store
      ..loadDays({})
      ..loadProblem = false
      ..restGoal = null
      ..timer.stop();
  });

  Future<void> open(WidgetTester tester) async {
    tester.view.physicalSize = const Size(520, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
        MaterialApp(theme: buildAppTheme(), home: const HomeShell()));
    await tester.pump();
  }

  test('only days that really changed are taken over', () {
    final mine = bench();
    store.exercisesFor(today).add(mine);
    var told = 0;
    void listener() => told++;
    store.addListener(listener);
    addTearDown(() => store.removeListener(listener));

    // The answer to the app's own change.
    store.applyDays({
      dayId(today): {
        'water': 0,
        'exercises': [mine.toMap()],
      },
    });
    expect(told, 0);
    expect(store.exercisesFor(today).single, same(mine));

    // Changes from another device.
    store.applyDays({
      dayId(before): {
        'water': 2,
        'exercises': [bench().toMap()],
      },
    });
    expect(told, 1);
    expect(store.hasWorkout(before), isTrue);
    expect(store.waterFor(before), 2);
    expect(store.exercisesFor(today).single, same(mine));

    store.applyDays({dayId(before): null, '2020-01-01': null});
    expect(told, 2);
    expect(store.hasWorkout(before), isFalse);
    expect(store.waterFor(before), 0);

    // One that can't be read changes nothing.
    expect(
        () => store.applyDays({
              dayId(today): null,
              dayId(before): {
                'exercises': ['?'],
              },
            }),
        throwsA(anything));
    expect(store.exercisesFor(today).single, same(mine));
  });

  test('numbers from a friend that would break the page are left out', () {
    Map<String, Object> duel(num target) => {
          'people': ['me', 'sam'],
          'names': {'me': 'Alex', 'sam': 'Sam'},
          'spinner': 'me',
          'round': 1,
          'goal': 'legs',
          'target': target,
          'start': dayId(before),
          'end': dayId(today),
          'until': today,
          'scores': {'sam': double.infinity},
          'wins': <String, int>{},
        };
    expect(Duel.fromMap('me_sam', duel(20))!.scores, isEmpty);
    expect(Duel.fromMap('me_sam', duel(double.infinity)), isNull);
    expect(Duel.fromMap('me_sam', duel(double.nan)), isNull);

    Map<String, dynamic> lift(String name, num weight, [int sets = 1]) => {
          'name': name,
          'sets': [
            for (var i = 0; i < sets; i++) {'weight': weight, 'reps': 5},
          ],
        };
    expect(
      readSharedDay({
        'exercises': [
          lift('Bench Press', 135),
          lift('Squat', double.infinity),
          lift('Row', double.nan),
          lift('Curl', 1e300),
          lift('x' * 5000, 100),
          lift('Dip', 100, 5000),
        ],
      }).map((e) => e.name),
      ['Bench Press'],
    );
    expect(
        readSharedDay({
          'exercises': [for (var i = 0; i < 5000; i++) lift('Row $i', 1)],
        }),
        hasLength(100));
  });

  testWidgets('a hidden tab waits, and catches up when it is back',
      (tester) async {
    final live = ValueNotifier(true);
    final number = ValueNotifier(0);
    var built = 0;
    await tester.pumpWidget(MaterialApp(
      home: LiveScope(
        live: live,
        child: LiveBuilder(
          listenable: number,
          builder: (_) {
            built++;
            return Text('${number.value}');
          },
        ),
      ),
    ));
    number.value = 1;
    await tester.pump();
    expect((built, find.text('1').evaluate().length), (2, 1));

    live.value = false;
    number.value = 2;
    number.value = 3;
    await tester.pump();
    expect(built, 2);

    live.value = true;
    await tester.pump();
    expect((built, find.text('3').evaluate().length), (3, 1));

    // Nothing to catch up with.
    live.value = false;
    live.value = true;
    await tester.pump();
    expect(built, 3);
  });

  testWidgets('Home shows changes made on another tab', (tester) async {
    await open(tester);
    await tester.tap(find.text('Workout'));
    await tester.pumpAndSettle();
    store.exercisesFor(today).add(bench());
    store.saveDay(today);
    await tester.pumpAndSettle();
    expect(find.text('Bench Press'), findsOneWidget);

    // Already while it's being swiped into view.
    final finger = await tester.startGesture(const Offset(100, 700));
    for (var i = 0; i < 10; i++) {
      await finger.moveBy(const Offset(10, 0));
      await tester.pump();
    }
    expect(find.text('Bench Press · 135 lb × 10'), findsOneWidget);
    await finger.up();
    await tester.pumpAndSettle();

    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    expect(find.text('1 exercise · 1 set'), findsOneWidget);
  });

  testWidgets('nothing can be changed before the workouts are there',
      (tester) async {
    store.loaded = false;
    await open(tester);
    for (final tab in ['Home', 'Calendar', 'Workout']) {
      await tester.tap(find.text(tab));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.bySemanticsLabel('Loading'), findsOneWidget, reason: tab);
      expect(find.text('15'), findsNothing, reason: tab); // a day to tap
    }

    // Without internet it says so. Settings can still be opened.
    store.loadProblem = true;
    store.setWaterGoal(8); // tells the screens
    await tester.pump();
    expect(find.textContaining("can't be reached"), findsOneWidget);
    await tester.tap(find.text('Home'));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.byTooltip('Settings'));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Log off'), findsOneWidget);

    await tester.tap(find.text('Home'));
    await tester.pump(const Duration(milliseconds: 100));
    store.loadDays({});
    await tester.pumpAndSettle();
    expect(find.text('Ready to lift?'), findsOneWidget);
  });

  testWidgets('the rest alert also goes off on another tab', (tester) async {
    var alerts = 0;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform, (call) async {
      if (call.method == 'SystemSound.play') alerts++;
      return null;
    });
    store.exercisesFor(today).add(bench());
    store.restGoal = 1;
    await open(tester);
    await tester.tap(find.text('Workout'));
    await tester.pumpAndSettle();
    store.timer.startRest();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.text('Calendar'));
    await tester.pump();
    alerts = 0; // taps make a sound too
    // The timer looks at the real clock.
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 1100)));
    await tester.pump(const Duration(milliseconds: 500));
    expect(alerts, 1);
  });
}
