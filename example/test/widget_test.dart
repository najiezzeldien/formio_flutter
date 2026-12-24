import 'package:flutter_test/flutter_test.dart';
import 'package:formio_flutter/formio_flutter.dart';
import 'package:formio_flutter_example/main.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Future<void> bootStudio(WidgetTester tester) async {
    tester.view
      ..physicalSize = const Size(1000, 6000)
      ..devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const FormioShowcaseApp());
    await tester.pumpAndSettle();
  }

  testWidgets('FormioShowcaseApp boots in English LTR and switches to Arabic', (
    tester,
  ) async {
    await bootStudio(tester);

    expect(find.text('formio_flutter Studio'), findsOneWidget);

    await tester.tap(find.text('EN'));
    await tester.pumpAndSettle();

    expect(find.text('استوديو formio_flutter'), findsOneWidget);
  });

  testWidgets('Enterprise form computes exact SAR totals and keeps input '
      'across language switches', (tester) async {
    await bootStudio(tester);

    expect(find.text('3751.50'), findsOneWidget);
    expect(find.text('562.73'), findsOneWidget);
    expect(find.text('4314.23'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextField, 'Enter full name'),
      'Naji Ezzeldien',
    );
    await tester.pump(const Duration(seconds: 1));
    expect(find.byIcon(Icons.cloud_done_outlined), findsOneWidget);

    await tester.tap(find.text('EN'));
    await tester.pumpAndSettle();

    expect(find.text('الاسم الكامل'), findsOneWidget);
    expect(find.text('Naji Ezzeldien'), findsOneWidget);
  });

  testWidgets('every studio tab renders its showcase', (tester) async {
    await bootStudio(tester);

    await tester.tap(find.text('Wizard'));
    await tester.pumpAndSettle();
    expect(find.text('Step 1 of 3'), findsOneWidget);

    await tester.tap(find.text('Custom UI'));
    await tester.pumpAndSettle();
    expect(find.text('5 / 5'), findsOneWidget);
    expect(find.byType(SegmentedButton<String>), findsOneWidget);

    await tester.tap(find.text('Viewer & JSON'));
    await tester.pumpAndSettle();
    expect(find.text('procurement@example.com'), findsOneWidget);
    expect(find.textContaining('gmail'), findsNothing);
    expect(find.text('Corporate Entity'), findsOneWidget);
    expect(find.text('Engineering & Architecture'), findsOneWidget);
    expect(find.text('4,314.23 SAR'), findsOneWidget);
    expect(
      find.textContaining('Four Thousand Three Hundred Fourteen Saudi Riyals'),
      findsOneWidget,
    );

    await tester.tap(find.text('Raw data'));
    await tester.pumpAndSettle();
    expect(find.text('Work Email'), findsOneWidget);
    expect(find.byType(FormioSubmissionViewer), findsOneWidget);
  });
}
