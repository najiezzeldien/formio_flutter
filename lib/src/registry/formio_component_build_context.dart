import 'package:flutter/widgets.dart';

import '../controller/formio_controller.dart';
import '../controller/formio_field_state.dart';
import '../engine/formio_file_adapter.dart';
import '../localization/formio_localizations.dart';
import '../models/formio_component_schema.dart';
import '../theme/formio_theme_data.dart';

/// Complete runtime context passed to custom and built-in component builders
/// registered in `FormioComponentRegistry`.
class FormioComponentBuildContext {
  /// Creates a component build context bundle.
  const FormioComponentBuildContext({
    required this.buildContext,
    required this.component,
    required this.controller,
    required this.fieldState,
    required this.theme,
    required this.localizations,
    required this.onChanged,
    required this.buildChild,
    this.rowData,
    this.fileAdapter,
    this.onSubmitRequested,
    this.onResetRequested,
  });

  /// Flutter [BuildContext] at the component's mount point.
  final BuildContext buildContext;

  /// Schema metadata of the component being rendered.
  final FormioComponentSchema component;

  /// Owning reactive form controller.
  final FormioController controller;

  /// Current immutable state snapshot of [component].
  final FormioFieldState fieldState;

  /// Optional enclosing `datagrid` / `editgrid` row map when [component] is
  /// rendered inside a repeating row scope (used for `{{ row.field }}` remote
  /// select filters).
  final Map<String, Object?>? rowData;

  /// Active design tokens resolved from `FormioTheme`.
  final FormioThemeData theme;

  /// Active localized string bundle resolved from `FormioLocalizations`.
  final FormioLocalizations localizations;

  /// Optional file picker/previewer adapter for `file` components.
  final FormioFileAdapter? fileAdapter;

  /// Callback updating this component's bound value (works both at root level
  /// and inside nested `datagrid`/`editgrid` row scopes).
  final ValueChanged<Object?> onChanged;

  /// Recursively builds a nested child [FormioComponentSchema] using the active
  /// `FormioComponentRegistry`.
  final Widget Function(FormioComponentSchema child) buildChild;

  /// Triggered when a `button` component with `action == 'submit'` is pressed.
  final VoidCallback? onSubmitRequested;

  /// Triggered when a `button` component with `action == 'reset'` is pressed.
  final VoidCallback? onResetRequested;

  /// Whether user interaction with [component] is currently disabled.
  bool get isReadOnly =>
      controller.readOnly || component.disabled || fieldState.isDisabled;
}
