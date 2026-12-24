import 'package:flutter/foundation.dart';

import 'western_digits_normalizer.dart';

/// Timezone discipline helper ensuring timestamps are stored in UTC ISO-8601
/// and converted cleanly at display boundaries using Western numerals.
@immutable
class FormioTimezone {
  /// Creates a timezone rule with an explicit UTC [offset] and [identifier].
  const FormioTimezone({
    required this.identifier,
    this.offset,
    this.useDeviceLocal = false,
  });

  /// Coordinated Universal Time (`UTC` / `+00:00`).
  static const FormioTimezone utc = FormioTimezone(
    identifier: 'UTC',
    offset: Duration.zero,
  );

  /// Saudi Arabia Standard Time (`Asia/Riyadh`, `UTC+03:00`).
  static const FormioTimezone asiaRiyadh = FormioTimezone(
    identifier: 'Asia/Riyadh',
    offset: Duration(hours: 3),
  );

  /// Libya Standard Time (`Africa/Tripoli`, `UTC+02:00`).
  static const FormioTimezone africaTripoli = FormioTimezone(
    identifier: 'Africa/Tripoli',
    offset: Duration(hours: 2),
  );

  /// Uses the host operating system's local timezone at display boundaries.
  static const FormioTimezone deviceLocal = FormioTimezone(
    identifier: 'Local',
    useDeviceLocal: true,
  );

  /// IANA or descriptive timezone identifier (such as `Asia/Riyadh`).
  final String identifier;

  /// Fixed offset from UTC when [useDeviceLocal] is `false`.
  final Duration? offset;

  /// Whether display formatting delegates to [DateTime.toLocal].
  final bool useDeviceLocal;

  /// Converts [instant] to an ISO-8601 UTC wire string using Western digits.
  static String toUtcIso8601(DateTime instant) =>
      WesternDigitsNormalizer.normalize(instant.toUtc().toIso8601String());

  /// Converts [instant] from UTC into this display timezone's wall-clock
  /// [DateTime] components.
  DateTime toDisplayWallClock(DateTime instant) {
    if (useDeviceLocal) {
      return instant.toLocal();
    }
    final utcInstant = instant.toUtc();
    return utcInstant.add(offset ?? Duration.zero);
  }

  /// Formats [instant] in `yyyy/MM/dd` (and optional `HH:mm`) using Western
  /// numerals (`0123456789`).
  String formatDisplay(DateTime instant, {bool includeTime = false}) {
    final wall = toDisplayWallClock(instant);
    return _formatWallClock(wall, includeTime: includeTime);
  }

  /// Formats an ISO-8601 date/timestamp string [rawIso] at this display
  /// boundary using Western numerals (`0123456789`).
  ///
  /// Explicit UTC or offset timestamps (`...Z`, `...+03:00`) are converted to
  /// this timezone, while naive server wall-clock strings (`2026-01-20T00:00:00`
  /// without an offset) preserve their exact wall-clock components without
  /// double-shifting by the device's operating-system timezone.
  String? formatIsoString(String rawIso, {bool includeTime = false}) {
    final trimmed = WesternDigitsNormalizer.normalize(rawIso.trim());
    if (trimmed.isEmpty) return null;
    final parsed = DateTime.tryParse(trimmed);
    if (parsed == null) return null;
    if (_hasExplicitZoneRegex.hasMatch(trimmed)) {
      return formatDisplay(parsed, includeTime: includeTime);
    }
    return _formatWallClock(parsed, includeTime: includeTime);
  }

  static final RegExp _hasExplicitZoneRegex = RegExp(
    r'(?:[zZ]|[+-]\d{2}:?\d{2})$',
  );

  static String _formatWallClock(DateTime wall, {required bool includeTime}) {
    final yyyy = WesternDigitsNormalizer.padInt(wall.year, 4);
    final mm = WesternDigitsNormalizer.padInt(wall.month);
    final dd = WesternDigitsNormalizer.padInt(wall.day);
    if (!includeTime) {
      return '$yyyy/$mm/$dd';
    }
    final hh = WesternDigitsNormalizer.padInt(wall.hour);
    final min = WesternDigitsNormalizer.padInt(wall.minute);
    return '$yyyy/$mm/$dd $hh:$min';
  }
}
