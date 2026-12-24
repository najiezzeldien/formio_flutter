import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'formio_visual_style.dart';

/// Design tokens controlling spacing, corner radii, surfaces, and borders of
/// all rendered Form.io components.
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
      vertical: 14.0,
    ),
    this.primaryColor,
    this.surfaceColor,
    this.inputFillColor,
    this.borderColor,
    this.errorColor,
    this.requiredIndicatorColor,
    this.labelTextStyle,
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
      borderColor: scheme.outlineVariant,
      errorColor: scheme.error,
      requiredIndicatorColor: scheme.error,
      labelTextStyle: materialTheme.textTheme.titleSmall?.copyWith(
        fontWeight: FontWeight.w600,
        color: scheme.onSurface,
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

  /// Fill color inside input fields.
  final Color? inputFillColor;

  /// Resting border outline color.
  final Color? borderColor;

  /// Validation error accent color.
  final Color? errorColor;

  /// Color of the `*` required indicator next to field labels.
  final Color? requiredIndicatorColor;

  /// Text style applied to component labels.
  final TextStyle? labelTextStyle;

  /// Text style applied to helper descriptions beneath inputs.
  final TextStyle? descriptionTextStyle;

  /// Text style applied to validation error messages.
  final TextStyle? errorTextStyle;

  /// Whether user-typed Arabic-Indic (`٠-٩` / `۰-۹`) digits are automatically
  /// normalized to standard Western digits (`0123456789`).
  final bool normalizeDigitsToWestern;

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
    final activeError = errorColor ?? scheme.error;
    final fill = inputFillColor ?? scheme.surfaceContainerLowest;
    final hasPrefixText = prefixText != null && prefixText.isNotEmpty;
    final hasSuffixText = suffixText != null && suffixText.isNotEmpty;
    final affixStyle = Theme.of(context).textTheme.bodyLarge
        ?.copyWith(color: scheme.onSurfaceVariant);
    final usePrefixAffix = hasPrefixText && prefixIcon == null;
    final useSuffixAffix = hasSuffixText && suffixIcon == null;

    return InputDecoration(
      isDense: true,
      filled: true,
      enabled: enabled,
      fillColor: enabled ? fill : scheme.onSurface.withValues(alpha: 0.04),
      hintText: (hintText != null && hintText.isNotEmpty) ? hintText : null,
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
        borderSide: BorderSide(color: hasError ? activeError : activeBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(
          color: hasError ? activeError : activeBorder,
          width: hasError ? 1.4 : 1.0,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(
          color: hasError ? activeError : activePrimary,
          width: 1.8,
        ),
      ),
      disabledBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: activeBorder.withValues(alpha: 0.5)),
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
          other.borderColor == borderColor &&
          other.errorColor == errorColor &&
          other.requiredIndicatorColor == requiredIndicatorColor &&
          other.labelTextStyle == labelTextStyle &&
          other.descriptionTextStyle == descriptionTextStyle &&
          other.errorTextStyle == errorTextStyle &&
          other.normalizeDigitsToWestern == normalizeDigitsToWestern);

  @override
  int get hashCode => Object.hash(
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
    borderColor,
    errorColor,
    requiredIndicatorColor,
    labelTextStyle,
    descriptionTextStyle,
    errorTextStyle,
    normalizeDigitsToWestern,
  );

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
    Color? borderColor,
    Color? errorColor,
    Color? requiredIndicatorColor,
    TextStyle? labelTextStyle,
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
      borderColor: borderColor ?? this.borderColor,
      errorColor: errorColor ?? this.errorColor,
      requiredIndicatorColor:
          requiredIndicatorColor ?? this.requiredIndicatorColor,
      labelTextStyle: labelTextStyle ?? this.labelTextStyle,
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
