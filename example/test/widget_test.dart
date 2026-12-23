import 'package:flutter_test/flutter_test.dart';
import 'package:formio_flutter_example/main.dart';

void main() {
  testWidgets('FormioShowcaseApp boots in English LTR and switches to Arabic', (
    tester,
  ) async {
    await tester.pumpWidget(const FormioShowcaseApp());
    await tester.pumpAndSettle();

    expect(find.text('formio_flutter Studio'), findsOneWidget);

    await tester.tap(find.text('EN'));
    await tester.pumpAndSettle();

    expect(find.text('استوديو formio_flutter'), findsOneWidget);
  });
}
