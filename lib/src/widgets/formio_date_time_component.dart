import 'package:material_ui/material_ui.dart';

import '../core/formio_timezone.dart';
import '../core/western_digits_normalizer.dart';
import '../registry/formio_component_build_context.dart';
import 'formio_field_chrome.dart';

/// Built-in renderer for Form.io `datetime`, `day`, and `time` components.
///
/// Persists values strictly in UTC ISO-8601 (`datetime`/`day`) or `HH:mm`
/// Western digits (`time`), converting to the controller's [FormioTimezone] at
/// the display boundary.
class FormioDateTimeComponent extends StatelessWidget {
  /// Creates a date/time picker Form.io component.
  const FormioDateTimeComponent({
    required this.contextData,
    super.key,
  });

  /// Component build context supplying schema, state, theme, and callbacks.
  final FormioComponentBuildContext contextData;

  @override
  Widget build(BuildContext context) {
    final comp = contextData.component;
    final state = contextData.fieldState;
    final loc = contextData.localizations;
    final scheme = Theme.of(context).colorScheme;
    final formatted = _formatCurrentValue();
    final placeholder = comp.placeholder.isNotEmpty
        ? comp.placeholder
        : (comp.type == 'time'
            ? loc.selectTimePlaceholder
            : loc.selectDatePlaceholder);

    return FormioFieldChrome(
      component: comp,
      errorText: state.errorText,
      child: InkWell(
        borderRadius:
            BorderRadius.circular(contextData.theme.inputBorderRadius),
        onTap: contextData.isReadOnly ? null : () => _pickValue(context),
        child: InputDecorator(
          decoration: contextData.theme.buildInputDecoration(
            context,
            hasError: state.errorText != null,
            enabled: !contextData.isReadOnly,
            prefixIcon: Icon(
              comp.type == 'time'
                  ? Icons.schedule_rounded
                  : Icons.calendar_today_outlined,
              size: 19,
            ),
            suffixIcon: (formatted.isNotEmpty && !contextData.isReadOnly)
                ? IconButton(
                    tooltip: loc.clearLabel,
                    onPressed: () => contextData.onChanged(null),
                    icon: const Icon(Icons.close_rounded, size: 18),
                  )
                : null,
          ),
          child: Text(
            formatted.isEmpty ? placeholder : formatted,
            textDirection: TextDirection.ltr,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: formatted.isEmpty
                      ? scheme.onSurfaceVariant
                      : scheme.onSurface,
                ),
          ),
        ),
      ),
    );
  }

  String _formatCurrentValue() {
    final raw = contextData.fieldState.value;
    if (raw == null) return '';
    final str = raw.toString().trim();
    if (str.isEmpty) return '';

    if (contextData.component.type == 'time') {
      return WesternDigitsNormalizer.normalize(str);
    }

    final parsed = DateTime.tryParse(str);
    if (parsed == null) {
      return WesternDigitsNormalizer.normalize(str);
    }
    return contextData.controller.timezone.formatDisplay(
      parsed,
      includeTime: contextData.component.enableTime,
    );
  }

  Future<void> _pickValue(BuildContext context) async {
    final comp = contextData.component;
    final currentRaw = contextData.fieldState.value?.toString() ?? '';
    final nowWall =
        contextData.controller.timezone.toDisplayWallClock(DateTime.now());
    final existingInstant = DateTime.tryParse(currentRaw);
    final seedWall = existingInstant != null
        ? contextData.controller.timezone.toDisplayWallClock(existingInstant)
        : nowWall;

    if (comp.type == 'time' || (!comp.enableDate && comp.enableTime)) {
      final pickedTime = await showTimePicker(
        context: context,
        initialTime: TimeOfDay(hour: seedWall.hour, minute: seedWall.minute),
      );
      if (pickedTime == null) return;
      final hh = WesternDigitsNormalizer.padInt(pickedTime.hour);
      final mm = WesternDigitsNormalizer.padInt(pickedTime.minute);
      contextData.onChanged('$hh:$mm');
      return;
    }

    final pickedDate = await showDatePicker(
      context: context,
      initialDate: DateTime(seedWall.year, seedWall.month, seedWall.day),
      firstDate: DateTime(1900),
      lastDate: DateTime(2150),
    );
    if (pickedDate == null || !context.mounted) return;

    var hour = 0;
    var minute = 0;
    if (comp.enableTime) {
      final pickedTime = await showTimePicker(
        context: context,
        initialTime: TimeOfDay(hour: seedWall.hour, minute: seedWall.minute),
      );
      if (pickedTime != null) {
        hour = pickedTime.hour;
        minute = pickedTime.minute;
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
}
