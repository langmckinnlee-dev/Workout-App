import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_application_1/data/app_store.dart';
import 'package:flutter_application_1/legal/legal_text.dart';
import 'package:flutter_application_1/models/workout.dart';
import 'package:flutter_application_1/screens/consent_page.dart';
import 'package:flutter_application_1/screens/login_page.dart';
import 'package:flutter_application_1/screens/settings_page.dart';
import 'package:flutter_application_1/theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Nobody is signed in, so nothing reaches Firebase.
void main() {
  Future<void> open(WidgetTester tester, Widget page) async {
    tester.view.physicalSize = const Size(520, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(theme: buildAppTheme(), home: page));
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  test('the web pages have the same text as the app', () {
    for (final doc in kLegalDocuments) {
      expect(
        File('web/${doc.file}').readAsStringSync().replaceAll('\r\n', '\n'),
        legalHtml(doc),
        reason: 'Run: dart run tool/legal_pages.dart',
      );
    }
  });

  for (final (name, page, button) in [
    ('signing in', const LoginPage(), 'Continue with Google'),
    ('existing users', const ConsentPage(), 'Continue'),
  ]) {
    testWidgets('$name: both boxes have to be ticked', (tester) async {
      await open(tester, page);
      bool enabled() => tester
          .widget<ButtonStyleButton>(find.ancestor(
              of: find.text(button),
              matching: find.bySubtype<FilledButton>()))
          .enabled;
      for (final box
          in tester.widgetList<Checkbox>(find.byType(Checkbox))) {
        expect(box.value, isFalse); // never ticked for them
      }
      expect(enabled(), isFalse);
      await tap(tester, find.text(kAgreeTerms));
      expect(enabled(), isFalse);
      await tap(tester, find.text(kAgreeHealth));
      expect(enabled(), isTrue);
      await tap(tester, find.text(kAgreeTerms));
      expect(enabled(), isFalse);

      await tap(tester, find.text('Privacy Policy'));
      expect(find.text('What is stored'), findsOneWidget);
    });
  }

  testWidgets('deleting the account asks first', (tester) async {
    await open(tester, const SettingsPage(email: 'alex@example.com'));
    await tap(tester, find.text('Delete my account'));
    expect(find.text('Delete your account?'), findsOneWidget);
    await tap(tester, find.text('Cancel'));
    expect(find.textContaining('Deleting your account'), findsNothing);
  });

  testWidgets('all data can be copied', (tester) async {
    final store = AppStore.instance;
    final day = DateTime(2026, 3, 4);
    store.exercisesFor(day).add(Exercise('Bench Press')
      ..sets.add(SetEntry(weight: 135, reps: 10)));
    store.addWater(day, 4);
    addTearDown(() {
      store.exercisesFor(day).clear();
      store.addWater(day, -4);
    });
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        copied = (call.arguments as Map)['text'] as String;
      }
      return null;
    });

    await open(tester, const SettingsPage(email: 'alex@example.com'));
    await tap(tester, find.text('Copy my data'));
    final data = jsonDecode(copied!) as Map;
    expect(data['email'], 'alex@example.com');
    final saved = (data['days'] as Map)['2026-03-04'] as Map;
    expect(saved['water'], 4);
    expect(saved['exercises'][0]['sets'][0]['weight'], 135);
  });
}
