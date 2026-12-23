import 'package:flutter_test/flutter_test.dart';
import 'package:formio_flutter_example/main.dart';

void main() {
  testWidgets('FormioShowcaseApp boots in Arabic RTL and switches to English', (
    tester,
  ) async {
    await tester.pumpWidget(const FormioShowcaseApp());
    await tester.pumpAndSettle();

    expect(find.text('استوديو formio_flutter'), findsOneWidget);

    await tester.tap(find.text('AR'));
    await tester.pumpAndSettle();

    expect(find.text('formio_flutter Studio'), findsOneWidget);
  });
}
