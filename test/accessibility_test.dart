import 'package:flutter/services.dart';
import 'package:flutter_application_1/data/app_store.dart';
import 'package:flutter_application_1/data/friends_store.dart';
import 'package:flutter_application_1/legal/legal_text.dart';
import 'package:flutter_application_1/models/exercise_library.dart';
import 'package:flutter_application_1/models/duel.dart';
import 'package:flutter_application_1/models/workout.dart';
import 'package:flutter_application_1/screens/consent_page.dart';
import 'package:flutter_application_1/screens/friend_page.dart';
import 'package:flutter_application_1/screens/home_shell.dart';
import 'package:flutter_application_1/screens/legal_page.dart';
import 'package:flutter_application_1/screens/login_page.dart';
import 'package:flutter_application_1/screens/wheel_page.dart';
import 'package:flutter_application_1/screens/workout_page.dart';
import 'package:flutter_application_1/theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Checks that text is easy to read and that everything you can press has a
/// name for screen readers, on every screen.
void main() {
  final store = AppStore.instance;
  final today = DateTime.now();
  setUp(FriendsStore.instance.show); // turned off

  Future<void> open(WidgetTester tester, Widget page,
      [List<Finder> taps = const []]) async {
    store.loaded = true;
    PresetExercise preset(String name) =>
        kPresetExercises.firstWhere((p) => p.name == name);
    store.exercisesFor(today)
      ..clear()
      ..add(preset('Treadmill').toExercise()
        ..sets.add(SetEntry.time(750, meters: 2000)))
      ..add(preset('Back Squat').toExercise()
        ..sets.add(SetEntry(weight: 205, reps: 8)));
    // Done before, so there is a last time and a line to draw.
    final before = store.exercisesFor(today.subtract(const Duration(days: 7)))
      ..clear()
      ..add(preset('Back Squat').toExercise()
        ..sets.add(SetEntry(weight: 185, reps: 8)));
    addTearDown(store.exercisesFor(today).clear);
    addTearDown(before.clear);
    tester.view.physicalSize = const Size(520, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(theme: buildAppTheme(), home: page));
    await tester.pumpAndSettle();
    for (final finder in taps) {
      if (finder.hitTestable().evaluate().isEmpty) {
        await tester.ensureVisible(finder);
        await tester.pumpAndSettle();
      }
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }
  }

  const sam = (
    id: 'me_sam',
    uid: 'sam',
    name: 'Sam',
    status: FriendStatus.accepted,
  );
  DateTime day(int from) =>
      DateTime(today.year, today.month, today.day + from);
  // One that is going on, one that is over, and one that was just sent.
  Duel duel(String other, int startedAgo) => Duel(
        id: 'me_$other',
        people: ['me', other],
        names: {'me': 'Alex', other: other.toUpperCase()},
        spinner: 'me',
        round: 1,
        goal: WeeklyGoal.legs,
        target: 20,
        start: day(-startedAgo),
        end: day(6 - startedAgo),
        until: day(7 - startedAgo),
        scores: {'me': 21, other: 8},
      );
  void friends({bool on = true}) => FriendsStore.instance.show(
        name: on ? 'Alex' : null,
        code: on ? 'ABCD2345' : null,
        friends: [
          if (on) ...[
            sam,
            (
              id: 'kim_me',
              uid: 'kim',
              name: 'Kim',
              status: FriendStatus.askedMe
            ),
            (
              id: 'lee_me',
              uid: 'lee',
              name: 'Lee',
              status: FriendStatus.waiting
            ),
          ],
        ],
        duels: [
          if (on) ...[
            duel('sam', 2),
            duel('ana', 7),
            const Duel(
              id: 'bo_me',
              people: ['bo', 'me'],
              names: {'bo': 'Bo', 'me': 'Alex'},
              spinner: 'me',
            ),
          ],
        ],
      );
  for (final on in [true, false]) {
    testWidgets('challenges are readable and labeled, turned on: $on',
        (tester) async {
      final semantics = tester.ensureSemantics();
      friends(on: on);
      await open(tester, const HomeShell(), [find.text('Challenges')]);
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      semantics.dispose();
    });
  }

  final add = find.text('Exercise');
  for (final (name, page, taps) in <(String, Widget, List<Finder>)>[
    ('login', const LoginPage(), []),
    ('consent', const ConsentPage(), []),
    ('privacy policy', const LegalPage(kPrivacyPolicy), []),
    ('home', const HomeShell(), []),
    ('recovery', const HomeShell(), [find.text('Recovery')]),
    ('muscle', const HomeShell(), [find.text('Quads').last]),
    ('calendar', const HomeShell(), [find.text('Calendar')]),
    ('water', const HomeShell(), [find.text('glasses today')]),
    ('workout tab', const HomeShell(), [find.text('Workout')]),
    ('settings', const HomeShell(email: 'a@b.c'),
        [find.byTooltip('Settings')]),
    ('wheel',
        WheelPage(friendName: 'Sam', spin: () async => WeeklyGoal.legs),
        [find.text('Spin')]),
    ('friend',
        FriendPage(friend: sam, load: () async => store.workouts), []),
    ('workout', WorkoutPage(date: today), []),
    ('add exercise', WorkoutPage(date: today), [add]),
    ('custom', WorkoutPage(date: today), [add, find.text('Custom exercise')]),
    ('add time', WorkoutPage(date: today), [find.text('Add time')]),
    ('edit set', WorkoutPage(date: today), [find.text('205 lb × 8')]),
    ('progress', WorkoutPage(date: today),
        [find.text('Personal best: 205 lb × 8')]),
  ]) {
    testWidgets('$name is readable and labeled', (tester) async {
      final semantics = tester.ensureSemantics();
      await open(tester, page, taps);
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      semantics.dispose();
    });
  }

  testWidgets('the body map is described in words', (tester) async {
    final semantics = tester.ensureSemantics();
    await open(tester, const HomeShell());
    expect(
        find.bySemanticsLabel(RegExp(
            r'Front of the body\. Worked in the last 7 days, most first: .*Quads')),
        findsOneWidget);
    semantics.dispose();
  });

  testWidgets('works with only a keyboard', (tester) async {
    await open(tester, const HomeShell());
    // Tab until the button for today's workout is focused, then press Enter.
    bool onButton() {
      var found = false;
      primaryFocus?.context?.visitAncestorElements((e) {
        found = e.widget is FilledButton;
        return !found;
      });
      return found;
    }

    for (var i = 0; i < 40 && !onButton(); i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
    }
    expect(onButton(), isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(find.text('Treadmill'), findsOneWidget);
  });
}
