import 'package:flutter/widgets.dart';

import 'formio_component_build_context.dart';

/// Extensible registry allowing any application to override Form.io component
/// rendering by `type` (for example `'select'`) or by exact field `key` (for
/// example `'nationalId'`) while preserving validation, JSONLogic, and `O(1)`
/// state isolation.
class FormioComponentRegistry {
  /// Creates a component registry with optional [typeBuilders], [keyBuilders],
  /// and [fallbackBuilder].
  const FormioComponentRegistry({
    this.typeBuilders =
        const <String, Widget Function(FormioComponentBuildContext)>{},
    this.keyBuilders =
        const <String, Widget Function(FormioComponentBuildContext)>{},
    this.fallbackBuilder,
  });

  /// Empty registry that delegates all components to built-in renderers.
  static const FormioComponentRegistry defaults = FormioComponentRegistry();

  /// Custom widget builders indexed by Form.io component `type`.
  final Map<String, Widget Function(FormioComponentBuildContext)> typeBuilders;

  /// Custom widget builders indexed by exact Form.io component `key` (takes
  /// precedence over [typeBuilders]).
  final Map<String, Widget Function(FormioComponentBuildContext)> keyBuilders;

  /// Optional builder invoked for custom/unknown Form.io component types.
  final Widget Function(FormioComponentBuildContext)? fallbackBuilder;

  /// Resolves a custom builder for [context] if one is registered by `key` or
  /// `type`, returning `null` when the built-in renderer should be used.
  Widget Function(FormioComponentBuildContext)? resolveCustomBuilder(
    FormioComponentBuildContext context,
  ) {
    final byKey = keyBuilders[context.component.key];
    if (byKey != null) return byKey;
    return typeBuilders[context.component.type];
  }

  /// Returns a new registry with an additional or overridden [type] builder.
  FormioComponentRegistry withTypeBuilder(
    String type,
    Widget Function(FormioComponentBuildContext) builder,
  ) {
    return FormioComponentRegistry(
      typeBuilders: <String, Widget Function(FormioComponentBuildContext)>{
        ...typeBuilders,
        type: builder,
      },
      keyBuilders: keyBuilders,
      fallbackBuilder: fallbackBuilder,
    );
  }

  /// Returns a new registry with an additional or overridden field [key]
  /// builder.
  FormioComponentRegistry withKeyBuilder(
    String key,
    Widget Function(FormioComponentBuildContext) builder,
  ) {
    return FormioComponentRegistry(
      typeBuilders: typeBuilders,
      keyBuilders: <String, Widget Function(FormioComponentBuildContext)>{
        ...keyBuilders,
        key: builder,
      },
      fallbackBuilder: fallbackBuilder,
    );
  }
}
