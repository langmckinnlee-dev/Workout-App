import 'package:flutter_application_1/data/app_store.dart';
import 'package:flutter_application_1/data/friends_store.dart';
import 'package:flutter_application_1/models/duel.dart';
import 'package:flutter_application_1/models/exercise_library.dart';
import 'package:flutter_application_1/models/shared_workout.dart';
import 'package:flutter_application_1/models/workout.dart';
import 'package:flutter_application_1/screens/challenges_page.dart';
import 'package:flutter_application_1/screens/friend_page.dart';
import 'package:flutter_application_1/screens/home_shell.dart';
import 'package:flutter_application_1/screens/wheel_page.dart';
import 'package:flutter_application_1/theme.dart';
import 'package:flutter_application_1/widgets/goal_wheel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// The server side is checked separately. Nothing here reaches Firebase.
void main() {
  final today = dayKey(DateTime.now());
  DateTime ago(int days) => DateTime(today.year, today.month, today.day - days);

  Exercise lift(String name, List<SetEntry> sets, {bool bodyweight = false}) =>
      Exercise(name, bodyweight: bodyweight)..sets.addAll(sets);

  /// A week that started [startedAgo] days ago.
  Duel duel(
    WeeklyGoal goal, {
    double target = 10,
    String spinner = 'me',
    int startedAgo = 2,
    Map<String, double> scores = const {},
    Map<String, int> wins = const {},
    String? gaveUp,
  }) =>
      Duel(
        id: 'me_sam',
        people: const ['me', 'sam'],
        names: const {'me': 'Alex', 'sam': 'Sam'},
        spinner: spinner,
        round: 3,
        goal: goal,
        target: target,
        start: ago(startedAgo),
        end: ago(startedAgo - 6),
        until: ago(startedAgo - 7),
        scores: scores,
        wins: wins,
        gaveUp: gaveUp,
      );
  const invited = Duel(
    id: 'me_sam',
    people: ['me', 'sam'],
    names: {'me': 'Alex', 'sam': 'Sam'},
    spinner: 'me',
  );
  Exercise preset(String name, List<SetEntry> sets) =>
      kPresetExercises.firstWhere((p) => p.name == name).toExercise()
        ..sets.addAll(sets);

  group('scores', () {
    final log = {
      ago(9): [
        preset('Bench Press', [SetEntry(weight: 130, reps: 10)]),
        preset('Back Squat', [SetEntry(weight: 225, reps: 5)]),
      ],
      ago(1): [
        preset('Bench Press', [
          SetEntry(weight: 135, reps: 10),
          SetEntry(weight: 225, reps: 0, outcome: SetOutcome.missed),
        ]),
        preset('Pull-Up', [SetEntry(weight: 25, reps: 4, bodyWeight: 180)]),
      ],
      ago(0): [
        preset('Back Squat', [
          SetEntry(weight: 200, reps: 5),
          SetEntry(weight: 200, reps: 5),
        ]),
        preset('Treadmill', [SetEntry.time(630)]),
        preset('Barbell Curl', []), // added, but nothing done
      ],
    };
    double score(WeeklyGoal goal) => goal.scoreOf(log, ago(2), ago(-4));

    test('count only finished work in that week', () {
      expect(score(WeeklyGoal.workouts), 2);
      // Without the 180 lb of body weight.
      expect(score(WeeklyGoal.weight), 1350 + 100 + 2000);
      expect(score(WeeklyGoal.reps), 24);
      expect(score(WeeklyGoal.cardio), 10); // only full minutes
      expect(score(WeeklyGoal.legs), 2);
      expect(score(WeeklyGoal.chest), 1);
      expect(score(WeeklyGoal.back), 1);
      expect(score(WeeklyGoal.arms), 0);
      expect(score(WeeklyGoal.core), 0);
      expect(score(WeeklyGoal.shoulders), 0);
      expect(score(WeeklyGoal.variety), 4);
      expect(score(WeeklyGoal.bigDay), 2); // the failed attempt doesn't count
      expect(score(WeeklyGoal.muscles), greaterThanOrEqualTo(3));
    });

    test('count records only against earlier weeks', () {
      // The bench beat 130 lb. The squat didn't beat 225 lb, and pull-ups were
      // never done before.
      expect(score(WeeklyGoal.records), 1);
    });
  });

  group('the winner', () {
    String? winner(double me, double sam) =>
        duel(WeeklyGoal.legs, scores: {'me': me, 'sam': sam}).winner;

    test('has the best score that reaches the goal', () {
      expect(winner(12, 15), 'sam');
      expect(winner(10, 3), 'me');
      expect(winner(9, 3), isNull); // the goal is 10
      expect(winner(11, 11), isNull);
    });

    test('is the one who did not give up, whatever the score', () {
      final d = duel(WeeklyGoal.legs,
          scores: {'me': 50}, wins: {'me': 1}, gaveUp: 'me');
      expect(d.winner, 'sam');
      expect(d.isOver(today), isTrue); // before the seven days are up
      expect(d.winsOf('me', withThisWeek: true), 1);
      expect(d.winsOf('sam', withThisWeek: true), 1);
    });

    test('gets the week once it is over', () {
      final d = duel(WeeklyGoal.legs,
          startedAgo: 7, scores: {'me': 12}, wins: {'me': 1, 'sam': 2});
      expect(d.winsOf('me', withThisWeek: true), 2);
      expect(d.winsOf('sam', withThisWeek: true), 2);
      expect(d.winsOf('me', withThisWeek: false), 1);
    });
  });

  test('a week is seven days with the first', () {
    final d = duel(WeeklyGoal.legs, startedAgo: 6);
    expect(d.isOver(today.add(const Duration(hours: 23))), isFalse);
    expect(d.timeText(today), 'Ends today');
    expect(d.canSpin(ago(-1)), isTrue);
    expect(invited.canSpin(today), isTrue);
    expect(invited.isOver(today), isFalse);
  });

  test('says who is ahead and what is needed', () {
    String standing(double me, double sam) =>
        duel(WeeklyGoal.legs, scores: {'me': me, 'sam': sam}).standing('me');
    expect(standing(0, 0), 'Nobody has scored yet. Go first!');
    expect(standing(12, 9), "You're winning by 3 sets. Keep it up!");
    expect(standing(7, 5),
        "You're ahead by 2 sets. You need 3 more sets to reach the goal.");
    expect(standing(4, 5), 'Sam is ahead by 1 set. You need 6 more sets to take the lead.');
    expect(standing(11, 14),
        'Sam is ahead by 3 sets. You need 4 more sets to take the lead.');
    expect(standing(12, 12), "You're tied. You need 1 more set to take the lead.");
  });

  test('if someone never spins, the other can after three days', () {
    bool turn(int startedAgo) =>
        duel(WeeklyGoal.legs, spinner: 'sam', startedAgo: startedAgo)
            .isTurnOf('me', today);
    expect(turn(7), isFalse);
    expect(turn(9), isFalse);
    expect(turn(10), isTrue);
    expect(invited.isTurnOf('sam', today), isFalse); // not for a new one
  });

  test('a challenge survives being saved, and a broken one is skipped', () {
    for (final d in [
      invited,
      duel(WeeklyGoal.core, scores: {'me': 2.5}, gaveUp: 'sam'),
    ]) {
      expect(Duel.fromMap(d.id, d.toMap())!.toMap(), d.toMap());
    }
    final map = duel(WeeklyGoal.core).toMap();
    expect(Duel.fromMap('x', {...map, 'goal': 'new'}), isNull);
    expect(Duel.fromMap('x', {...map, 'until': null}), isNull);
    expect(Duel.fromMap('x', {...map, 'people': ['me']}), isNull);
    expect(Duel.fromMap('x', {}), isNull);
  });

  test('the wheel stops at the goal it was given', () {
    for (final goal in WeeklyGoal.values) {
      for (final within in [-1.0, 0.0, 1.0]) {
        expect(goalAt(turnTo(goal, fullTurns: 6, within: within)), goal);
      }
    }
    expect(goalAt(0), WeeklyGoal.values.first);
  });

  test('friends never get body weight, water, notes or effort', () {
    final shared = sharedDay([
      Exercise('Pull-Up', bodyweight: true, intensity: 9, note: 'Sore elbow')
        ..sets.add(SetEntry(weight: 25, reps: 5, bodyWeight: 180)),
      Exercise('Squat'), // nothing done yet
    ])!;
    expect('$shared', isNot(contains('180')));
    expect('$shared', isNot(contains('bodyWeight')));
    expect('$shared', isNot(contains('intensity')));
    expect('$shared', isNot(contains('elbow')));
    final read = readSharedDay(shared);
    expect(read.single.name, 'Pull-Up');
    expect(read.single.sets.single.reps, 5);
    expect(sharedDay([Exercise('Squat')]), isNull);
  });

  test("a friend's broken data is skipped", () {
    expect(readSharedDay({'exercises': 'x'}), isEmpty);
    expect(
        readSharedDay({
          'exercises': [
            {'name': 5},
            'x',
            {'name': 'Squat', 'sets': []},
          ],
        }).single.name,
        'Squat');
  });

  test('fingerprints ignore the order and kind of number', () {
    expect(
        fingerprint({
          'a': 1,
          'b': [2.0, null]
        }),
        fingerprint({
          'b': [2, null],
          'a': 1.0
        }));
    expect(fingerprint({'a': 1}), isNot(fingerprint({'a': 2})));
  });

  test('codes can be typed with spaces or dashes', () {
    expect(FriendsStore.showCode('ABCD2345'), 'ABCD-2345');
    expect(FriendsStore.cleanCode(' abcd-23 45'), 'ABCD2345');
    expect(FriendsStore.cleanCode(FriendsStore.invitation('ABCD2345')),
        'ABCD2345');
  });

  group('screens', () {
    final store = FriendsStore.instance;
    Friend friend(String name, [FriendStatus status = FriendStatus.accepted]) =>
        (id: name, uid: name.toLowerCase(), name: name, status: status);

    Future<void> open(WidgetTester tester, Widget page) async {
      // The test font is about twice as wide as the real one.
      tester.view.physicalSize = const Size(520, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(theme: buildAppTheme(), home: page));
      await tester.pumpAndSettle();
    }

    testWidgets('nothing is shared until it is turned on', (tester) async {
      store.show();
      await open(tester, const ChallengesPage(name: 'Alex Sample'));
      expect(find.text("They can't see"), findsOneWidget);
      expect(find.text('Alex'), findsOneWidget); // only the first name
      expect(find.text('Your friend code'), findsNothing);
      await tester.enterText(find.byType(TextField), ' ');
      await tester.pump();
      expect(
          tester.widget<FilledButton>(find.byType(FilledButton)).enabled, false);
    });

    testWidgets('shows requests, this week and the code', (tester) async {
      store.show(
        name: 'Alex',
        code: 'ABCD2345',
        friends: [friend('Sam'), friend('Kim', FriendStatus.askedMe)],
        duels: [
          duel(WeeklyGoal.legs,
              target: 20, scores: {'me': 21, 'sam': 8}, wins: {'sam': 2}),
        ],
      );
      await open(tester, const ChallengesPage());
      expect(store.waitingCount, 1); // it's the user's turn, but not yet
      expect(find.text('Kim wants to be friends'), findsOneWidget);
      expect(find.text('Leg Day'), findsOneWidget);
      expect(find.text('21 sets'), findsOneWidget);
      expect(find.text('8 sets'), findsOneWidget);
      expect(find.byIcon(Icons.check_circle), findsOneWidget);
      expect(find.text('4 days left'), findsOneWidget);
      expect(find.text('0 – 2'), findsOneWidget);
      expect(find.textContaining('Spin'), findsNothing);
      expect(find.text('ABCD-2345'), findsOneWidget);
    });

    testWidgets('after a week the next person spins', (tester) async {
      void show(String spinner) => store.show(
            name: 'Alex',
            code: 'ABCD2345',
            duels: [
              duel(WeeklyGoal.legs,
                  spinner: spinner, startedAgo: 7, scores: {'me': 12}),
            ],
          );
      show('me');
      await open(tester, const ChallengesPage());
      expect(find.text('You won the week!'), findsOneWidget);
      expect(find.text('1 – 0'), findsOneWidget);
      expect(find.text('Give up this week'), findsNothing); // it's over
      expect(find.text('Spin for the next week'), findsOneWidget);
      expect(store.waitingCount, 1);
      show('sam');
      await tester.pumpAndSettle();
      expect(find.textContaining('Sam spins for the next week.'),
          findsOneWidget);
      expect(find.text('Spin for the next week'), findsNothing);
    });

    testWidgets('a challenged person can spin or say no', (tester) async {
      store.show(
          name: 'Alex', code: 'ABCD2345', duels: [invited],
          friends: [friend('Sam')]);
      await open(tester, const ChallengesPage());
      expect(find.textContaining('Sam challenges you!'), findsOneWidget);
      expect(find.text('No thanks'), findsOneWidget);
      await tester.tap(find.text('Spin'));
      await tester.pumpAndSettle();
      expect(find.byType(GoalWheel), findsOneWidget);
    });

    testWidgets('home shows how it is going, and opens it', (tester) async {
      AppStore.instance.loaded = true;
      store.show(name: 'Alex', code: 'ABCD2345', duels: [
        duel(WeeklyGoal.legs, scores: {'me': 4, 'sam': 6}),
      ]);
      await open(tester, const HomeShell());
      expect(find.text('Leg Day · 4 days left'), findsOneWidget);
      await tester.tap(find.textContaining('Sam is ahead by 2 sets.').first);
      await tester.pumpAndSettle();
      expect(find.text('Your friend code'), findsOneWidget);
      expect(find.text('Give up this week'), findsOneWidget);
    });

    testWidgets('past weeks say how each one ended', (tester) async {
      Map<String, Object> week(int round, Map<String, num> scores,
              [String gaveUp = '']) =>
          {
            'round': round, 'goal': 'legs', 'target': 10, //
            'end': dayId(ago(30 - 7 * round)), 'scores': scores,
            'gaveUp': gaveUp,
          };
      final d = Duel.fromMap('me_sam', {
        ...duel(WeeklyGoal.core).toMap(),
        'history': [
          week(1, {'me': 12, 'sam': 9}),
          week(2, {'me': 12}, 'me'),
          {...week(2, {}), 'goal': 'from the future'},
        ],
      })!;
      expect([for (final w in d.history) w.winner], ['me', 'sam']);
      store.show(name: 'Alex', code: 'ABCD2345', duels: [d]);
      await open(tester, const ChallengesPage());
      await tester.tap(find.text('Past weeks'));
      await tester.pumpAndSettle();
      expect(find.text('You won the week!'), findsOneWidget);
      expect(find.text('You gave up. Sam won the week'), findsOneWidget);
      expect(find.text('You 12 sets · Sam 9 sets'), findsOneWidget);
    });

    testWidgets('explains every goal on the wheel', (tester) async {
      store.show(name: 'Alex', code: 'ABCD2345');
      await open(tester, const ChallengesPage());
      await tester.tap(find.byTooltip('How challenges work'));
      await tester.pumpAndSettle();
      expect(find.text('How challenges work'), findsOneWidget);
      for (final goal in WeeklyGoal.values) {
        await tester.scrollUntilVisible(find.text(goal.title), 200,
            scrollable: find.byType(Scrollable).last);
      }
    });

    testWidgets('giving up asks first, and cannot delete the score',
        (tester) async {
      store.show(
          name: 'Alex', code: 'ABCD2345', duels: [duel(WeeklyGoal.legs)]);
      await open(tester, const ChallengesPage());
      expect(find.byTooltip('Take back challenge'), findsNothing);
      await tester.tap(find.text('Give up this week'));
      await tester.pumpAndSettle();
      expect(find.text('Sam wins the week'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('Leg Day'), findsOneWidget);
    });

    testWidgets('says who gave up, and the other one spins', (tester) async {
      void show(String gaveUp, String spinner) => store.show(
            name: 'Alex',
            code: 'ABCD2345',
            duels: [
              duel(WeeklyGoal.legs, gaveUp: gaveUp, spinner: spinner,
                  scores: {'me': 3, 'sam': 9}, wins: {'me': 4, 'sam': 2}),
            ],
          );
      show('sam', 'me');
      await open(tester, const ChallengesPage());
      expect(find.text('Sam gave up. You won the week!'), findsOneWidget);
      expect(find.text('5 – 2'), findsOneWidget);
      expect(find.text('Spin for the next week'), findsOneWidget);
      show('me', 'sam');
      await tester.pumpAndSettle();
      expect(find.text('You gave up. Sam won the week'), findsOneWidget);
      expect(find.text('4 – 3'), findsOneWidget);
      expect(find.text('Spin for the next week'), findsNothing);
    });

    testWidgets('the wheel turns to the saved goal, once', (tester) async {
      var spins = 0;
      await open(
          tester,
          WheelPage(
            friendName: 'Sam',
            spin: () async {
              spins++;
              return WeeklyGoal.cardio;
            },
          ));
      await tester.tap(find.text('Spin'));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.text('Spinning...'));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Cardio Rush'), findsNothing); // no spoilers
      await tester.pumpAndSettle();
      expect(find.text('Cardio Rush'), findsOneWidget);
      expect(find.text('Do 60 minutes of cardio this week.'), findsOneWidget);
      expect(goalAt(tester.widget<GoalWheel>(find.byType(GoalWheel)).turn),
          WeeklyGoal.cardio);
      expect(spins, 1);
      expect(find.text('Spin'), findsNothing);
    });

    testWidgets('the wheel can be tried again without internet',
        (tester) async {
      await open(
          tester,
          WheelPage(
              friendName: 'Sam', spin: () async => throw Exception('offline')));
      await tester.tap(find.text('Spin'));
      await tester.pump(const Duration(seconds: 1));
      expect(find.textContaining("That didn't work"), findsOneWidget);
      expect(find.text('Spin'), findsOneWidget);
    });

    testWidgets('your own code is refused in the dialog', (tester) async {
      store.show(name: 'Alex', code: 'ABCD2345');
      await open(tester, const ChallengesPage());
      await tester.tap(find.text('Add a friend'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'abcd 2345');
      await tester.pump();
      await tester.tap(find.text('Add'));
      await tester.pumpAndSettle();
      expect(find.textContaining("That's your own code"), findsOneWidget);
    });

    testWidgets("a friend's workouts are compared and listed", (tester) async {
      final mine = AppStore.instance.exercisesFor(today)
        ..clear()
        ..add(lift('Bench Press', [SetEntry(weight: 100, reps: 10)]));
      addTearDown(mine.clear);
      await open(
        tester,
        FriendPage(
          friend: friend('Sam'),
          load: () async => {
            ago(1): [lift('Back Squat', [SetEntry(weight: 200, reps: 10)])],
            ago(20): [lift('Deadlift', [SetEntry(weight: 300, reps: 5)])],
          },
        ),
      );
      expect(find.text('1,000 lb'), findsOneWidget);
      expect(find.text('2,000 lb'), findsOneWidget); // not the old deadlift
      expect(find.text('200 lb × 10'), findsOneWidget);
      expect(find.text('300 lb × 5'), findsOneWidget);
    });

    testWidgets('says so if a friend cannot be loaded', (tester) async {
      await open(
          tester,
          FriendPage(
              friend: friend('Sam'),
              load: () async => throw Exception('no internet')));
      expect(find.text('Try again'), findsOneWidget);
    });
  });
}
