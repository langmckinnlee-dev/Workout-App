import 'package:flutter/gestures.dart';
import 'package:flutter_application_1/data/set_drafts.dart';
import 'package:flutter_application_1/models/workout.dart';
import 'package:flutter_application_1/widgets/number_box.dart';
import 'package:flutter_application_1/widgets/set_fields.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Typing the numbers of a set on an iPhone.
void main() {
  late List<SetDraft> drafts;
  setUp(() => drafts = [
        for (var i = 0; i < 3; i++)
          SetDraft()
            ..suggest(SetEntry(weight: 100, reps: 8), bodyweight: false),
      ]);

  Future<void> open(WidgetTester tester) => tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => ListView(children: [
              for (final d in drafts)
                SetFields(
                  key: ObjectKey(d),
                  draft: d,
                  bodyweight: false,
                  bothSides: false,
                  onChanged: () => setState(() {}),
                ),
              TextButton(onPressed: () {}, child: const Text('Add')),
              const SizedBox(height: 2000),
            ]),
          ),
        ),
      ));

  Finder box(int i) => find.byType(NumberBox).at(i);
  EditableTextState typing(WidgetTester tester) => tester
      .stateList<EditableTextState>(find.byType(EditableText))
      .singleWhere((e) => e.widget.focusNode.hasFocus);

  /// Types like the keyboard does, into whatever has it.
  Future<void> type(WidgetTester tester, String text) async {
    tester.testTextInput.enterText(text);
    await tester.pump();
  }

  testWidgets('the keyboard stays when going to another box', (tester) async {
    await open(tester);
    await tester.tap(box(0));
    await tester.pump();
    final first = typing(tester);
    expect(first.widget.controller, drafts[0].weight);
    tester.testTextInput.log.clear();

    for (final (i, controller, text) in [
      (1, drafts[0].reps, '12'),
      (2, drafts[1].weight, '102.5'),
      (0, drafts[0].weight, '105'),
      (5, drafts[2].reps, '6'),
    ]) {
      await tester.tap(box(i));
      await tester.pump(const Duration(milliseconds: 500));
      expect(typing(tester), same(first));
      expect(first.widget.controller, controller);
      expect(controller.selection.textInside(controller.text), controller.text);
      await type(tester, text);
    }
    expect([for (final d in drafts) (d.weight.text, d.reps.text)],
        [('105', '12'), ('102.5', '8'), ('100', '6')]);
    expect(
      tester.testTextInput.log.map((call) => call.method),
      isNot(anyOf(contains('TextInput.setClient'), contains('TextInput.hide'),
          contains('TextInput.clearClient'))),
    );

    // The set with the keyboard can go away.
    drafts.removeLast();
    await open(tester);
    await tester.pump();
    expect(tester.testTextInput.isVisible, isFalse);
    await tester.tap(box(3));
    await tester.pump();
    expect(typing(tester).widget.controller, drafts[1].reps);
    expect(tester.takeException(), isNull);
    // With a screen reader, every box is a text box of its own.
  }, semanticsEnabled: false, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  testWidgets('scrolling keeps the keyboard, a tap closes it', (tester) async {
    await open(tester);
    await tester.tap(box(0));
    await tester.pump();
    await tester.drag(find.text('Add'), const Offset(0, -60),
        kind: PointerDeviceKind.touch);
    await tester.pump(const Duration(seconds: 1));
    expect(tester.testTextInput.isVisible, isTrue);

    await tester.tap(find.text('Add'));
    await tester.pump();
    expect(tester.testTextInput.isVisible, isFalse);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  testWidgets('typing replaces the number that was there', (tester) async {
    await open(tester);
    await tester.tap(box(0));
    await tester.pump();
    await type(tester, '140');

    // Also after typing the weight.
    final reps = drafts[0].reps;
    await tester.tap(box(1));
    await tester.pump(const Duration(milliseconds: 500));
    expect(reps.selection, const TextSelection(baseOffset: 0, extentOffset: 1));
    await type(tester, '12');

    // The next tap is to change a part of it.
    await tester.tap(box(1));
    await tester.pump();
    expect(reps.selection.isCollapsed, isTrue);
  });

  testWidgets('reps are whole numbers', (tester) async {
    await open(tester);
    await tester.enterText(box(1), '8.5');
    expect(drafts[0].reps.text, '85');
    await tester.enterText(box(0), '102.5');
    expect(drafts[0].weight.text, '102.5');
  });
}
