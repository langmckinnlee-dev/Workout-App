import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_application_1/data/app_store.dart';
import 'package:flutter_application_1/legal/legal_text.dart';
import 'package:flutter_application_1/models/workout.dart';
import 'package:flutter_application_1/theme.dart';
import 'package:flutter_application_1/widgets/loading_view.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Saving and loading, with a database that only exists in the test.
void main() {
  final today = dayKey(DateTime.now());
  final longAgo = DateTime(today.year - 1, today.month, today.day);

  Exercise bench() =>
      Exercise('Bench Press')..sets.add(SetEntry(weight: 135, reps: 10));

  /// Lets everything that was started finish.
  Future<void> settle() => Future.delayed(const Duration(milliseconds: 20));

  /// Collects what is reported instead of printing it.
  List<Object> catchReports() {
    final reports = <Object>[];
    final before = FlutterError.onError;
    FlutterError.onError = (details) => reports.add(details.exception);
    addTearDown(() => FlutterError.onError = before);
    return reports;
  }

  Future<AppStore> open(FirebaseFirestore db, [String uid = 'me']) async {
    final store = AppStore(testDb: db)..load(uid);
    addTearDown(() => store.load(null));
    await settle();
    return store;
  }

  /// A database in which the user has one workout, so there is something to
  /// load.
  Future<FakeFirebaseFirestore> database({String? rules}) async {
    final db = FakeFirebaseFirestore(securityRules: rules);
    await db.collection('users/me/days').doc(dayId(longAgo)).set({
      'exercises': [bench().toMap()],
      'water': 2,
    });
    return db;
  }

  test('what is saved is there the next time', () async {
    final db = await database();
    final store = await open(db);
    expect(store.loaded, isTrue);
    expect(store.hasWorkout(longAgo), isTrue);

    store
      ..exercisesFor(today).add(bench())
      ..saveDay(today)
      ..addWater(today, 3)
      ..setWaterGoal(10)
      ..setWeeklyGoal(5)
      ..setRestGoal(90)
      ..setBodyWeight(180)
      ..saveRoutine('Push', [bench()])
      ..editExercise('curl', 'Hammer Curl', ['biceps'], [])
      ..hideExercise('press')
      ..saveConsent();
    await settle();

    final again = await open(db);
    expect(again.exercisesFor(today).single.sets.single.weight, 135);
    expect(again.waterFor(today), 3);
    expect(again.waterFor(longAgo), 2);
    expect(again.waterGoal, 10);
    expect(again.weeklyGoal, 5);
    expect(again.restGoal, 90);
    expect(again.bodyWeight, 180);
    expect(again.weightLog, {today: 180});
    expect(again.routines.single.name, 'Push');
    expect(again.exerciseEdits['curl']!['name'], 'Hammer Curl');
    expect(again.hiddenExercises, {'press'});
    expect(again.needsConsent, isFalse);

    again
      ..setRestGoal(null)
      ..deleteWeight(today)
      ..unhideExercise('Press');
    await settle();
    final last = await open(db);
    expect(last.restGoal, isNull);
    expect(last.weightLog, isEmpty);
    expect(last.hiddenExercises, isEmpty);
  });

  test('empty days are not kept', () async {
    final db = await database();
    final store = await open(db);
    store
      ..exercisesFor(longAgo).clear()
      ..addWater(longAgo, -2);
    await settle();
    expect((await db.collection('users/me/days').get()).docs, isEmpty);
  });

  test("another person's data is never shown", () async {
    final db = await database();
    await db
        .collection('users/sam/days')
        .doc(dayId(today))
        .set({'exercises': [], 'water': 1});
    final store = await open(db);
    store.load('sam');
    expect(store.loaded, isFalse);
    expect(store.workouts, isEmpty);
    await settle();
    expect(store.hasWorkout(longAgo), isFalse);
    expect(store.waterFor(today), 1);
  });

  test('says so if the server refuses a change', () async {
    final db = await database();
    final store = await open(db);
    var told = 0;
    store.onSaveFailed = () => told++;
    store.addWater(today, 1);
    await settle();
    expect(told, 0);

    final reports = catchReports();
    db.securityRules = FakeFirebaseFirestore(securityRules: '''
service cloud.firestore {
  match /databases/{database}/documents {
    match /users/{uid}/{document=**} {
      allow read: if true;
      allow write: if false;
    }
  }
}''').securityRules;
    store.addWater(today, 1);
    await settle();
    expect(told, 1);
    store.setWaterGoal(12);
    await settle();
    expect(told, 2);
    expect(reports, hasLength(2));
  });

  test('a day that cannot be read is not mistaken for an empty log', () async {
    final db = await database();
    await db
        .collection('users/me/days')
        .doc(dayId(today))
        .set({'exercises': ['?'], 'water': 0});
    final reports = catchReports();
    final store = await open(db);
    expect(store.loaded, isFalse);
    expect(store.unreadable, isTrue);
    expect(reports, isNotEmpty);

    // It shows up by itself once the day is fine again.
    await db
        .collection('users/me/days')
        .doc(dayId(today))
        .set({'exercises': [bench().toMap()], 'water': 0});
    await settle();
    expect(store.unreadable, isFalse);
    expect(store.hasWorkout(today), isTrue);
    expect(store.hasWorkout(longAgo), isTrue);
  });

  test('settings that cannot be read do not keep the log away', () async {
    final db = await database();
    await db.collection('users').doc('me').set({
      'waterGoal': 9,
      'exerciseEdits': {'curl': '?'},
    });
    final reports = catchReports();
    final store = await open(db);
    expect(reports, isNotEmpty);
    expect(store.waterGoal, 9);
    expect(store.hasWorkout(longAgo), isTrue);
  });

  test('deleting everything leaves nothing, and only of this user', () async {
    final db = await database();
    await db.collection('users/sam/days').doc(dayId(today)).set({'water': 1});
    final store = await open(db);
    store.setWaterGoal(10);
    await settle();
    await store.deleteEverything();
    expect((await db.collection('users/me/days').get()).docs, isEmpty);
    expect((await db.collection('users').doc('me').get()).exists, isFalse);
    expect((await db.collection('users/sam/days').get()).docs, hasLength(1));
    expect(store.uid, isNull);
  });

  testWidgets('the loading screen says if something cannot be read',
      (tester) async {
    final store = AppStore.instance..unreadable = true;
    addTearDown(() => store.unreadable = false);
    await tester.pumpWidget(MaterialApp(
        theme: buildAppTheme(), home: const Scaffold(body: LoadingView())));
    expect(find.textContaining(kContactEmail), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsNothing);
  });
}
