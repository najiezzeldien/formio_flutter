import 'package:material_ui/material_ui.dart';

import 'formio_theme_data.dart';

/// Inherited widget propagating [FormioThemeData] down the widget subtree.
class FormioTheme extends InheritedTheme {
  /// Creates an inherited [FormioTheme] providing [data] to [child].
  const FormioTheme({
    required this.data,
    required super.child,
    super.key,
  });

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
