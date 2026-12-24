import '../core/formio_decimal.dart';
import '../core/western_digits_normalizer.dart';
import 'formio_js_date_value.dart';

/// Pure-Dart Moment.js-compatible immutable date/time wrapper for Form.io
/// `calculateValue`, `customConditional`, and `validate.custom` scripts.
class FormioMomentValue {
  const FormioMomentValue._(this._dateTime, {required this.isValidMoment});

  /// Singleton representing an invalid Moment (`moment(null)` / `moment('')`).
  static const FormioMomentValue invalid = FormioMomentValue._(
    null,
    isValidMoment: false,
  );

  final DateTime? _dateTime;

  /// Whether this wrapper holds a valid parsed timestamp.
  final bool isValidMoment;

  /// Underlying [DateTime] when [isValidMoment] is `true`.
  DateTime? get dateTime => _dateTime;

  /// Parses [raw] (optional [formatPattern] and [utc] flag) into a
  /// [FormioMomentValue] following Moment.js conventions.
  factory FormioMomentValue.parse([
    Object? raw,
    String? formatPattern,
    bool utc = false,
  ]) {
    if (raw == null) {
      // In Moment.js: `moment()` (no args) is now, while `moment(null)` or
      // `moment('')` is invalid. Callers pass `_nowSentinel` for 0-arg calls.
      return invalid;
    }
    if (identical(raw, nowSentinel)) {
      final now = DateTime.now();
      return FormioMomentValue._(utc ? now.toUtc() : now, isValidMoment: true);
    }
    if (raw is FormioMomentValue) {
      if (!raw.isValidMoment || raw._dateTime == null) return invalid;
      return utc
          ? FormioMomentValue._(raw._dateTime.toUtc(), isValidMoment: true)
          : raw;
    }
    if (raw is FormioJsDateValue) {
      if (raw.dateTime == null) return invalid;
      return FormioMomentValue._(
        utc ? raw.dateTime!.toUtc() : raw.dateTime,
        isValidMoment: true,
      );
    }
    if (raw is DateTime) {
      return FormioMomentValue._(utc ? raw.toUtc() : raw, isValidMoment: true);
    }
    if (raw is num) {
      if (raw.isNaN || raw.isInfinite) return invalid;
      final dt = DateTime.fromMillisecondsSinceEpoch(raw.round(), isUtc: utc);
      return FormioMomentValue._(dt, isValidMoment: true);
    }
    if (raw is FormioDecimal) {
      final ms = raw.round(decimalDigits: 0).toSafeInt();
      if (ms == null) return invalid;
      return FormioMomentValue._(
        DateTime.fromMillisecondsSinceEpoch(ms, isUtc: utc),
        isValidMoment: true,
      );
    }
    if (raw is Map) {
      if (raw.containsKey('Year') &&
          raw.containsKey('Month') &&
          raw.containsKey('Day')) {
        final y = int.tryParse(raw['Year']?.toString() ?? '') ?? 0;
        final m = int.tryParse(raw['Month']?.toString() ?? '') ?? 0;
        final d = int.tryParse(raw['Day']?.toString() ?? '') ?? 0;
        if (y <= 1 || m < 1 || d < 1) return invalid;
        final dt = utc ? DateTime.utc(y, m, d) : DateTime(y, m, d);
        return FormioMomentValue._(dt, isValidMoment: true);
      }
      return invalid;
    }

    final text = WesternDigitsNormalizer.normalize(raw.toString()).trim();
    if (text.isEmpty || text == 'null' || text == 'undefined') {
      return invalid;
    }

    if (formatPattern != null && formatPattern.trim().isNotEmpty) {
      final byPattern = _tryParseWithPattern(text, formatPattern.trim(), utc);
      if (byPattern != null) {
        return FormioMomentValue._(byPattern, isValidMoment: true);
      }
    }

    final normalizedIso = text.contains('/') && !_isoHasTime(text)
        ? _normalizeSlashDate(text)
        : text;
    final parsed = DateTime.tryParse(normalizedIso);
    if (parsed == null) return invalid;
    if (parsed.year <= 1) return invalid;
    return FormioMomentValue._(
      utc ? parsed.toUtc() : parsed,
      isValidMoment: true,
    );
  }

  /// Sentinel passed internally when `moment()` is called with zero arguments.
  static final Object nowSentinel = Object();

  static bool _isoHasTime(String s) => s.contains('T') || s.contains(':');

  static String _normalizeSlashDate(String s) {
    final parts = s.split('/');
    if (parts.length == 3) {
      if (parts[0].length == 4) {
        return '${parts[0]}-${parts[1].padLeft(2, '0')}-${parts[2].padLeft(2, '0')}';
      }
      if (parts[2].length == 4) {
        return '${parts[2]}-${parts[1].padLeft(2, '0')}-${parts[0].padLeft(2, '0')}';
      }
    }
    return s;
  }

  static DateTime? _tryParseWithPattern(String text, String pattern, bool utc) {
    final sepMatch = RegExp(r'[/\-.]').firstMatch(pattern);
    if (sepMatch == null) return null;
    final sep = sepMatch.group(0)!;
    final pTokens = pattern.split(sep);
    final vTokens = text.split(RegExp(r'[/\-.]'));
    if (pTokens.length != 3 || vTokens.length != 3) return null;

    var year = 0;
    var month = 1;
    var day = 1;
    for (var i = 0; i < 3; i++) {
      final p = pTokens[i].trim().toUpperCase();
      final v = int.tryParse(vTokens[i].trim());
      if (v == null) return null;
      if (p.startsWith('Y')) {
        year = v < 100 ? (2000 + v) : v;
      } else if (p.startsWith('M')) {
        month = v;
      } else if (p.startsWith('D')) {
        day = v;
      }
    }
    if (year <= 1 || month < 1 || month > 12 || day < 1 || day > 31) {
      return null;
    }
    return utc ? DateTime.utc(year, month, day) : DateTime(year, month, day);
  }

  /// Invokes a Moment.js method [name] with [args].
  Object? invokeMethod(String name, List<Object?> args) {
    switch (name) {
      case 'isValid':
        return isValidMoment;
      case 'clone':
        return this;
      case 'utc':
        if (!isValidMoment || _dateTime == null) return invalid;
        return FormioMomentValue._(_dateTime.toUtc(), isValidMoment: true);
      case 'local':
        if (!isValidMoment || _dateTime == null) return invalid;
        return FormioMomentValue._(_dateTime.toLocal(), isValidMoment: true);
      case 'valueOf':
        return isValidMoment && _dateTime != null
            ? _dateTime.millisecondsSinceEpoch
            : double.nan;
      case 'unix':
        return isValidMoment && _dateTime != null
            ? (_dateTime.millisecondsSinceEpoch ~/ 1000)
            : double.nan;
      case 'toISOString':
        return isValidMoment && _dateTime != null
            ? WesternDigitsNormalizer.normalize(
                _dateTime.toUtc().toIso8601String(),
              )
            : null;
      case 'year' || 'years':
        return isValidMoment && _dateTime != null ? _dateTime.year : 0;
      case 'month' || 'months':
        return isValidMoment && _dateTime != null ? _dateTime.month - 1 : 0;
      case 'date':
        return isValidMoment && _dateTime != null ? _dateTime.day : 0;
      case 'day' || 'days' || 'weekday':
        if (!isValidMoment || _dateTime == null) return 0;
        return _dateTime.weekday % 7;
      case 'isoWeekday':
        return isValidMoment && _dateTime != null ? _dateTime.weekday : 0;
      case 'hour' || 'hours':
        return isValidMoment && _dateTime != null ? _dateTime.hour : 0;
      case 'minute' || 'minutes':
        return isValidMoment && _dateTime != null ? _dateTime.minute : 0;
      case 'second' || 'seconds':
        return isValidMoment && _dateTime != null ? _dateTime.second : 0;
      case 'add':
        return _shift(args, sign: 1);
      case 'subtract':
        return _shift(args, sign: -1);
      case 'startOf':
        return _boundary(
          args.isNotEmpty ? args[0]?.toString() : null,
          end: false,
        );
      case 'endOf':
        return _boundary(
          args.isNotEmpty ? args[0]?.toString() : null,
          end: true,
        );
      case 'diff':
        return _diff(args);
      case 'isBefore':
        return _compareOther(args, (c) => c < 0);
      case 'isAfter':
        return _compareOther(args, (c) => c > 0);
      case 'isSame':
        return _compareOther(args, (c) => c == 0);
      case 'isSameOrBefore':
        return _compareOther(args, (c) => c <= 0);
      case 'isSameOrAfter':
        return _compareOther(args, (c) => c >= 0);
      case 'format':
        final pattern = args.isNotEmpty ? args[0]?.toString() : null;
        return format(pattern);
      default:
        return null;
    }
  }

  FormioMomentValue _shift(List<Object?> args, {required int sign}) {
    if (!isValidMoment || _dateTime == null) return invalid;
    final rawAmount = args.isNotEmpty ? FormioDecimal.tryParse(args[0]) : null;
    final amount = (rawAmount?.round(decimalDigits: 0).toSafeInt() ?? 0) * sign;
    final unit = _normalizeUnit(args.length > 1 ? args[1]?.toString() : 'ms');
    final dt = _dateTime;

    DateTime shifted;
    switch (unit) {
      case 'year':
        shifted = _makeDate(
          dt,
          year: dt.year + amount,
          month: dt.month,
          day: dt.day,
        );
      case 'month':
        final totalMonths = (dt.year * 12 + (dt.month - 1)) + amount;
        final nextYear = totalMonths ~/ 12;
        final nextMonth = (totalMonths % 12) + 1;
        final maxDay = _daysInMonth(nextYear, nextMonth);
        shifted = _makeDate(
          dt,
          year: nextYear,
          month: nextMonth,
          day: dt.day > maxDay ? maxDay : dt.day,
        );
      case 'week':
        shifted = dt.add(Duration(days: amount * 7));
      case 'day':
        shifted = _makeDate(
          dt,
          year: dt.year,
          month: dt.month,
          day: dt.day + amount,
        );
      case 'hour':
        shifted = dt.add(Duration(hours: amount));
      case 'minute':
        shifted = dt.add(Duration(minutes: amount));
      case 'second':
        shifted = dt.add(Duration(seconds: amount));
      default:
        shifted = dt.add(Duration(milliseconds: amount));
    }
    return FormioMomentValue._(shifted, isValidMoment: true);
  }

  FormioMomentValue _boundary(String? rawUnit, {required bool end}) {
    if (!isValidMoment || _dateTime == null) return invalid;
    final dt = _dateTime;
    final unit = _normalizeUnit(rawUnit);
    DateTime next;
    switch (unit) {
      case 'year':
        next = end
            ? _createLike(dt, dt.year, 12, 31, 23, 59, 59, 999)
            : _createLike(dt, dt.year, 1, 1, 0, 0, 0, 0);
      case 'month':
        next = end
            ? _createLike(
                dt,
                dt.year,
                dt.month,
                _daysInMonth(dt.year, dt.month),
                23,
                59,
                59,
                999,
              )
            : _createLike(dt, dt.year, dt.month, 1, 0, 0, 0, 0);
      case 'day':
        next = end
            ? _createLike(dt, dt.year, dt.month, dt.day, 23, 59, 59, 999)
            : _createLike(dt, dt.year, dt.month, dt.day, 0, 0, 0, 0);
      case 'hour':
        next = end
            ? _createLike(dt, dt.year, dt.month, dt.day, dt.hour, 59, 59, 999)
            : _createLike(dt, dt.year, dt.month, dt.day, dt.hour, 0, 0, 0);
      case 'minute':
        next = end
            ? _createLike(
                dt,
                dt.year,
                dt.month,
                dt.day,
                dt.hour,
                dt.minute,
                59,
                999,
              )
            : _createLike(
                dt,
                dt.year,
                dt.month,
                dt.day,
                dt.hour,
                dt.minute,
                0,
                0,
              );
      default:
        next = dt;
    }
    return FormioMomentValue._(next, isValidMoment: true);
  }

  Object? _diff(List<Object?> args) {
    if (!isValidMoment || _dateTime == null) return null;
    final other = args.isNotEmpty
        ? FormioMomentValue.parse(args[0])
        : FormioMomentValue.parse(nowSentinel);
    if (!other.isValidMoment || other._dateTime == null) return null;

    final unit = _normalizeUnit(args.length > 1 ? args[1]?.toString() : 'ms');
    final precise = args.length > 2 && args[2] == true;
    final deltaMs =
        _dateTime.millisecondsSinceEpoch -
        other._dateTime.millisecondsSinceEpoch;

    if (unit == 'year' || unit == 'month') {
      final monthDiff =
          ((_dateTime.year - other._dateTime.year) * 12) +
          (_dateTime.month - other._dateTime.month);
      var adjustedMonths = monthDiff;
      if (monthDiff > 0 && _dateTime.day < other._dateTime.day) {
        adjustedMonths -= 1;
      } else if (monthDiff < 0 && _dateTime.day > other._dateTime.day) {
        adjustedMonths += 1;
      }
      if (unit == 'month') return adjustedMonths;
      return adjustedMonths ~/ 12;
    }

    final unitMs = switch (unit) {
      'week' => 7 * 86400000,
      'day' => 86400000,
      'hour' => 3600000,
      'minute' => 60000,
      'second' => 1000,
      _ => 1,
    };

    if (unit == 'day' && !precise) {
      // Calendar-safe truncation matching Moment.js `a.diff(b, 'days')` across
      // DST boundaries when dates share wall-clock midnight.
      final utcA = DateTime.utc(
        _dateTime.year,
        _dateTime.month,
        _dateTime.day,
        _dateTime.hour,
        _dateTime.minute,
        _dateTime.second,
        _dateTime.millisecond,
      );
      final utcB = DateTime.utc(
        other._dateTime.year,
        other._dateTime.month,
        other._dateTime.day,
        other._dateTime.hour,
        other._dateTime.minute,
        other._dateTime.second,
        other._dateTime.millisecond,
      );
      if (!_dateTime.isUtc && !other._dateTime.isUtc) {
        return utcA.difference(utcB).inMilliseconds ~/ 86400000;
      }
    }

    if (!precise) {
      return deltaMs ~/ unitMs;
    }
    return FormioDecimal.fromInt(deltaMs)
        .divide(FormioDecimal.fromInt(unitMs))
        .toJsonValue();
  }

  bool _compareOther(List<Object?> args, bool Function(int) predicate) {
    if (!isValidMoment || _dateTime == null || args.isEmpty) return false;
    final other = FormioMomentValue.parse(args[0]);
    if (!other.isValidMoment || other._dateTime == null) return false;
    final rawUnit = args.length > 1 ? args[1]?.toString() : null;
    final left = rawUnit != null
        ? (_boundary(rawUnit, end: false)._dateTime ?? _dateTime)
        : _dateTime;
    final right = rawUnit != null
        ? (other._boundary(rawUnit, end: false)._dateTime ?? other._dateTime)
        : other._dateTime;
    return predicate(
      left.millisecondsSinceEpoch.compareTo(right.millisecondsSinceEpoch),
    );
  }

  /// Formats this Moment value using Moment.js tokens (`YYYY`, `MM`, `DD`,
  /// `HH`, `mm`, `ss`, `A`) and Western digits (`0123456789`).
  String format([String? pattern]) {
    if (!isValidMoment || _dateTime == null) return 'Invalid date';
    final dt = _dateTime;
    if (pattern == null || pattern.isEmpty) {
      return WesternDigitsNormalizer.normalize(dt.toIso8601String());
    }
    final hour12 = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final amPm = dt.hour < 12 ? 'AM' : 'PM';
    return pattern.replaceAllMapped(
      RegExp('YYYY|YY|MM|M|DD|D|HH|H|hh|h|mm|m|ss|s|A|a'),
      (m) => switch (m.group(0)) {
        'YYYY' => WesternDigitsNormalizer.padInt(dt.year, 4),
        'YY' => WesternDigitsNormalizer.padInt(dt.year % 100),
        'MM' => WesternDigitsNormalizer.padInt(dt.month),
        'M' => WesternDigitsNormalizer.normalize(dt.month.toString()),
        'DD' => WesternDigitsNormalizer.padInt(dt.day),
        'D' => WesternDigitsNormalizer.normalize(dt.day.toString()),
        'HH' => WesternDigitsNormalizer.padInt(dt.hour),
        'H' => WesternDigitsNormalizer.normalize(dt.hour.toString()),
        'hh' => WesternDigitsNormalizer.padInt(hour12),
        'h' => WesternDigitsNormalizer.normalize(hour12.toString()),
        'mm' => WesternDigitsNormalizer.padInt(dt.minute),
        'm' => WesternDigitsNormalizer.normalize(dt.minute.toString()),
        'ss' => WesternDigitsNormalizer.padInt(dt.second),
        's' => WesternDigitsNormalizer.normalize(dt.second.toString()),
        'A' => amPm,
        'a' => amPm.toLowerCase(),
        _ => m.group(0) ?? '',
      },
    );
  }

  static String _normalizeUnit(String? raw) {
    if (raw == null) return 'ms';
    return switch (raw.trim()) {
      'y' || 'year' || 'years' => 'year',
      'M' || 'month' || 'months' => 'month',
      'w' || 'week' || 'weeks' => 'week',
      'd' || 'day' || 'days' => 'day',
      'h' || 'hour' || 'hours' => 'hour',
      'm' || 'minute' || 'minutes' => 'minute',
      's' || 'second' || 'seconds' => 'second',
      _ => switch (raw.trim().toLowerCase()) {
        'y' || 'year' || 'years' => 'year',
        'month' || 'months' => 'month',
        'w' || 'week' || 'weeks' => 'week',
        'd' || 'day' || 'days' => 'day',
        'h' || 'hour' || 'hours' => 'hour',
        'minute' || 'minutes' => 'minute',
        's' || 'second' || 'seconds' => 'second',
        _ => 'ms',
      },
    };
  }

  static int _daysInMonth(int year, int month) =>
      DateTime.utc(year, month + 1, 0).day;

  static DateTime _makeDate(
    DateTime base, {
    required int year,
    required int month,
    required int day,
  }) => _createLike(
    base,
    year,
    month,
    day,
    base.hour,
    base.minute,
    base.second,
    base.millisecond,
  );

  static DateTime _createLike(
    DateTime base,
    int year,
    int month,
    int day,
    int hour,
    int minute,
    int second,
    int ms,
  ) => base.isUtc
      ? DateTime.utc(year, month, day, hour, minute, second, ms)
      : DateTime(year, month, day, hour, minute, second, ms);

  @override
  String toString() => format();
}
