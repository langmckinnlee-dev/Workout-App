import 'package:flutter_application_1/data/app_store.dart';
import 'package:flutter_application_1/data/friends_store.dart';
import 'package:flutter_application_1/models/challenge.dart';
import 'package:flutter_application_1/models/shared_workout.dart';
import 'package:flutter_application_1/models/workout.dart';
import 'package:flutter_application_1/screens/challenges_page.dart';
import 'package:flutter_application_1/screens/friend_page.dart';
import 'package:flutter_application_1/screens/new_challenge_page.dart';
import 'package:flutter_application_1/theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// The server side is checked separately. Nothing here reaches Firebase.
void main() {
  final today = dayKey(DateTime.now());
  DateTime ago(int days) => DateTime(today.year, today.month, today.day - days);

  Exercise lift(String name, List<SetEntry> sets, {bool bodyweight = false}) =>
      Exercise(name, bodyweight: bodyweight)..sets.addAll(sets);

  Challenge challenge(
    ChallengeMetric metric, {
    String? exercise,
    String by = 'me',
    int startedAgo = 2,
    int endsIn = 4,
    List<String> joined = const ['me', 'sam'],
    Map<String, double> scores = const {},
  }) =>
      Challenge(
        id: metric.name,
        metric: metric,
        exercise: exercise,
        start: ago(startedAgo),
        end: ago(-endsIn),
        by: by,
        people: const ['me', 'sam', 'kim'],
        joined: joined,
        names: const {'me': 'Alex', 'sam': 'Sam', 'kim': 'Kim'},
        scores: scores,
      );

  group('scores', () {
    final log = {
      ago(3): [lift('Bench Press', [SetEntry(weight: 500, reps: 9)])], // before
      ago(1): [
        lift('Bench Press', [
          SetEntry(weight: 135, reps: 10),
          SetEntry(weight: 225, reps: 0, outcome: SetOutcome.missed),
        ]),
        lift('Pull-Up', [SetEntry(weight: 25, reps: 4, bodyWeight: 180)],
            bodyweight: true),
      ],
      ago(0): [
        lift('Lunge',
            [SetEntry(weight: 40, reps: 10, rightWeight: 45, rightReps: 8)]),
        Exercise('Treadmill', cardio: true)..sets.add(SetEntry.time(600)),
        Exercise('Squat'), // added, but nothing done
      ],
    };
    double score(ChallengeMetric m, [String? exercise]) =>
        challenge(m, exercise: exercise).scoreOf(log);

    test('count only finished work on the days of the challenge', () {
      // Without the 180 lb of body weight.
      expect(score(ChallengeMetric.weight), 1350 + 100 + 400 + 360);
      expect(score(ChallengeMetric.heaviest), 135);
      expect(score(ChallengeMetric.sets), 3);
      expect(score(ChallengeMetric.reps), 10 + 4 + 18);
      expect(score(ChallengeMetric.days), 2);
      expect(score(ChallengeMetric.cardio), 10);
    });

    test('can be about one exercise', () {
      expect(score(ChallengeMetric.weight, 'bench press '), 1350);
      expect(score(ChallengeMetric.sets, 'Lunge'), 1);
      expect(score(ChallengeMetric.reps, 'Curl'), 0);
    });

    test('are ranked, and the same score is the same place', () {
      final c = challenge(ChallengeMetric.sets,
          joined: ['me', 'sam', 'kim'], scores: {'me': 5, 'sam': 9, 'kim': 5});
      expect([for (final p in c.standings) (p.place, p.uid)],
          [(1, 'sam'), (2, 'me'), (2, 'kim')]);
    });
  });

  test('a challenge survives being saved, and a broken one is skipped', () {
    final c = challenge(ChallengeMetric.heaviest,
        exercise: 'Squat', scores: {'me': 225});
    final copy = Challenge.fromMap('x', c.toMap())!;
    expect(copy.toMap(), c.toMap());
    expect(Challenge.fromMap('x', {...c.toMap(), 'metric': 'new'}), isNull);
    expect(Challenge.fromMap('x', {}), isNull);
  });

  test('the last day still counts', () {
    final c = challenge(ChallengeMetric.sets, endsIn: 0);
    expect(c.isOver(today.add(const Duration(hours: 23))), isFalse);
    expect(c.timeText(today), 'Ends today');
    expect(c.isOver(ago(-1)), isTrue);
  });

  test('friends never get body weight, water or effort', () {
    final shared = sharedDay([
      Exercise('Pull-Up', bodyweight: true, intensity: 9)
        ..sets.add(SetEntry(weight: 25, reps: 5, bodyWeight: 180)),
      Exercise('Squat'), // nothing done yet
    ])!;
    expect('$shared', isNot(contains('180')));
    expect('$shared', isNot(contains('bodyWeight')));
    expect('$shared', isNot(contains('intensity')));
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

    testWidgets('shows requests, invitations, places and the code',
        (tester) async {
      store.show(
        name: 'Alex',
        code: 'ABCD2345',
        friends: [friend('Sam'), friend('Kim', FriendStatus.askedMe)],
        challenges: [
          challenge(ChallengeMetric.weight,
              scores: {'me': 12000, 'sam': 9500.4}),
          challenge(ChallengeMetric.sets,
              by: 'sam', joined: ['sam'], startedAgo: 0),
          challenge(ChallengeMetric.reps,
              startedAgo: 9, endsIn: -2, scores: {'me': 10, 'sam': 90}),
        ],
      );
      await open(tester, const ChallengesPage());
      expect(store.waitingCount, 2);
      expect(find.text('Kim wants to be friends'), findsOneWidget);
      expect(find.text('Sam challenges you'), findsOneWidget);
      expect(find.text('12,000 lb'), findsOneWidget);
      expect(find.text('9,500 lb'), findsOneWidget);
      expect(find.text('4 days left'), findsOneWidget);
      expect(find.text('Waiting for Kim'), findsOneWidget);
      expect(find.text('Sam won'), findsOneWidget);
      expect(find.text('ABCD-2345'), findsOneWidget);
    });

    testWidgets('leaving a challenge asks first', (tester) async {
      store.show(
        name: 'Alex',
        code: 'ABCD2345',
        challenges: [challenge(ChallengeMetric.weight)],
      );
      await open(tester, const ChallengesPage());
      await tester.tap(find.byTooltip('Delete challenge'));
      await tester.pumpAndSettle();
      expect(find.textContaining('deleted for everyone'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('Most weight'), findsOneWidget);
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

    testWidgets('a new challenge needs a friend', (tester) async {
      await open(
          tester, NewChallengePage(friends: [friend('Sam'), friend('Kim')]));
      bool enabled() =>
          tester.widget<FilledButton>(find.byType(FilledButton)).enabled;
      expect(enabled(), isFalse);
      await tester.tap(find.text('Sam'));
      await tester.pump();
      expect(enabled(), isTrue);
      expect(find.text('All exercises'), findsOneWidget);
      await tester.tap(find.text('Most workouts'));
      await tester.pump();
      expect(find.text('All exercises'), findsNothing);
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
