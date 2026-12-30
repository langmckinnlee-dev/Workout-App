import 'package:flutter/gestures.dart';
import 'package:flutter_application_1/theme.dart';
import 'package:flutter_application_1/widgets/card_wheel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Cards on top of each other that roll over one another.
void main() {
  late List<(String, double)> cards;
  late StateSetter change;
  late List<String> tapped;
  double? height;

  Future<void> open(WidgetTester tester, List<(String, double)> all) async {
    cards = [...all];
    tapped = [];
    height = 600;
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      theme: buildAppTheme(),
      home: Scaffold(
        body: StatefulBuilder(builder: (context, setState) {
          change = setState;
          return SizedBox(
            height: height,
            child: CardWheel(
              cards: [
                for (final (name, high) in cards)
                  Container(
                    key: ValueKey(name),
                    constraints: BoxConstraints(minHeight: high),
                    color: kSurface,
                    alignment: Alignment.topCenter,
                    child: TextButton(
                        onPressed: () => tapped.add(name), child: Text(name)),
                  ),
              ],
              footer: const SizedBox(height: 60, child: Text('end')),
            ),
          );
        }),
      ),
    ));
    await tester.pumpAndSettle();
  }

  /// The card that takes taps at the top.
  Future<String?> top(WidgetTester tester) async {
    tapped.clear();
    await tester.tapAt(const Offset(200, 36));
    await tester.pumpAndSettle();
    return tapped.singleOrNull;
  }

  Future<void> flick(WidgetTester tester, double by,
      [double speed = 1500]) async {
    await tester.flingFrom(const Offset(200, 300), Offset(0, by), speed);
    await tester.pumpAndSettle();
  }

  const four = [('A', 200.0), ('B', 200.0), ('C', 200.0), ('D', 200.0)];

  testWidgets('a swipe opens the next card, and the other way goes back',
      (tester) async {
    await open(tester, four);
    expect(await top(tester), 'A');
    await flick(tester, -100);
    expect(await top(tester), 'B');
    await flick(tester, -100);
    expect(await top(tester), 'C');
    await flick(tester, 100);
    expect(await top(tester), 'B');
    // A really fast one rolls past some.
    await flick(tester, -100, 7000);
    expect(await top(tester), 'D');
    await flick(tester, -100);
    expect(await top(tester), 'D');
    await flick(tester, 100, 7000);
    expect(await top(tester), 'A');
  });

  testWidgets('letting go halfway finishes or goes back', (tester) async {
    await open(tester, four);
    for (final (by, card) in [(-150.0, 'A'), (-400.0, 'B')]) {
      final finger = await tester.startGesture(const Offset(200, 500));
      for (var i = 0; i < 10; i++) {
        await finger.moveBy(Offset(0, by / 10));
        await tester.pump(const Duration(milliseconds: 20));
      }
      await tester.pump(const Duration(milliseconds: 300));
      await finger.up();
      await tester.pumpAndSettle();
      expect(await top(tester), card);
    }
  });

  testWidgets('a long card scrolls to its end first', (tester) async {
    await open(tester, [('A', 900), ('B', 200), ('C', 200)]);
    await flick(tester, -100, 3000);
    // At its end: the card is there, but its top isn't.
    expect(await top(tester), isNull);
    await flick(tester, -100, 3000);
    expect(await top(tester), 'B');
    // And back to where it was left.
    await flick(tester, 100);
    expect(await top(tester), isNull);
    await flick(tester, 100, 3000);
    expect(await top(tester), 'A');
  });

  testWidgets('tapping the title of the next card only opens it',
      (tester) async {
    await open(tester, [('A', 900), ('B', 200), ('C', 200)]);
    // It shows from the start, also below a long card.
    await tester.tapAt(const Offset(200, 545));
    await tester.pumpAndSettle();
    expect(tapped, isEmpty);
    expect(await top(tester), 'B');
    await tester.tapAt(const Offset(200, 545));
    await tester.pumpAndSettle();
    expect(await top(tester), 'C');
  });

  testWidgets('the open card stays when others change', (tester) async {
    await open(tester, four);
    await flick(tester, -100);
    await flick(tester, -100);
    expect(await top(tester), 'C');

    // The keyboard opens and closes.
    for (final h in [280.0, 600.0]) {
      change(() => height = h);
      await tester.pumpAndSettle();
      expect(await top(tester), 'C', reason: '$h');
    }
    change(() => cards[0] = ('A', 1500)); // a set was added
    await tester.pumpAndSettle();
    expect(await top(tester), 'C');
    change(() => cards.removeAt(0));
    await tester.pumpAndSettle();
    expect(await top(tester), 'C');

    // Without itself, the next one is open. Then the last one that is left.
    change(() => cards.removeWhere((c) => c.$1 == 'C'));
    await tester.pumpAndSettle();
    expect(await top(tester), 'D');
    change(() => cards.removeWhere((c) => c.$1 == 'D'));
    await tester.pumpAndSettle();
    expect(await top(tester), 'B');
  });

  testWidgets('a new card at the end is opened', (tester) async {
    await open(tester, four);
    change(() => cards.add(('E', 200)));
    await tester.pumpAndSettle();
    expect(await top(tester), 'E');
    expect(find.text('end').hitTestable(), findsOne);
  });

  testWidgets('a mouse wheel rolls whole cards', (tester) async {
    await open(tester, [('A', 700), ('B', 200), ('C', 200)]);
    final mouse = TestPointer(1, PointerDeviceKind.mouse)
      ..hover(const Offset(200, 300));
    Future<void> turn(double by) async {
      await tester.sendEventToBinding(mouse.scroll(Offset(0, by)));
      await tester.pumpAndSettle();
    }

    await turn(1000); // to the end of the long one
    expect(await top(tester), isNull);
    await turn(100);
    expect(await top(tester), 'B');
    await turn(-100);
    await turn(-1000);
    expect(await top(tester), 'A');
  });

  testWidgets('a single card is just a card', (tester) async {
    await open(tester, [('A', 200)]);
    expect(await top(tester), 'A');
    expect(tester.getSize(find.byKey(const ValueKey('A')).first).height, 200);
    change(() => cards.clear());
    await tester.pumpAndSettle();
  });
}
