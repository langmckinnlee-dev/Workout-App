import 'package:flutter_application_1/models/exercise_library.dart';
import 'package:flutter_application_1/models/muscle.dart';
import 'package:flutter_application_1/models/workout.dart';
import 'package:flutter_application_1/theme.dart';
import 'package:flutter_application_1/widgets/body_map.dart';
import 'package:flutter_application_1/widgets/body_shapes.dart';
import 'package:flutter_application_1/widgets/muscle_panel.dart';
import 'package:flutter_application_1/widgets/muscle_sheet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Exercise _preset(String name, int sets) =>
    kPresetExercises.firstWhere((p) => p.name == name).toExercise()
      ..sets.addAll([
        for (var i = 0; i < sets; i++) SetEntry(weight: 100, reps: 10),
      ]);

void main() {
  group('the body drawing', () {
    test('shows every muscle, on both sides of the body', () {
      final drawn = {
        ...BodyShapes.front.muscles.keys,
        ...BodyShapes.back.muscles.keys,
      };
      expect(drawn, containsAll(MuscleGroup.values));
      for (final side in [BodyShapes.front, BodyShapes.back]) {
        side.muscles.forEach((muscle, paths) {
          final boxes = [for (final p in paths) p.getBounds()];
          expect(boxes.any((b) => b.isEmpty), isFalse, reason: muscle.name);
          expect(boxes.any((b) => b.center.dx < 315), isTrue,
              reason: muscle.name);
          expect(boxes.any((b) => b.center.dx > 320), isTrue,
              reason: muscle.name);
        });
      }
    });

    test('knows which muscle was tapped', () {
      for (final (side, x, y, muscle) in [
        (BodyShapes.front, 270.0, 250.0, MuscleGroup.upperChest),
        (BodyShapes.front, 270.0, 310.0, MuscleGroup.lowerChest),
        (BodyShapes.front, 368.0, 310.0, MuscleGroup.lowerChest),
        (BodyShapes.front, 160.0, 270.0, MuscleGroup.sideDelts),
        (BodyShapes.front, 193.0, 260.0, MuscleGroup.frontDelts),
        (BodyShapes.back, 155.0, 280.0, MuscleGroup.sideDelts),
        (BodyShapes.back, 182.0, 265.0, MuscleGroup.rearDelts),
        (BodyShapes.back, 230.0, 380.0, MuscleGroup.lats),
      ]) {
        expect(side.hitTest(Offset(x, y)), muscle, reason: '$x, $y');
      }
    });

    test('a tap just beside a muscle still finds it', () {
      const between = Offset(320, 300); // the middle of the chest
      expect(BodyShapes.front.hitTest(between), isNull);
      expect(BodyShapes.front.hitTest(between, reach: 30),
          MuscleGroup.lowerChest);
      expect(BodyShapes.front.hitTest(const Offset(30, 30), reach: 30), isNull);
    });
  });

  test('sets from every exercise that worked a muscle are added up', () {
    final found = exercisesWorking(MuscleGroup.triceps, [
      _preset('Bench Press', 3),
      _preset('Tricep Pushdown', 2),
      _preset('Bench Press', 2),
      _preset('Leg Curl', 4),
    ]);
    // 5 helping sets count as 2.5.
    expect(found, [
      (name: 'Bench Press', sets: 5, seconds: 0, cardioSets: 0.0, main: false),
      (name: 'Tricep Pushdown', sets: 2, seconds: 0, cardioSets: 0.0, main: true),
    ]);
  });

  test('cardio is ranked by the sets it counts as', () {
    final run = Exercise('Running', cardio: true, primary: [MuscleGroup.quads])
      // 6.1 mph for an hour: 9.3 METs, so 7 sets.
      ..sets.add(SetEntry.time(3600, meters: 6.1 * 1609.344));
    final found =
        exercisesWorking(MuscleGroup.quads, [_preset('Leg Extension', 5), run]);
    expect([for (final e in found) e.name], ['Running', 'Leg Extension']);
    expect(found.first.cardioSets, closeTo(6.975, 0.001));
  });

  final today = DateTime(2026, 6, 15);

  Future<void> open(
      WidgetTester tester, Map<DateTime, List<Exercise>> workouts) async {
    // The test font is about twice as wide as the real one.
    tester.view.physicalSize = const Size(520, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      theme: buildAppTheme(),
      home: Scaffold(
        body: ListView(
            children: [MusclePanel(workouts: workouts, today: today)]),
      ),
    ));
    await tester.pumpAndSettle();
  }

  testWidgets('with nothing logged it says what to do', (tester) async {
    await open(tester, {});
    expect(find.textContaining('No sets logged in this period'), findsOneWidget);
    for (final period in ['Today', '30 days', 'All time', 'Recovery']) {
      await tester.tap(find.text(period));
      await tester.pumpAndSettle();
    }
    expect(find.textContaining('Everything is rested'), findsOneWidget);
  });

  testWidgets('a muscle opens with its sets and tips', (tester) async {
    await open(tester, {
      today: [_preset('Bench Press', 6)],
      DateTime(2026, 6, 11): [_preset('Bench Press', 5)],
    });
    expect(find.text('11 · On target'), findsOneWidget);

    // Tap the drawing itself: the lower chest on the front view.
    final map = tester.getRect(find.byType(BodyMap));
    final side = tester.getRect(find
        .descendant(
            of: find.byType(BodyMap), matching: find.byType(AspectRatio))
        .first);
    expect(map.contains(side.center), isTrue);
    await tester.tapAt(side.topLeft +
        const Offset(270, 310) * (side.width / kBodySize.width));
    await tester.pumpAndSettle();
    expect(find.text(MuscleGroup.lowerChest.job), findsOneWidget);
    expect(find.text(MuscleGroup.lowerChest.tip), findsOneWidget);
    expect(find.text('11 sets'), findsOneWidget);
    expect(find.text('Today'), findsWidgets);
  });

  testWidgets('long averages do not count weeks before the first workout',
      (tester) async {
    await open(tester, {
      DateTime(2026, 6, 2): [_preset('Leg Curl', 12)], // 14 days with today
    });
    await tester.tap(find.text('30 days'));
    await tester.pumpAndSettle();
    expect(find.text('6 · Building'), findsOneWidget);
  });

  testWidgets('recovery shows what is tired and what to train next',
      (tester) async {
    await open(tester, {
      today: [_preset('Leg Curl', 10)],
      DateTime(2026, 6, 5): [_preset('Barbell Curl', 3)],
    });
    await tester.tap(find.text('Recovery'));
    await tester.pumpAndSettle();
    expect(find.text('Hamstrings'), findsOneWidget);
    expect(find.text('Ready in about 3 days'), findsOneWidget);

    await tester.tap(find.text('Show all 20 muscles'));
    await tester.pumpAndSettle();
    expect(find.text('Ready'), findsNWidgets(19));
  });
}
