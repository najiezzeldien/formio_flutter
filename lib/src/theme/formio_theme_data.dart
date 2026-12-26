import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'formio_data_grid_presentation.dart';
import 'formio_file_presentation.dart';
import 'formio_radio_layout.dart';
import 'formio_select_presentation.dart';
import 'formio_survey_presentation.dart';
import 'formio_visual_style.dart';

/// Design tokens controlling layout modes, spacing, corner radii, surfaces,
/// gradients, borders, shadows, and typography of all rendered Form.io
/// components across Light and Dark themes.
@immutable
class FormioThemeData with Diagnosticable {
  /// Creates a customizable [FormioThemeData] token set adaptable to any
  /// Flutter design system.
  const FormioThemeData({
    this.visualStyle = FormioVisualStyle.adaptive,
    this.radioLayout = FormioRadioLayout.auto,
    this.selectPresentation = FormioSelectPresentation.anchored,
    this.dataGridPresentation = FormioDataGridPresentation.adaptive,
    this.surveyPresentation = FormioSurveyPresentation.adaptive,
    this.filePresentation = FormioFilePresentation.dropzone,
    this.compactBreakpoint = 640.0,
    this.dataGridMinColumnWidth = 152.0,
    this.fieldSpacing = 16.0,
    this.columnGap = 14.0,
    this.inputBorderRadius = 12.0,
    this.panelBorderRadius = 16.0,
    this.focusedBorderWidth = 1.6,
    this.showFocusRing = true,
    this.suppressSubmitButton = false,
    this.panelPadding = const EdgeInsetsDirectional.all(16.0),
    this.panelHeaderPadding = const EdgeInsetsDirectional.symmetric(
      horizontal: 16.0,
      vertical: 12.0,
    ),
    this.contentPadding = const EdgeInsetsDirectional.symmetric(
      horizontal: 14.0,
      vertical: 12.0,
    ),
    this.primaryColor,
    this.onPrimaryColor,
    this.surfaceColor,
    this.inputFillColor,
    this.disabledFillColor,
    this.borderColor,
    this.focusedBorderColor,
    this.disabledBorderColor,
    this.errorColor,
    this.requiredIndicatorColor,
    this.addonBackgroundColor,
    this.addonIconColor,
    this.panelHeaderBackgroundColor,
    this.panelHeaderGradient,
    this.panelHeaderBorderColor,
    this.panelHeaderAccentBorder,
    this.panelBoxShadow,
    this.primaryButtonGradient,
    this.primaryButtonBoxShadow,
    this.tableHeaderBackgroundColor,
    this.tableHeaderGradient,
    this.tableBorderColor,
    this.dropzoneBackgroundColor,
    this.dropzoneBorderColor,
    this.dropzoneAccentColor,
    this.dropdownShadowColor,
    this.signatureInkColor,
    this.fontFamily,
    this.fontFamilyFallback,
    this.labelTextStyle,
    this.inputTextStyle,
    this.disabledTextStyle,
    this.hintTextStyle,
    this.descriptionTextStyle,
    this.errorTextStyle,
    this.panelTitleTextStyle,
    this.optionTextStyle,
    this.tableHeaderTextStyle,
    this.buttonTextStyle,
    this.viewerLabelTextStyle,
    this.viewerValueTextStyle,
    this.normalizeDigitsToWestern = true,
  });

  /// Derives harmonious tokens from the ambient Material [ThemeData] in both
  /// Light and Dark brightness modes, inheriting its active font configuration.
  factory FormioThemeData.fromMaterialTheme(ThemeData materialTheme) {
    final scheme = materialTheme.colorScheme;
    final isDark = materialTheme.brightness == Brightness.dark;
    final bodyStyle = materialTheme.textTheme.bodyMedium;
    return FormioThemeData(
      primaryColor: scheme.primary,
      onPrimaryColor: scheme.onPrimary,
      surfaceColor: isDark ? scheme.surfaceContainerLow : scheme.surface,
      inputFillColor: isDark
          ? scheme.surfaceContainerHighest.withValues(alpha: 0.45)
          : scheme.surfaceContainerLowest,
      disabledFillColor: isDark
          ? scheme.surfaceContainerHighest.withValues(alpha: 0.28)
          : const Color(0xFFF1F4F9),
      borderColor: scheme.outlineVariant,
      focusedBorderColor: scheme.primary,
      disabledBorderColor: isDark
          ? scheme.outlineVariant.withValues(alpha: 0.6)
          : const Color(0xFFE2E8F0),
      errorColor: scheme.error,
      requiredIndicatorColor: scheme.error,
      fontFamily: bodyStyle?.fontFamily,
      fontFamilyFallback: bodyStyle?.fontFamilyFallback,
      labelTextStyle: materialTheme.textTheme.titleSmall?.copyWith(
        fontWeight: FontWeight.w600,
        color: scheme.onSurface,
      ),
      inputTextStyle: bodyStyle?.copyWith(
        fontWeight: FontWeight.w600,
        color: scheme.onSurface,
      ),
      disabledTextStyle: bodyStyle?.copyWith(
        fontWeight: FontWeight.w700,
        color: scheme.onSurface,
      ),
      hintTextStyle: bodyStyle?.copyWith(color: scheme.onSurfaceVariant),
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

  /// Layout strategy for `radio` groups (`auto`, `inline`, or `stacked`).
  final FormioRadioLayout radioLayout;

  /// Dropdown presentation mode for `select` fields (`anchored` or `bottomSheet`).
  final FormioSelectPresentation selectPresentation;

  /// Layout presentation mode for `datagrid` and `editgrid` fields.
  final FormioDataGridPresentation dataGridPresentation;

  /// Layout presentation mode for `survey` evaluation fields.
  final FormioSurveyPresentation surveyPresentation;

  /// Trigger presentation mode for `file` upload fields.
  final FormioFilePresentation filePresentation;

  /// Responsive width threshold (in logical pixels) below which multi-column
  /// `columns`, `table` rows, and `adaptive` grids/surveys stack vertically.
  final double compactBreakpoint;

  /// Minimum width of each column when `datagrid` renders in table mode.
  final double dataGridMinColumnWidth;

  /// Vertical distance between consecutive form components.
  final double fieldSpacing;

  /// Horizontal gap between responsive grid columns.
  final double columnGap;

  /// Corner radius applied to input borders, chips, and signature boxes.
  final double inputBorderRadius;

  /// Corner radius applied to panels, fieldsets, and repeating grid cards.
  final double panelBorderRadius;

  /// Stroke width of focused input outlines.
  final double focusedBorderWidth;

  /// Whether open/focused custom selectors render a subtle outer focus halo.
  final bool showFocusRing;

  /// Whether schema-embedded `action: "submit"` buttons are hidden in standard
  /// (non-wizard) forms when the host screen provides its own submit bar.
  final bool suppressSubmitButton;

  /// Internal padding of `panel`, `fieldset`, and `well` body containers.
  final EdgeInsetsGeometry panelPadding;

  /// Internal padding of styled `panel` and `fieldset` header bars.
  final EdgeInsetsGeometry panelHeaderPadding;

  /// Internal padding of text, date/time, and dropdown inputs.
  final EdgeInsetsGeometry contentPadding;

  /// Accent color overriding [ColorScheme.primary].
  final Color? primaryColor;

  /// Foreground color rendered on top of [primaryColor] buttons and badges.
  final Color? onPrimaryColor;

  /// Card/panel background color overriding [ColorScheme.surface].
  final Color? surfaceColor;

  /// Fill color inside editable input fields.
  final Color? inputFillColor;

  /// Fill color inside disabled or read-only input fields.
  final Color? disabledFillColor;

  /// Resting border outline color.
  final Color? borderColor;

  /// Focused border outline color (defaults to [primaryColor]).
  final Color? focusedBorderColor;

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

  /// Optional solid fill color for full-bleed `panel` / `fieldset` header bars.
  final Color? panelHeaderBackgroundColor;

  /// Optional gradient fill for full-bleed `panel` / `fieldset` header bars.
  final Gradient? panelHeaderGradient;

  /// Optional bottom divider color beneath `panel` / `fieldset` headers.
  final Color? panelHeaderBorderColor;

  /// Optional directional accent border (e.g. a 4px start accent stripe) on
  /// `panel` / `fieldset` headers.
  final BorderDirectional? panelHeaderAccentBorder;

  /// Optional elevation shadow list applied to `panel` / `fieldset` cards.
  final List<BoxShadow>? panelBoxShadow;

  /// Optional gradient applied to primary submit and add-row action buttons.
  final Gradient? primaryButtonGradient;

  /// Optional shadow list applied when [primaryButtonGradient] is active.
  final List<BoxShadow>? primaryButtonBoxShadow;

  /// Optional solid fill color for `datagrid` and `survey` table headers.
  final Color? tableHeaderBackgroundColor;

  /// Optional gradient fill for `datagrid` and `survey` table headers.
  final Gradient? tableHeaderGradient;

  /// Optional gridline border color for `datagrid` and `survey` tables.
  final Color? tableBorderColor;

  /// Optional fill color for `file` upload dropzones.
  final Color? dropzoneBackgroundColor;

  /// Optional border color for `file` upload dropzones.
  final Color? dropzoneBorderColor;

  /// Optional icon and label accent color inside `file` upload dropzones.
  final Color? dropzoneAccentColor;

  /// Optional shadow color for anchored dropdown menus.
  final Color? dropdownShadowColor;

  /// Optional stroke color used when drawing and exporting `signature` ink.
  final Color? signatureInkColor;

  /// Optional font family propagated across all Form.io labels, inputs, chips,
  /// buttons, overlays, wizard headers, and submission viewer rows.
  final String? fontFamily;

  /// Optional ordered fallback font families paired with [fontFamily].
  final List<String>? fontFamilyFallback;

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

  /// Text style applied to `panel`, `fieldset`, wizard, and viewer titles.
  final TextStyle? panelTitleTextStyle;

  /// Text style applied to radio options, dropdown items, and chips.
  final TextStyle? optionTextStyle;

  /// Text style applied to `datagrid` and `survey` table column headers.
  final TextStyle? tableHeaderTextStyle;

  /// Text style applied to action buttons (submit, reset, add-row, wizard).
  final TextStyle? buttonTextStyle;

  /// Text style applied to field labels inside `FormioSubmissionViewer`.
  final TextStyle? viewerLabelTextStyle;

  /// Text style applied to formatted values inside `FormioSubmissionViewer`.
  final TextStyle? viewerValueTextStyle;

  /// Whether user-typed Arabic-Indic (`٠-٩` / `۰-۹`) digits are automatically
  /// normalized to standard Western digits (`0123456789`).
  final bool normalizeDigitsToWestern;

  /// Whether `panel` and `fieldset` cards should render a full-bleed styled
  /// header bar instead of an inline padded title + divider.
  bool get hasStyledPanelHeader =>
      panelHeaderGradient != null ||
      panelHeaderBackgroundColor != null ||
      panelHeaderAccentBorder != null;

  /// Resolves the active brand accent color safely for Light and Dark modes.
  Color resolvePrimaryColor(BuildContext context) =>
      primaryColor ?? Theme.of(context).colorScheme.primary;

  /// Resolves the foreground color rendered on top of [resolvePrimaryColor].
  Color resolveOnPrimaryColor(BuildContext context) =>
      onPrimaryColor ?? Theme.of(context).colorScheme.onPrimary;

  /// Resolves the card/panel surface color safely for Light and Dark modes.
  Color resolveSurfaceColor(BuildContext context) {
    if (surfaceColor != null) return surfaceColor!;
    final theme = Theme.of(context);
    return theme.brightness == Brightness.dark
        ? theme.colorScheme.surfaceContainerLow
        : theme.colorScheme.surface;
  }

  /// Resolves the editable input fill color safely for Light and Dark modes.
  Color resolveInputFillColor(BuildContext context) {
    if (inputFillColor != null) return inputFillColor!;
    final theme = Theme.of(context);
    return theme.brightness == Brightness.dark
        ? theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.45)
        : theme.colorScheme.surfaceContainerLowest;
  }

  /// Resolves the disabled/read-only fill color safely for Light and Dark modes.
  Color resolveDisabledFillColor(BuildContext context) {
    if (disabledFillColor != null) return disabledFillColor!;
    final theme = Theme.of(context);
    return theme.brightness == Brightness.dark
        ? theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.28)
        : const Color(0xFFF1F4F9);
  }

  /// Resolves the resting input/card border color safely for Light and Dark modes.
  Color resolveBorderColor(BuildContext context) =>
      borderColor ?? Theme.of(context).colorScheme.outlineVariant;

  /// Resolves the focused input border color safely for Light and Dark modes.
  Color resolveFocusedBorderColor(BuildContext context) =>
      focusedBorderColor ?? resolvePrimaryColor(context);

  /// Resolves the disabled input border color safely for Light and Dark modes.
  Color resolveDisabledBorderColor(BuildContext context) {
    if (disabledBorderColor != null) return disabledBorderColor!;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return isDark
        ? resolveBorderColor(context).withValues(alpha: 0.6)
        : const Color(0xFFE2E8F0);
  }

  /// Resolves the validation error color safely for Light and Dark modes.
  Color resolveErrorColor(BuildContext context) =>
      errorColor ?? Theme.of(context).colorScheme.error;

  /// Resolves the required `*` indicator color safely for Light and Dark modes.
  Color resolveRequiredIndicatorColor(BuildContext context) =>
      requiredIndicatorColor ?? resolveErrorColor(context);

  /// Resolves the gridline border color for `datagrid` and `survey` tables.
  Color resolveTableBorderColor(BuildContext context) =>
      tableBorderColor ?? resolveBorderColor(context);

  /// Resolves the header fill color for `datagrid` and `survey` tables.
  Color resolveTableHeaderBackgroundColor(BuildContext context) {
    if (tableHeaderBackgroundColor != null) return tableHeaderBackgroundColor!;
    final theme = Theme.of(context);
    return theme.brightness == Brightness.dark
        ? theme.colorScheme.surfaceContainerHigh
        : theme.colorScheme.surfaceContainerLow;
  }

  /// Resolves the background fill of `file` upload dropzones.
  Color resolveDropzoneBackgroundColor(BuildContext context) {
    if (dropzoneBackgroundColor != null) return dropzoneBackgroundColor!;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return resolvePrimaryColor(context).withValues(alpha: isDark ? 0.12 : 0.05);
  }

  /// Resolves the border color of `file` upload dropzones.
  Color resolveDropzoneBorderColor(BuildContext context) {
    if (dropzoneBorderColor != null) return dropzoneBorderColor!;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return resolvePrimaryColor(context).withValues(alpha: isDark ? 0.45 : 0.35);
  }

  /// Resolves the accent color of icons and labels inside `file` dropzones.
  Color resolveDropzoneAccentColor(BuildContext context) =>
      dropzoneAccentColor ?? resolvePrimaryColor(context);

  /// Resolves the shadow color of anchored dropdown overlays.
  Color resolveDropdownShadowColor(BuildContext context) {
    if (dropdownShadowColor != null) return dropdownShadowColor!;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return theme.colorScheme.shadow.withValues(alpha: isDark ? 0.42 : 0.14);
  }

  /// Applies [fontFamily] and [fontFamilyFallback] to [style].
  ///
  /// When [overrideExistingFamily] is `true`, [fontFamily] replaces any default
  /// platform font (such as Material's default `'Roboto'`) on [style]. When
  /// `false`, an explicit `style.fontFamily` set on a custom token takes
  /// precedence over [fontFamily].
  TextStyle applyFont(TextStyle? style, {bool overrideExistingFamily = false}) {
    final base = style ?? const TextStyle();
    if (fontFamily == null && fontFamilyFallback == null) {
      return base;
    }
    final targetFamily = overrideExistingFamily
        ? (fontFamily ?? base.fontFamily)
        : (base.fontFamily ?? fontFamily);
    final targetFallback = overrideExistingFamily
        ? (fontFamilyFallback ?? base.fontFamilyFallback)
        : (base.fontFamilyFallback ?? fontFamilyFallback);
    if (targetFamily == base.fontFamily &&
        listEquals(targetFallback, base.fontFamilyFallback)) {
      return base;
    }
    return base.copyWith(
      fontFamily: targetFamily,
      fontFamilyFallback: targetFallback,
    );
  }

  TextStyle _resolveStyle({
    required TextStyle? tokenStyle,
    required TextStyle fallbackBase,
  }) {
    final adjustedBase = applyFont(fallbackBase, overrideExistingFamily: true);
    if (tokenStyle == null) return adjustedBase;
    return applyFont(adjustedBase.merge(tokenStyle));
  }

  /// Resolves the field label [TextStyle].
  TextStyle effectiveLabelTextStyle(BuildContext context) {
    final theme = Theme.of(context);
    final base = (theme.textTheme.titleSmall ?? const TextStyle()).copyWith(
      color: theme.colorScheme.onSurface,
      fontWeight: FontWeight.w600,
    );
    return _resolveStyle(tokenStyle: labelTextStyle, fallbackBase: base);
  }

  /// Resolves the value [TextStyle] for editable or read-only inputs.
  TextStyle effectiveInputTextStyle(
    BuildContext context, {
    required bool isReadOnly,
  }) {
    final theme = Theme.of(context);
    final base = (theme.textTheme.bodyMedium ?? const TextStyle()).copyWith(
      color: theme.colorScheme.onSurface,
      fontWeight: isReadOnly ? FontWeight.w700 : FontWeight.w600,
    );
    return _resolveStyle(
      tokenStyle: isReadOnly ? disabledTextStyle : inputTextStyle,
      fallbackBase: base,
    );
  }

  /// Resolves the placeholder [TextStyle] for empty inputs.
  TextStyle effectiveHintTextStyle(BuildContext context) {
    final theme = Theme.of(context);
    final base = (theme.textTheme.bodyMedium ?? const TextStyle()).copyWith(
      color: theme.colorScheme.onSurfaceVariant,
      fontWeight: FontWeight.w500,
    );
    return _resolveStyle(tokenStyle: hintTextStyle, fallbackBase: base);
  }

  /// Resolves the helper description [TextStyle] beneath fields.
  TextStyle effectiveDescriptionTextStyle(BuildContext context) {
    final theme = Theme.of(context);
    final base = (theme.textTheme.bodySmall ?? const TextStyle()).copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return _resolveStyle(tokenStyle: descriptionTextStyle, fallbackBase: base);
  }

  /// Resolves the validation error [TextStyle] beneath invalid fields.
  TextStyle effectiveErrorTextStyle(BuildContext context) {
    final theme = Theme.of(context);
    final base = (theme.textTheme.bodySmall ?? const TextStyle()).copyWith(
      color: resolveErrorColor(context),
      fontWeight: FontWeight.w600,
    );
    return _resolveStyle(tokenStyle: errorTextStyle, fallbackBase: base);
  }

  /// Resolves the header title [TextStyle] for panels, wizards, and sections.
  TextStyle effectivePanelTitleTextStyle(BuildContext context) {
    final theme = Theme.of(context);
    final base = (theme.textTheme.titleMedium ?? const TextStyle()).copyWith(
      color: theme.colorScheme.onSurface,
      fontWeight: FontWeight.w700,
    );
    return _resolveStyle(tokenStyle: panelTitleTextStyle, fallbackBase: base);
  }

  /// Resolves the [TextStyle] for radio labels, dropdown options, and chips.
  TextStyle effectiveOptionTextStyle(
    BuildContext context, {
    bool isSelected = false,
    bool isDisabled = false,
  }) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final defaultColor = isDisabled
        ? scheme.onSurfaceVariant.withValues(alpha: 0.55)
        : (isSelected ? resolvePrimaryColor(context) : scheme.onSurface);
    final base = (theme.textTheme.bodyMedium ?? const TextStyle()).copyWith(
      color: defaultColor,
      fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
    );
    final resolved = _resolveStyle(
      tokenStyle: optionTextStyle,
      fallbackBase: base,
    );
    if (isDisabled || isSelected) {
      return resolved.copyWith(
        color: defaultColor,
        fontWeight: isSelected ? FontWeight.w700 : resolved.fontWeight,
      );
    }
    return resolved;
  }

  /// Resolves the column header [TextStyle] for `datagrid` and `survey` tables.
  TextStyle effectiveTableHeaderTextStyle(BuildContext context) {
    final theme = Theme.of(context);
    final base = (theme.textTheme.bodySmall ?? const TextStyle()).copyWith(
      color: theme.colorScheme.onSurface,
      fontWeight: FontWeight.w700,
      fontSize: 13,
    );
    return _resolveStyle(tokenStyle: tableHeaderTextStyle, fallbackBase: base);
  }

  /// Resolves the label [TextStyle] for action buttons.
  TextStyle effectiveButtonTextStyle(
    BuildContext context, {
    Color? foregroundColor,
  }) {
    final theme = Theme.of(context);
    final base = (theme.textTheme.labelLarge ?? const TextStyle()).copyWith(
      color: foregroundColor,
      fontWeight: FontWeight.w700,
    );
    final resolved = _resolveStyle(
      tokenStyle: buttonTextStyle,
      fallbackBase: base,
    );
    return foregroundColor != null
        ? resolved.copyWith(color: foregroundColor)
        : resolved;
  }

  /// Resolves the key label [TextStyle] in `FormioSubmissionViewer`.
  TextStyle effectiveViewerLabelTextStyle(BuildContext context) {
    final theme = Theme.of(context);
    final base = (theme.textTheme.bodySmall ?? const TextStyle()).copyWith(
      color: theme.colorScheme.onSurfaceVariant,
      fontWeight: FontWeight.w600,
    );
    return _resolveStyle(tokenStyle: viewerLabelTextStyle, fallbackBase: base);
  }

  /// Resolves the formatted value [TextStyle] in `FormioSubmissionViewer`.
  TextStyle effectiveViewerValueTextStyle(BuildContext context) {
    final theme = Theme.of(context);
    final base = (theme.textTheme.bodyMedium ?? const TextStyle()).copyWith(
      color: theme.colorScheme.onSurface,
      fontWeight: FontWeight.w600,
    );
    return _resolveStyle(tokenStyle: viewerValueTextStyle, fallbackBase: base);
  }

  /// Builds a consistent Material 3 [InputDecoration] for [context].
  InputDecoration buildInputDecoration(
    BuildContext context, {
    String? hintText,
    Widget? prefixIcon,
    String? prefixText,
    String? prefixIconName,
    Widget? suffixIcon,
    String? suffixText,
    String? suffixIconName,
    bool hasError = false,
    bool enabled = true,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final radius = BorderRadius.circular(inputBorderRadius);
    final activeFocused = resolveFocusedBorderColor(context);
    final activeBorder = resolveBorderColor(context);
    final inactiveBorder = resolveDisabledBorderColor(context);
    final activeError = resolveErrorColor(context);
    final editableFill = resolveInputFillColor(context);
    final inactiveFill = resolveDisabledFillColor(context);
    final hasPrefixText = prefixText != null && prefixText.isNotEmpty;
    final hasSuffixText = suffixText != null && suffixText.isNotEmpty;
    final resolvedPrefixIconData = _AffixIcon.resolveIconData(prefixIconName);
    final resolvedSuffixIconData = _AffixIcon.resolveIconData(suffixIconName);
    final iconTint = addonIconColor ?? scheme.onSurfaceVariant;
    final affixStyle = applyFont(
      Theme.of(context).textTheme.bodyMedium?.copyWith(
        color: scheme.onSurfaceVariant,
        fontWeight: FontWeight.w600,
      ),
      overrideExistingFamily: true,
    );
    final usePrefixAffix = hasPrefixText && prefixIcon == null;
    final usePrefixNamedIcon =
        !usePrefixAffix && prefixIcon == null && resolvedPrefixIconData != null;
    final useSuffixAffix = hasSuffixText && suffixIcon == null;
    final useSuffixNamedIcon =
        !useSuffixAffix && suffixIcon == null && resolvedSuffixIconData != null;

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
          : (usePrefixNamedIcon
                ? _AffixIcon(
                    icon: resolvedPrefixIconData,
                    color: iconTint,
                    isLeading: true,
                  )
                : prefixIcon),
      prefixIconConstraints: (usePrefixAffix || usePrefixNamedIcon)
          ? const BoxConstraints(minWidth: 0, minHeight: 0)
          : null,
      prefixText: (hasPrefixText && !usePrefixAffix) ? '$prefixText ' : null,
      suffixIcon: useSuffixAffix
          ? _AffixLabel(text: suffixText, style: affixStyle, isLeading: false)
          : (useSuffixNamedIcon
                ? _AffixIcon(
                    icon: resolvedSuffixIconData,
                    color: iconTint,
                    isLeading: false,
                  )
                : suffixIcon),
      suffixIconConstraints: (useSuffixAffix || useSuffixNamedIcon)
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
              : (enabled ? activeFocused : inactiveBorder),
          width: enabled ? focusedBorderWidth : 1.0,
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
          other.radioLayout == radioLayout &&
          other.selectPresentation == selectPresentation &&
          other.dataGridPresentation == dataGridPresentation &&
          other.surveyPresentation == surveyPresentation &&
          other.filePresentation == filePresentation &&
          other.compactBreakpoint == compactBreakpoint &&
          other.dataGridMinColumnWidth == dataGridMinColumnWidth &&
          other.fieldSpacing == fieldSpacing &&
          other.columnGap == columnGap &&
          other.inputBorderRadius == inputBorderRadius &&
          other.panelBorderRadius == panelBorderRadius &&
          other.focusedBorderWidth == focusedBorderWidth &&
          other.showFocusRing == showFocusRing &&
          other.suppressSubmitButton == suppressSubmitButton &&
          other.panelPadding == panelPadding &&
          other.panelHeaderPadding == panelHeaderPadding &&
          other.contentPadding == contentPadding &&
          other.primaryColor == primaryColor &&
          other.onPrimaryColor == onPrimaryColor &&
          other.surfaceColor == surfaceColor &&
          other.inputFillColor == inputFillColor &&
          other.disabledFillColor == disabledFillColor &&
          other.borderColor == borderColor &&
          other.focusedBorderColor == focusedBorderColor &&
          other.disabledBorderColor == disabledBorderColor &&
          other.errorColor == errorColor &&
          other.requiredIndicatorColor == requiredIndicatorColor &&
          other.addonBackgroundColor == addonBackgroundColor &&
          other.addonIconColor == addonIconColor &&
          other.panelHeaderBackgroundColor == panelHeaderBackgroundColor &&
          other.panelHeaderGradient == panelHeaderGradient &&
          other.panelHeaderBorderColor == panelHeaderBorderColor &&
          other.panelHeaderAccentBorder == panelHeaderAccentBorder &&
          listEquals(other.panelBoxShadow, panelBoxShadow) &&
          other.primaryButtonGradient == primaryButtonGradient &&
          listEquals(other.primaryButtonBoxShadow, primaryButtonBoxShadow) &&
          other.tableHeaderBackgroundColor == tableHeaderBackgroundColor &&
          other.tableHeaderGradient == tableHeaderGradient &&
          other.tableBorderColor == tableBorderColor &&
          other.dropzoneBackgroundColor == dropzoneBackgroundColor &&
          other.dropzoneBorderColor == dropzoneBorderColor &&
          other.dropzoneAccentColor == dropzoneAccentColor &&
          other.dropdownShadowColor == dropdownShadowColor &&
          other.signatureInkColor == signatureInkColor &&
          other.fontFamily == fontFamily &&
          listEquals(other.fontFamilyFallback, fontFamilyFallback) &&
          other.labelTextStyle == labelTextStyle &&
          other.inputTextStyle == inputTextStyle &&
          other.disabledTextStyle == disabledTextStyle &&
          other.hintTextStyle == hintTextStyle &&
          other.descriptionTextStyle == descriptionTextStyle &&
          other.errorTextStyle == errorTextStyle &&
          other.panelTitleTextStyle == panelTitleTextStyle &&
          other.optionTextStyle == optionTextStyle &&
          other.tableHeaderTextStyle == tableHeaderTextStyle &&
          other.buttonTextStyle == buttonTextStyle &&
          other.viewerLabelTextStyle == viewerLabelTextStyle &&
          other.viewerValueTextStyle == viewerValueTextStyle &&
          other.normalizeDigitsToWestern == normalizeDigitsToWestern);

  @override
  int get hashCode => Object.hashAll(<Object?>[
    visualStyle,
    radioLayout,
    selectPresentation,
    dataGridPresentation,
    surveyPresentation,
    filePresentation,
    compactBreakpoint,
    dataGridMinColumnWidth,
    fieldSpacing,
    columnGap,
    inputBorderRadius,
    panelBorderRadius,
    focusedBorderWidth,
    showFocusRing,
    suppressSubmitButton,
    panelPadding,
    panelHeaderPadding,
    contentPadding,
    primaryColor,
    onPrimaryColor,
    surfaceColor,
    inputFillColor,
    disabledFillColor,
    borderColor,
    focusedBorderColor,
    disabledBorderColor,
    errorColor,
    requiredIndicatorColor,
    addonBackgroundColor,
    addonIconColor,
    panelHeaderBackgroundColor,
    panelHeaderGradient,
    panelHeaderBorderColor,
    panelHeaderAccentBorder,
    panelBoxShadow == null ? null : Object.hashAll(panelBoxShadow!),
    primaryButtonGradient,
    primaryButtonBoxShadow == null
        ? null
        : Object.hashAll(primaryButtonBoxShadow!),
    tableHeaderBackgroundColor,
    tableHeaderGradient,
    tableBorderColor,
    dropzoneBackgroundColor,
    dropzoneBorderColor,
    dropzoneAccentColor,
    dropdownShadowColor,
    signatureInkColor,
    fontFamily,
    fontFamilyFallback == null ? null : Object.hashAll(fontFamilyFallback!),
    labelTextStyle,
    inputTextStyle,
    disabledTextStyle,
    hintTextStyle,
    descriptionTextStyle,
    errorTextStyle,
    panelTitleTextStyle,
    optionTextStyle,
    tableHeaderTextStyle,
    buttonTextStyle,
    viewerLabelTextStyle,
    viewerValueTextStyle,
    normalizeDigitsToWestern,
  ]);

  /// Creates a copy of this theme with selectively overridden properties.
  FormioThemeData copyWith({
    FormioVisualStyle? visualStyle,
    FormioRadioLayout? radioLayout,
    FormioSelectPresentation? selectPresentation,
    FormioDataGridPresentation? dataGridPresentation,
    FormioSurveyPresentation? surveyPresentation,
    FormioFilePresentation? filePresentation,
    double? compactBreakpoint,
    double? dataGridMinColumnWidth,
    double? fieldSpacing,
    double? columnGap,
    double? inputBorderRadius,
    double? panelBorderRadius,
    double? focusedBorderWidth,
    bool? showFocusRing,
    bool? suppressSubmitButton,
    EdgeInsetsGeometry? panelPadding,
    EdgeInsetsGeometry? panelHeaderPadding,
    EdgeInsetsGeometry? contentPadding,
    Color? primaryColor,
    Color? onPrimaryColor,
    Color? surfaceColor,
    Color? inputFillColor,
    Color? disabledFillColor,
    Color? borderColor,
    Color? focusedBorderColor,
    Color? disabledBorderColor,
    Color? errorColor,
    Color? requiredIndicatorColor,
    Color? addonBackgroundColor,
    Color? addonIconColor,
    Color? panelHeaderBackgroundColor,
    Gradient? panelHeaderGradient,
    Color? panelHeaderBorderColor,
    BorderDirectional? panelHeaderAccentBorder,
    List<BoxShadow>? panelBoxShadow,
    Gradient? primaryButtonGradient,
    List<BoxShadow>? primaryButtonBoxShadow,
    Color? tableHeaderBackgroundColor,
    Gradient? tableHeaderGradient,
    Color? tableBorderColor,
    Color? dropzoneBackgroundColor,
    Color? dropzoneBorderColor,
    Color? dropzoneAccentColor,
    Color? dropdownShadowColor,
    Color? signatureInkColor,
    String? fontFamily,
    List<String>? fontFamilyFallback,
    TextStyle? labelTextStyle,
    TextStyle? inputTextStyle,
    TextStyle? disabledTextStyle,
    TextStyle? hintTextStyle,
    TextStyle? descriptionTextStyle,
    TextStyle? errorTextStyle,
    TextStyle? panelTitleTextStyle,
    TextStyle? optionTextStyle,
    TextStyle? tableHeaderTextStyle,
    TextStyle? buttonTextStyle,
    TextStyle? viewerLabelTextStyle,
    TextStyle? viewerValueTextStyle,
    bool? normalizeDigitsToWestern,
  }) {
    return FormioThemeData(
      visualStyle: visualStyle ?? this.visualStyle,
      radioLayout: radioLayout ?? this.radioLayout,
      selectPresentation: selectPresentation ?? this.selectPresentation,
      dataGridPresentation: dataGridPresentation ?? this.dataGridPresentation,
      surveyPresentation: surveyPresentation ?? this.surveyPresentation,
      filePresentation: filePresentation ?? this.filePresentation,
      compactBreakpoint: compactBreakpoint ?? this.compactBreakpoint,
      dataGridMinColumnWidth:
          dataGridMinColumnWidth ?? this.dataGridMinColumnWidth,
      fieldSpacing: fieldSpacing ?? this.fieldSpacing,
      columnGap: columnGap ?? this.columnGap,
      inputBorderRadius: inputBorderRadius ?? this.inputBorderRadius,
      panelBorderRadius: panelBorderRadius ?? this.panelBorderRadius,
      focusedBorderWidth: focusedBorderWidth ?? this.focusedBorderWidth,
      showFocusRing: showFocusRing ?? this.showFocusRing,
      suppressSubmitButton: suppressSubmitButton ?? this.suppressSubmitButton,
      panelPadding: panelPadding ?? this.panelPadding,
      panelHeaderPadding: panelHeaderPadding ?? this.panelHeaderPadding,
      contentPadding: contentPadding ?? this.contentPadding,
      primaryColor: primaryColor ?? this.primaryColor,
      onPrimaryColor: onPrimaryColor ?? this.onPrimaryColor,
      surfaceColor: surfaceColor ?? this.surfaceColor,
      inputFillColor: inputFillColor ?? this.inputFillColor,
      disabledFillColor: disabledFillColor ?? this.disabledFillColor,
      borderColor: borderColor ?? this.borderColor,
      focusedBorderColor: focusedBorderColor ?? this.focusedBorderColor,
      disabledBorderColor: disabledBorderColor ?? this.disabledBorderColor,
      errorColor: errorColor ?? this.errorColor,
      requiredIndicatorColor:
          requiredIndicatorColor ?? this.requiredIndicatorColor,
      addonBackgroundColor: addonBackgroundColor ?? this.addonBackgroundColor,
      addonIconColor: addonIconColor ?? this.addonIconColor,
      panelHeaderBackgroundColor:
          panelHeaderBackgroundColor ?? this.panelHeaderBackgroundColor,
      panelHeaderGradient: panelHeaderGradient ?? this.panelHeaderGradient,
      panelHeaderBorderColor:
          panelHeaderBorderColor ?? this.panelHeaderBorderColor,
      panelHeaderAccentBorder:
          panelHeaderAccentBorder ?? this.panelHeaderAccentBorder,
      panelBoxShadow: panelBoxShadow ?? this.panelBoxShadow,
      primaryButtonGradient:
          primaryButtonGradient ?? this.primaryButtonGradient,
      primaryButtonBoxShadow:
          primaryButtonBoxShadow ?? this.primaryButtonBoxShadow,
      tableHeaderBackgroundColor:
          tableHeaderBackgroundColor ?? this.tableHeaderBackgroundColor,
      tableHeaderGradient: tableHeaderGradient ?? this.tableHeaderGradient,
      tableBorderColor: tableBorderColor ?? this.tableBorderColor,
      dropzoneBackgroundColor:
          dropzoneBackgroundColor ?? this.dropzoneBackgroundColor,
      dropzoneBorderColor: dropzoneBorderColor ?? this.dropzoneBorderColor,
      dropzoneAccentColor: dropzoneAccentColor ?? this.dropzoneAccentColor,
      dropdownShadowColor: dropdownShadowColor ?? this.dropdownShadowColor,
      signatureInkColor: signatureInkColor ?? this.signatureInkColor,
      fontFamily: fontFamily ?? this.fontFamily,
      fontFamilyFallback: fontFamilyFallback ?? this.fontFamilyFallback,
      labelTextStyle: labelTextStyle ?? this.labelTextStyle,
      inputTextStyle: inputTextStyle ?? this.inputTextStyle,
      disabledTextStyle: disabledTextStyle ?? this.disabledTextStyle,
      hintTextStyle: hintTextStyle ?? this.hintTextStyle,
      descriptionTextStyle: descriptionTextStyle ?? this.descriptionTextStyle,
      errorTextStyle: errorTextStyle ?? this.errorTextStyle,
      panelTitleTextStyle: panelTitleTextStyle ?? this.panelTitleTextStyle,
      optionTextStyle: optionTextStyle ?? this.optionTextStyle,
      tableHeaderTextStyle: tableHeaderTextStyle ?? this.tableHeaderTextStyle,
      buttonTextStyle: buttonTextStyle ?? this.buttonTextStyle,
      viewerLabelTextStyle: viewerLabelTextStyle ?? this.viewerLabelTextStyle,
      viewerValueTextStyle: viewerValueTextStyle ?? this.viewerValueTextStyle,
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
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 148),
      child: Padding(
        padding: isLeading
            ? const EdgeInsetsDirectional.only(start: 14, end: 6)
            : const EdgeInsetsDirectional.only(start: 6, end: 14),
        child: Text(
          text,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: style,
          textDirection: _latinOnly.hasMatch(text) ? TextDirection.ltr : null,
        ),
      ),
    );
  }
}

/// Compact semantic icon adornment rendered when a Form.io `prefix` or `suffix`
/// embeds FontAwesome / Bootstrap icon HTML (e.g. `<i class="fa fa-calendar">`).
class _AffixIcon extends StatelessWidget {
  const _AffixIcon({
    required this.icon,
    required this.color,
    required this.isLeading,
  });

  final IconData icon;
  final Color color;
  final bool isLeading;

  static IconData? resolveIconData(String? iconName) {
    if (iconName == null || iconName.isEmpty) return null;
    return switch (iconName) {
      'calendar' ||
      'calendar-o' ||
      'calendar-alt' ||
      'calendar-days' ||
      'calendar-event' => Icons.calendar_today_outlined,
      'clock' || 'clock-o' || 'time' => Icons.schedule_rounded,
      'plane' || 'fighter-jet' => Icons.flight_rounded,
      'location-arrow' || 'send' || 'paper-plane' => Icons.near_me_outlined,
      'map-marker' ||
      'map-marker-alt' ||
      'location-dot' ||
      'geo-alt' => Icons.place_outlined,
      'phone' || 'mobile' || 'telephone' => Icons.phone_outlined,
      'envelope' || 'envelope-o' || 'at' => Icons.mail_outline_rounded,
      'user' || 'user-o' || 'person' => Icons.person_outline_rounded,
      'users' || 'people' => Icons.group_outlined,
      'building' || 'building-o' => Icons.business_outlined,
      'briefcase' => Icons.work_outline_rounded,
      'lock' || 'key' => Icons.lock_outline_rounded,
      'link' || 'globe' => Icons.link_rounded,
      'search' => Icons.search_rounded,
      'dollar' ||
      'usd' ||
      'money' ||
      'credit-card' ||
      'cash' => Icons.payments_outlined,
      'percent' || 'percentage' => Icons.percent_rounded,
      'hashtag' => Icons.tag_rounded,
      'file' || 'file-text' || 'file-o' => Icons.description_outlined,
      'info' || 'info-circle' => Icons.info_outline_rounded,
      _ => null,
    };
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: isLeading
          ? const EdgeInsetsDirectional.only(start: 12, end: 8)
          : const EdgeInsetsDirectional.only(start: 8, end: 12),
      child: Icon(icon, size: 18, color: color),
    );
  }
}
