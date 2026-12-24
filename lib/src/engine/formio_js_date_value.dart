import '../core/formio_decimal.dart';
import '../core/western_digits_normalizer.dart';
import 'formio_moment_value.dart';

/// Pure-Dart JavaScript `Date` wrapper (`new Date(...)`) inside Form.io scripts.
class FormioJsDateValue {
  /// Creates a JS `Date` wrapper around [dateTime] (`null` for `Invalid Date`).
  const FormioJsDateValue(this.dateTime);

  /// Parsed [DateTime], or `null` when invalid.
  final DateTime? dateTime;

  /// Constructs a JS `Date` from constructor [args].
  factory FormioJsDateValue.fromArgs(List<Object?> args) {
    if (args.isEmpty) {
      return FormioJsDateValue(DateTime.now());
    }
    if (args.length >= 2) {
      final y = FormioDecimal.tryParse(args[0])?.toSafeInt();
      final m = FormioDecimal.tryParse(args[1])?.toSafeInt();
      final d = args.length > 2
          ? (FormioDecimal.tryParse(args[2])?.toSafeInt() ?? 1)
          : 1;
      final h = args.length > 3
          ? (FormioDecimal.tryParse(args[3])?.toSafeInt() ?? 0)
          : 0;
      final min = args.length > 4
          ? (FormioDecimal.tryParse(args[4])?.toSafeInt() ?? 0)
          : 0;
      final sec = args.length > 5
          ? (FormioDecimal.tryParse(args[5])?.toSafeInt() ?? 0)
          : 0;
      if (y == null || m == null) return const FormioJsDateValue(null);
      return FormioJsDateValue(
        DateTime(y < 100 ? 1900 + y : y, m + 1, d, h, min, sec),
      );
    }
    final m = FormioMomentValue.parse(args[0]);
    return FormioJsDateValue(m.isValidMoment ? m.dateTime : null);
  }

  /// Invokes a standard JavaScript `Date.prototype` method [name].
  Object? invokeMethod(String name) {
    final dt = dateTime;
    if (dt == null) {
      return name == 'toString' ? 'Invalid Date' : double.nan;
    }
    return switch (name) {
      'getTime' || 'valueOf' => dt.millisecondsSinceEpoch,
      'getFullYear' => dt.year,
      'getMonth' => dt.month - 1,
      'getDate' => dt.day,
      'getDay' => dt.weekday % 7,
      'getHours' => dt.hour,
      'getMinutes' => dt.minute,
      'getSeconds' => dt.second,
      'getMilliseconds' => dt.millisecond,
      'toISOString' => WesternDigitsNormalizer.normalize(
        dt.toUtc().toIso8601String(),
      ),
      _ => dt.toIso8601String(),
    };
  }

  @override
  String toString() =>
      dateTime == null ? 'Invalid Date' : dateTime!.toIso8601String();
}
