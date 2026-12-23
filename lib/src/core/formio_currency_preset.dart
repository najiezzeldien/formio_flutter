import 'package:flutter/foundation.dart';

import 'formio_decimal.dart';
import 'formio_rounding_mode.dart';

/// Immutable currency formatting and rounding rules for monetary Form.io fields.
@immutable
class FormioCurrencyPreset {
  /// Creates a currency preset with explicit [code], [symbol], [decimalDigits],
  /// and [roundingMode].
  const FormioCurrencyPreset({
    required this.code,
    required this.symbol,
    required this.decimalDigits,
    this.roundingMode = FormioRoundingMode.awayFromZero,
    this.symbolAsSuffix = false,
  }) : assert(decimalDigits >= 0 && decimalDigits <= 8);

  /// Saudi Riyal (`SAR`): 2 decimal places rounded away from zero (ZATCA rule).
  static const FormioCurrencyPreset sar = FormioCurrencyPreset(
    code: 'SAR',
    symbol: 'SAR',
    decimalDigits: 2,
    roundingMode: FormioRoundingMode.awayFromZero,
    symbolAsSuffix: true,
  );

  /// Libyan Dinar (`LYD`): 3 decimal places with downward truncation.
  static const FormioCurrencyPreset lyd = FormioCurrencyPreset(
    code: 'LYD',
    symbol: 'LYD',
    decimalDigits: 3,
    roundingMode: FormioRoundingMode.downwardTruncation,
    symbolAsSuffix: true,
  );

  /// United States Dollar (`USD`): 2 decimal places rounded away from zero.
  static const FormioCurrencyPreset usd = FormioCurrencyPreset(
    code: 'USD',
    symbol: r'$',
    decimalDigits: 2,
    roundingMode: FormioRoundingMode.awayFromZero,
  );

  /// Euro (`EUR`): 2 decimal places rounded away from zero.
  static const FormioCurrencyPreset eur = FormioCurrencyPreset(
    code: 'EUR',
    symbol: '€',
    decimalDigits: 2,
    roundingMode: FormioRoundingMode.awayFromZero,
  );

  /// ISO 4217 3-letter currency code (such as `SAR`, `LYD`, or `USD`).
  final String code;

  /// Display symbol or short label rendered next to the amount.
  final String symbol;

  /// Number of fractional digits preserved for minor units.
  final int decimalDigits;

  /// Rounding discipline applied when quantizing values to [decimalDigits].
  final FormioRoundingMode roundingMode;

  /// Whether [symbol] appears after the numeric value instead of before it.
  final bool symbolAsSuffix;

  /// Resolves a preset from an ISO 4217 [currencyCode], falling back to 2
  /// decimals with [FormioRoundingMode.awayFromZero] when unknown.
  factory FormioCurrencyPreset.fromCode(
    String? currencyCode, {
    int? overrideDecimalDigits,
  }) {
    final normalized = (currencyCode ?? 'SAR').trim().toUpperCase();
    final base = switch (normalized) {
      'SAR' => sar,
      'LYD' => lyd,
      'USD' => usd,
      'EUR' => eur,
      _ => FormioCurrencyPreset(
          code: normalized.isEmpty ? 'SAR' : normalized,
          symbol: normalized.isEmpty ? 'SAR' : normalized,
          decimalDigits: 2,
        ),
    };
    if (overrideDecimalDigits == null ||
        overrideDecimalDigits == base.decimalDigits) {
      return base;
    }
    return FormioCurrencyPreset(
      code: base.code,
      symbol: base.symbol,
      decimalDigits: overrideDecimalDigits.clamp(0, 8),
      roundingMode: base.roundingMode,
      symbolAsSuffix: base.symbolAsSuffix,
    );
  }

  /// Formats [amount] using Western numerals (`0123456789`) and this preset's
  /// [decimalDigits], [roundingMode], and [symbol].
  String format(FormioDecimal amount, {bool includeSymbol = true}) {
    final formatted = amount.format(
      decimalDigits: decimalDigits,
      roundingMode: roundingMode,
      thousandSeparator: ',',
    );
    if (!includeSymbol || symbol.isEmpty) {
      return formatted;
    }
    return symbolAsSuffix ? '$formatted $symbol' : '$symbol$formatted';
  }
}
