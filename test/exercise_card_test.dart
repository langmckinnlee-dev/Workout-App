import 'package:flutter_application_1/data/set_drafts.dart';
import 'package:flutter_application_1/data/workout_timer.dart';
import 'package:flutter_application_1/models/history.dart';
import 'package:flutter_application_1/models/workout.dart';
import 'package:flutter_application_1/widgets/exercise_card.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

final _day = DateTime(2026, 12, 14);

/// Lists exercise cards the same way WorkoutPage does, without Firebase.
/// Every save rebuilds the exercises from their maps, like Firestore does.
class _TestPage extends StatefulWidget {
  const _TestPage(this.exercises, this.drafts, this.timer, this.past);

  final Map<DateTime, List<Exercise>> past;
  final WorkoutTimer timer;
  final List<Exercise> exercises;
  final SetDrafts drafts;

  @override
  State<_TestPage> createState() => _TestPageState();
}

class _TestPageState extends State<_TestPage> {
  void _save() => setState(() {
        final maps = [for (final e in widget.exercises) e.toMap()];
        widget.exercises
          ..clear()
          ..addAll([
            for (final (i, m) in maps.indexed) Exercise.fromMap(m, index: i),
          ]);
      });

  @override
  Widget build(BuildContext context) => Scaffold(
        body: ListView.builder(
          itemCount: widget.exercises.length,
          itemBuilder: (context, i) {
            final e = widget.exercises[i];
            return ExerciseCard(
              key: ValueKey(e.id),
              exercise: e,
              drafts: widget.drafts.of(_day, e),
              bodyWeight: 180,
              best: personalBest(
                  [...widget.past.values.expand((d) => d), ...widget.exercises],
                  e),
              last: lastTime(widget.past, e, _day),
              customEquipment: customEquipment(widget.exercises),
              timer: widget.timer,
              onDeleteSet: (index) {
                e.sets.removeAt(index);
                _save();
              },
              onDeleteExercise: () {
                widget.exercises.remove(e);
                widget.drafts.remove(_day, e);
                _save();
              },
              onChanged: _save,
            );
          },
        ),
      );
}

void main() {
  late SetDrafts drafts;
  late WorkoutTimer timer;
  late DateTime now;
  setUp(() {
    drafts = SetDrafts();
    now = DateTime(2026, 12, 14, 18);
    timer = WorkoutTimer(now: () => now);
  });
  void wait(int seconds) => now = now.add(Duration(seconds: seconds));

  Future<void> open(WidgetTester tester, List<Exercise> exercises,
      {Map<DateTime, List<Exercise>> past = const {}}) {
    // Tall enough to show three cards at once.
    tester.view.physicalSize = const Size(800, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    return tester
        .pumpWidget(
            MaterialApp(home: _TestPage(exercises, drafts, timer, past)));
  }

  Finder inCard(String name, Finder finder) => find.descendant(
        of: find.ancestor(
            of: find.text(name), matching: find.byType(ExerciseCard)),
        matching: finder,
      );

  /// Taps "Add set" on a card and fills its boxes in order.
  Future<void> typeSet(
      WidgetTester tester, String name, List<String> values) async {
    final button = inCard(name, find.text('Add set'));
    await tester.tap(button);
    await tester.pump();
    for (final (i, value) in values.indexed) {
      await tester.enterText(
          inCard(name, find.byType(TextField)).at(i), value);
    }
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump();
  }

  Future<void> tapInCard(WidgetTester tester, String name, Finder f) async {
    final target = inCard(name, f);
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  testWidgets('unsaved sets survive scrolling off screen', (tester) async {
    await open(tester, [for (var i = 0; i < 12; i++) Exercise('Lift $i')]);
    await typeSet(tester, 'Lift 0', ['135', '8']);

    await tester.drag(find.byType(ListView), const Offset(0, -6000));
    await tester.pumpAndSettle();
    expect(find.text('Lift 0'), findsNothing);
    await tester.drag(find.byType(ListView), const Offset(0, 9000));
    await tester.pumpAndSettle();

    expect(inCard('Lift 0', find.text('135')), findsOneWidget);
    expect(inCard('Lift 0', find.text('8')), findsOneWidget);
  });

  testWidgets('unsaved sets survive leaving and reopening the page',
      (tester) async {
    final exercises = [Exercise('Bench')];
    await open(tester, exercises);
    await typeSet(tester, 'Bench', ['135', '8']);

    await tester.pumpWidget(const SizedBox());
    await open(tester, exercises);

    expect(inCard('Bench', find.text('135')), findsOneWidget);
  });

  Finder inDialog(String text) => find.descendant(
      of: find.byType(AlertDialog), matching: find.text(text));

  testWidgets('deleting an exercise deletes only its own unsaved sets',
      (tester) async {
    await open(tester, [Exercise('Bench'), Exercise('Squat')]);
    await typeSet(tester, 'Bench', ['135', '8']);
    await typeSet(tester, 'Squat', ['225', '5']);

    await tapInCard(tester, 'Bench', find.byTooltip('Remove exercise'));
    expect(inDialog('Bench'), findsOneWidget);
    expect(inDialog('1 unsaved set'), findsOneWidget);
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();

    expect(find.text('135'), findsNothing);
    expect(inCard('Squat', find.text('225')), findsOneWidget);
  });

  testWidgets('works for old workouts that were saved without ids',
      (tester) async {
    await open(tester, [
      for (final (i, name) in ['Bench', 'Squat', 'Row'].indexed)
        Exercise.fromMap({'name': name}, index: i),
    ]);
    await typeSet(tester, 'Squat', ['225', '5']);

    await tapInCard(tester, 'Bench', find.byTooltip('Remove exercise'));
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();

    expect(find.text('Bench'), findsNothing);
    expect(inCard('Squat', find.text('225')), findsOneWidget);
    expect(inCard('Row', find.byType(TextField)), findsNothing);
  });

  testWidgets('saving one exercise keeps unsaved sets on the others',
      (tester) async {
    final exercises = [Exercise('Bench'), Exercise('Squat')];
    await open(tester, exercises);
    await typeSet(tester, 'Squat', ['225', '5']);
    await typeSet(tester, 'Bench', ['135', '8']);

    await tapInCard(tester, 'Bench', find.text('Save'));

    expect(exercises[0].sets.single.weight, 135);
    expect(exercises[0].sets.single.reps, 8);
    expect(inCard('Bench', find.byType(TextField)), findsNothing);
    expect(inCard('Squat', find.text('225')), findsOneWidget);
  });

  testWidgets('deleting a set asks first', (tester) async {
    final exercises = [
      Exercise('Bench')
        ..sets.addAll([
          SetEntry(weight: 135, reps: 8),
          SetEntry(weight: 145, reps: 6),
        ]),
    ];
    await open(tester, exercises);

    await tapInCard(tester, 'Bench', find.byTooltip('Delete set').first);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(exercises.single.sets, hasLength(2));

    await tapInCard(tester, 'Bench', find.byTooltip('Delete set').first);
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(exercises.single.sets.single.weight, 145);
  });

  testWidgets('deleting an empty exercise asks first', (tester) async {
    final exercises = [Exercise('Bench')];
    await open(tester, exercises);

    await tapInCard(tester, 'Bench', find.byTooltip('Remove exercise'));
    expect(find.text('Do you want to delete this exercise?'), findsOneWidget);
    expect(inDialog('Bench'), findsOneWidget);
    expect(inDialog('Nothing logged yet'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(exercises, hasLength(1));

    await tapInCard(tester, 'Bench', find.byTooltip('Remove exercise'));
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(exercises, isEmpty);
  });

  testWidgets('deleting an exercise with saved sets asks first',
      (tester) async {
    final exercises = [
      Exercise('Bench')..sets.add(SetEntry(weight: 135, reps: 8)),
    ];
    await open(tester, exercises);

    await tapInCard(tester, 'Bench', find.byTooltip('Remove exercise'));
    expect(inDialog('Bench'), findsOneWidget);
    expect(inDialog('1 saved set'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(exercises, hasLength(1));

    await tapInCard(tester, 'Bench', find.byTooltip('Remove exercise'));
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(exercises, isEmpty);
  });

  final lastWeek = {
    DateTime(2026, 12, 7): [
      Exercise('Bench')
        ..sets.addAll([
          SetEntry(weight: 135, reps: 8),
          SetEntry(weight: 145, reps: 6),
        ]),
    ],
  };

  testWidgets("last time's sets are shown and filled in", (tester) async {
    final exercises = [Exercise('Bench')];
    await open(tester, exercises, past: lastWeek);
    expect(find.text('Last time: 135 lb × 8 · 145 lb × 6'), findsOneWidget);

    for (var i = 0; i < 3; i++) {
      await tapInCard(tester, 'Bench', find.text('Add set'));
    }
    // There was no third set, so it repeats the second.
    expect(
        tester
            .widgetList<TextField>(find.byType(TextField))
            .map((f) => f.controller!.text),
        ['135', '8', '145', '6', '145', '6']);

    // Only the first set has been done, so only that one is saved.
    await tapInCard(tester, 'Bench', find.text('Save set 1'));
    expect(exercises.single.sets.single.weight, 135);

    // Changing the third means the second was done too.
    await tester.enterText(find.byType(TextField).at(3), '5');
    await tester.pump();
    await tapInCard(tester, 'Bench', find.text('Save'));
    expect(exercises.single.sets.map((s) => (s.weight, s.reps)),
        [(135, 8), (145, 6), (145, 5)]);
  });

  Future<void> pickResult(
      WidgetTester tester, String name, String from, String to) async {
    await tapInCard(tester, name, find.text(from).last);
    await tester.tap(find.text(to).last);
    await tester.pumpAndSettle();
  }

  group('a new personal best', () {
    Future<void> save(WidgetTester tester, List<String> values) async {
      await typeSet(tester, 'Bench', values);
      await tester.tap(inCard('Bench', find.text('Save')));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
    }

    testWidgets('is celebrated, then the message goes away', (tester) async {
      await open(tester, [Exercise('Bench')], past: lastWeek);
      await save(tester, ['150', '5']);
      expect(find.text('New personal best!'), findsOneWidget);
      expect(find.text('Bench: 150 lb × 5'), findsOneWidget);
      expect(find.text('+5 lb'), findsOneWidget);
      await tester.pumpAndSettle();
      expect(find.text('New personal best!'), findsNothing);
    });

    testWidgets('can be more reps, but not the same again', (tester) async {
      await open(tester, [Exercise('Bench')], past: lastWeek);
      await save(tester, ['145', '6']);
      expect(find.text('New personal best!'), findsNothing);
      await save(tester, ['145', '8']);
      expect(find.text('+2 reps'), findsOneWidget);
      await tester.pumpAndSettle();
    });

    testWidgets('is not celebrated the first time or for a failed attempt',
        (tester) async {
      await open(tester, [Exercise('Bench')]);
      await save(tester, ['135', '5']);
      await save(tester, ['145', '5']);
      expect(find.text('New personal best!'), findsNothing);

      await tester.pumpWidget(const SizedBox());
      drafts.clear();
      await open(tester, [Exercise('Bench')], past: lastWeek);
      await typeSet(tester, 'Bench', ['225', '']);
      await pickResult(tester, 'Bench', 'Done', 'Failed attempt');
      await tester.tap(inCard('Bench', find.text('Save')));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('New personal best!'), findsNothing);
    });

    testWidgets('has no confetti when animations are turned off',
        (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
          tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      await open(tester, [Exercise('Bench')], past: lastWeek);
      await save(tester, ['150', '5']);
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('New personal best!'), findsOneWidget);
      await tester.pumpAndSettle();
      expect(find.text('New personal best!'), findsNothing);
    });
  });

  testWidgets('filled-in sets follow the equipment', (tester) async {
    final exercises = [Exercise('Bench')];
    await open(tester, exercises, past: lastWeek);
    await tapInCard(tester, 'Bench', find.text('Add set'));
    await tapInCard(tester, 'Bench', find.text('Equipment'));
    await tester.tap(find.text('Dumbbell').last);
    await tester.pumpAndSettle();

    // 135 lb was with something else.
    expect(find.textContaining('Last time'), findsNothing);
    expect(find.text('135'), findsNothing);
  });

  testWidgets('numbers that were only filled in are not called unsaved',
      (tester) async {
    await open(tester, [Exercise('Bench')], past: lastWeek);
    await tapInCard(tester, 'Bench', find.text('Add set'));
    await tapInCard(tester, 'Bench', find.byTooltip('Remove exercise'));
    expect(inDialog('Nothing logged yet'), findsOneWidget);
  });

  testWidgets('a half-filled set is not saved or lost', (tester) async {
    final exercises = [Exercise('Bench')];
    await open(tester, exercises);
    await typeSet(tester, 'Bench', ['135']);

    await tapInCard(tester, 'Bench', find.text('Save'));

    expect(exercises.single.sets, isEmpty);
    expect(inCard('Bench', find.text('135')), findsOneWidget);
    expect(find.text('Fill in every box in the set, then save.'),
        findsOneWidget);
  });

  testWidgets('a failed attempt saves with only a weight', (tester) async {
    final exercises = [Exercise('Bench')];
    await open(tester, exercises);
    await typeSet(tester, 'Bench', ['225']);
    await pickResult(tester, 'Bench', 'Done', 'Failed attempt');

    await tapInCard(tester, 'Bench', find.text('Save'));

    final set = exercises.single.sets.single;
    expect((set.weight, set.reps, set.outcome), (225, 0, SetOutcome.missed));
    expect(exercises.single.volume, 0);
  });

  testWidgets('the result of one saved set can be changed', (tester) async {
    final exercises = [
      Exercise('Bench')
        ..sets.addAll([
          SetEntry(weight: 135, reps: 8),
          SetEntry(weight: 145, reps: 6),
        ]),
    ];
    await open(tester, exercises);

    await pickResult(tester, 'Bench', 'Done', 'To failure');

    expect(exercises.single.sets.map((s) => s.outcome),
        [SetOutcome.completed, SetOutcome.toFailure]);
  });

  testWidgets('the numbers of a saved set can be changed', (tester) async {
    final exercises = [
      Exercise('Bench')
        ..sets.addAll([
          SetEntry(weight: 1350, reps: 8, setSeconds: 40),
          SetEntry(weight: 145, reps: 6, rightWeight: 140, rightReps: 5),
        ]),
    ];
    await open(tester, exercises);
    Finder box(int i) => find.descendant(
        of: find.byType(AlertDialog), matching: find.byType(TextField)).at(i);

    await tester.tap(find.text('1350 lb × 8'));
    await tester.pumpAndSettle();
    await tester.enterText(box(0), '');
    await tester.pump();
    await tester.tap(find.text('Save')); // does nothing while a box is empty
    await tester.pumpAndSettle();
    await tester.enterText(box(0), '135');
    await tester.pump();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    final first = exercises.single.sets.first;
    expect((first.weight, first.reps, first.setSeconds), (135, 8, 40));

    await tester.tap(find.text('140 lb × 5'));
    await tester.pumpAndSettle();
    await tester.enterText(box(3), '6');
    await tester.pump();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    final second = exercises.single.sets.last;
    expect((second.weight, second.reps, second.rightWeight, second.rightReps),
        (145, 6, 140, 6));
  });

  testWidgets('a bodyweight set only needs reps', (tester) async {
    final exercises = [Exercise('Pull-Up', bodyweight: true)];
    await open(tester, exercises);
    await typeSet(tester, 'Pull-Up', ['', '10']);
    await tapInCard(tester, 'Pull-Up', find.text('Save'));
    await typeSet(tester, 'Pull-Up', ['25', '5']);
    await tapInCard(tester, 'Pull-Up', find.text('Save'));

    expect(exercises.single.volume, 1800 + 1025);
    expect(inCard('Pull-Up', find.text('BW + 25 lb × 5')), findsOneWidget);
  });

  testWidgets('choosing equipment is saved and shows its own best',
      (tester) async {
    final exercises = [
      Exercise('Pushdown', equipment: Equipment.cableRope)
        ..sets.add(SetEntry(weight: 50, reps: 12)),
      Exercise('My custom lift')..sets.add(SetEntry(weight: 20, reps: 10)),
    ];
    await open(tester, exercises);
    expect(find.text('Personal best (Cable: rope): 50 lb × 12'),
        findsOneWidget);

    await tapInCard(tester, 'My custom lift', find.text('Equipment'));
    await tester.tap(find.text('Dumbbell').last);
    await tester.pumpAndSettle();

    expect(exercises.last.equipment, Equipment.dumbbell);
    expect(
        find.text('Personal best (Dumbbell): 20 lb × 10'), findsOneWidget);
  });

  Future<void> fill(WidgetTester tester, String name, List<String> values) async {
    for (final (i, value) in values.indexed) {
      await tester.enterText(
          inCard(name, find.byType(TextField)).at(i), value);
    }
  }

  testWidgets('set and rest times are saved with the sets', (tester) async {
    final exercises = [Exercise('Bench')];
    await open(tester, exercises);

    await tapInCard(tester, 'Bench', find.text('Start set'));
    wait(40);
    await tapInCard(tester, 'Bench', find.text('Finish set'));
    wait(30);
    await fill(tester, 'Bench', ['135', '8']);
    await tapInCard(tester, 'Bench', find.text('Save'));
    wait(60); // saving doesn't restart the rest
    await tapInCard(tester, 'Bench', find.text('Start set'));
    wait(35);
    await fill(tester, 'Bench', ['145', '6']);
    await tapInCard(tester, 'Bench', find.text('Save')); // ends the set too

    final sets = exercises.single.sets;
    expect(sets.map((s) => (s.restSeconds, s.setSeconds)),
        [(null, 40), (90, 35)]);
    expect(timer.isResting, isTrue);
    expect(inCard('Bench', find.text('Rest 1:30')), findsOneWidget);
    expect(inCard('Bench', find.text('0:40')), findsOneWidget);
  });

  testWidgets('saving an untimed set starts the rest timer', (tester) async {
    final exercises = [Exercise('Bench')];
    await open(tester, exercises);
    await typeSet(tester, 'Bench', ['135', '8']);
    await tapInCard(tester, 'Bench', find.text('Save'));

    expect(timer.isResting, isTrue);
    expect(exercises.single.sets.single.setSeconds, isNull);
  });

  testWidgets('a timed set with empty boxes is kept', (tester) async {
    final exercises = [Exercise('Bench')];
    await open(tester, exercises);
    await tapInCard(tester, 'Bench', find.text('Start set'));
    await tapInCard(tester, 'Bench', find.text('Save'));

    expect(find.text('Fill in the set you timed, then save.'), findsOneWidget);
    expect(exercises.single.sets, isEmpty);
    expect(timer.isTimingSet, isTrue);
  });

  testWidgets('deleting an exercise stops timing its set', (tester) async {
    await open(tester, [Exercise('Bench')]);
    await tapInCard(tester, 'Bench', find.text('Start set'));
    await tapInCard(tester, 'Bench', find.byTooltip('Remove exercise'));
    expect(timer.isTimingSet, isTrue); // not until they confirm
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(timer.isTimingSet, isFalse);
  });

  testWidgets('the card fits on a narrow phone', (tester) async {
    final exercises = [
      Exercise('Weighted Single Arm Pull-Up',
          bodyweight: true,
          unilateral: true,
          equipment: Equipment.cableStraightBar)
        ..sets.add(SetEntry(
          weight: 22.5,
          reps: 10,
          rightWeight: 22.5,
          rightReps: 10,
          outcome: SetOutcome.missed,
          bodyWeight: 180,
          setSeconds: 75,
          restSeconds: 150,
        )),
    ];
    await open(tester, exercises);
    // The test font is about twice as wide as the real one, so this is
    // stricter than a 320 pixel phone.
    tester.view.physicalSize = const Size(480, 1600);
    await tapInCard(tester, 'Weighted Single Arm Pull-Up',
        find.text('Start set'));
    // Any overflow would have failed the test by now.
    expect(find.text('Finish set'), findsOneWidget);
  });

  testWidgets('custom equipment can be typed, then picked again',
      (tester) async {
    final exercises = [Exercise('Bench'), Exercise('Row')];
    await open(tester, exercises);

    await tapInCard(tester, 'Bench', find.text('Equipment'));
    await tester.tap(find.text('Other...'));
    await tester.pumpAndSettle();
    await tester.enterText(
        find.widgetWithText(TextFormField, 'Name'), '  Axle bar ');
    await tester.pump();
    await tester.tap(find.text('Use'));
    await tester.pumpAndSettle();
    expect(exercises.first.equipment, Equipment.other);
    expect(inCard('Bench', find.text('Axle bar')), findsOneWidget);

    await tapInCard(tester, 'Row', find.text('Equipment'));
    await tester.tap(find.text('Axle bar').last);
    await tester.pumpAndSettle();
    expect(exercises.last.equipmentName, 'Axle bar');
  });

  testWidgets('typing the name of listed equipment picks that one',
      (tester) async {
    final exercises = [Exercise('Pull-Up')];
    await open(tester, exercises);
    await tapInCard(tester, 'Pull-Up', find.text('Equipment'));
    expect(find.text('Chain belt'), findsOneWidget);
    await tester.tap(find.text('Other...'));
    await tester.pumpAndSettle();
    await tester.enterText(
        find.widgetWithText(TextFormField, 'Name'), 'chain belt');
    await tester.pump();
    await tester.tap(find.text('Use'));
    await tester.pumpAndSettle();
    expect(exercises.single.equipment, Equipment.chainBelt);
    expect(exercises.single.customEquipment, isNull);
  });

  testWidgets('a unilateral set saves both sides', (tester) async {
    final exercises = [Exercise('Lunge', unilateral: true)];
    await open(tester, exercises);
    await typeSet(tester, 'Lunge', ['40', '10', '35', '9']);

    await tapInCard(tester, 'Lunge', find.text('Save'));

    final set = exercises.single.sets.single;
    expect((set.weight, set.reps), (40, 10));
    expect((set.rightWeight, set.rightReps), (35, 9));
  });

  test('unsaved sets are separate for each day', () {
    // Old exercises can share an id across days.
    final e = Exercise.fromMap({'name': 'Bench'});
    drafts.of(_day, e).add(SetDraft());
    expect(drafts.of(_day.add(const Duration(days: 1)), e), isEmpty);
    expect(drafts.of(_day.add(const Duration(hours: 5)), e), hasLength(1));
  });
}
