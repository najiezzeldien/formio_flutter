import 'package:flutter/foundation.dart';

import 'formio_rounding_mode.dart';
import 'western_digits_normalizer.dart';

/// Exact base-10 arbitrary-precision decimal backed by [BigInt].
///
/// Prevents IEEE-754 binary floating-point rounding errors (such as
/// `0.1 + 0.2 != 0.3`) in monetary, tax, and calculated Form.io components.
@immutable
class FormioDecimal implements Comparable<FormioDecimal> {
  const FormioDecimal._(this._unscaled, this._scale);

  /// Creates an exact decimal from an integer [value].
  factory FormioDecimal.fromInt(int value) =>
      FormioDecimal._(BigInt.from(value), 0);

  /// Creates a decimal from [unscaled] minor units and a non-negative [scale].
  factory FormioDecimal.fromMinorUnits(BigInt unscaled, {int scale = 2}) {
    if (scale < 0) {
      throw ArgumentError.value(scale, 'scale', 'Scale must be non-negative.');
    }
    return FormioDecimal._(unscaled, scale)._trimTrailingZeros();
  }

  /// Zero (`0`).
  static final FormioDecimal zero = FormioDecimal._(BigInt.zero, 0);

  /// One (`1`).
  static final FormioDecimal one = FormioDecimal._(BigInt.one, 0);

  final BigInt _unscaled;
  final int _scale;

  /// Unscaled integer representation (`value == unscaled * 10^(-scale)`).
  BigInt get unscaled => _unscaled;

  /// Number of digits to the right of the decimal point.
  int get scale => _scale;

  /// Whether this decimal equals zero.
  bool get isZero => _unscaled == BigInt.zero;

  /// Whether this decimal is strictly less than zero.
  bool get isNegative => _unscaled.isNegative;

  /// Largest magnitude exactly representable as an `int` on every platform
  /// (web compiles `int` to IEEE-754 doubles, so integers above `2^53` lose
  /// precision silently there).
  static const int _maxSafeIntegerBits = 53;

  /// Returns this value as an `int` when it is integral and exactly
  /// representable on all platforms (including web/WASM), otherwise `null`.
  int? toSafeInt() {
    if (_scale != 0 || _unscaled.bitLength > _maxSafeIntegerBits) return null;
    return _unscaled.toInt();
  }

  /// Returns a JSON-friendly value: a platform-safe `int` for integral values,
  /// or an exact base-10 `String` otherwise (never a lossy `double`).
  Object toJsonValue() => toSafeInt() ?? format();

  /// Returns a JSON numeric value (`int` for 53-bit safe integers, `double` for
  /// finite fractional values), falling back to an exact base-10 `String` only
  /// when an integer exceeds the 53-bit Web/WASM safe integer range or a
  /// fractional magnitude overflows IEEE-754 `double`.
  Object toJsonNumber() {
    final safeInt = toSafeInt();
    if (safeInt != null) return safeInt;
    final formatted = format();
    if (_scale == 0) return formatted;
    final asDouble = double.tryParse(formatted);
    if (asDouble != null && asDouble.isFinite) {
      return asDouble;
    }
    return formatted;
  }

  /// Parses [input] into an exact [FormioDecimal].
  ///
  /// Automatically normalizes Arabic-Indic (`٠-٩`) and Eastern Arabic-Indic
  /// (`۰-۹`) digits and strips grouping commas.
  ///
  /// Throws a [FormatException] if [input] is not a valid base-10 number.
  static FormioDecimal parse(String input) {
    final parsed = tryParse(input);
    if (parsed == null) {
      throw FormatException('Invalid decimal literal', input);
    }
    return parsed;
  }

  /// Attempts to parse [input] (a [String], [int], [BigInt], [FormioDecimal],
  /// or [num]) into a [FormioDecimal], returning `null` if conversion fails.
  static FormioDecimal? tryParse(Object? input) {
    if (input == null) return null;
    if (input is FormioDecimal) return input;
    if (input is int) return FormioDecimal.fromInt(input);
    if (input is BigInt) return FormioDecimal._(input, 0);
    if (input is double) {
      if (input.isNaN || input.isInfinite) return null;
      return tryParse(input.toString());
    }

    final normalized = WesternDigitsNormalizer.normalize(input.toString())
        .replaceAll(',', '')
        .replaceAll('\u066C', '')
        .replaceAll('\u066B', '.')
        .trim();
    if (normalized.isEmpty) return null;

    var text = normalized;
    var exponentOffset = 0;
    final expIndex = text.toLowerCase().indexOf('e');
    if (expIndex != -1) {
      final expPart = int.tryParse(text.substring(expIndex + 1));
      if (expPart == null || expPart.abs() > _maxExponentMagnitude) {
        return null;
      }
      exponentOffset = expPart;
      text = text.substring(0, expIndex);
    }

    var negative = false;
    if (text.startsWith('-')) {
      negative = true;
      text = text.substring(1);
    } else if (text.startsWith('+')) {
      text = text.substring(1);
    }
    if (text.isEmpty) return null;

    final parts = text.split('.');
    if (parts.length > 2) return null;

    final intPart = parts[0].isEmpty ? '0' : parts[0];
    final fracPart = parts.length == 2 ? parts[1] : '';
    if (!_digitsOnlyRegex.hasMatch(intPart) ||
        (fracPart.isNotEmpty && !_digitsOnlyRegex.hasMatch(fracPart))) {
      return null;
    }

    final combinedDigits = '$intPart$fracPart';
    var rawBigInt = BigInt.tryParse(combinedDigits);
    if (rawBigInt == null) return null;
    if (negative && rawBigInt != BigInt.zero) {
      rawBigInt = -rawBigInt;
    }

    var effectiveScale = fracPart.length - exponentOffset;
    if (effectiveScale < 0) {
      rawBigInt *= _pow10(-effectiveScale);
      effectiveScale = 0;
    }

    return FormioDecimal._(rawBigInt, effectiveScale)._trimTrailingZeros();
  }

  static final RegExp _digitsOnlyRegex = RegExp(r'^\d+$');

  /// Upper bound for scientific-notation exponents (`1e999999999` would
  /// otherwise allocate a gigantic [BigInt] and freeze the UI isolate).
  static const int _maxExponentMagnitude = 400;

  static BigInt _pow10(int exponent) => BigInt.from(10).pow(exponent);

  FormioDecimal _trimTrailingZeros() {
    if (_unscaled == BigInt.zero) {
      return zero;
    }
    var currentUnscaled = _unscaled;
    var currentScale = _scale;
    final ten = BigInt.from(10);
    while (currentScale > 0 && currentUnscaled % ten == BigInt.zero) {
      currentUnscaled ~/= ten;
      currentScale--;
    }
    return FormioDecimal._(currentUnscaled, currentScale);
  }

  /// Adds [other] to this decimal.
  FormioDecimal operator +(FormioDecimal other) {
    final targetScale = _scale > other._scale ? _scale : other._scale;
    final left = _upscale(targetScale);
    final right = other._upscale(targetScale);
    return FormioDecimal._(left + right, targetScale)._trimTrailingZeros();
  }

  /// Subtracts [other] from this decimal.
  FormioDecimal operator -(FormioDecimal other) {
    final targetScale = _scale > other._scale ? _scale : other._scale;
    final left = _upscale(targetScale);
    final right = other._upscale(targetScale);
    return FormioDecimal._(left - right, targetScale)._trimTrailingZeros();
  }

  /// Negates this decimal.
  FormioDecimal operator -() =>
      isZero ? zero : FormioDecimal._(-_unscaled, _scale);

  /// Multiplies this decimal by [other].
  FormioDecimal operator *(FormioDecimal other) => FormioDecimal._(
    _unscaled * other._unscaled,
    _scale + other._scale,
  )._trimTrailingZeros();

  /// Divides this decimal by [other] quantized to [scale] fractional digits
  /// using [roundingMode].
  ///
  /// Throws an [UnsupportedError] when [other] is zero.
  FormioDecimal divide(
    FormioDecimal other, {
    int scale = 6,
    FormioRoundingMode roundingMode = FormioRoundingMode.awayFromZero,
  }) {
    if (other.isZero) {
      throw UnsupportedError('Division by zero in FormioDecimal.divide.');
    }
    if (scale < 0) {
      throw ArgumentError.value(scale, 'scale', 'Scale must be non-negative.');
    }
    final shift = scale + other._scale - _scale;
    final numerator = shift >= 0 ? _unscaled * _pow10(shift) : _unscaled;
    final denominator = shift >= 0
        ? other._unscaled
        : other._unscaled * _pow10(-shift);

    final quotient = _divideRounded(numerator, denominator, roundingMode);
    return FormioDecimal._(quotient, scale)._trimTrailingZeros();
  }

  /// Quantizes this decimal to [decimalDigits] fractional places using
  /// [roundingMode].
  FormioDecimal round({
    int decimalDigits = 2,
    FormioRoundingMode roundingMode = FormioRoundingMode.awayFromZero,
  }) {
    if (decimalDigits < 0) {
      throw ArgumentError.value(
        decimalDigits,
        'decimalDigits',
        'decimalDigits must be non-negative.',
      );
    }
    if (_scale <= decimalDigits) {
      return this;
    }
    final divisor = _pow10(_scale - decimalDigits);
    final roundedUnscaled = _divideRounded(_unscaled, divisor, roundingMode);
    return FormioDecimal._(roundedUnscaled, decimalDigits)._trimTrailingZeros();
  }

  static BigInt _divideRounded(
    BigInt numerator,
    BigInt denominator,
    FormioRoundingMode mode,
  ) {
    final negativeResult = numerator.isNegative != denominator.isNegative;
    final absNum = numerator.abs();
    final absDen = denominator.abs();
    var quotient = absNum ~/ absDen;
    final remainder = absNum % absDen;

    if (remainder != BigInt.zero) {
      final doubledRemainder = remainder * BigInt.two;
      final comparison = doubledRemainder.compareTo(absDen);
      final shouldIncrement = switch (mode) {
        FormioRoundingMode.downwardTruncation => false,
        FormioRoundingMode.awayFromZero => comparison >= 0,
        FormioRoundingMode.halfEven =>
          comparison > 0 || (comparison == 0 && quotient.isOdd),
      };
      if (shouldIncrement) {
        quotient += BigInt.one;
      }
    }

    return negativeResult && quotient != BigInt.zero ? -quotient : quotient;
  }

  /// Formats this decimal using standard Western digits (`0123456789`).
  ///
  /// When [decimalDigits] is specified, pads or rounds to that exact precision
  /// using [roundingMode]. When [thousandSeparator] is non-empty, groups the
  /// integer portion in triplets.
  String format({
    int? decimalDigits,
    FormioRoundingMode roundingMode = FormioRoundingMode.awayFromZero,
    String thousandSeparator = '',
  }) {
    final targetScale = decimalDigits ?? _scale;
    final quantized = decimalDigits != null
        ? round(decimalDigits: decimalDigits, roundingMode: roundingMode)
        : this;
    final scaledBigInt = quantized._upscale(targetScale);
    final isNeg = scaledBigInt.isNegative;
    final digits = scaledBigInt.abs().toString().padLeft(targetScale + 1, '0');

    final splitIndex = digits.length - targetScale;
    var integerPart = digits.substring(0, splitIndex);
    final fractionalPart = targetScale > 0 ? digits.substring(splitIndex) : '';

    if (thousandSeparator.isNotEmpty && integerPart.length > 3) {
      final buffer = StringBuffer();
      for (var i = 0; i < integerPart.length; i++) {
        if (i > 0 && (integerPart.length - i) % 3 == 0) {
          buffer.write(thousandSeparator);
        }
        buffer.write(integerPart[i]);
      }
      integerPart = buffer.toString();
    }

    final sign = isNeg ? '-' : '';
    return targetScale > 0
        ? '$sign$integerPart.$fractionalPart'
        : '$sign$integerPart';
  }

  /// Converts this decimal to an integer minor-unit count at [decimalDigits]
  /// (for example `12.50` at scale `2` returns `1250`).
  BigInt toMinorUnits({
    int decimalDigits = 2,
    FormioRoundingMode roundingMode = FormioRoundingMode.awayFromZero,
  }) {
    final quantized = round(
      decimalDigits: decimalDigits,
      roundingMode: roundingMode,
    );
    return quantized._upscale(decimalDigits);
  }

  BigInt _upscale(int targetScale) {
    if (targetScale == _scale) return _unscaled;
    if (targetScale > _scale) {
      return _unscaled * _pow10(targetScale - _scale);
    }
    return _unscaled ~/ _pow10(_scale - targetScale);
  }

  /// Whether this decimal is greater than [other].
  bool operator >(FormioDecimal other) => compareTo(other) > 0;

  /// Whether this decimal is greater than or equal to [other].
  bool operator >=(FormioDecimal other) => compareTo(other) >= 0;

  /// Whether this decimal is less than [other].
  bool operator <(FormioDecimal other) => compareTo(other) < 0;

  /// Whether this decimal is less than or equal to [other].
  bool operator <=(FormioDecimal other) => compareTo(other) <= 0;

  @override
  int compareTo(FormioDecimal other) {
    final targetScale = _scale > other._scale ? _scale : other._scale;
    return _upscale(targetScale).compareTo(other._upscale(targetScale));
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FormioDecimal && compareTo(other) == 0);

  @override
  int get hashCode {
    final canonical = _trimTrailingZeros();
    return Object.hash(canonical._unscaled, canonical._scale);
  }

  @override
  String toString() => format();
}
