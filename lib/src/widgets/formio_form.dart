import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../controller/formio_controller.dart';
import '../controller/formio_field_state.dart';
import '../core/formio_timezone.dart';
import '../engine/formio_custom_function.dart';
import '../engine/formio_file_adapter.dart';
import '../engine/formio_network_adapter.dart';
import '../localization/formio_localizations.dart';
import '../models/formio_component_schema.dart';
import '../models/formio_decimal_serialization.dart';
import '../models/formio_schema.dart';
import '../models/formio_submit_callback.dart';
import '../registry/formio_component_build_context.dart';
import '../registry/formio_component_registry.dart';
import '../theme/formio_style_scope.dart';
import '../theme/formio_theme.dart';
import '../theme/formio_theme_data.dart';
import 'formio_choice_component.dart';
import 'formio_data_grid_component.dart';
import 'formio_date_time_component.dart';
import 'formio_file_component.dart';
import 'formio_layout_component.dart';
import 'formio_number_component.dart';
import 'formio_signature_component.dart';
import 'formio_text_component.dart';
import 'formio_wizard_stepper.dart';

/// High-performance dynamic Form.io and multi-step Wizard renderer.
///
/// Combines `O(1)` per-node [ValueListenableBuilder] isolation with optional
/// virtualized sliver mounting via [FormioForm.sliver] so large enterprise
/// forms stay locked at 120fps with minimal memory overhead.
class FormioForm extends StatefulWidget {
  /// Creates a scrollable or shrink-wrapped [FormioForm].
  ///
  /// Supply either an external [controller] (for programmatic access to
  /// `validateAll()`, `patchData()`, and `reset()`) or a declarative [schema]
  /// with optional [initialData].
  const FormioForm({
    this.controller,
    this.schema,
    this.initialData = const <String, Object?>{},
    this.readOnly = false,
    this.shrinkWrap = false,
    this.physics,
    this.padding = const EdgeInsetsDirectional.all(16),
    this.theme,
    this.registry = FormioComponentRegistry.defaults,
    this.timezone = FormioTimezone.deviceLocal,
    this.networkAdapter,
    this.networkHeaders = const <String, String>{},
    this.fileAdapter,
    this.customFunctions = const <String, FormioCustomFunction>{},
    this.decimalSerialization = FormioDecimalSerialization.exactString,
    this.showDefaultSubmitButton = false,
    this.onChanged,
    this.onDraftChanged,
    this.onSubmit,
    this.onValidationFailed,
    super.key,
  }) : _isSliver = false,
       assert(
         controller != null || schema != null,
         'Either controller or schema must be provided to FormioForm.',
       );

  /// Creates a virtualized sliver variant of [FormioForm] for embedding inside
  /// a [CustomScrollView] so off-screen components consume zero widget memory.
  const FormioForm.sliver({
    this.controller,
    this.schema,
    this.initialData = const <String, Object?>{},
    this.readOnly = false,
    this.padding = const EdgeInsetsDirectional.all(16),
    this.theme,
    this.registry = FormioComponentRegistry.defaults,
    this.timezone = FormioTimezone.deviceLocal,
    this.networkAdapter,
    this.networkHeaders = const <String, String>{},
    this.fileAdapter,
    this.customFunctions = const <String, FormioCustomFunction>{},
    this.decimalSerialization = FormioDecimalSerialization.exactString,
    this.showDefaultSubmitButton = false,
    this.onChanged,
    this.onDraftChanged,
    this.onSubmit,
    this.onValidationFailed,
    super.key,
  }) : _isSliver = true,
       shrinkWrap = false,
       physics = null,
       assert(
         controller != null || schema != null,
         'Either controller or schema must be provided to FormioForm.sliver.',
       );

  final bool _isSliver;

  /// Optional externally owned [FormioController].
  final FormioController? controller;

  /// Declarative [FormioSchema] used when [controller] is omitted.
  final FormioSchema? schema;

  /// Initial `submission.data` values when [controller] is omitted.
  final Map<String, Object?> initialData;

  /// Whether inputs render in read-only mode when [controller] is omitted.
  final bool readOnly;

  /// Whether the internal scroll view shrink-wraps its children.
  final bool shrinkWrap;

  /// Optional scroll physics for the internal list view.
  final ScrollPhysics? physics;

  /// Outer padding around the form body.
  final EdgeInsetsGeometry padding;

  /// Optional design tokens overriding `FormioTheme.of(context)`.
  final FormioThemeData? theme;

  /// Custom component registry overriding built-in widgets by `key` or `type`.
  final FormioComponentRegistry registry;

  /// Display timezone boundary when [controller] is omitted.
  final FormioTimezone timezone;

  /// Optional HTTP adapter for remote select components (`dataSrc: 'url'`).
  final FormioNetworkAdapter? networkAdapter;

  /// HTTP headers forwarded to [networkAdapter].
  final Map<String, String> networkHeaders;

  /// Optional file picker/previewer adapter for `file` components.
  final FormioFileAdapter? fileAdapter;

  /// Pure-Dart custom functions callable from Form.io JS expressions when
  /// [controller] is omitted.
  final Map<String, FormioCustomFunction> customFunctions;

  /// Decimal JSON serialization mode applied to outbound payloads when
  /// [controller] is omitted.
  final FormioDecimalSerialization decimalSerialization;

  /// Whether to append a localized submit button when the schema omits one.
  final bool showDefaultSubmitButton;

  /// Invoked immediately whenever a bound value changes.
  final ValueChanged<Map<String, Object?>>? onChanged;

  /// Debounced hook invoked after user inactivity to persist form drafts.
  final ValueChanged<Map<String, Object?>>? onDraftChanged;

  /// Invoked with the validated `submission.data` map when submission succeeds.
  ///
  /// Supports both synchronous `void` callbacks and asynchronous
  /// `Future<void>` callbacks; while an asynchronous `Future` is in flight,
  /// built-in submit buttons lock automatically and display a loading spinner.
  final FormioSubmitCallback? onSubmit;

  /// Invoked with localized error messages when submission validation fails.
  final ValueChanged<List<String>>? onValidationFailed;

  @override
  State<FormioForm> createState() => _FormioFormState();
}

class _FormioFormState extends State<FormioForm> {
  FormioController? _internalController;
  FormioController? _attachedController;
  final Map<int, GlobalKey> _slotKeys = <int, GlobalKey>{};
  FormioComponentSchema? _cachedDefaultSubmit;

  FormioController get _effectiveController =>
      widget.controller ?? _internalController!;

  @override
  void initState() {
    super.initState();
    if (widget.controller == null) {
      _internalController = _createInternalController();
    }
    _attach(_effectiveController);
  }

  @override
  void didUpdateWidget(covariant FormioForm oldWidget) {
    super.didUpdateWidget(oldWidget);
    _detach();
    if (widget.controller != null && _internalController != null) {
      _internalController!.dispose();
      _internalController = null;
    } else if (widget.controller == null && _internalController == null) {
      _internalController = _createInternalController();
    } else if (widget.controller == null && _internalController != null) {
      _internalController!.decimalSerialization = widget.decimalSerialization;
      if (widget.schema != null && widget.schema != oldWidget.schema) {
        _internalController!.updateSchema(widget.schema!);
      }
    }
    _attach(_effectiveController);
  }

  void _attach(FormioController controller) {
    _attachedController = controller;
    controller
      ..addListener(_handleControllerChanged)
      ..revealComponentDelegate = _revealComponent
      ..revealFieldDelegate = _revealFieldByKey;
  }

  void _detach() {
    final controller = _attachedController;
    if (controller == null) return;
    controller.removeListener(_handleControllerChanged);
    if (controller.revealComponentDelegate == _revealComponent) {
      controller.revealComponentDelegate = null;
    }
    if (controller.revealFieldDelegate == _revealFieldByKey) {
      controller.revealFieldDelegate = null;
    }
    _attachedController = null;
  }

  void _handleControllerChanged() {
    if (mounted) setState(() {});
  }

  FormioController _createInternalController() {
    return FormioController(
      schema: widget.schema!,
      initialData: widget.initialData,
      readOnly: widget.readOnly,
      timezone: widget.timezone,
      networkAdapter: widget.networkAdapter,
      networkHeaders: widget.networkHeaders,
      customFunctions: widget.customFunctions,
      decimalSerialization: widget.decimalSerialization,
      onChanged: widget.onChanged,
      onDraftChanged: widget.onDraftChanged,
    );
  }

  @override
  void dispose() {
    _detach();
    _internalController?.dispose();
    _internalController = null;
    super.dispose();
  }

  static bool _subtreeContainsNode(
    FormioComponentSchema node,
    FormioComponentSchema target,
  ) {
    if (identical(node, target)) return true;
    if (node.isRepeatingGrid) return false;
    for (final child in node.components) {
      if (_subtreeContainsNode(child, target)) return true;
    }
    for (final col in node.columns) {
      for (final child in col.components) {
        if (_subtreeContainsNode(child, target)) return true;
      }
    }
    for (final row in node.tableRows) {
      for (final cell in row) {
        for (final child in cell) {
          if (_subtreeContainsNode(child, target)) return true;
        }
      }
    }
    return false;
  }

  static FormioComponentSchema? _findFirstMatchingKey(
    List<FormioComponentSchema> nodes,
    String key,
    FormioController controller, {
    required bool requireVisible,
  }) {
    for (final node in nodes) {
      if (node.key == key &&
          (!requireVisible || controller.nodeStateOf(node).isVisible)) {
        return node;
      }
      if (!node.isRepeatingGrid) {
        final inChildren = _findFirstMatchingKey(
          node.components,
          key,
          controller,
          requireVisible: requireVisible,
        );
        if (inChildren != null) return inChildren;
        for (final col in node.columns) {
          final inCol = _findFirstMatchingKey(
            col.components,
            key,
            controller,
            requireVisible: requireVisible,
          );
          if (inCol != null) return inCol;
        }
        for (final row in node.tableRows) {
          for (final cell in row) {
            final inCell = _findFirstMatchingKey(
              cell,
              key,
              controller,
              requireVisible: requireVisible,
            );
            if (inCell != null) return inCell;
          }
        }
      }
    }
    return null;
  }

  Future<void> _revealFieldByKey(String key) async {
    final controller = _effectiveController;
    final target =
        _findFirstMatchingKey(
          controller.schema.components,
          key,
          controller,
          requireVisible: true,
        ) ??
        _findFirstMatchingKey(
          controller.schema.components,
          key,
          controller,
          requireVisible: false,
        );
    if (target != null) {
      return _revealComponent(target);
    }
    return controller.ensureFieldVisible(key);
  }

  /// Reveals the exact [target] component node even when it lives on another
  /// wizard page or in a lazily built (`ListView` / `SliverList`) region that
  /// is not mounted yet.
  Future<void> _revealComponent(FormioComponentSchema target) async {
    final controller = _effectiveController;
    if (controller.schema.isWizard) {
      final pages = controller.schema.wizardPages;
      final pageIndex = pages.indexWhere(
        (p) => _subtreeContainsNode(p, target),
      );
      if (pageIndex >= 0 && pageIndex != controller.currentWizardStep) {
        controller.jumpToWizardStep(pageIndex, validateCurrentStep: false);
        await WidgetsBinding.instance.endOfFrame;
      }
      if (!mounted) return;
      return controller.ensureComponentVisible(target);
    }

    final topNodes = _visibleTopNodes(
      controller,
      FormioLocalizations.en,
      effectiveTheme: widget.theme,
    );
    final targetIndex = topNodes.indexWhere(
      (n) => _subtreeContainsNode(n, target),
    );
    const maxSteps = 80;
    for (var step = 0; step < maxSteps && mounted; step++) {
      if (controller.anchorKeyForComponent(target).currentContext != null) {
        break;
      }
      if (targetIndex < 0) return;

      BuildContext? builtContext;
      var maxBuiltIndex = -1;
      _slotKeys.forEach((index, slotKey) {
        final slotContext = slotKey.currentContext;
        if (slotContext == null) return;
        builtContext ??= slotContext;
        if (index > maxBuiltIndex) maxBuiltIndex = index;
      });
      final anchorContext = builtContext;
      if (anchorContext == null || !anchorContext.mounted) return;
      final position = Scrollable.maybeOf(anchorContext)?.position;
      if (position == null || !position.hasContentDimensions) return;

      final delta = position.viewportDimension * 0.85;
      final next =
          (targetIndex > maxBuiltIndex
                  ? position.pixels + delta
                  : position.pixels - delta)
              .clamp(position.minScrollExtent, position.maxScrollExtent);
      if (next == position.pixels) break;
      position.jumpTo(next);
      await WidgetsBinding.instance.endOfFrame;
    }
    if (!mounted) return;
    await controller.ensureComponentVisible(target);
  }

  List<FormioComponentSchema> _visibleTopNodes(
    FormioController controller,
    FormioLocalizations loc, {
    FormioThemeData? effectiveTheme,
  }) {
    final nodes = controller.schema.components
        .where((c) => !c.isPermanentlyHidden)
        .toList();
    final suppressSubmit = effectiveTheme?.suppressSubmitButton ?? false;
    if (widget.showDefaultSubmitButton &&
        !suppressSubmit &&
        !controller.readOnly &&
        !_schemaContainsSubmitButton(nodes)) {
      final cached = _cachedDefaultSubmit;
      final submitNode = (cached != null && cached.label == loc.submitLabel)
          ? cached
          : (_cachedDefaultSubmit = FormioComponentSchema(
              key: '__default_submit__',
              type: 'button',
              label: loc.submitLabel,
              input: false,
            ));
      nodes.add(submitNode);
    }
    return nodes;
  }

  GlobalKey _slotKeyFor(int index) => _slotKeys.putIfAbsent(
    index,
    () => GlobalKey(debugLabel: 'formio_slot_$index'),
  );

  void _handleSubmit(FormioLocalizations loc) {
    final submitCallback = widget.onSubmit;
    if (submitCallback == null) {
      final result = _effectiveController.validateAll(localizations: loc);
      if (!result.isValid) {
        widget.onValidationFailed?.call(result.errors);
      }
      return;
    }
    unawaited(
      _effectiveController.submit(
        onValidSubmit: submitCallback,
        onValidationFailed: widget.onValidationFailed,
        localizations: loc,
      ),
    );
  }

  bool _schemaContainsSubmitButton(List<FormioComponentSchema> nodes) {
    for (final node in nodes) {
      if (node.type == 'button' && node.action == 'submit' && !node.hidden) {
        return true;
      }
      if (_schemaContainsSubmitButton(node.components)) return true;
      for (final col in node.columns) {
        if (_schemaContainsSubmitButton(col.components)) return true;
      }
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final controller = _effectiveController;
    final loc = FormioLocalizations.of(context);
    controller.updateLocalizations(loc);

    final effectiveTheme = widget.theme ?? FormioTheme.of(context);
    final provideExplicitTheme = widget.theme != null;

    if (controller.schema.isWizard) {
      final wizardBody = _FormioWizardBody(
        controller: controller,
        theme: effectiveTheme,
        localizations: loc,
        registry: widget.registry,
        fileAdapter: widget.fileAdapter,
        onSubmitRequested: () => _handleSubmit(loc),
      );

      if (widget._isSliver) {
        return SliverPadding(
          padding: widget.padding,
          sliver: SliverToBoxAdapter(
            child: FormioStyleScope(
              theme: effectiveTheme,
              provideFormioTheme: provideExplicitTheme,
              child: wizardBody,
            ),
          ),
        );
      }
      if (widget.shrinkWrap) {
        return FormioStyleScope(
          theme: effectiveTheme,
          provideFormioTheme: provideExplicitTheme,
          child: Padding(padding: widget.padding, child: wizardBody),
        );
      }
      return FormioStyleScope(
        theme: effectiveTheme,
        provideFormioTheme: provideExplicitTheme,
        child: SingleChildScrollView(
          physics: widget.physics,
          padding: widget.padding,
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          child: wizardBody,
        ),
      );
    }

    final visibleTopNodes = _visibleTopNodes(
      controller,
      loc,
      effectiveTheme: effectiveTheme,
    );

    if (widget._isSliver) {
      return SliverPadding(
        padding: widget.padding,
        sliver: SliverList.builder(
          itemCount: visibleTopNodes.length,
          itemBuilder: (sliverContext, index) {
            return _FormioViewportSlot(
              slotKey: _slotKeyFor(index),
              child: FormioStyleScope(
                theme: effectiveTheme,
                provideFormioTheme: provideExplicitTheme,
                child: Padding(
                  padding: EdgeInsetsDirectional.only(
                    bottom: index < visibleTopNodes.length - 1
                        ? effectiveTheme.fieldSpacing
                        : 0,
                  ),
                  child: _FormioIsolatedNode(
                    component: visibleTopNodes[index],
                    controller: controller,
                    theme: effectiveTheme,
                    localizations: loc,
                    registry: widget.registry,
                    fileAdapter: widget.fileAdapter,
                    onSubmitRequested: () => _handleSubmit(loc),
                  ),
                ),
              ),
            );
          },
        ),
      );
    }

    if (widget.shrinkWrap) {
      return FormioStyleScope(
        theme: effectiveTheme,
        provideFormioTheme: provideExplicitTheme,
        child: Padding(
          padding: widget.padding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              for (var i = 0; i < visibleTopNodes.length; i++) ...<Widget>[
                _FormioIsolatedNode(
                  component: visibleTopNodes[i],
                  controller: controller,
                  theme: effectiveTheme,
                  localizations: loc,
                  registry: widget.registry,
                  fileAdapter: widget.fileAdapter,
                  onSubmitRequested: () => _handleSubmit(loc),
                ),
                if (i < visibleTopNodes.length - 1)
                  SizedBox(height: effectiveTheme.fieldSpacing),
              ],
            ],
          ),
        ),
      );
    }

    return FormioStyleScope(
      theme: effectiveTheme,
      provideFormioTheme: provideExplicitTheme,
      child: ListView.separated(
        physics: widget.physics,
        padding: widget.padding,
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        itemCount: visibleTopNodes.length,
        separatorBuilder: (sepContext, sepIndex) =>
            SizedBox(height: effectiveTheme.fieldSpacing),
        itemBuilder: (itemContext, index) => _FormioViewportSlot(
          slotKey: _slotKeyFor(index),
          child: _FormioIsolatedNode(
            component: visibleTopNodes[index],
            controller: controller,
            theme: effectiveTheme,
            localizations: loc,
            registry: widget.registry,
            fileAdapter: widget.fileAdapter,
            onSubmitRequested: () => _handleSubmit(loc),
          ),
        ),
      ),
    );
  }
}

class _FormioViewportSlot extends StatelessWidget {
  const _FormioViewportSlot({required this.slotKey, required this.child});

  final GlobalKey slotKey;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return KeyedSubtree(key: slotKey, child: child);
  }
}

class _FormioWizardBody extends StatelessWidget {
  const _FormioWizardBody({
    required this.controller,
    required this.theme,
    required this.localizations,
    required this.registry,
    required this.fileAdapter,
    required this.onSubmitRequested,
  });

  final FormioController controller;
  final FormioThemeData theme;
  final FormioLocalizations localizations;
  final FormioComponentRegistry registry;
  final FormioFileAdapter? fileAdapter;
  final VoidCallback onSubmitRequested;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: controller.wizardStepListenable,
      builder: (wizardContext, stepIndex, _) {
        final pages = controller.schema.wizardPages;
        final safeStep = stepIndex.clamp(0, pages.length - 1);
        final pageChildren = pages[safeStep].components
            .where((c) => !c.isPermanentlyHidden)
            .toList(growable: false);

        return FormioWizardStepper(
          controller: controller,
          pages: pages,
          activeStep: safeStep,
          onSubmit: onSubmitRequested,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              for (var i = 0; i < pageChildren.length; i++) ...<Widget>[
                _FormioIsolatedNode(
                  component: pageChildren[i],
                  controller: controller,
                  theme: theme,
                  localizations: localizations,
                  registry: registry,
                  fileAdapter: fileAdapter,
                  onSubmitRequested: onSubmitRequested,
                ),
                if (i < pageChildren.length - 1)
                  SizedBox(height: theme.fieldSpacing),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _FormioIsolatedNode extends StatelessWidget {
  const _FormioIsolatedNode({
    required this.component,
    required this.controller,
    required this.theme,
    required this.localizations,
    required this.registry,
    required this.fileAdapter,
    required this.onSubmitRequested,
  });

  final FormioComponentSchema component;
  final FormioController controller;
  final FormioThemeData theme;
  final FormioLocalizations localizations;
  final FormioComponentRegistry registry;
  final FormioFileAdapter? fileAdapter;
  final VoidCallback onSubmitRequested;

  @override
  Widget build(BuildContext context) {
    if (component.isPermanentlyHidden) {
      return const SizedBox.shrink();
    }

    return ValueListenableBuilder<FormioFieldState>(
      valueListenable: controller.nodeListenable(component),
      builder: (fieldContext, fieldState, _) {
        if (!fieldState.isVisible) {
          return const SizedBox.shrink();
        }

        final buildCtx = FormioComponentBuildContext(
          buildContext: fieldContext,
          component: component,
          controller: controller,
          fieldState: fieldState,
          theme: theme,
          localizations: localizations,
          fileAdapter: fileAdapter,
          onChanged: (val) => controller.setValue(component.key, val),
          onSubmitRequested: onSubmitRequested,
          onResetRequested: controller.reset,
          buildChild: (childSchema) => _FormioIsolatedNode(
            component: childSchema,
            controller: controller,
            theme: theme,
            localizations: localizations,
            registry: registry,
            fileAdapter: fileAdapter,
            onSubmitRequested: onSubmitRequested,
          ),
        );

        final customBuilder = registry.resolveCustomBuilder(buildCtx);
        final rendered = customBuilder != null
            ? customBuilder(buildCtx)
            : _FormioDefaultComponent(
                contextData: buildCtx,
                registry: registry,
              );

        return KeyedSubtree(
          key: component.input
              ? controller.anchorKeyForComponent(component)
              : null,
          child: rendered,
        );
      },
    );
  }
}

class _FormioDefaultComponent extends StatelessWidget {
  const _FormioDefaultComponent({
    required this.contextData,
    required this.registry,
  });

  final FormioComponentBuildContext contextData;
  final FormioComponentRegistry registry;

  @override
  Widget build(BuildContext context) {
    final comp = contextData.component;
    if (comp.usesCalendarPicker) {
      return FormioDateTimeComponent(contextData: contextData);
    }
    return switch (comp.type) {
      'textfield' ||
      'textarea' ||
      'email' ||
      'url' ||
      'password' ||
      'phoneNumber' ||
      'tags' => FormioTextComponent(
        contextData: contextData,
        focusNode: contextData.controller.focusNodeForComponent(comp),
      ),
      'number' || 'currency' => FormioNumberComponent(
        contextData: contextData,
        focusNode: contextData.controller.focusNodeForComponent(comp),
      ),
      'checkbox' ||
      'switch' ||
      'radio' ||
      'selectboxes' ||
      'select' => FormioChoiceComponent(contextData: contextData),
      'datetime' ||
      'day' ||
      'time' => FormioDateTimeComponent(contextData: contextData),
      'signature' => FormioSignatureComponent(contextData: contextData),
      'file' => FormioFileComponent(contextData: contextData),
      'datagrid' ||
      'editgrid' ||
      'survey' => FormioDataGridComponent(contextData: contextData),
      'panel' ||
      'fieldset' ||
      'well' ||
      'columns' ||
      'tabs' ||
      'table' ||
      'container' ||
      'htmlelement' ||
      'content' ||
      'button' => FormioLayoutComponent(contextData: contextData),
      _ =>
        registry.fallbackBuilder != null
            ? registry.fallbackBuilder!(contextData)
            : FormioTextComponent(
                contextData: contextData,
                focusNode: contextData.controller.focusNodeForComponent(comp),
              ),
    };
  }
}
