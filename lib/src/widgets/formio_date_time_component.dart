import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../core/formio_timezone.dart';
import '../core/western_digits_normalizer.dart';
import '../registry/formio_component_build_context.dart';
import '../theme/formio_style_scope.dart';
import '../theme/formio_theme_data.dart';
import '../theme/formio_visual_style.dart';
import 'formio_field_chrome.dart';

/// Built-in renderer for Form.io `datetime`, `day`, and `time` components.
///
/// Renders an input-group control with a dedicated calendar/clock addon badge,
/// persists values strictly in UTC ISO-8601 (`datetime`/`day`) or `HH:mm`
/// Western digits (`time`), and formats display timestamps in the controller's
/// [FormioTimezone].
class FormioDateTimeComponent extends StatelessWidget {
  /// Creates a date/time picker Form.io component.
  const FormioDateTimeComponent({
    required this.contextData,
    this.suppressChrome = false,
    super.key,
  });

  /// Component build context supplying schema, state, theme, and callbacks.
  final FormioComponentBuildContext contextData;

  /// Whether to render only the bare picker box without [FormioFieldChrome].
  final bool suppressChrome;

  @override
  Widget build(BuildContext context) {
    final comp = contextData.component;
    final state = contextData.fieldState;
    final theme = contextData.theme;
    final loc = contextData.localizations;
    final isReadOnly = contextData.isReadOnly;
    final hasError = state.errorText != null;
    final scheme = Theme.of(context).colorScheme;
    final formatted = _formatCurrentValue();
    final placeholder = comp.placeholder.isNotEmpty
        ? comp.placeholder
        : (comp.type == 'time'
              ? loc.selectTimePlaceholder
              : loc.selectDatePlaceholder);

    final activePrimary = theme.resolvePrimaryColor(context);
    final activeError = theme.resolveErrorColor(context);
    final restingBorder = theme.resolveBorderColor(context);
    final inactiveBorder = theme.resolveDisabledBorderColor(context);
    final editableFill = theme.resolveInputFillColor(context);
    final inactiveFill = theme.resolveDisabledFillColor(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final addonBg =
        theme.addonBackgroundColor ??
        activePrimary.withValues(alpha: isDark ? 0.16 : 0.09);
    final addonFg = theme.addonIconColor ?? activePrimary;
    final borderColor = hasError
        ? activeError
        : (isReadOnly ? inactiveBorder : restingBorder);

    final box = Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(theme.inputBorderRadius),
        onTap: isReadOnly ? null : () => _pickValue(context),
        child: Container(
          constraints: const BoxConstraints(minHeight: 44),
          decoration: BoxDecoration(
            color: isReadOnly ? inactiveFill : editableFill,
            borderRadius: BorderRadius.circular(theme.inputBorderRadius),
            border: Border.all(color: borderColor, width: hasError ? 1.4 : 1.0),
          ),
          clipBehavior: Clip.antiAlias,
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Expanded(
                  child: Padding(
                    padding: theme.contentPadding,
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        formatted.isEmpty ? placeholder : formatted,
                        textDirection: TextDirection.ltr,
                        style: formatted.isEmpty
                            ? theme.effectiveHintTextStyle(context)
                            : theme.effectiveInputTextStyle(
                                context,
                                isReadOnly: isReadOnly,
                              ),
                      ),
                    ),
                  ),
                ),
                if (formatted.isNotEmpty && !isReadOnly)
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => contextData.onChanged(null),
                    child: Padding(
                      padding: const EdgeInsetsDirectional.symmetric(
                        horizontal: 8,
                      ),
                      child: Icon(
                        Icons.close_rounded,
                        size: 17,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                Container(
                  width: 42,
                  decoration: BoxDecoration(
                    color: isReadOnly ? inactiveFill : addonBg,
                    border: BorderDirectional(
                      start: BorderSide(color: borderColor),
                    ),
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    comp.type == 'time'
                        ? Icons.schedule_rounded
                        : Icons.calendar_today_outlined,
                    size: 18,
                    color: isReadOnly ? scheme.onSurfaceVariant : addonFg,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (suppressChrome) return box;

    return FormioFieldChrome(
      component: comp,
      errorText: state.errorText,
      isRequiredOverride: state.isRequired,
      child: box,
    );
  }

  static final RegExp _unsetZeroDateRegex = RegExp(
    r'^0{1,4}[/-]0{1,2}[/-]0{1,4}',
  );
  static final RegExp _pureIsoDateOnlyRegex = RegExp(
    r'^(\d{4})[-/](\d{2})[-/](\d{2})$',
  );

  String _formatCurrentValue() {
    final raw = contextData.fieldState.value;
    if (raw == null) return '';

    if (raw is Map) {
      if (raw.containsKey('Year') &&
          raw.containsKey('Month') &&
          raw.containsKey('Day')) {
        final y = int.tryParse(raw['Year']?.toString() ?? '') ?? 0;
        final m = int.tryParse(raw['Month']?.toString() ?? '') ?? 0;
        final d = int.tryParse(raw['Day']?.toString() ?? '') ?? 0;
        if (y <= 1 || m < 1 || d < 1) return '';
        final sep = (contextData.component.dateFormat ?? '').contains('-')
            ? '-'
            : '/';
        return '${WesternDigitsNormalizer.padInt(y, 4)}$sep'
            '${WesternDigitsNormalizer.padInt(m)}$sep'
            '${WesternDigitsNormalizer.padInt(d)}';
      }
      return '';
    }

    final str = raw.toString().trim();
    if (str.isEmpty ||
        str.toLowerCase() == 'null' ||
        _unsetZeroDateRegex.hasMatch(str) ||
        str.startsWith('0001-01-01')) {
      return '';
    }

    if (contextData.component.type == 'time') {
      return WesternDigitsNormalizer.normalize(str);
    }

    final pattern = contextData.component.dateFormat;
    final dateOnlyMatch = _pureIsoDateOnlyRegex.firstMatch(str);
    if (dateOnlyMatch != null) {
      final sep = (pattern ?? '').contains('-') ? '-' : '/';
      return '${dateOnlyMatch.group(1)}$sep'
          '${dateOnlyMatch.group(2)}$sep'
          '${dateOnlyMatch.group(3)}';
    }

    if (pattern != null && pattern.contains('a')) {
      final parsed = DateTime.tryParse(str);
      if (parsed != null) {
        final hasZone = RegExp(r'(?:Z|[+-]\d{2}:?\d{2})$').hasMatch(str);
        final wall = hasZone
            ? contextData.controller.timezone.toDisplayWallClock(parsed)
            : parsed;
        final yyyy = WesternDigitsNormalizer.padInt(wall.year, 4);
        final mm = WesternDigitsNormalizer.padInt(wall.month);
        final dd = WesternDigitsNormalizer.padInt(wall.day);
        if (!contextData.component.enableTime) {
          return '$yyyy-$mm-$dd';
        }
        final isPm = wall.hour >= 12;
        final hour12 = wall.hour % 12 == 0 ? 12 : wall.hour % 12;
        final hh = WesternDigitsNormalizer.padInt(hour12);
        final min = WesternDigitsNormalizer.padInt(wall.minute);
        final period = isPm ? 'PM' : 'AM';
        return '$yyyy-$mm-$dd $hh:$min $period';
      }
    }

    final formatted = contextData.controller.timezone.formatIsoString(
      str,
      includeTime: contextData.component.enableTime,
    );
    return formatted ?? WesternDigitsNormalizer.normalize(str);
  }

  Future<void> _pickValue(BuildContext context) async {
    final comp = contextData.component;
    final currentRaw = contextData.fieldState.value?.toString() ?? '';
    final nowWall = contextData.controller.timezone.toDisplayWallClock(
      DateTime.now(),
    );
    final existingInstant = DateTime.tryParse(currentRaw);
    final seedWall = existingInstant != null
        ? contextData.controller.timezone.toDisplayWallClock(existingInstant)
        : nowWall;
    final useCupertino = _useCupertinoPicker(context);

    if (comp.type == 'time' || (!comp.enableDate && comp.enableTime)) {
      final seedTime =
          _parseTimeOfDay(currentRaw) ??
          TimeOfDay(hour: seedWall.hour, minute: seedWall.minute);
      TimeOfDay? pickedTime;
      if (useCupertino) {
        final picked = await _showCupertinoPicker(
          context,
          mode: CupertinoDatePickerMode.time,
          initial: DateTime(2000, 1, 1, seedTime.hour, seedTime.minute),
        );
        if (picked != null) {
          pickedTime = TimeOfDay(hour: picked.hour, minute: picked.minute);
        }
      } else {
        pickedTime = await showTimePicker(
          context: context,
          initialTime: seedTime,
        );
      }
      if (pickedTime == null) return;
      final hh = WesternDigitsNormalizer.padInt(pickedTime.hour);
      final mm = WesternDigitsNormalizer.padInt(pickedTime.minute);
      contextData.onChanged('$hh:$mm');
      return;
    }

    final initialDate = DateTime(
      seedWall.year,
      seedWall.month,
      seedWall.day,
      seedWall.hour,
      seedWall.minute,
    );
    DateTime? pickedDate;
    var hour = 0;
    var minute = 0;

    if (useCupertino) {
      pickedDate = await _showCupertinoPicker(
        context,
        mode: comp.enableTime
            ? CupertinoDatePickerMode.dateAndTime
            : CupertinoDatePickerMode.date,
        initial: initialDate,
      );
      if (pickedDate == null) return;
      if (comp.enableTime) {
        hour = pickedDate.hour;
        minute = pickedDate.minute;
      }
    } else {
      pickedDate = await showDatePicker(
        context: context,
        initialDate: DateTime(seedWall.year, seedWall.month, seedWall.day),
        firstDate: DateTime(1900),
        lastDate: DateTime(2150),
      );
      if (pickedDate == null || !context.mounted) return;

      if (comp.enableTime) {
        final pickedTime = await showTimePicker(
          context: context,
          initialTime: TimeOfDay(hour: seedWall.hour, minute: seedWall.minute),
        );
        if (pickedTime != null) {
          hour = pickedTime.hour;
          minute = pickedTime.minute;
        } else {
          hour = seedWall.hour;
          minute = seedWall.minute;
        }
      }
    }

    final tz = contextData.controller.timezone;
    final DateTime utcInstant;
    if (tz.useDeviceLocal) {
      utcInstant = DateTime(
        pickedDate.year,
        pickedDate.month,
        pickedDate.day,
        hour,
        minute,
      ).toUtc();
    } else {
      utcInstant = DateTime.utc(
        pickedDate.year,
        pickedDate.month,
        pickedDate.day,
        hour,
        minute,
      ).subtract(tz.offset ?? Duration.zero);
    }

    contextData.onChanged(FormioTimezone.toUtcIso8601(utcInstant));
  }

  bool _useCupertinoPicker(BuildContext context) {
    final wantsCupertino = switch (contextData.theme.visualStyle) {
      FormioVisualStyle.cupertino => true,
      FormioVisualStyle.material => false,
      FormioVisualStyle.adaptive =>
        Theme.of(context).platform == TargetPlatform.iOS,
    };
    return wantsCupertino &&
        Localizations.of<CupertinoLocalizations>(
              context,
              CupertinoLocalizations,
            ) !=
            null;
  }

  static TimeOfDay? _parseTimeOfDay(String raw) {
    final match = RegExp(r'^(\d{1,2}):(\d{2})')
        .firstMatch(WesternDigitsNormalizer.normalize(raw.trim()));
    if (match == null) return null;
    final hour = int.parse(match.group(1)!);
    final minute = int.parse(match.group(2)!);
    if (hour > 23 || minute > 59) return null;
    return TimeOfDay(hour: hour, minute: minute);
  }

  Future<DateTime?> _showCupertinoPicker(
    BuildContext context, {
    required CupertinoDatePickerMode mode,
    required DateTime initial,
  }) async {
    final loc = contextData.localizations;
    final capturedMaterial = Theme.of(context);
    final hasDate = mode != CupertinoDatePickerMode.time;
    final minimum = DateTime(1900);
    final maximum = DateTime(2150, 12, 31, 23, 59);
    final seed = !hasDate
        ? initial
        : (initial.isBefore(minimum)
              ? minimum
              : (initial.isAfter(maximum) ? maximum : initial));
    var selected = seed;
    final use24h = MediaQuery.alwaysUse24HourFormatOf(context);

    final confirmed = await showCupertinoModalPopup<bool>(
      context: context,
      builder: (popupContext) => FormioStyleScope(
        theme: contextData.theme,
        capturedMaterialTheme: capturedMaterial,
        child: _FormioCupertinoPickerSheet(
          formTheme: contextData.theme,
          mode: mode,
          seed: seed,
          minimumDate: hasDate ? minimum : null,
          maximumDate: hasDate ? maximum : null,
          use24hFormat: use24h,
          cancelLabel: loc.cancelLabel,
          doneLabel: loc.doneLabel,
          onChanged: (val) => selected = val,
        ),
      ),
    );
    return confirmed == true ? selected : null;
  }
}

class _FormioCupertinoPickerSheet extends StatelessWidget {
  const _FormioCupertinoPickerSheet({
    required this.formTheme,
    required this.mode,
    required this.seed,
    required this.minimumDate,
    required this.maximumDate,
    required this.use24hFormat,
    required this.cancelLabel,
    required this.doneLabel,
    required this.onChanged,
  });

  final FormioThemeData formTheme;
  final CupertinoDatePickerMode mode;
  final DateTime seed;
  final DateTime? minimumDate;
  final DateTime? maximumDate;
  final bool use24hFormat;
  final String cancelLabel;
  final String doneLabel;
  final ValueChanged<DateTime> onChanged;

  @override
  Widget build(BuildContext context) {
    final buttonStyle = formTheme.effectiveButtonTextStyle(context);
    return Container(
      height: 300,
      color: CupertinoColors.systemBackground.resolveFrom(context),
      child: SafeArea(
        top: false,
        child: Column(
          children: <Widget>[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                CupertinoButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  child: Text(
                    cancelLabel,
                    style: buttonStyle.copyWith(fontWeight: FontWeight.w500),
                  ),
                ),
                CupertinoButton(
                  onPressed: () => Navigator.of(context).pop(true),
                  child: Text(doneLabel, style: buttonStyle),
                ),
              ],
            ),
            Expanded(
              child: CupertinoDatePicker(
                mode: mode,
                initialDateTime: seed,
                minimumDate: minimumDate,
                maximumDate: maximumDate,
                use24hFormat: use24hFormat,
                onDateTimeChanged: onChanged,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
