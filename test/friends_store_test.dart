import 'dart:math' as math;

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_application_1/data/friends_store.dart';
import 'package:flutter_application_1/models/exercise_library.dart';
import 'package:flutter_application_1/models/workout.dart';
import 'package:flutter_test/flutter_test.dart';

/// Two people with the app, and a database that only exists in the test. It
/// doesn't check firestore.rules.
void main() {
  final today = dayKey(DateTime.now());
  DateTime ago(int days) => DateTime(today.year, today.month, today.day - days);

  late FakeFirebaseFirestore db;
  late Map<String, Map<DateTime, List<Exercise>>> logs;
  late FriendsStore alex, sam;

  /// Lets everything that was started finish.
  Future<void> settle() => Future.delayed(const Duration(milliseconds: 20));

  Exercise squat({int sets = 3}) =>
      kPresetExercises.firstWhere((p) => p.name == 'Back Squat').toExercise()
        ..note = 'private'
        ..sets.addAll([
          for (var i = 0; i < sets; i++)
            SetEntry(weight: 200, reps: 5, bodyWeight: 180),
        ]);

  setUp(() async {
    db = FakeFirebaseFirestore();
    logs = {'alex': {}, 'sam': {}};
    alex = FriendsStore(testDb: db, log: (uid) => logs[uid])..load('alex');
    sam = FriendsStore(testDb: db, log: (uid) => logs[uid])..load('sam');
    await settle();
  });
  tearDown(() {
    alex.load(null);
    sam.load(null);
  });

  Future<void> turnOn() async {
    await alex.turnOn('Alex');
    await sam.turnOn('Sam');
    await settle();
  }

  Future<Friend> becomeFriends() async {
    await turnOn();
    await alex.addFriend(FriendsStore.showCode(sam.code!));
    await settle();
    await sam.accept(sam.friendsWith(FriendStatus.askedMe).single);
    await settle();
    return alex.friendsWith(FriendStatus.accepted).single;
  }

  Future<int> count(String collection) async =>
      (await db.collection(collection).get()).docs.length;

  Matcher says(String text) => throwsA(isA<FriendsException>()
      .having((e) => e.message, 'message', contains(text)));

  test('it is off, and shares nothing, until it is turned on', () async {
    logs['alex']![today] = [squat()];
    await alex.sync();
    expect(alex.loaded, isTrue);
    expect(alex.isOn, isFalse);
    expect(await count('sharedWorkouts/alex/days'), 0);
  });

  test('a friend is added by code and has to accept', () async {
    await turnOn();
    await expectLater(alex.addFriend(alex.code!), says('your own code'));
    await expectLater(alex.addFriend('ZZZZ-ZZZZ'), says('No one has that'));

    await alex.addFriend(FriendsStore.invitation(sam.code!));
    await settle();
    expect(alex.friendsWith(FriendStatus.waiting).single.name, 'Sam');
    expect(sam.friendsWith(FriendStatus.askedMe).single.name, 'Alex');
    expect(sam.waitingCount, 1);
    await expectLater(alex.addFriend(sam.code!), says('already asked'));

    // Asking back is the same as accepting.
    await sam.addFriend(alex.code!);
    await settle();
    expect(alex.friendsWith(FriendStatus.accepted).single.name, 'Sam');
    expect(sam.friendsWith(FriendStatus.accepted).single.name, 'Alex');
    await expectLater(alex.addFriend(sam.code!), says('already friends'));
  });

  test('a new code replaces the old one, and friends stay', () async {
    await becomeFriends();
    final old = sam.code!;
    await sam.changeCode();
    await settle();
    expect(sam.code, isNot(old));
    expect(await count('friendCodes'), 2);
    expect(sam.friendsWith(FriendStatus.accepted), hasLength(1));
  });

  test('a new name shows everywhere', () async {
    final friend = await becomeFriends();
    await alex.challenge(friend);
    await settle();
    await sam.rename('Samuel');
    await settle();
    expect(alex.friendsWith(FriendStatus.accepted).single.name, 'Samuel');
    expect(alex.duels.single.nameOf('sam'), 'Samuel');
  });

  test('friends see the last 30 days, without private details', () async {
    final friend = await becomeFriends();
    logs['sam']!
      ..[today] = [squat()]
      ..[ago(29)] = [squat()]
      ..[ago(30)] = [squat()];
    await sam.sync();
    final seen = await alex.workoutsOf(friend);
    expect(seen.keys, unorderedEquals([today, ago(29)]));
    final exercise = seen[today]!.single;
    expect(exercise.sets, hasLength(3));
    expect(exercise.note, isNull);
    expect(exercise.sets.first.bodyWeight, isNull);

    // A workout that is deleted is gone for friends too.
    logs['sam']!.remove(today);
    await sam.sync();
    expect((await alex.workoutsOf(friend)).keys, [ago(29)]);
  });

  test('a challenge is spun, scored, won and spun again', () async {
    final friend = await becomeFriends();
    await alex.challenge(friend);
    await settle();
    expect(alex.duelWith(friend), isNotNull);
    expect(alex.isMyTurn(alex.duels.single), isFalse);
    expect(sam.isMyTurn(sam.duels.single), isTrue);

    logs['sam']![today] = [squat()];
    final goal = await sam.spin(sam.duels.single, random: math.Random(1));
    await settle();
    var duel = alex.duels.single;
    expect(duel.goal, goal);
    expect(duel.round, 1);
    expect(duel.start, today);
    expect(duel.end, ago(-6));

    // Everyone's own app adds up their score.
    logs['alex']![today] = [squat(sets: 5)];
    await alex.sync();
    await settle();
    duel = sam.duels.single;
    expect(duel.scores['alex'], goal.scoreOf(logs['alex']!, today, ago(-6)));

    await sam.giveUp(duel);
    await settle();
    duel = alex.duels.single;
    expect(duel.gaveUp, 'sam');
    expect(alex.isMyTurn(duel), isTrue);

    final next = await alex.spin(duel);
    await settle();
    duel = alex.duels.single;
    expect(next, isNot(goal));
    expect(duel.round, 2);
    expect(duel.gaveUp, isNull);
    expect(duel.winsOf('alex', withThisWeek: false), 1);
    expect(duel.winsOf('sam', withThisWeek: false), 0);
  });

  test('a challenge that is gone cannot be spun', () async {
    final friend = await becomeFriends();
    await alex.challenge(friend);
    await settle();
    final duel = sam.duels.single;
    await alex.cancelDuel(alex.duels.single);
    await expectLater(sam.spin(duel), says('gone'));
  });

  test('removing a friend deletes the score too', () async {
    final friend = await becomeFriends();
    await alex.challenge(friend);
    await settle();
    await alex.remove(friend);
    await settle();
    expect(await count('friendships'), 0);
    expect(await count('duels'), 0);
    expect(sam.friendsWith(FriendStatus.accepted), isEmpty);
    expect(sam.duels, isEmpty);
  });

  test('turning it off leaves nothing behind', () async {
    final friend = await becomeFriends();
    await alex.challenge(friend);
    logs['alex']![today] = [squat()];
    logs['sam']![today] = [squat()];
    await alex.sync();
    await sam.sync();
    expect(await count('sharedWorkouts/alex/days'), 1);

    await alex.turnOff();
    await settle();
    expect(alex.isOn, isFalse);
    expect(await count('sharedWorkouts/alex/days'), 0);
    expect(await count('friendships'), 0);
    expect(await count('duels'), 0);
    expect(await count('friendCodes'), 1);
    expect((await db.collection('users').doc('alex').get()).data(), isEmpty);
    // Sam's own things stay.
    expect(sam.isOn, isTrue);
    expect(await count('sharedWorkouts/sam/days'), 1);

    // Nothing is shared again after that.
    await alex.sync();
    expect(await count('sharedWorkouts/alex/days'), 0);
  });

}
