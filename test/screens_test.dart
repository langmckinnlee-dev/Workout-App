import 'package:flutter_application_1/data/app_store.dart';
import 'package:flutter_application_1/models/exercise_library.dart';
import 'package:flutter_application_1/models/workout.dart';
import 'package:flutter_application_1/screens/home_shell.dart';
import 'package:flutter_application_1/screens/workout_page.dart';
import 'package:flutter_application_1/theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Opens the real screens. Nobody is signed in, so nothing reaches Firebase.
void main() {
  final store = AppStore.instance;
  final today = DateTime.now();

  setUp(() {
    store.loaded = true;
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

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('alex@example.com'), findsOneWidget);
    expect(find.text('Log off'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Your muscles'), findsOneWidget);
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
}
