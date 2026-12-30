import 'package:flutter_application_1/data/app_store.dart';
import 'package:flutter_application_1/data/friends_store.dart';
import 'package:flutter_application_1/models/home_layout.dart';
import 'package:flutter_application_1/screens/home_shell.dart';
import 'package:flutter_application_1/theme.dart';
import 'package:flutter_application_1/widgets/arrange_home.dart';
import 'package:flutter_application_1/widgets/badges_panel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Moving the sections of Home around, and into the menu.
void main() {
  const water = HomeSection.water, goal = HomeSection.goal;
  const trophies = HomeSection.trophies, workout = HomeSection.workout;
  final store = AppStore.instance;

  group('layout', () {
    test('starts with everything on Home', () {
      expect(HomeLayout.fromMap(null), HomeLayout.standard);
      expect(HomeLayout.fromMap(const {'waterGoal': 8}), HomeLayout.standard);
    });

    test('stays the same after saving', () {
      final layout = HomeLayout.standard.toMenu(water).move(trophies, 0);
      expect(layout.home.first, trophies);
      expect(layout.menu, [water]);
      expect(HomeLayout.fromMap(layout.toMap()), layout);
      final empty = HomeSection.values
          .fold(HomeLayout.standard, (layout, s) => layout.toMenu(s));
      expect(empty.home, isEmpty);
      expect(HomeLayout.fromMap(empty.toMap()), empty);
    });

    test('puts new sections on Home and ignores what it does not know', () {
      final layout = HomeLayout.fromMap(const {
        'homeSections': ['muscles', 'workout', 'mood', 3, 'workout'],
        'menuSections': ['water', 'muscles'],
      });
      expect(layout.menu, [water]);
      expect(layout.home.toSet(), HomeSection.values.toSet()..remove(water));
      expect(layout.home.length, HomeSection.values.length - 1);
      expect(layout.home.first, HomeSection.muscles);
      expect(layout.home[layout.home.indexOf(workout) + 1],
          HomeSection.challenges);
      expect(HomeLayout.fromMap(const {'homeSections': 'x'}),
          HomeLayout.standard);
    });

    test('moves between Home and the menu', () {
      final layout = HomeLayout.standard.toMenu(goal).toMenu(water);
      expect(layout.menu, [goal, water]);
      expect(layout.toHome(goal).home.last, goal);
      expect(layout.toHome(goal).menu, [water]);
      expect(layout.move(workout, 99).menu, [goal, water, workout]);
    });
  });

  Future<void> open(WidgetTester tester,
      {Size size = const Size(520, 1000)}) async {
    FriendsStore.instance.show();
    store
      ..loadDays({})
      ..setHomeLayout(HomeLayout.standard);
    addTearDown(() => store.setHomeLayout(HomeLayout.standard));
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
        theme: buildAppTheme(), home: const HomeShell(name: 'Alex')));
    await tester.pumpAndSettle();
  }

  final arrange = find.byType(ArrangeHome);
  final menu = find.byTooltip('Menu');
  Finder card(String title) =>
      find.descendant(of: arrange, matching: find.text(title));

  Future<void> moveTo(WidgetTester tester, TestGesture finger, Offset to) async {
    await finger.moveTo(to - const Offset(0, 3));
    await tester.pump(const Duration(milliseconds: 50));
    await finger.moveTo(to);
    await tester.pumpAndSettle();
  }

  testWidgets('holding a section picks it up, and it stays where it is dropped',
      (tester) async {
    await open(tester);
    expect(arrange, findsNothing);
    final finger = await tester.startGesture(
        tester.getCenter(find.text('Weekly goal')));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
    expect(arrange, findsOne);

    await moveTo(tester, finger, tester.getCenter(card('Trophies')));
    expect(store.homeLayout, HomeLayout.standard, reason: 'not dropped yet');
    await finger.up();
    await tester.pumpAndSettle();
    expect(store.homeLayout.home.indexOf(goal),
        greaterThan(store.homeLayout.home.indexOf(water)));
    expect(store.homeLayout.home, contains(goal));

    // Another one can follow, until it's done.
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(arrange, findsNothing);
    double top(String text) =>
        tester.getTopLeft(find.text(text, skipOffstage: false)).dy;
    expect(top('Weekly goal'), greaterThan(top('Last 7 days')));
  });

  testWidgets('a section can be dropped on the menu button and dragged back',
      (tester) async {
    await open(tester);
    var finger = await tester.startGesture(
        tester.getCenter(find.text('Weekly goal')));
    await tester.pump(const Duration(milliseconds: 600));
    await moveTo(tester, finger, tester.getCenter(menu));
    await finger.up();
    await tester.pumpAndSettle();
    expect(store.homeLayout.menu, [goal]);
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.text('Weekly goal'), findsNothing);

    // The menu has it. Tapping it shows it.
    await tester.tap(menu);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Weekly goal'));
    await tester.pumpAndSettle();
    expect(find.text('Menu'), findsNothing);
    expect(find.textContaining('to go by Saturday'), findsOne);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(find.text('Weekly goal'), findsNothing);

    // Holding it takes it out of the menu, which closes.
    await tester.tap(menu);
    await tester.pumpAndSettle();
    finger = await tester.startGesture(
        tester.getCenter(find.text('Weekly goal')));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
    expect(find.text('Menu'), findsNothing);
    await moveTo(
        tester, finger, tester.getTopLeft(card("Today's workout")));
    await finger.up();
    await tester.pumpAndSettle();
    expect(store.homeLayout.home.first, goal);
    expect(store.homeLayout.menu, isEmpty);
  });

  testWidgets('the handle and the buttons work without holding',
      (tester) async {
    await open(tester);
    await tester.tap(menu);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Arrange Home'));
    await tester.pumpAndSettle();

    final handle = find
        .descendant(of: arrange, matching: find.byIcon(Icons.drag_handle));
    await tester.timedDrag(
        handle.first, const Offset(0, 130), const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(store.homeLayout.home.indexOf(workout), 2);

    await tester.tap(find.byTooltip('Move Trophies to the menu'));
    await tester.pumpAndSettle();
    expect(store.homeLayout.menu, [trophies]);
    await tester.tap(find.byTooltip('Put Trophies on Home'));
    await tester.pumpAndSettle();
    expect(store.homeLayout.menu, isEmpty);
    expect(store.homeLayout.home.last, trophies);

    // The back button is the same as Done.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(arrange, findsNothing);
    expect(find.text('Good'), findsNothing);
    expect(find.byType(NavigationBar), findsOne);
  });

  testWidgets('letting go somewhere else ends the drag', (tester) async {
    await open(tester);
    final finger = await tester.startGesture(
        tester.getCenter(find.text('Weekly goal')));
    await tester.pump(const Duration(milliseconds: 600));
    await moveTo(tester, finger, const Offset(260, 990)); // the tabs
    await finger.up();
    await tester.pumpAndSettle();
    // Its card is back, not just the place for it.
    expect(card('Weekly goal'), findsOne);
    expect(store.homeLayout.home, contains(goal));
  });

  testWidgets('halves share a row, and are full width alone', (tester) async {
    await open(tester);
    double width(String text) => tester
        .getSize(find
            .ancestor(
                of: find.text(text, skipOffstage: false),
                matching: find.byType(Material, skipOffstage: false))
            .first)
        .width;
    expect(width('glasses today'), lessThan(260));
    store.setHomeLayout(HomeLayout.standard.move(water, 0));
    await tester.pumpAndSettle();
    expect(width('glasses today'), greaterThan(400));
    expect(width('lifted all time'), greaterThan(400));
  });

  testWidgets('works with every section in the menu', (tester) async {
    await open(tester);
    store.setHomeLayout(HomeSection.values
        .fold(HomeLayout.standard, (layout, s) => layout.toMenu(s)));
    await tester.pumpAndSettle();
    expect(find.byType(BadgesPanel), findsNothing);
    expect(find.text('Arrange Home'), findsOne);
    for (final section in HomeSection.values) {
      if (section == HomeSection.challenges) continue;
      await tester.tap(menu);
      await tester.pumpAndSettle();
      await tester.tap(find.text(section.title));
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsOne, reason: section.title);
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
    }
    // Its button closes the sheet before going to the workout.
    await tester.tap(menu);
    await tester.pumpAndSettle();
    await tester.tap(find.text(workout.title));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.play_arrow_rounded));
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsNothing);
    expect(
        tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
        3);
  });

  testWidgets('scrolls while dragging on a small phone', (tester) async {
    await open(tester, size: const Size(520, 480));
    await tester.tap(menu);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Arrange Home'));
    await tester.pumpAndSettle();
    final finger = await tester.startGesture(
        tester.getCenter(card("Today's workout")));
    await tester.pump(const Duration(milliseconds: 300));
    await finger.moveTo(const Offset(260, 300));
    await tester.pump(const Duration(milliseconds: 50));
    for (var i = 0; i < 200; i++) {
      await finger.moveTo(Offset(260, 385 + i % 2));
      await tester.pump(const Duration(milliseconds: 30));
    }
    await finger.up();
    await tester.pumpAndSettle();
    expect(store.homeLayout.menu, [workout]);
  });

  for (final scale in [1.0, 2.0]) {
    testWidgets('is readable and labeled, text $scale', (tester) async {
      final semantics = tester.ensureSemantics();
      await open(tester, size: const Size(520, 1900));
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      store.setHomeLayout(HomeLayout.standard.toMenu(water));
      await tester.pumpAndSettle();
      Future<void> check() async {
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      }

      await tester.tap(menu);
      await tester.pumpAndSettle();
      await check();
      await tester.tap(find.text('Arrange Home'));
      await tester.pumpAndSettle();
      await check();
      semantics.dispose();
    });
  }
}
