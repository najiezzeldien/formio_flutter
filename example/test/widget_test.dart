import 'package:flutter_test/flutter_test.dart';
import 'package:formio_kit/formio_kit.dart';
import 'package:formio_kit_example/main.dart';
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

    expect(find.text('formio_kit Studio'), findsOneWidget);

    await tester.tap(find.text('EN'));
    await tester.pumpAndSettle();

    expect(find.text('استوديو formio_kit'), findsOneWidget);
  });

  testWidgets('Enterprise form computes exact SAR totals, toggles read-only '
      'preview, and keeps input across language switches', (tester) async {
    await bootStudio(tester);

    expect(find.text('3751.50'), findsOneWidget);
    expect(find.text('562.73'), findsOneWidget);
    expect(find.text('4314.23'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextField, 'Enter full name'),
      'Sara Alharbi',
    );
    await tester.pump(const Duration(seconds: 1));
    expect(find.byIcon(Icons.cloud_done_outlined), findsOneWidget);

    await tester.tap(find.text('EN'));
    await tester.pumpAndSettle();

    expect(find.text('الاسم الكامل'), findsOneWidget);
    expect(find.text('Sara Alharbi'), findsOneWidget);

    // Switch back to English, exercise API controls (decimal cycling + 422),
    // and toggle Read-only preview mode.
    await tester.tap(find.text('AR'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Decimals: String'));
    await tester.pumpAndSettle();
    expect(find.text('Decimals: Numbers Only'), findsOneWidget);

    await tester.tap(find.text('Payload: data'));
    await tester.pumpAndSettle();
    expect(find.text('Payload: Form.io Envelope'), findsOneWidget);

    await tester.tap(find.text('PATCH: includeNulls'));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'I confirm internal procurement policy (persistent: client-only)',
      ),
      findsOneWidget,
    );

    await tester.tap(find.text('Simulate HTTP 422'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Server 422: Work email is already registered to another cost center.',
      ),
      findsOneWidget,
    );

    await tester.tap(find.text('Read-only preview'));
    await tester.pumpAndSettle();
    expect(find.text('Signed_Vendor_Quotation_2026.pdf'), findsOneWidget);
  });

  testWidgets('every studio tab renders its showcase and theme toggles', (
    tester,
  ) async {
    await bootStudio(tester);

    await tester.tap(find.text('Wizard'));
    await tester.pumpAndSettle();
    expect(find.text('Step 1 of 3'), findsOneWidget);

    await tester.tap(find.text('Custom UI'));
    await tester.pumpAndSettle();
    expect(find.text('5 / 5'), findsOneWidget);
    expect(find.byType(SegmentedButton<String>), findsOneWidget);

    // Exercise live presentation toggles (select, grid, file, gradient preset).
    await tester.tap(find.text('Anchored select'));
    await tester.pumpAndSettle();
    expect(find.text('Bottom-sheet select'), findsOneWidget);

    await tester.tap(find.text('Dropzone file'));
    await tester.pumpAndSettle();
    expect(find.text('Button file'), findsOneWidget);

    await tester.tap(find.text('M3 Default'));
    await tester.pumpAndSettle();
    expect(find.text('Gradient Enterprise'), findsOneWidget);

    await tester.tap(find.text('Viewer & JSON'));
    await tester.pumpAndSettle();
    expect(find.text('procurement@example.com'), findsOneWidget);
    expect(find.textContaining('gmail'), findsNothing);
    expect(find.text('Corporate Entity'), findsOneWidget);
    expect(find.text('Engineering & Architecture'), findsOneWidget);
    expect(find.text('Mobile & Flutter Guild'), findsOneWidget);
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
