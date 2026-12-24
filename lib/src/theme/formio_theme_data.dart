import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'formio_visual_style.dart';

/// Design tokens controlling spacing, corner radii, surfaces, typography, and
/// borders of all rendered Form.io components.
@immutable
class FormioThemeData with Diagnosticable {
  /// Creates a customizable [FormioThemeData] token set.
  const FormioThemeData({
    this.visualStyle = FormioVisualStyle.adaptive,
    this.fieldSpacing = 16.0,
    this.columnGap = 14.0,
    this.inputBorderRadius = 12.0,
    this.panelBorderRadius = 16.0,
    this.panelPadding = const EdgeInsetsDirectional.all(16.0),
    this.contentPadding = const EdgeInsetsDirectional.symmetric(
      horizontal: 14.0,
      vertical: 12.0,
    ),
    this.primaryColor,
    this.surfaceColor,
    this.inputFillColor,
    this.disabledFillColor,
    this.borderColor,
    this.disabledBorderColor,
    this.errorColor,
    this.requiredIndicatorColor,
    this.addonBackgroundColor,
    this.addonIconColor,
    this.labelTextStyle,
    this.inputTextStyle,
    this.disabledTextStyle,
    this.hintTextStyle,
    this.descriptionTextStyle,
    this.errorTextStyle,
    this.normalizeDigitsToWestern = true,
  });

  /// Derives harmonious tokens from the ambient Material [ThemeData] in both
  /// Light and Dark brightness modes.
  factory FormioThemeData.fromMaterialTheme(ThemeData materialTheme) {
    final scheme = materialTheme.colorScheme;
    final isDark = materialTheme.brightness == Brightness.dark;
    return FormioThemeData(
      primaryColor: scheme.primary,
      surfaceColor: isDark ? scheme.surfaceContainerLow : scheme.surface,
      inputFillColor: isDark
          ? scheme.surfaceContainerHighest.withValues(alpha: 0.45)
          : scheme.surfaceContainerLowest,
      disabledFillColor: isDark
          ? scheme.surfaceContainerHighest.withValues(alpha: 0.30)
          : const Color(0xFFF1F4F9),
      borderColor: scheme.outlineVariant,
      disabledBorderColor: isDark
          ? scheme.outlineVariant.withValues(alpha: 0.6)
          : const Color(0xFFE2E8F0),
      errorColor: scheme.error,
      requiredIndicatorColor: scheme.error,
      labelTextStyle: materialTheme.textTheme.titleSmall?.copyWith(
        fontWeight: FontWeight.w600,
        color: scheme.onSurface,
      ),
      inputTextStyle: materialTheme.textTheme.bodyMedium?.copyWith(
        fontWeight: FontWeight.w600,
        color: scheme.onSurface,
      ),
      disabledTextStyle: materialTheme.textTheme.bodyMedium?.copyWith(
        fontWeight: FontWeight.w700,
        color: scheme.onSurface,
      ),
      hintTextStyle: materialTheme.textTheme.bodyMedium?.copyWith(
        color: scheme.onSurfaceVariant,
      ),
      descriptionTextStyle: materialTheme.textTheme.bodySmall?.copyWith(
        color: scheme.onSurfaceVariant,
      ),
      errorTextStyle: materialTheme.textTheme.bodySmall?.copyWith(
        color: scheme.error,
        fontWeight: FontWeight.w600,
      ),
    );
  }

  /// Control adaptation style (`adaptive`, `material`, or `cupertino`).
  final FormioVisualStyle visualStyle;

  /// Vertical distance between consecutive form components.
  final double fieldSpacing;

  /// Horizontal gap between responsive grid columns.
  final double columnGap;

  /// Corner radius applied to input borders, chips, and signature boxes.
  final double inputBorderRadius;

  /// Corner radius applied to panels, fieldsets, and repeating grid cards.
  final double panelBorderRadius;

  /// Internal padding of `panel`, `fieldset`, and `well` containers.
  final EdgeInsetsGeometry panelPadding;

  /// Internal padding of text and dropdown inputs.
  final EdgeInsetsGeometry contentPadding;

  /// Accent color overriding [ColorScheme.primary].
  final Color? primaryColor;

  /// Card/panel background color overriding [ColorScheme.surface].
  final Color? surfaceColor;

  /// Fill color inside editable input fields.
  final Color? inputFillColor;

  /// Fill color inside disabled or read-only input fields.
  final Color? disabledFillColor;

  /// Resting border outline color.
  final Color? borderColor;

  /// Border outline color for disabled or read-only input fields.
  final Color? disabledBorderColor;

  /// Validation error accent color.
  final Color? errorColor;

  /// Color of the `*` required indicator next to field labels.
  final Color? requiredIndicatorColor;

  /// Background tint of input-group trailing addons (such as date/time icons).
  final Color? addonBackgroundColor;

  /// Icon tint inside input-group trailing addons.
  final Color? addonIconColor;

  /// Text style applied to component labels.
  final TextStyle? labelTextStyle;

  /// Text style applied to editable input values.
  final TextStyle? inputTextStyle;

  /// Text style applied to disabled/read-only input values (preserving crisp
  /// contrast instead of washed-out Material disabled opacity).
  final TextStyle? disabledTextStyle;

  /// Text style applied to placeholder hints inside empty inputs.
  final TextStyle? hintTextStyle;

  /// Text style applied to helper descriptions beneath inputs.
  final TextStyle? descriptionTextStyle;

  /// Text style applied to validation error messages.
  final TextStyle? errorTextStyle;

  /// Whether user-typed Arabic-Indic (`٠-٩` / `۰-۹`) digits are automatically
  /// normalized to standard Western digits (`0123456789`).
  final bool normalizeDigitsToWestern;

  /// Resolves the value [TextStyle] for editable or read-only inputs.
  TextStyle effectiveInputTextStyle(
    BuildContext context, {
    required bool isReadOnly,
  }) {
    final base = Theme.of(context).textTheme.bodyMedium ?? const TextStyle();
    final scheme = Theme.of(context).colorScheme;
    if (isReadOnly) {
      return disabledTextStyle ??
          base.copyWith(color: scheme.onSurface, fontWeight: FontWeight.w700);
    }
    return inputTextStyle ??
        base.copyWith(color: scheme.onSurface, fontWeight: FontWeight.w600);
  }

  /// Resolves the placeholder [TextStyle] for empty inputs.
  TextStyle effectiveHintTextStyle(BuildContext context) {
    final base = Theme.of(context).textTheme.bodyMedium ?? const TextStyle();
    final scheme = Theme.of(context).colorScheme;
    return hintTextStyle ??
        base.copyWith(
          color: scheme.onSurfaceVariant,
          fontWeight: FontWeight.w500,
        );
  }

  /// Builds a consistent Material 3 [InputDecoration] for [context].
  InputDecoration buildInputDecoration(
    BuildContext context, {
    String? hintText,
    Widget? prefixIcon,
    String? prefixText,
    Widget? suffixIcon,
    String? suffixText,
    bool hasError = false,
    bool enabled = true,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final radius = BorderRadius.circular(inputBorderRadius);
    final activePrimary = primaryColor ?? scheme.primary;
    final activeBorder = borderColor ?? scheme.outlineVariant;
    final inactiveBorder =
        disabledBorderColor ?? activeBorder.withValues(alpha: 0.75);
    final activeError = errorColor ?? scheme.error;
    final editableFill = inputFillColor ?? scheme.surfaceContainerLowest;
    final inactiveFill =
        disabledFillColor ??
        (Theme.of(context).brightness == Brightness.dark
            ? scheme.surfaceContainerHighest.withValues(alpha: 0.30)
            : const Color(0xFFF1F4F9));
    final hasPrefixText = prefixText != null && prefixText.isNotEmpty;
    final hasSuffixText = suffixText != null && suffixText.isNotEmpty;
    final affixStyle = Theme.of(context).textTheme.bodyMedium
        ?.copyWith(color: scheme.onSurfaceVariant, fontWeight: FontWeight.w600);
    final usePrefixAffix = hasPrefixText && prefixIcon == null;
    final useSuffixAffix = hasSuffixText && suffixIcon == null;

    final restingBorderSide = BorderSide(
      color: hasError ? activeError : (enabled ? activeBorder : inactiveBorder),
      width: hasError ? 1.4 : 1.0,
    );

    return InputDecoration(
      isDense: true,
      filled: true,
      enabled: enabled,
      fillColor: enabled ? editableFill : inactiveFill,
      hintText: (hintText != null && hintText.isNotEmpty) ? hintText : null,
      hintStyle: effectiveHintTextStyle(context),
      prefixIcon: usePrefixAffix
          ? _AffixLabel(text: prefixText, style: affixStyle, isLeading: true)
          : prefixIcon,
      prefixIconConstraints: usePrefixAffix
          ? const BoxConstraints(minWidth: 0, minHeight: 0)
          : null,
      prefixText: (hasPrefixText && !usePrefixAffix) ? '$prefixText ' : null,
      suffixIcon: useSuffixAffix
          ? _AffixLabel(text: suffixText, style: affixStyle, isLeading: false)
          : suffixIcon,
      suffixIconConstraints: useSuffixAffix
          ? const BoxConstraints(minWidth: 0, minHeight: 0)
          : null,
      suffixText: (hasSuffixText && !useSuffixAffix) ? ' $suffixText' : null,
      contentPadding: contentPadding,
      border: OutlineInputBorder(
        borderRadius: radius,
        borderSide: restingBorderSide,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: restingBorderSide,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(
          color: hasError
              ? activeError
              : (enabled ? activePrimary : inactiveBorder),
          width: enabled ? 1.6 : 1.0,
        ),
      ),
      disabledBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: inactiveBorder),
      ),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FormioThemeData &&
          other.visualStyle == visualStyle &&
          other.fieldSpacing == fieldSpacing &&
          other.columnGap == columnGap &&
          other.inputBorderRadius == inputBorderRadius &&
          other.panelBorderRadius == panelBorderRadius &&
          other.panelPadding == panelPadding &&
          other.contentPadding == contentPadding &&
          other.primaryColor == primaryColor &&
          other.surfaceColor == surfaceColor &&
          other.inputFillColor == inputFillColor &&
          other.disabledFillColor == disabledFillColor &&
          other.borderColor == borderColor &&
          other.disabledBorderColor == disabledBorderColor &&
          other.errorColor == errorColor &&
          other.requiredIndicatorColor == requiredIndicatorColor &&
          other.addonBackgroundColor == addonBackgroundColor &&
          other.addonIconColor == addonIconColor &&
          other.labelTextStyle == labelTextStyle &&
          other.inputTextStyle == inputTextStyle &&
          other.disabledTextStyle == disabledTextStyle &&
          other.hintTextStyle == hintTextStyle &&
          other.descriptionTextStyle == descriptionTextStyle &&
          other.errorTextStyle == errorTextStyle &&
          other.normalizeDigitsToWestern == normalizeDigitsToWestern);

  @override
  int get hashCode => Object.hashAll(<Object?>[
    visualStyle,
    fieldSpacing,
    columnGap,
    inputBorderRadius,
    panelBorderRadius,
    panelPadding,
    contentPadding,
    primaryColor,
    surfaceColor,
    inputFillColor,
    disabledFillColor,
    borderColor,
    disabledBorderColor,
    errorColor,
    requiredIndicatorColor,
    addonBackgroundColor,
    addonIconColor,
    labelTextStyle,
    inputTextStyle,
    disabledTextStyle,
    hintTextStyle,
    descriptionTextStyle,
    errorTextStyle,
    normalizeDigitsToWestern,
  ]);

  /// Creates a copy of this theme with selectively overridden properties.
  FormioThemeData copyWith({
    FormioVisualStyle? visualStyle,
    double? fieldSpacing,
    double? columnGap,
    double? inputBorderRadius,
    double? panelBorderRadius,
    EdgeInsetsGeometry? panelPadding,
    EdgeInsetsGeometry? contentPadding,
    Color? primaryColor,
    Color? surfaceColor,
    Color? inputFillColor,
    Color? disabledFillColor,
    Color? borderColor,
    Color? disabledBorderColor,
    Color? errorColor,
    Color? requiredIndicatorColor,
    Color? addonBackgroundColor,
    Color? addonIconColor,
    TextStyle? labelTextStyle,
    TextStyle? inputTextStyle,
    TextStyle? disabledTextStyle,
    TextStyle? hintTextStyle,
    TextStyle? descriptionTextStyle,
    TextStyle? errorTextStyle,
    bool? normalizeDigitsToWestern,
  }) {
    return FormioThemeData(
      visualStyle: visualStyle ?? this.visualStyle,
      fieldSpacing: fieldSpacing ?? this.fieldSpacing,
      columnGap: columnGap ?? this.columnGap,
      inputBorderRadius: inputBorderRadius ?? this.inputBorderRadius,
      panelBorderRadius: panelBorderRadius ?? this.panelBorderRadius,
      panelPadding: panelPadding ?? this.panelPadding,
      contentPadding: contentPadding ?? this.contentPadding,
      primaryColor: primaryColor ?? this.primaryColor,
      surfaceColor: surfaceColor ?? this.surfaceColor,
      inputFillColor: inputFillColor ?? this.inputFillColor,
      disabledFillColor: disabledFillColor ?? this.disabledFillColor,
      borderColor: borderColor ?? this.borderColor,
      disabledBorderColor: disabledBorderColor ?? this.disabledBorderColor,
      errorColor: errorColor ?? this.errorColor,
      requiredIndicatorColor:
          requiredIndicatorColor ?? this.requiredIndicatorColor,
      addonBackgroundColor: addonBackgroundColor ?? this.addonBackgroundColor,
      addonIconColor: addonIconColor ?? this.addonIconColor,
      labelTextStyle: labelTextStyle ?? this.labelTextStyle,
      inputTextStyle: inputTextStyle ?? this.inputTextStyle,
      disabledTextStyle: disabledTextStyle ?? this.disabledTextStyle,
      hintTextStyle: hintTextStyle ?? this.hintTextStyle,
      descriptionTextStyle: descriptionTextStyle ?? this.descriptionTextStyle,
      errorTextStyle: errorTextStyle ?? this.errorTextStyle,
      normalizeDigitsToWestern:
          normalizeDigitsToWestern ?? this.normalizeDigitsToWestern,
    );
  }
}

/// Always-visible prefix/suffix adornment (Material hides `prefixText` and
/// `suffixText` on empty unfocused inputs, which hides units such as `+966`
/// or `SAR` exactly when users need them).
class _AffixLabel extends StatelessWidget {
  const _AffixLabel({
    required this.text,
    required this.style,
    required this.isLeading,
  });

  static final RegExp _latinOnly = RegExp(r'^[\x00-\x7F]+$');

  final String text;
  final TextStyle? style;
  final bool isLeading;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: isLeading
          ? const EdgeInsetsDirectional.only(start: 14, end: 6)
          : const EdgeInsetsDirectional.only(start: 6, end: 14),
      child: Text(
        text,
        style: style,
        textDirection: _latinOnly.hasMatch(text) ? TextDirection.ltr : null,
      ),
    );
  }
}
