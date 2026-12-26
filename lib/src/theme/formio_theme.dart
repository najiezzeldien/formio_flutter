import 'package:material_ui/material_ui.dart';

import 'formio_theme_data.dart';

/// Inherited widget propagating [FormioThemeData] down the widget subtree.
class FormioTheme extends InheritedTheme {
  /// Creates an inherited [FormioTheme] providing [data] to [child].
  const FormioTheme({required this.data, required super.child, super.key});

  /// Active design tokens for descendant Form.io widgets.
  final FormioThemeData data;

  /// Resolves the nearest [FormioThemeData], or derives one automatically from
  /// `Theme.of(context)` when no ancestor [FormioTheme] is present.
  static FormioThemeData of(BuildContext context) {
    final inherited = context.dependOnInheritedWidgetOfExactType<FormioTheme>();
    if (inherited != null) {
      return inherited.data;
    }
    return FormioThemeData.fromMaterialTheme(Theme.of(context));
  }

  @override
  bool updateShouldNotify(covariant FormioTheme oldWidget) =>
      data != oldWidget.data;

  @override
  Widget wrap(BuildContext context, Widget child) =>
      FormioTheme(data: data, child: child);
}

/// Propagates [FormioThemeData] and any configured `fontFamily` /
/// `fontFamilyFallback` into both [DefaultTextStyle] and the ambient Material
/// [TextTheme], including detached overlay portals and modal sheets.
class FormioStyleScope extends StatelessWidget {
  /// Creates a [FormioStyleScope] wrapping [child].
  const FormioStyleScope({
    required this.theme,
    required this.child,
    this.provideFormioTheme = true,
    this.capturedMaterialTheme,
    super.key,
  });

  /// Active Form.io design tokens to propagate.
  final FormioThemeData theme;

  /// Whether to insert a [FormioTheme] inherited boundary above [child].
  final bool provideFormioTheme;

  /// Optional Material [ThemeData] captured from a trigger's build context so
  /// detached overlays (`OverlayPortal`, modal bottom sheets) preserve the
  /// exact local brightness, color scheme, and typography.
  final ThemeData? capturedMaterialTheme;

  /// Subtree receiving the resolved theme and font styles.
  final Widget child;

  static TextTheme _applyFontToTextTheme(
    TextTheme base,
    FormioThemeData formTheme,
  ) {
    TextStyle? mapSlot(TextStyle? s) =>
        s == null ? null : formTheme.applyFont(s, overrideExistingFamily: true);
    return base.copyWith(
      displayLarge: mapSlot(base.displayLarge),
      displayMedium: mapSlot(base.displayMedium),
      displaySmall: mapSlot(base.displaySmall),
      headlineLarge: mapSlot(base.headlineLarge),
      headlineMedium: mapSlot(base.headlineMedium),
      headlineSmall: mapSlot(base.headlineSmall),
      titleLarge: mapSlot(base.titleLarge),
      titleMedium: mapSlot(base.titleMedium),
      titleSmall: mapSlot(base.titleSmall),
      bodyLarge: mapSlot(base.bodyLarge),
      bodyMedium: mapSlot(base.bodyMedium),
      bodySmall: mapSlot(base.bodySmall),
      labelLarge: mapSlot(base.labelLarge),
      labelMedium: mapSlot(base.labelMedium),
      labelSmall: mapSlot(base.labelSmall),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasCustomFont =
        theme.fontFamily != null || theme.fontFamilyFallback != null;
    Widget result = child;

    if (hasCustomFont) {
      result = DefaultTextStyle.merge(
        style: TextStyle(
          fontFamily: theme.fontFamily,
          fontFamilyFallback: theme.fontFamilyFallback,
        ),
        child: result,
      );
    }

    if (provideFormioTheme) {
      result = FormioTheme(data: theme, child: result);
    }

    if (capturedMaterialTheme != null || hasCustomFont) {
      final baseMaterial = capturedMaterialTheme ?? Theme.of(context);
      final effectiveMaterial = hasCustomFont
          ? baseMaterial.copyWith(
              textTheme: _applyFontToTextTheme(baseMaterial.textTheme, theme),
            )
          : baseMaterial;
      result = Theme(data: effectiveMaterial, child: result);
    }

    return result;
  }
}
