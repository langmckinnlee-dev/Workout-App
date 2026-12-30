import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_application_1/data/app_store.dart';
import 'package:flutter_application_1/data/friends_store.dart';
import 'package:flutter_application_1/models/badges.dart';
import 'package:flutter_application_1/screens/calendar_page.dart';
import 'package:flutter_application_1/screens/challenges_page.dart';
import 'package:flutter_application_1/screens/home_shell.dart';
import 'package:flutter_application_1/screens/stats_page.dart';
import 'package:flutter_application_1/screens/workout_page.dart';
import 'package:flutter_application_1/theme.dart';
import 'package:flutter_application_1/widgets/badges_panel.dart';
import 'package:flutter_application_1/widgets/body_map.dart';
import 'package:flutter_application_1/widgets/body_parts.dart';
import 'package:flutter_application_1/widgets/body_shapes.dart';
import 'package:flutter_application_1/widgets/loading_view.dart';
import 'package:flutter_application_1/widgets/trophy.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// What keeps scrolling and changing tabs smooth.
void main() {
  testWidgets('there is a picture of every trophy', (tester) async {
    for (final MapEntry(key: name, value: size) in kTrophyPictures.entries) {
      final picture = await tester.runAsync(() async =>
          decodeImageFromList(Uint8List.sublistView(await rootBundle.load(name))));
      expect(picture!.height, size);
      expect(picture.width, size * (TrophyColor.values.length + 1));
    }
  });

  testWidgets('there is a sharp picture of every trophy and medal',
      (tester) async {
    Future<Size> sizeOf(String name) async {
      final picture = await tester.runAsync(() async =>
          decodeImageFromList(Uint8List.sublistView(await rootBundle.load(name))));
      return Size(picture!.width.toDouble(), picture.height.toDouble());
    }

    for (final color in [null, ...TrophyColor.values]) {
      expect(await sizeOf(bigCup(color)), Size.square(kBigCupSize.toDouble()));
    }
    expect(
        await sizeOf(kMedals),
        Size(kMedalSize.toDouble() * TrophyColor.values.length,
            kMedalSize.toDouble()));
  });

  testWidgets('every muscle is in the picture of the body', (tester) async {
    final picture = await tester.runAsync(() async => decodeImageFromList(
        Uint8List.sublistView(await rootBundle.load(kBodyPicture))));
    final size = Offset.zero &
        Size(picture!.width.toDouble(), picture.height.toDouble());
    for (final front in [true, false]) {
      final parts = front ? kFrontParts : kBackParts;
      final muscles = BodyShapes.of(front: front).muscles.keys.toSet();
      for (final glow in [true, false]) {
        expect({for (final p in parts) if (p.$8 == glow && p.$1 != null) p.$1},
            muscles);
      }
      for (final (_, left, top, width, height, _, _, _) in parts) {
        final part = Rect.fromLTWH(left, top, width, height);
        expect(size.expandToInclude(part), size);
      }
    }
  });

  testWidgets('everything is shown once behind the loading screen',
      (tester) async {
    FriendsStore.instance.show();
    AppStore.instance.loadDays({});
    await tester.pumpWidget(MaterialApp(
        theme: buildAppTheme(), home: const HomeShell(prepare: true)));
    Finder page(Type type) => find.byType(type, skipOffstage: false);
    final list = find
        .descendant(of: find.byType(StatsPage), matching: find.byType(Scrollable))
        .first;
    double scrolled() =>
        tester.state<ScrollableState>(list).position.pixels;

    // Covered from the start. Pictures that don't load only hold it up shortly.
    expect(find.byType(LoadingView), findsOne);
    await tester.pump(const Duration(seconds: 3));

    var furthest = 0.0;
    for (var i = 0;
        i < 40 && find.byType(LoadingView).evaluate().isNotEmpty;
        i++) {
      furthest = math.max(furthest, scrolled());
      await tester.pump(const Duration(milliseconds: 16));
    }
    final end =
        tester.state<ScrollableState>(list).position.maxScrollExtent;
    expect(end, greaterThan(0));
    expect(furthest, end);

    // Then it's back at the top, and the other tabs stay, out of sight.
    expect(find.byType(LoadingView), findsNothing);
    expect(scrolled(), 0);
    await tester.pumpAndSettle();
    for (final type in [CalendarPage, WorkoutPage, ChallengesPage]) {
      expect(page(type), findsOne);
      expect(find.byType(type).hitTestable(), findsNothing);
    }
    expect(tester.binding.hasScheduledFrame, isFalse);

    // Only once.
    AppStore.instance.loadDays({});
    await tester.pump();
    expect(find.byType(LoadingView), findsNothing);
  });

  testWidgets("news from friends doesn't draw the trophies again",
      (tester) async {
    FriendsStore.instance.show();
    AppStore.instance.loadDays({});
    await tester.pumpWidget(
        MaterialApp(theme: buildAppTheme(), home: const HomeShell()));
    Widget trophies() =>
        tester.widget(find.byType(BadgesPanel, skipOffstage: false));
    final before = trophies();
    FriendsStore.instance.show();
    await tester.pump();
    expect(trophies(), same(before));
    AppStore.instance.loadDays({});
    await tester.pump();
    expect(trophies(), isNot(same(before)));
  });
}
