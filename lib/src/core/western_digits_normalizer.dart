/// Normalizes numerals across locales to standard Western digits (`0123456789`).
abstract final class WesternDigitsNormalizer {
  /// Converts Arabic-Indic (`٠-٩`) and Eastern Arabic-Indic (`۰-۹`) digits in
  /// [input] into standard Western ASCII numerals (`0123456789`).
  static String normalize(String input) {
    if (input.isEmpty) return input;
    var changed = false;
    final units = List<int>.filled(input.length, 0);
    for (var i = 0; i < input.length; i++) {
      final code = input.codeUnitAt(i);
      if (code >= 0x0660 && code <= 0x0669) {
        units[i] = 0x30 + (code - 0x0660);
        changed = true;
      } else if (code >= 0x06F0 && code <= 0x06F9) {
        units[i] = 0x30 + (code - 0x06F0);
        changed = true;
      } else {
        units[i] = code;
      }
    }
    return changed ? String.fromCharCodes(units) : input;
  }

  /// Pads a non-negative integer [value] to [width] digits using Western
  /// numerals (`0123456789`).
  static String padInt(int value, [int width = 2]) =>
      normalize(value.toString().padLeft(width, '0'));
}
