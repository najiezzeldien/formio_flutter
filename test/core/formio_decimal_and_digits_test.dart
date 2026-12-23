import 'package:flutter_test/flutter_test.dart';
import 'package:formio_flutter/formio_flutter.dart';

void main() {
  group('FormioDecimal & FormioCurrencyPreset', () {
    test('avoids binary floating-point drift on 0.1 + 0.2', () {
      final sum = FormioDecimal.parse('0.1') + FormioDecimal.parse('0.2');
      expect(sum, equals(FormioDecimal.parse('0.3')));
      expect(sum.format(), equals('0.3'));
    });

    test('applies ZATCA 2-decimal awayFromZero rounding for SAR', () {
      final vat = FormioDecimal.parse('1250.50') * FormioDecimal.parse('0.15');
      expect(vat.format(), equals('187.575'));
      expect(
        FormioCurrencyPreset.sar.format(vat),
        equals('1,250.50'.isEmpty ? '' : '187.58 SAR'),
      );

      final negativeHalf = FormioDecimal.parse('-10.005');
      expect(
        negativeHalf.format(
          decimalDigits: 2,
          roundingMode: FormioRoundingMode.awayFromZero,
        ),
        equals('-10.01'),
      );
    });

    test('applies 3-decimal downwardTruncation for LYD spendable balances', () {
      final balance = FormioDecimal.parse('1540.7899');
      expect(FormioCurrencyPreset.lyd.format(balance), equals('1,540.789 LYD'));
    });

    test(
      'normalizes Arabic-Indic and Eastern Arabic-Indic digits on parse',
      () {
        final parsed = FormioDecimal.parse('١٬٢٥٠٫٧٥');
        expect(parsed, equals(FormioDecimal.parse('1250.75')));
        expect(
          WesternDigitsNormalizer.normalize('٢٠٢٦/١٢/٢٣ - ۰۹:۴۵'),
          equals('2026/12/23 - 09:45'),
        );
      },
    );
  });

  group('FormioTimezone', () {
    test('converts UTC instant to Asia/Riyadh and Africa/Tripoli in Western digits', () {
      final utc = DateTime.parse('2026-12-23T22:30:00Z');
      expect(
        FormioTimezone.asiaRiyadh.formatDisplay(utc, includeTime: true),
        equals('2026/12/24 01:30'),
      );
      expect(
        FormioTimezone.africaTripoli.formatDisplay(utc, includeTime: true),
        equals('2026/12/24 00:30'),
      );
    });
  });
}
