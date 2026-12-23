import 'package:flutter/services.dart';

import 'western_digits_normalizer.dart';

/// A [TextInputFormatter] that normalizes user-typed `٠-٩` and `۰-۹` digits
/// into standard Western numerals (`0123456789`) while preserving selection.
class WesternDigitsInputFormatter extends TextInputFormatter {
  /// Creates a formatter that enforces Western ASCII digits on user input.
  const WesternDigitsInputFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final normalized = WesternDigitsNormalizer.normalize(newValue.text);
    if (identical(normalized, newValue.text) || normalized == newValue.text) {
      return newValue;
    }
    return newValue.copyWith(text: normalized);
  }
}
