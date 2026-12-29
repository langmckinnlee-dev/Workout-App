import 'package:flutter/services.dart';
import 'package:flutter_application_1/data/app_store.dart';
import 'package:flutter_application_1/data/friends_store.dart';
import 'package:flutter_application_1/models/exercise_library.dart';
import 'package:flutter_application_1/models/muscle_group.dart';
import 'package:flutter_application_1/models/routine.dart';
import 'package:flutter_application_1/models/workout.dart';
import 'package:flutter_application_1/models/workout_summary.dart';
import 'package:flutter_application_1/screens/home_shell.dart';
import 'package:flutter_application_1/screens/settings_page.dart';
import 'package:flutter_application_1/screens/workout_page.dart';
import 'package:flutter_application_1/theme.dart';
import 'package:flutter_application_1/widgets/ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Opens the real screens. Nobody is signed in, so nothing reaches Firebase.
void main() {
  final store = AppStore.instance;
  final today = DateTime.now();

  setUp(() {
    store.loaded = true;
    FriendsStore.instance.show(); // turned off
    store.exercisesFor(today).clear();
    store.addWater(today, -99);
    store.timer.stop();
  });

  Future<void> open(WidgetTester tester, Widget page) async {
    // The test font is about twice as wide as the real one, so this is
    // stricter than a 320 pixel phone. Any overflow fails the test.
    tester.view.physicalSize = const Size(520, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(theme: buildAppTheme(), home: page));
    await tester.pumpAndSettle();
  }

  void logBench() => store.exercisesFor(today).add(
      kPresetExercises.firstWhere((p) => p.name == 'Bench Press').toExercise()
        ..sets.add(SetEntry(weight: 135, reps: 10)));

  testWidgets('home invites a new user to start', (tester) async {
    await open(tester, const HomeShell(name: 'Alex Sample'));
    expect(find.textContaining(', Alex'), findsOneWidget);
    expect(find.text('Ready to lift?'), findsOneWidget);
    expect(find.text("Start today's workout"), findsOneWidget);
  });

  testWidgets("home shows today's workout and opens it", (tester) async {
    logBench();
    await open(tester, const HomeShell());
    expect(find.text('1 exercise · 1 set'), findsOneWidget);

    await tester.tap(find.text('Continue workout'));
    await tester.pumpAndSettle();
    expect(find.text('Bench Press'), findsOneWidget);
    // It's a tab, so the bar stays.
    expect(find.text('Challenges'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Continue workout'), findsOneWidget);
  });

  int selectedTab(WidgetTester tester) => tester
      .widget<NavigationBar>(find.byType(NavigationBar))
      .selectedIndex;

  testWidgets('swiping goes through the tabs in order, and back',
      (tester) async {
    await open(tester, const HomeShell());
    Future<void> swipe(double by) async {
      await tester.flingFrom(const Offset(260, 700), Offset(by, 0), 1000);
      await tester.pumpAndSettle();
    }

    final pages = [
      (0, find.text("Start today's workout")),
      (1, find.text('lifted this month')),
      (3, find.text("Let's get moving")), // 2 is the plus button
      (4, find.byTooltip('How challenges work')),
    ];
    Future<void> isOn(int i) async {
      expect(selectedTab(tester), pages[i].$1);
      for (final (j, (_, page)) in pages.indexed) {
        expect(page.evaluate().length, j == i ? 1 : 0, reason: '$i, $page');
      }
    }

    await swipe(200); // nothing before Home
    await isOn(0);
    for (final i in [1, 2, 3]) {
      await swipe(-200);
      await isOn(i);
    }
    await swipe(-200); // nothing after Challenges
    await isOn(3);
    for (final i in [2, 1, 0]) {
      await swipe(200);
      await isOn(i);
    }

    // A swipe that goes up and down only scrolls.
    await tester.flingFrom(
        const Offset(260, 700), const Offset(-30, -300), 1000);
    await tester.pumpAndSettle();
    expect(selectedTab(tester), 0);

    // Settings isn't one of the tabs.
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await swipe(-200);
    expect(find.text('Log off'), findsOneWidget);
  });

  testWidgets('sliding the intensity does not change the tab', (tester) async {
    logBench();
    await open(tester, const HomeShell());
    await tester.tap(find.text('Workout'));
    await tester.pumpAndSettle();
    final slider = find.byType(Slider);
    final box = tester.getRect(slider);
    await tester.dragFrom(
        Offset(box.left + 40, box.center.dy), Offset(box.width - 60, 0));
    await tester.pumpAndSettle();
    expect(tester.widget<Slider>(slider).value, 10);
    await tester.dragFrom(
        Offset(box.right - 40, box.center.dy), Offset(60 - box.width, 0));
    await tester.pumpAndSettle();
    expect(tester.widget<Slider>(slider).value, 1);
    expect(selectedTab(tester), 3);
  });

  testWidgets('the calendar stays on its month when swiping away',
      (tester) async {
    await open(tester, const HomeShell());
    await tester.tap(find.text('Calendar'));
    await tester.pumpAndSettle();
    final month = find.textContaining(RegExp(r'^[A-Z][a-z]+ \d{4}$'));
    final now = tester.widget<Text>(month).data;
    await tester.tap(find.byTooltip('Previous month'));
    await tester.pumpAndSettle();
    final before = tester.widget<Text>(month).data;
    expect(before, isNot(now));
    for (final by in [-200.0, 200.0]) {
      await tester.flingFrom(const Offset(260, 700), Offset(by, 0), 1000);
      await tester.pumpAndSettle();
    }
    expect(selectedTab(tester), 1);
    expect(tester.widget<Text>(month).data, before);
  });

  testWidgets('the workout tab keeps unsaved sets and the timer',
      (tester) async {
    logBench();
    await open(tester, const HomeShell());
    await tester.tap(find.text('Workout'));
    await tester.pumpAndSettle();
    expect(find.text("Today's workout"), findsOneWidget);
    await tester.tap(find.text('Add set'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, '222');
    store.timer.startRest();
    await tester.pump();
    expect(find.textContaining('Rest  '), findsOneWidget);

    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Workout'));
    await tester.pumpAndSettle();
    expect(find.text('222'), findsOneWidget);
    expect(find.textContaining('Rest  '), findsOneWidget);
    store.drafts.clear();
  });

  testWidgets('the workout tab waits until the workouts have loaded',
      (tester) async {
    store.loaded = false;
    tester.view.physicalSize = const Size(520, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
        MaterialApp(theme: buildAppTheme(), home: const HomeShell()));
    await tester.tap(find.text('Workout'));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text("Today's workout"), findsOneWidget);
    expect(find.byType(WorkoutPage), findsNothing);
  });

  testWidgets('a workout on the tab can go on past midnight', (tester) async {
    final before = DateTime(today.year, today.month, today.day - 1);
    addTearDown(() => store.exercisesFor(before).clear());
    store.exercisesFor(before).add(Exercise('Barbell Row')
      ..sets.add(SetEntry(weight: 135, reps: 10)));
    store.timer.startRest();
    await open(tester, WorkoutPage(date: before, inTab: true));
    expect(find.textContaining('Rest  '), findsOneWidget);
    // There is no page to replace on a tab.
    expect(find.byTooltip('Do this workout today'), findsNothing);
  });

  testWidgets('the calendar opens today in the tab, and repeats into it',
      (tester) async {
    final before = DateTime(today.year, today.month, today.day - 1);
    addTearDown(() => store.exercisesFor(before).clear());
    logBench();
    store.exercisesFor(before).add(kPresetExercises
        .firstWhere((p) => p.name == 'Barbell Row')
        .toExercise()
      ..sets.add(SetEntry(weight: 135, reps: 10)));
    await open(tester, const HomeShell());
    await tester.tap(find.text('Calendar'));
    await tester.pumpAndSettle();
    if (before.month != today.month) {
      await tester.tap(find.byTooltip('Previous month'));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.bySemanticsLabel('${shortDate(before)}, Pull'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Do this workout today'));
    await tester.pumpAndSettle();
    expect(find.text('Challenges'), findsOneWidget); // the bar
    expect(find.text("Today's workout"), findsOneWidget);
    expect([for (final e in store.exercisesFor(today)) e.name],
        ['Bench Press', 'Barbell Row']);
  });

  testWidgets('every tab opens, and back returns home', (tester) async {
    logBench();
    await open(tester, const HomeShell(email: 'alex@example.com'));
    await tester.tap(find.text('Calendar'));
    await tester.pumpAndSettle();
    expect(find.text('lifted this month'), findsOneWidget);
    expect(find.text('Push'), findsNWidgets(2)); // the legend and the list
    expect(find.text('Bench Press · 135 lb × 10'), findsOneWidget);
    expect(find.bySemanticsLabel('${shortDate(today)}, Push'), findsOneWidget);

    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('alex@example.com'), findsOneWidget);
    expect(find.text('Log off'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Your muscles'), findsOneWidget);
  });

  testWidgets('the plus button adds an exercise from any tab', (tester) async {
    await open(tester, const HomeShell());
    await tester.tap(find.text('Calendar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();
    expect(find.text('Custom exercise'), findsOneWidget);

    // Closing it stays on the same tab and adds nothing.
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(find.text('lifted this month'), findsOneWidget);
    expect(store.exercisesFor(today), isEmpty);

    // Picking one opens today's workout with it.
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bench Press'));
    await tester.pumpAndSettle();
    expect(find.text("Today's workout"), findsOneWidget);
    expect(store.exercisesFor(today).single.name, 'Bench Press');
  });

  testWidgets('an earlier workout can be done again', (tester) async {
    final before = DateTime(today.year, today.month, today.day - 3);
    addTearDown(() => store.exercisesFor(before).clear());
    store.exercisesFor(before).addAll([
      for (final name in ['Bench Press', 'Barbell Row'])
        kPresetExercises.firstWhere((p) => p.name == name).toExercise()
          ..equipment = Equipment.barbell
          ..sets.add(SetEntry(weight: 135, reps: 10)),
    ]);
    await open(tester, WorkoutPage(date: today));
    await tester.tap(find.text('Bench Press, Barbell Row'));
    await tester.pumpAndSettle();
    final now = store.exercisesFor(today);
    expect([for (final e in now) e.name], ['Bench Press', 'Barbell Row']);
    expect(now.first.sets, isEmpty);
    expect(now.first.equipment, Equipment.barbell);
    expect(now.first.id, isNot(store.exercisesFor(before).first.id));

    // From the old day it only adds what's missing.
    now.removeLast();
    await open(tester, WorkoutPage(date: before));
    await tester.tap(find.byTooltip('Do this workout today'));
    await tester.pumpAndSettle();
    expect(find.text("Today's workout"), findsOneWidget);
    expect([for (final e in now) e.name], ['Bench Press', 'Barbell Row']);
    expect(store.exercisesFor(before).first.sets, hasLength(1));
  });

  testWidgets('a workout can be saved as a routine and used again',
      (tester) async {
    logBench();
    await open(tester, WorkoutPage(date: today));
    await tester.tap(find.byTooltip('Save as routine'));
    await tester.pumpAndSettle();
    expect(find.text('Push'), findsOneWidget); // a suggested name
    await tester.enterText(find.byType(TextField).last, 'Chest night');
    await tester.pump();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    final routine = store.routines.single;
    expect(routine.exercises.single.sets, isEmpty);
    expect(Routine.fromMap(routine.toMap())!.toMap(), routine.toMap());
    expect(Routine.fromMap({'name': 3}), isNull);
    expect(store.exportData(), contains('Chest night'));
    store.saveRoutine('CHEST NIGHT', routine.exercises); // replaces it
    expect(store.routines, hasLength(1));

    store.exercisesFor(today).clear();
    await open(tester, const SizedBox());
    await open(tester, WorkoutPage(date: today));
    await tester.tap(find.text('CHEST NIGHT'));
    await tester.pumpAndSettle();
    expect(store.exercisesFor(today).single.name, 'Bench Press');

    store.exercisesFor(today).clear();
    await open(tester, const SizedBox());
    await open(tester, WorkoutPage(date: today));
    await tester.tap(find.byTooltip('Delete routine'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(store.routines, isEmpty);
  });

  testWidgets('finishing sums up the workout and copies it', (tester) async {
    final before = DateTime(today.year, today.month, today.day - 3);
    addTearDown(() => store.exercisesFor(before).clear());
    store.exercisesFor(before).add(kPresetExercises
        .firstWhere((p) => p.name == 'Bench Press')
        .toExercise()
      ..sets.add(SetEntry(weight: 125, reps: 10)));
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        copied = (call.arguments as Map)['text'] as String;
      }
      return null;
    });
    await open(tester, WorkoutPage(date: today));
    expect(find.text('Finish workout'), findsNothing); // nothing done yet

    logBench();
    await open(tester, const SizedBox());
    await open(tester, WorkoutPage(date: today));
    await tester.tap(find.text('Finish workout'));
    await tester.pumpAndSettle();
    expect(find.text('Nice work!'), findsOneWidget);
    expect(find.text('A new personal best!'), findsOneWidget);
    await tester.tap(find.text('Copy to share'));
    await tester.pumpAndSettle();
    expect(copied, contains('Bench Press: 135 lb × 10'));
    expect(find.text('Nice work!'), findsNothing);
  });

  testWidgets('body weight is kept for each day', (tester) async {
    addTearDown(() {
      store.setBodyWeight(null);
      store.weightLog.clear();
    });
    final before = DateTime(today.year, today.month, today.day - 9);
    await open(tester, const SettingsPage());
    await tester.tap(find.text('Body weight'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), '180');
    await tester.pump();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(store.weightLog, {dayKey(today): 180});

    store.weightLog[before] = 184.5;
    await tester.tap(find.text('Body weight'));
    await tester.pumpAndSettle();
    expect(find.text('Down 4.5 lb since ${shortDate(before)}'), findsOneWidget);
    await tester.tap(find.byTooltip('Delete weight').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(store.weightLog, {dayKey(today): 180});
    expect(store.exportData(), contains(dayId(today)));
  });

  testWidgets('exercises can be dragged into another order', (tester) async {
    store.exercisesFor(today).addAll([
      for (final name in ['Bench Press', 'Back Squat', 'Pull-Up'])
        kPresetExercises.firstWhere((p) => p.name == name).toExercise(),
    ]);
    List<String> order() =>
        [for (final e in store.exercisesFor(today)) e.name];
    await open(tester, WorkoutPage(date: today));
    await tester.tap(find.byTooltip('Change the order'));
    await tester.pumpAndSettle();
    final drag = await tester
        .startGesture(tester.getCenter(find.byIcon(Icons.drag_handle).first));
    for (var i = 0; i < 6; i++) {
      await drag.moveBy(const Offset(0, 15));
      await tester.pump(const Duration(milliseconds: 100));
    }
    await drag.up();
    await tester.pumpAndSettle();
    expect(order(), ['Back Squat', 'Bench Press', 'Pull-Up']);

    store.moveExercise(today, store.exercisesFor(today).last.id, 0);
    expect(order(), ['Pull-Up', 'Back Squat', 'Bench Press']);
  });

  testWidgets('home leads to every exercise and its best', (tester) async {
    logBench();
    store.exercisesFor(today).addAll([
      Exercise('Bench Press', equipment: Equipment.dumbbell)
        ..sets.add(SetEntry(weight: 60, reps: 9)),
      Exercise('Back Squat'), // nothing done
    ]);
    await open(tester, const HomeShell());
    await tester.tap(find.text('See all exercises'));
    await tester.pumpAndSettle();
    expect(find.text('Best: 135 lb × 10'), findsOneWidget);
    expect(find.text('Best: 60 lb × 9'), findsOneWidget);
    expect(find.text('Back Squat'), findsNothing);

    await tester.enterText(find.byType(TextField), 'dumb bench');
    await tester.pumpAndSettle();
    expect(find.text('Best: 135 lb × 10'), findsNothing);
    await tester.tap(find.text('Best: 60 lb × 9'));
    await tester.pumpAndSettle();
    expect(find.text('Every time you did it'), findsOneWidget);
  });

  testWidgets('a new user can start with a ready-made workout', (tester) async {
    await open(tester, WorkoutPage(date: today));
    await tester.scrollUntilVisible(find.text('Legs'), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('Legs'));
    await tester.pumpAndSettle();
    expect(store.exercisesFor(today), hasLength(5));
    expect(find.text('Back Squat'), findsOneWidget);
    for (final r in starterRoutines()) {
      expect(workoutTypes(r.exercises).first.label, r.name);
    }
  });

  testWidgets('only the last workout of each kind can be done again',
      (tester) async {
    DateTime ago(int days) =>
        DateTime(today.year, today.month, today.day - days);
    void log(int days, List<String> names) {
      addTearDown(store.exercisesFor(ago(days)).clear);
      store.exercisesFor(ago(days)).addAll([
        for (final name in names)
          kPresetExercises.firstWhere((p) => p.name == name).toExercise()
            ..sets.add(SetEntry(weight: 100, reps: 10)),
      ]);
    }

    log(1, ['Bench Press']);
    log(2, ['Back Squat', 'Crunch']); // legs with abs
    log(3, ['Overhead Press']); // an older push day
    log(4, ['Leg Press']); // an older leg day
    log(5, ['Barbell Row']);
    log(6, ['Back Squat', 'Bench Press']); // both, so another kind
    log(7, ['Crunch']);
    expect(workoutsToRepeat(store.workouts, today),
        [for (final days in [1, 2, 5, 6, 7]) ago(days)]);

    await open(tester, WorkoutPage(date: today));
    expect(find.text('Push'), findsOneWidget);
    expect(find.text('Bench Press'), findsOneWidget);
    expect(find.text('Overhead Press'), findsNothing);
    expect(find.text('New here? Try one of these'), findsNothing);
  });

  testWidgets('starter workouts go away even with one kind of workout',
      (tester) async {
    for (final days in [1, 2, 3]) {
      expect(store.workoutDays().length, lessThan(3));
      final day = DateTime(today.year, today.month, today.day - days);
      addTearDown(store.exercisesFor(day).clear);
      store.exercisesFor(day).add(Exercise('Bench Press')
        ..sets.add(SetEntry(weight: 100, reps: 10)));
    }
    await open(tester, WorkoutPage(date: today));
    expect(find.text('Or do one again'), findsOneWidget);
    expect(find.text('New here? Try one of these'), findsNothing);
  });

  testWidgets('a note comes back the next time', (tester) async {
    logBench();
    await open(tester, WorkoutPage(date: today));
    await tester.tap(find.text('Add note'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Seat on 4 ');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Seat on 4'), findsOneWidget);
    final saved = store.exercisesFor(today).single;
    expect(Exercise.fromMap(saved.toMap()).note, 'Seat on 4');
    expect(again(saved).note, 'Seat on 4');

    await tester.tap(find.text('Seat on 4'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, '');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(saved.note, isNull);
  });

  testWidgets('the plus button waits until the workouts have loaded',
      (tester) async {
    await open(tester, const HomeShell());
    store.loaded = false;
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();
    expect(find.text('Custom exercise'), findsNothing);
    expect(find.textContaining('Still loading'), findsOneWidget);
  });

  testWidgets('a workout shows which muscles an exercise works',
      (tester) async {
    logBench();
    await open(tester, WorkoutPage(date: today));
    await tester.tap(find.byTooltip('Muscles worked'));
    await tester.pumpAndSettle();
    expect(find.text('Main muscles, 1 set each'), findsOneWidget);
    expect(find.textContaining('Triceps. '), findsOneWidget);
  });

  testWidgets('glasses of water can be added and removed', (tester) async {
    await open(tester, const HomeShell());
    await tester.tap(find.text('glasses today'));
    await tester.pumpAndSettle();
    expect(find.text('Start with your first glass'), findsOneWidget);

    for (var i = 0; i < store.waterGoal; i++) {
      await tester.tap(find.text('Add a glass'));
      await tester.pumpAndSettle();
    }
    expect(find.text('Goal reached. Nice work!'), findsOneWidget);

    await tester.tap(find.byTooltip('Remove a glass'));
    await tester.pumpAndSettle();
    expect(find.text('Just one more to go!'), findsOneWidget);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('glasses today'), findsOneWidget);
  });

  testWidgets('an exercise can be added to an empty workout', (tester) async {
    await open(tester, WorkoutPage(date: today));
    expect(find.text("Let's get moving"), findsOneWidget);

    await tester.tap(find.text('Exercise'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bench Press'));
    await tester.pumpAndSettle();

    expect(store.exercisesFor(today).single.name, 'Bench Press');
    expect(find.text('Start set'), findsOneWidget);
  });

  Future<void> openCustom(WidgetTester tester, String name) async {
    await open(tester, WorkoutPage(date: today));
    // Tall enough to show the whole form.
    tester.view.physicalSize = const Size(520, 2400);
    await tester.tap(find.text('Exercise'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Custom exercise'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), name);
    await tester.pumpAndSettle();
  }

  /// Presses the button at the bottom of the custom form.
  Future<void> press(WidgetTester tester, String label) async {
    await tester.pump(); // the button depends on what was just tapped
    await tester.tap(find.widgetWithText(FilledButton, label));
    await tester.pumpAndSettle();
  }

  testWidgets('a custom exercise needs a primary muscle', (tester) async {
    await openCustom(tester, 'smith machine lunge ');
    await press(tester, 'Add exercise');
    expect(store.exercisesFor(today), isEmpty);
    expect(find.text('Choose at least one primary muscle, or Cardio.'),
        findsOneWidget);

    // Twice makes it a secondary muscle, which isn't enough.
    final quads = find.widgetWithText(ActionChip, 'Quads');
    await tester.tap(quads);
    await tester.pump();
    await tester.tap(quads);
    await press(tester, 'Add exercise');
    expect(store.exercisesFor(today), isEmpty);

    final glutes = find.widgetWithText(ActionChip, 'Glutes');
    await tester.tap(glutes);
    await press(tester, 'Add exercise');
    final added = store.exercisesFor(today).single;
    expect(added.name, 'Smith Machine Lunge'); // with capital letters
    expect(added.primary, [MuscleGroup.glutes]);
    expect(added.secondary, [MuscleGroup.quads]);
  });

  testWidgets('cardio can be added with or without muscles', (tester) async {
    await openCustom(tester, 'zumba');
    await tester.tap(find.widgetWithText(ActionChip, 'Cardio'));
    await tester.pump();
    expect(find.text('Choose at least one primary muscle, or Cardio.'),
        findsNothing);
    await tester.tap(find.widgetWithText(ActionChip, 'Calves'));
    await press(tester, 'Add exercise');
    final added = store.exercisesFor(today).single;
    expect(added.cardio, isTrue);
    expect(added.primary, [MuscleGroup.calves]);
    expect(find.text('Start'), findsOneWidget); // time instead of sets
    expect(find.text('Add set'), findsNothing);
  });

  testWidgets('an old exercise without muscles asks for them first',
      (tester) async {
    store.exercisesFor(DateTime(2026)).add(Exercise('Zzz'));
    addTearDown(() {
      store.exercisesFor(DateTime(2026)).clear();
      store.exerciseEdits.clear();
    });
    await open(tester, WorkoutPage(date: today));
    tester.view.physicalSize = const Size(520, 2400);
    await tester.tap(find.text('Exercise'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Zzz').last);
    await tester.pumpAndSettle();
    expect(store.exercisesFor(today), isEmpty);

    await tester.tap(find.widgetWithText(ActionChip, 'Lats'));
    await press(tester, 'Save and add');
    expect(store.exercisesFor(today).single.primary, [MuscleGroup.lats]);
  });

  testWidgets('exercises are found by group, name or muscle', (tester) async {
    // Two exercises the user made. One works two body areas.
    store.exercisesFor(DateTime(2026)).addAll([
      Exercise('Supline Press', primary: [MuscleGroup.lowerChest]),
      Exercise('Tire Flip', primary: [MuscleGroup.glutes, MuscleGroup.traps]),
    ]);
    addTearDown(() => store.exercisesFor(DateTime(2026)).clear());
    await open(tester, WorkoutPage(date: today));
    await tester.tap(find.text('Exercise'));
    await tester.pumpAndSettle();

    Future<void> openTab(String name) async {
      await tester.tap(find.widgetWithText(TextButton, name));
      await tester.pumpAndSettle();
    }

    // It opens on the user's own exercises.
    expect(find.text('Supline Press'), findsOneWidget);
    expect(find.text('Tire Flip'), findsOneWidget);
    expect(find.text('Bench Press'), findsNothing);

    await openTab('Chest');
    expect(find.text('Supline Press'), findsOneWidget);
    expect(find.text('Bench Press'), findsOneWidget);
    expect(find.text('Tire Flip'), findsNothing);

    for (final (group, region) in [
      ('Legs', BodyRegion.legs),
      ('Back', BodyRegion.back),
    ]) {
      await openTab(group);
      // Every exercise has the color of the tab, below the custom button.
      expect(
          tester.widgetList<IconBadge>(find.descendant(
              of: find.byType(ListTile), matching: find.byType(IconBadge)))
              .skip(1)
              .every((badge) => badge.color == regionColor(region)),
          isTrue);
      expect(find.text('Tire Flip'), findsOneWidget, reason: group);
      expect(find.text('Supline Press'), findsNothing, reason: group);
    }

    // A search looks in every group, also by muscle.
    await tester.enterText(find.byType(TextField), 'rear delt');
    await tester.pumpAndSettle();
    expect(find.text('Rear Delt Fly'), findsOneWidget);
    expect(find.text('Face Pull'), findsOneWidget);
    expect(find.text('Tire Flip'), findsNothing);

    await tester.tap(find.byTooltip('Clear search'));
    await tester.pumpAndSettle();
    expect(find.text('Tire Flip'), findsOneWidget); // back on the Back tab
  });
}
