import 'package:flutter_application_1/data/app_store.dart';
import 'package:flutter_application_1/data/set_drafts.dart';
import 'package:flutter_application_1/data/workout_timer.dart';
import 'package:flutter_application_1/models/exercise_library.dart';
import 'package:flutter_application_1/models/workout.dart';
import 'package:flutter_application_1/screens/workout_page.dart';
import 'package:flutter_application_1/widgets/exercise_card.dart';
import 'package:flutter_application_1/widgets/workout_timer_bar.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Cardio is logged by time, with pauses. Nobody is signed in, so nothing
/// reaches Firebase.
void main() {
  final store = AppStore.instance;
  final day = DateTime(2026, 5, 4);
  late DateTime now;
  late WorkoutTimer timer;
  late Exercise run;

  setUp(() {
    now = DateTime(2026, 5, 4, 18);
    timer = WorkoutTimer(now: () => now);
    run = kPresetExercises.firstWhere((p) => p.name == 'Running').toExercise();
    store.exercisesFor(day)
      ..clear()
      ..add(run);
  });
  tearDown(() => store.exercisesFor(day).clear());
  void wait(int seconds) => now = now.add(Duration(seconds: seconds));

  Future<void> open(WidgetTester tester, {bool timed = true}) async {
    tester.view.physicalSize = const Size(520, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: ListenableBuilder(
          listenable: store,
          builder: (context, _) => ListView(children: [
            WorkoutTimerBar(timer: timer),
            for (final e in store.exercisesFor(day))
              ExerciseCard(
                key: ValueKey(e.id),
                exercise: e,
                drafts: store.drafts.of(day, e),
                timer: timed ? timer : null,
                onTimed: (draft) => store.saveTime(day, draft),
                onDistance: (i, meters, unit) =>
                    store.saveDistance(day, e.id, i, meters, unit),
                onDeleteSet: (i) {
                  e.sets.removeAt(i);
                  store.saveDay(day);
                },
                onDeleteExercise: () {},
                onChanged: () => store.saveDay(day),
              ),
          ]),
        ),
      ),
    ));
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Finder button(String label) => find.widgetWithText(FilledButton, label);
  List<(int?, int?)> times() =>
      [for (final s in run.sets) (s.restSeconds, s.setSeconds)];

  testWidgets('a run with a pause is saved as it goes', (tester) async {
    await open(tester);
    expect(find.text('Add set'), findsNothing);

    await tap(tester, button('Start'));
    wait(600);
    await tap(tester, button('Pause'));
    expect(times(), [(null, 600)]); // already saved

    wait(90);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('1:30'), findsOneWidget); // the pause is counting
    await tap(tester, button('Resume'));
    wait(300);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('15:00'), findsOneWidget); // both parts together
    await tap(tester, button('Finish'));

    expect(times(), [(null, 600), (90, 300)]);
    expect(run.seconds, 900);
    expect(find.text('Paused 1:30'), findsOneWidget);
    expect(find.text('15:00 total'), findsOneWidget);
    expect(timer.isResting || timer.isTimingSet, isFalse);
  });

  testWidgets('finishing while paused does not add the pause', (tester) async {
    await open(tester);
    await tap(tester, button('Start'));
    wait(120);
    await tap(tester, button('Pause'));
    wait(60);
    await tap(tester, button('Finish'));
    wait(60);
    await tap(tester, button('Start again'));
    wait(30);
    await tap(tester, button('Finish'));
    expect(times(), [(null, 120), (null, 30)]);
  });

  testWidgets('it can be paused and finished from the bar at the top',
      (tester) async {
    await open(tester);
    await tap(tester, button('Start'));
    wait(60);
    await tap(tester, find.widgetWithText(TextButton, 'Pause'));
    expect(times(), [(null, 60)]);
    await tap(tester, button('Resume'));
    wait(45);
    await tap(tester, find.byTooltip('Finish cardio'));
    expect(run.seconds, 105);
  });

  testWidgets('time can be typed in, also for past workouts', (tester) async {
    await open(tester, timed: false);
    expect(button('Start'), findsNothing);
    await tap(tester, button('Add time'));
    await tester.enterText(find.widgetWithText(TextField, 'Minutes'), '32.5');
    await tester.pump();
    await tap(tester, button('Add'));
    expect(run.seconds, 1950);
    expect(find.text('32:30 total'), findsOneWidget);

    await tap(tester, find.byTooltip('Delete time'));
    await tap(tester, find.text('Delete'));
    expect(run.sets, isEmpty);
  });

  testWidgets('typed time is kept if the workout reloads meanwhile',
      (tester) async {
    await open(tester);
    await tap(tester, button('Add time'));
    await tester.enterText(find.widgetWithText(TextField, 'Minutes'), '20');
    store.loadDays({
      dayId(day): {
        'exercises': [run.toMap()],
      },
    });
    await tester.pump();
    await tap(tester, button('Add'));
    expect(store.exercisesFor(day).single.seconds, 1200);
    expect(find.text('20:00 total'), findsOneWidget);
  });

  test('a saved day that cannot be read does not clear the others', () {
    run.sets.add(SetEntry.time(600));
    store.addWater(day, 3);
    addTearDown(() => store.addWater(day, -3));
    expect(
      () => store.loadDays({
        '2026-05-03': {'exercises': []},
        dayId(day): {
          'exercises': [
            {'name': 'Running', 'sets': 'broken'},
          ],
        },
      }),
      throwsA(anything),
    );
    expect(store.exercisesFor(day), [run]);
    expect(store.waterFor(day), 3);
  });

  testWidgets('distance can be typed in with the time', (tester) async {
    await open(tester, timed: false);
    await tap(tester, button('Add time'));
    await tester.enterText(find.widgetWithText(TextField, 'Minutes'), '30');
    await tester.enterText(
        find.widgetWithText(TextField, 'Distance (optional)'), '5');
    await tap(tester, find.widgetWithText(ChoiceChip, 'km'));
    expect(find.text('10.0 km/h · 6:00 /km'), findsOneWidget); // before saving
    await tap(tester, button('Add'));
    expect(run.meters, 5000);
    expect(run.distanceUnit, DistanceUnit.kilometers);
    expect(find.text('30:00 total · 5 km'), findsOneWidget);
    expect(find.text('5 km · 10.0 km/h · 6:00 /km'), findsOneWidget);

    // Emptying it removes the distance, but keeps the time.
    await tap(tester, find.text('5 km · 10.0 km/h · 6:00 /km'));
    await tester.enterText(find.byType(TextField), '');
    await tester.pump();
    await tap(tester, button('Save'));
    expect(run.meters, 0);
    expect(find.text('30:00 total'), findsOneWidget);
    expect(find.text('Add distance'), findsOneWidget);
  });

  testWidgets('a wrong distance cannot be saved', (tester) async {
    await open(tester);
    await tap(tester, button('Add time'));
    await tester.enterText(find.widgetWithText(TextField, 'Minutes'), '30');
    for (final wrong in ['-2', '0', 'abc', '9999999']) {
      await tester.enterText(
          find.widgetWithText(TextField, 'Distance (optional)'), wrong);
      await tester.pump();
      expect(tester.widget<FilledButton>(button('Add')).onPressed, isNull,
          reason: wrong);
    }
  });

  testWidgets('distance is for the whole run, not the part before a pause',
      (tester) async {
    await open(tester);
    await tap(tester, button('Start'));
    wait(600);
    await tap(tester, button('Pause'));
    expect(find.text('Add distance'), findsNothing); // not over yet
    await tap(tester, button('Resume'));
    wait(600);
    expect(find.text('Add distance'), findsNothing);
    await tap(tester, button('Finish'));

    await tap(tester, find.text('Add distance'));
    await tester.enterText(find.byType(TextField), '2');
    await tester.pump();
    await tap(tester, button('Save'));
    expect(find.text('2 mi · 6.0 mph · 10:00 /mi'), findsOneWidget);
    expect(run.sets.first.meters, isNull);
  });

  group('finishing with the timer', () {
    final today = DateTime.now();

    Future<void> finish(WidgetTester tester, String name, Finder how) async {
      final e = kPresetExercises.firstWhere((p) => p.name == name).toExercise();
      store.exercisesFor(today)
        ..clear()
        ..add(e);
      addTearDown(() {
        store.timer.stop();
        store.exercisesFor(today).clear();
      });
      // Already ran for a while, and is paused.
      final draft = SetDraft(cardioId: e.id);
      store.timer.startSet(draft);
      store.timer.finishSet();
      e.sets.add(SetEntry.time(600));
      await tester.pumpWidget(MaterialApp(home: WorkoutPage(date: today)));
      await tap(tester, how);
      expect(store.timer.cardioId, isNull);
    }

    for (final (where, how) in [
      ('card', find.widgetWithText(FilledButton, 'Finish')),
      ('bar', find.byTooltip('Finish cardio')),
    ]) {
      testWidgets('asks for the distance from the $where', (tester) async {
        await finish(tester, 'Running', how);
        expect(find.text('How far did you go?'), findsOneWidget);
        await tester.enterText(find.byType(TextField), '1');
        await tester.pump();
        await tap(tester, button('Save'));
        expect(store.exercisesFor(today).single.meters, 1609.344);
      });
    }

    testWidgets('keeps the time if the distance is skipped', (tester) async {
      await finish(tester, 'Running', find.byTooltip('Finish cardio'));
      await tap(tester, find.text('Skip'));
      expect(store.exercisesFor(today).single.seconds, 600);
    });

    testWidgets('does not ask for jump rope', (tester) async {
      await finish(tester, 'Jump Rope', find.byTooltip('Finish cardio'));
      expect(find.text('How far did you go?'), findsNothing);
    });
  });

  test('starting a set saves the cardio that was running', () {
    final cardio = SetDraft(
        cardioId: run.id, onFinished: (d) => store.saveTime(day, d));
    timer.startSet(cardio);
    wait(200);
    final set = SetDraft();
    timer.startSet(set);
    expect(times(), [(null, 200)]);
    expect(set.restSeconds, isNull);
  });

  test('resting after a set is not a pause in the cardio', () {
    timer.startRest();
    wait(60);
    final cardio = SetDraft(cardioId: run.id);
    timer.startSet(cardio);
    expect(cardio.restSeconds, isNull);
  });

  test('time and muscles are kept when saved', () {
    run.sets.addAll([SetEntry.time(600), SetEntry.time(300, pause: 45)]);
    final loaded = Exercise.fromMap(run.toMap());
    expect(loaded.isTimed, isTrue);
    expect(loaded.seconds, 900);
    expect(loaded.sets.last.restSeconds, 45);
    expect(loaded.primary, run.primary);
    expect(loaded.volume, 0);
  });

  test('shows hours for long times', () {
    expect(formatSeconds(3599), '59:59');
    expect(formatSeconds(3700), '1:01:40');
  });
}
