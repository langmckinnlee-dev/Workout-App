import 'package:flutter/services.dart';
import 'package:flutter_application_1/data/app_store.dart';
import 'package:flutter_application_1/data/friends_store.dart';
import 'package:flutter_application_1/models/badges.dart';
import 'package:flutter_application_1/screens/calendar_page.dart';
import 'package:flutter_application_1/screens/challenges_page.dart';
import 'package:flutter_application_1/screens/home_shell.dart';
import 'package:flutter_application_1/screens/workout_page.dart';
import 'package:flutter_application_1/theme.dart';
import 'package:flutter_application_1/widgets/baked_paint.dart';
import 'package:flutter_application_1/widgets/trophy.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// What keeps scrolling and changing tabs smooth.
void main() {
  testWidgets('a detailed drawing is only drawn when it is a new one',
      (tester) async {
    _Dot.drawn = 0;
    Future<void> show(List<Color> colors, {double size = 20}) =>
        tester.pumpWidget(MaterialApp(
          home: Column(children: [
            for (final color in colors)
              BakedPaint(
                painter: _Dot(color),
                child: SizedBox.square(dimension: size),
              ),
          ]),
        ));

    await show([Colors.red, Colors.red]);
    expect(_Dot.drawn, 1);
    await show([Colors.red, Colors.blue]);
    expect(_Dot.drawn, 2);
    await show([Colors.blue, Colors.red]);
    expect(_Dot.drawn, 2);
    // It has to stay sharp.
    await show([Colors.red], size: 40);
    expect(_Dot.drawn, 3);

    // Big ones don't pile up.
    tester.view.physicalSize = const Size(3000, 3000);
    addTearDown(tester.view.reset);
    await show([Colors.red], size: 900);
    await show([Colors.blue], size: 900);
    expect(_Dot.drawn, 5);
    await show([Colors.red], size: 900);
    expect(_Dot.drawn, 6);
    expect(tester.takeException(), isNull);
  });

  testWidgets('drawings further down can be made ahead of time',
      (tester) async {
    _Dot.drawn = 0;
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    await tester.pumpWidget(MaterialApp(
      home: ListView(
        controller: scroll,
        scrollCacheExtent: const ScrollCacheExtent.pixels(5000),
        children: const [
          SizedBox(height: 2000),
          BakedPaint(painter: _Dot(Colors.green), child: SizedBox(height: 50)),
        ],
      ),
    ));
    expect(_Dot.drawn, 0);
    expect(BakedPaint.prepare(), isTrue);
    expect(_Dot.drawn, 1);
    expect(BakedPaint.prepare(), isFalse);

    scroll.jumpTo(1500);
    await tester.pump();
    expect(find.byType(BakedPaint).hitTestable(), findsOne);
    expect(_Dot.drawn, 1);
  });

  testWidgets('there is a picture of every trophy', (tester) async {
    for (final MapEntry(key: name, value: size) in kTrophyPictures.entries) {
      final picture = await tester.runAsync(() async =>
          decodeImageFromList(Uint8List.sublistView(await rootBundle.load(name))));
      expect(picture!.height, size);
      expect(picture.width, size * (TrophyColor.values.length + 1));
    }
  });

  testWidgets('the other tabs are made in a quiet moment', (tester) async {
    FriendsStore.instance.show();
    AppStore.instance.loadDays({});
    await tester.pumpWidget(
        MaterialApp(theme: buildAppTheme(), home: const HomeShell()));
    Finder page(Type type) => find.byType(type, skipOffstage: false);
    // Slow enough for two steps in a frame. None may be skipped.
    Future<void> wait() async {
      await tester.pump(const Duration(milliseconds: 110));
      await tester.pump();
    }

    // How many drawings fit in between depends on how fast the computer is.
    Future<void> waitFor(Type type) async {
      for (var i = 0; i < 40 && page(type).evaluate().isEmpty; i++) {
        await wait();
      }
      expect(page(type), findsOne);
    }

    // Not while someone is scrolling.
    final finger = await tester.startGesture(const Offset(200, 300));
    await tester.pump(const Duration(seconds: 2));
    await tester.pump();
    expect(page(CalendarPage), findsNothing);

    // One at a time.
    await finger.up();
    await waitFor(CalendarPage);
    expect(page(WorkoutPage), findsNothing);
    await waitFor(WorkoutPage);
    expect(page(ChallengesPage), findsNothing);
    await waitFor(ChallengesPage);

    // They stay, out of sight.
    for (var i = 0; i < 40; i++) {
      await wait();
    }
    expect(page(CalendarPage), findsOne);
    expect(page(ChallengesPage), findsOne);
    expect(find.byType(CalendarPage).hitTestable(), findsNothing);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });
}

class _Dot extends CustomPainter {
  const _Dot(this.color);

  static int drawn = 0;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    drawn++;
    canvas.drawCircle(
        size.center(Offset.zero), size.width / 2, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_Dot old) => old != this;

  @override
  bool operator ==(Object other) => other is _Dot && other.color == color;

  @override
  int get hashCode => color.hashCode;
}
