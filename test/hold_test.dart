import 'package:flutter_application_1/data/set_drafts.dart';
import 'package:flutter_application_1/data/workout_timer.dart';
import 'package:flutter_application_1/models/badges.dart';
import 'package:flutter_application_1/models/duel.dart';
import 'package:flutter_application_1/models/exercise_library.dart';
import 'package:flutter_application_1/models/history.dart';
import 'package:flutter_application_1/models/muscle.dart';
import 'package:flutter_application_1/models/progress.dart';
import 'package:flutter_application_1/models/routine.dart';
import 'package:flutter_application_1/models/shared_workout.dart';
import 'package:flutter_application_1/models/workout.dart';
import 'package:flutter_application_1/widgets/exercise_card.dart';
import 'package:flutter_application_1/widgets/workout_timer_bar.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Exercise _preset(String name) =>
    kPresetExercises.firstWhere((p) => p.name == name).toExercise();

SetEntry _held(int seconds,
        {double weight = 0,
        double? bodyWeight,
        SetOutcome outcome = SetOutcome.completed}) =>
    SetEntry(
        weight: weight,
        reps: 0,
        holdSeconds: seconds,
        bodyWeight: bodyWeight,
        outcome: outcome);

Exercise _plank(List<SetEntry> sets) => _preset('Plank')..sets.addAll(sets);

void main() {
  group('how hard a hold was', () {
    test('goes up with the time, and slower after half a minute', () {
      expect(holdCredit(0), 0);
      expect(holdCredit(15), 0.5);
      expect(holdCredit(30), 1);
      expect(holdCredit(60), closeTo(1.2, 1e-9));
      expect(holdCredit(180), 2);
      expect(holdCredit(3600), 2);
      for (var s = 1; s <= 180; s++) {
        expect(holdCredit(s), greaterThan(holdCredit(s - 1)));
      }
    });

    test('colors the muscles, and less for the ones that help', () {
      final short = computeMuscleStats([_plank([_held(15)])]);
      final long = computeMuscleStats([_plank([_held(60)])]);
      expect(short.scores[MuscleGroup.abs], 0.5);
      expect(long.scores[MuscleGroup.abs], closeTo(1.2, 1e-9));
      expect(long.scores[MuscleGroup.obliques], closeTo(0.6, 1e-9));
      // Each hold is one set in the counts, like any other set.
      expect(long.primaryFor(MuscleGroup.abs), 1);
    });

    test('goes by the weight too', () {
      final sets = [
        _held(30, bodyWeight: 180),
        _held(30, bodyWeight: 180, weight: 60),
      ];
      expect(holdSets(_plank([sets[0]]), heaviest: 60), closeTo(0.75, 1e-9));
      expect(holdSets(_plank([sets[1]]), heaviest: 60), 1);
      // The map agrees with the card.
      expect(computeMuscleStats([_plank(sets)]).scores[MuscleGroup.abs],
          closeTo(holdSets(_plank(sets), heaviest: 60), 1e-9));
      // Without a body weight, only the time is known.
      expect(holdSets(_plank([_held(30), _held(30, weight: 60)]), heaviest: 60),
          2);
      expect(
          computeMuscleStats([
            _plank([_held(30), _held(30, weight: 60)]),
          ]).scores[MuscleGroup.abs],
          2);
    });

    test('counts failure, both sides, and nothing for a failed attempt', () {
      expect(holdSets(_plank([_held(30, outcome: SetOutcome.toFailure)])),
          closeTo(1.15, 1e-9));
      expect(
          holdSets(_plank([
            SetEntry(
                weight: 0,
                reps: 0,
                rightWeight: 0,
                rightReps: 0,
                holdSeconds: 30,
                rightHoldSeconds: 15),
          ])),
          0.75);
      final missed = _plank([_held(0, outcome: SetOutcome.missed)]);
      expect(missed.isDone, isFalse);
      expect(holdSets(missed), 0);
    });

    test('ignores the intensity, which is not asked for', () {
      final easy = _plank([_held(30)])..intensity = 1;
      expect(computeMuscleStats([easy]).scores[MuscleGroup.abs], 1);
    });

    test('is not compared with sets of reps', () {
      Exercise curl(SetEntry s, {bool hold = false}) =>
          Exercise('Barbell Curl', hold: hold)..sets.add(s);
      final reps = curl(SetEntry(weight: 60, reps: 10));
      final heavy = curl(_held(10, weight: 200), hold: true);
      double score(List<Exercise> history) =>
          computeMuscleStats([reps], history: history)
              .scores[MuscleGroup.biceps]!;
      expect(score([reps, heavy]), score([reps]));
      expect(personalBest([heavy], reps), isNull);
    });
  });

  test('a hold survives saving, and friends see it without body weight', () {
    final e = _preset('Side Plank')
      ..sets.add(SetEntry(
          weight: 10,
          reps: 0,
          rightWeight: 10,
          rightReps: 0,
          holdSeconds: 45,
          rightHoldSeconds: 40,
          bodyWeight: 180));
    expect(e.unilateral && e.bodyweight && e.hold, isTrue);
    final back = Exercise.fromMap(e.toMap());
    expect(back.hold, isTrue);
    expect(back.sets.single.holdSeconds, 45);
    expect(back.sets.single.rightHoldSeconds, 40);
    expect(back.sets.single.bodyWeight, 180);
    expect(heldSeconds([back]), 85);

    final shared = readSharedDay(sharedDay([e])!).single;
    expect(setsText(shared, shared.sets), 'BW + 10 lb for 0:45/0:40');
    expect(shared.sets.single.bodyWeight, isNull);
    // Sets of reps are saved like before.
    expect(SetEntry(weight: 5, reps: 5).toMap().keys, ['weight', 'reps']);
  });

  test('texts, bests and charts use the time', () {
    final e = _plank([_held(60), _held(95), _held(40)]);
    expect(setsText(e, e.sets), 'BW for 1:00, 1:35, 0:40');
    expect(personalBest([e], e), (weight: 0.0, reps: 95));
    expect(newRecords([_plank([_held(60)])], [e]), 1);
    expect(newRecords([_plank([_held(100)])], [e]), 0);

    final sessions = [(day: DateTime(2026, 12, 1), sets: e.sets)];
    expect(metricsFor(e, sessions),
        [ProgressMetric.longest, ProgressMetric.held]);
    expect(
        ProgressMetric.longest
            .format(e, ProgressMetric.longest.valueOf(e, e.sets)),
        '1:35');
    expect(ProgressMetric.held.valueOf(e, e.sets), 195);
  });

  test('adds sets but no reps or weight to challenges and badges', () {
    final day = DateTime(2026, 12, 14);
    final e = _plank([_held(75, weight: 45, bodyWeight: 180)]);
    double score(WeeklyGoal goal) => goal.scoreOf({
          day: [e],
        }, day, day);
    expect(score(WeeklyGoal.core), 1);
    expect(score(WeeklyGoal.workouts), 1);
    expect(score(WeeklyGoal.reps), 0);
    expect(score(WeeklyGoal.weight), 0);
    expect(e.volume, 0);
    final plank = badgesFor({
      day: [e],
    }).firstWhere((b) => b.title == 'Steady as a plank');
    expect(plank.isEarned, isTrue);
  });

  test('repeating an old plank logged by reps makes it a hold', () {
    final old = Exercise('Plank')..sets.add(SetEntry(weight: 0, reps: 60));
    expect(setsText(old, old.sets), '0 lb × 60', reason: 'history stays');
    final next = again(old);
    expect(next.hold && next.bodyweight, isTrue);
    expect(again(Exercise('Bench Press')).hold, isFalse);
    expect(again(Exercise('Curl', hold: true)).hold, isTrue);
  });

  group('the card', () {
    late WorkoutTimer timer;
    late DateTime now;
    late List<SetDraft> drafts;
    setUp(() {
      now = DateTime(2026, 12, 14, 18);
      timer = WorkoutTimer(now: () => now);
      drafts = [];
    });
    void wait(int seconds) => now = now.add(Duration(seconds: seconds));

    Future<void> open(WidgetTester tester, Exercise e, {Session? last}) async {
      tester.view.physicalSize = const Size(400, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: ListView(children: [
            WorkoutTimerBar(timer: timer),
            ExerciseCard(
              exercise: e,
              drafts: drafts,
              timer: timer,
              bodyWeight: 180,
              last: last,
              onDeleteSet: (_) {},
              onDeleteExercise: () {},
            ),
          ]),
        ),
      ));
    }

    Future<void> tap(WidgetTester tester, String text) async {
      await tester.tap(find.text(text).last);
      await tester.pump(const Duration(milliseconds: 600));
    }

    testWidgets('the Isometric button swaps reps for seconds', (tester) async {
      final e = Exercise('Barbell Curl');
      await open(tester, e);
      await tap(tester, 'Add set');
      expect(find.text('reps'), findsOneWidget);
      expect(find.text('Intensity'), findsOneWidget);

      await tap(tester, 'Isometric');
      expect(find.text('reps'), findsNothing);
      expect(find.text('Intensity'), findsNothing);
      expect(find.text('Muscle work'), findsOneWidget);

      await tester.enterText(find.byType(TextField).at(0), '65');
      await tester.enterText(find.byType(TextField).at(1), '45');
      await tap(tester, 'Save');
      expect(e.sets.single.toMap(),
          {'weight': 65.0, 'reps': 0, 'hold': 45});
      expect(find.text('65 lb for 0:45', findRichText: true), findsOneWidget);
      expect(find.text('0:45 held'), findsOneWidget);
      expect(find.text('Like 1.1 hard sets'), findsOneWidget);
    });

    testWidgets('the timer fills in the time, with last time to beat',
        (tester) async {
      final e = _preset('Plank');
      await open(tester, e,
          last: (day: DateTime(2026, 12, 7), sets: [_held(40)]));
      await tap(tester, 'Start hold');
      wait(35);
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('Hold  0:35, to beat: 0:40'),
          findsOneWidget);
      wait(17);
      await tap(tester, 'Finish hold');
      expect(drafts.single.reps.text, '52');
      expect(timer.isResting, isTrue);
      wait(20);
      await tap(tester, 'Save');
      expect(e.sets.single.holdSeconds, 52);
      expect(e.sets.single.setSeconds, isNull);
      expect(timer.elapsed.inSeconds, 20, reason: 'the rest goes on');

      // Saving while it runs keeps the time too.
      await tap(tester, 'Start hold');
      wait(30);
      await tap(tester, 'Save');
      expect(e.sets.last.holdSeconds, 30);
      expect(e.sets.last.restSeconds, 20);
    });

    testWidgets('each side is timed on its own', (tester) async {
      final e = _preset('Side Plank');
      await open(tester, e,
          last: (
            day: DateTime(2026, 12, 7),
            sets: [
              SetEntry(
                  weight: 0,
                  reps: 0,
                  rightWeight: 0,
                  rightReps: 0,
                  holdSeconds: 20,
                  rightHoldSeconds: 20),
            ],
          ));
      timer.startRest();
      wait(60);
      await tap(tester, 'Start left');
      wait(30);
      await tap(tester, 'Finish left');
      // Last time's right side isn't saved as if it was done today.
      await tap(tester, 'Save');
      expect(e.sets, isEmpty);
      await tester.pump(const Duration(seconds: 5));
      wait(5);
      await tap(tester, 'Start right');
      wait(25);
      await tap(tester, 'Finish right');
      await tap(tester, 'Save');
      final set = e.sets.single;
      expect((set.holdSeconds, set.rightHoldSeconds, set.restSeconds),
          (30, 25, 60));
    });

    testWidgets('typing the weight first still times that set',
        (tester) async {
      final e = _preset('Wall Sit');
      await open(tester, e);
      await tap(tester, 'Add set');
      await tester.enterText(find.byType(TextField).first, '25');
      await tap(tester, 'Start hold');
      wait(45);
      await tap(tester, 'Finish hold');
      expect(drafts, hasLength(1));
      await tap(tester, 'Save');
      expect((e.sets.single.weight, e.sets.single.holdSeconds), (25, 45));
    });
  });
}
