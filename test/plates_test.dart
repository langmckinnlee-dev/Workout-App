import 'package:flutter_application_1/models/plates.dart';
import 'package:flutter_application_1/theme.dart';
import 'package:flutter_application_1/widgets/plates_sheet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('finds the plates for each side', () {
    expect(platesFor(225, 45).perSide, [45, 45]);
    expect(platesFor(185, 45).perSide, [45, 25]);
    expect(platesFor(45, 45).perSide, isEmpty);
    final odd = platesFor(137, 45);
    expect(odd.perSide, [45]);
    expect(odd.loaded, 135);
  });

  test('warm-ups get heavier and stay below the real weight', () {
    expect(warmUpSets(225, 45), [
      (weight: 45.0, reps: 10),
      (weight: 110.0, reps: 5),
      (weight: 155.0, reps: 3),
      (weight: 190.0, reps: 2),
    ]);
    expect(warmUpSets(45, 45), isEmpty);
    expect(warmUpSets(65, 45).last.weight, lessThan(65));
  });

  testWidgets('the sheet follows the weight and the bar', (tester) async {
    tester.view.physicalSize = const Size(520, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      theme: buildAppTheme(),
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
              onPressed: () => showPlatesSheet(context, weight: 135),
              child: const Text('open')),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('Each side: 45'), findsOneWidget);
    await tester.tap(find.byTooltip('5 lb more'));
    await tester.pump();
    expect(find.text('Each side: 45 + 2.5'), findsOneWidget);
    await tester.tap(find.text('35 lb bar'));
    await tester.pump();
    expect(find.text('Each side: 45 + 5 + 2.5'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '10');
    await tester.pump();
    expect(find.textContaining('Enter at least 35 lb'), findsOneWidget);
  });
}
