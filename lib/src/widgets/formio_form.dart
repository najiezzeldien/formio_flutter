import 'package:material_ui/material_ui.dart';

import '../controller/formio_controller.dart';
import '../controller/formio_field_state.dart';
import '../core/formio_timezone.dart';
import '../engine/formio_custom_function.dart';
import '../engine/formio_file_adapter.dart';
import '../engine/formio_network_adapter.dart';
import '../localization/formio_localizations.dart';
import '../models/formio_component_schema.dart';
import '../models/formio_schema.dart';
import '../registry/formio_component_build_context.dart';
import '../registry/formio_component_registry.dart';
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
/// Combines `O(1)` per-field [ValueListenableBuilder] isolation with optional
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

  /// Whether to append a localized submit button when the schema omits one.
  final bool showDefaultSubmitButton;

  /// Invoked immediately whenever a bound value changes.
  final ValueChanged<Map<String, Object?>>? onChanged;

  /// Debounced hook invoked after user inactivity to persist form drafts.
  final ValueChanged<Map<String, Object?>>? onDraftChanged;

  /// Invoked with the validated `submission.data` map when submission succeeds.
  final ValueChanged<Map<String, Object?>>? onSubmit;

  /// Invoked with localized error messages when submission validation fails.
  final ValueChanged<List<String>>? onValidationFailed;

  @override
  State<FormioForm> createState() => _FormioFormState();
}

class _FormioFormState extends State<FormioForm> {
  FormioController? _internalController;
  FormioController? _attachedController;
  final Map<int, GlobalKey> _slotKeys = <int, GlobalKey>{};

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
    } else if (widget.controller == null &&
        widget.schema != null &&
        widget.schema != oldWidget.schema) {
      _internalController!.updateSchema(widget.schema!);
    }
    _attach(_effectiveController);
  }

  void _attach(FormioController controller) {
    _attachedController = controller;
    controller
      ..addListener(_handleControllerChanged)
      ..revealFieldDelegate = _revealField;
  }

  void _detach() {
    final controller = _attachedController;
    if (controller == null) return;
    controller.removeListener(_handleControllerChanged);
    if (controller.revealFieldDelegate == _revealField) {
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

  static bool _subtreeContains(FormioComponentSchema node, String key) {
    if (node.key == key) return true;
    if (node.isRepeatingGrid) return false;
    for (final child in node.components) {
      if (_subtreeContains(child, key)) return true;
    }
    for (final col in node.columns) {
      for (final child in col.components) {
        if (_subtreeContains(child, key)) return true;
      }
    }
    for (final row in node.tableRows) {
      for (final cell in row) {
        for (final child in cell) {
          if (_subtreeContains(child, key)) return true;
        }
      }
    }
    return false;
  }

  /// Reveals component [key] even when it lives on another wizard page or in
  /// a lazily built (`ListView` / `SliverList`) region that is not mounted yet.
  Future<void> _revealField(String key) async {
    final controller = _effectiveController;
    if (controller.schema.isWizard) {
      final pages = controller.schema.wizardPages;
      final pageIndex = pages.indexWhere((p) => _subtreeContains(p, key));
      if (pageIndex >= 0 && pageIndex < controller.currentWizardStep) {
        controller.jumpToWizardStep(pageIndex);
        await WidgetsBinding.instance.endOfFrame;
      }
      if (!mounted) return;
      return controller.ensureFieldVisible(key);
    }

    final topNodes = _visibleTopNodes(controller, FormioLocalizations.en);
    final targetIndex = topNodes.indexWhere((n) => _subtreeContains(n, key));
    const maxSteps = 80;
    for (var step = 0; step < maxSteps && mounted; step++) {
      if (controller.anchorKeyFor(key).currentContext != null) break;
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
    await controller.ensureFieldVisible(key);
  }

  List<FormioComponentSchema> _visibleTopNodes(
    FormioController controller,
    FormioLocalizations loc,
  ) {
    final nodes = controller.schema.components
        .where((c) => !c.hidden && c.type != 'hidden')
        .toList();
    if (widget.showDefaultSubmitButton &&
        !controller.readOnly &&
        !_schemaContainsSubmitButton(nodes)) {
      nodes.add(
        FormioComponentSchema(
          key: '__default_submit__',
          type: 'button',
          label: loc.submitLabel,
          input: false,
        ),
      );
    }
    return nodes;
  }

  Widget _slot(int index, Widget child) => KeyedSubtree(
    key: _slotKeys.putIfAbsent(
      index,
      () => GlobalKey(debugLabel: 'formio_slot_$index'),
    ),
    child: child,
  );

  void _handleSubmit(FormioLocalizations loc) {
    final result = _effectiveController.validateAll(localizations: loc);
    if (!result.isValid) {
      widget.onValidationFailed?.call(result.errors);
      return;
    }
    widget.onSubmit?.call(_effectiveController.toSubmissionMap());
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

    Widget wrapWithTheme(Widget child) {
      if (widget.theme == null) return child;
      return FormioTheme(data: effectiveTheme, child: child);
    }

    if (controller.schema.isWizard) {
      final wizardWidget = ValueListenableBuilder<int>(
        valueListenable: controller.wizardStepListenable,
        builder: (wizardContext, stepIndex, _) {
          final pages = controller.schema.wizardPages;
          final safeStep = stepIndex.clamp(0, pages.length - 1);
          final pageChildren = pages[safeStep].components
              .where((c) => !c.hidden && c.type != 'hidden')
              .toList(growable: false);

          return FormioWizardStepper(
            controller: controller,
            pages: pages,
            activeStep: safeStep,
            onSubmit: () => _handleSubmit(loc),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                for (var i = 0; i < pageChildren.length; i++) ...<Widget>[
                  _buildIsolatedNode(
                    context: wizardContext,
                    component: pageChildren[i],
                    theme: effectiveTheme,
                    localizations: loc,
                  ),
                  if (i < pageChildren.length - 1)
                    SizedBox(height: effectiveTheme.fieldSpacing),
                ],
              ],
            ),
          );
        },
      );

      if (widget._isSliver) {
        return SliverPadding(
          padding: widget.padding,
          sliver: SliverToBoxAdapter(child: wrapWithTheme(wizardWidget)),
        );
      }
      if (widget.shrinkWrap) {
        return wrapWithTheme(
          Padding(padding: widget.padding, child: wizardWidget),
        );
      }
      return wrapWithTheme(
        SingleChildScrollView(
          physics: widget.physics,
          padding: widget.padding,
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          child: wizardWidget,
        ),
      );
    }

    final visibleTopNodes = _visibleTopNodes(controller, loc);

    if (widget._isSliver) {
      return SliverPadding(
        padding: widget.padding,
        sliver: SliverList.builder(
          itemCount: visibleTopNodes.length,
          itemBuilder: (sliverContext, index) {
            final child = _buildIsolatedNode(
              context: sliverContext,
              component: visibleTopNodes[index],
              theme: effectiveTheme,
              localizations: loc,
            );
            return _slot(
              index,
              wrapWithTheme(
                Padding(
                  padding: EdgeInsetsDirectional.only(
                    bottom: index < visibleTopNodes.length - 1
                        ? effectiveTheme.fieldSpacing
                        : 0,
                  ),
                  child: child,
                ),
              ),
            );
          },
        ),
      );
    }

    if (widget.shrinkWrap) {
      return wrapWithTheme(
        Padding(
          padding: widget.padding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              for (var i = 0; i < visibleTopNodes.length; i++) ...<Widget>[
                _buildIsolatedNode(
                  context: context,
                  component: visibleTopNodes[i],
                  theme: effectiveTheme,
                  localizations: loc,
                ),
                if (i < visibleTopNodes.length - 1)
                  SizedBox(height: effectiveTheme.fieldSpacing),
              ],
            ],
          ),
        ),
      );
    }

    return wrapWithTheme(
      ListView.separated(
        physics: widget.physics,
        padding: widget.padding,
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        itemCount: visibleTopNodes.length,
        separatorBuilder: (sepContext, sepIndex) =>
            SizedBox(height: effectiveTheme.fieldSpacing),
        itemBuilder: (itemContext, index) => _slot(
          index,
          _buildIsolatedNode(
            context: itemContext,
            component: visibleTopNodes[index],
            theme: effectiveTheme,
            localizations: loc,
          ),
        ),
      ),
    );
  }

  Widget _buildIsolatedNode({
    required BuildContext context,
    required FormioComponentSchema component,
    required FormioThemeData theme,
    required FormioLocalizations localizations,
  }) {
    if (component.hidden || component.type == 'hidden') {
      return const SizedBox.shrink();
    }

    final controller = _effectiveController;
    return ValueListenableBuilder<FormioFieldState>(
      valueListenable: controller.fieldListenable(component.key),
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
          fileAdapter: widget.fileAdapter,
          onChanged: (val) => controller.setValue(component.key, val),
          onSubmitRequested: () => _handleSubmit(localizations),
          onResetRequested: controller.reset,
          buildChild: (childSchema) => _buildIsolatedNode(
            context: fieldContext,
            component: childSchema,
            theme: theme,
            localizations: localizations,
          ),
        );

        final customBuilder = widget.registry.resolveCustomBuilder(buildCtx);
        final rendered = customBuilder != null
            ? customBuilder(buildCtx)
            : _buildDefaultComponent(buildCtx);

        return KeyedSubtree(
          key: component.input ? controller.anchorKeyFor(component.key) : null,
          child: rendered,
        );
      },
    );
  }

  Widget _buildDefaultComponent(FormioComponentBuildContext ctx) {
    final comp = ctx.component;
    return switch (comp.type) {
      'textfield' ||
      'textarea' ||
      'email' ||
      'url' ||
      'password' ||
      'phoneNumber' ||
      'tags' => FormioTextComponent(
        contextData: ctx,
        focusNode: ctx.controller.focusNodeFor(comp.key),
      ),
      'number' || 'currency' => FormioNumberComponent(
        contextData: ctx,
        focusNode: ctx.controller.focusNodeFor(comp.key),
      ),
      'checkbox' ||
      'switch' ||
      'radio' ||
      'selectboxes' ||
      'select' => FormioChoiceComponent(contextData: ctx),
      'datetime' ||
      'day' ||
      'time' => FormioDateTimeComponent(contextData: ctx),
      'signature' => FormioSignatureComponent(contextData: ctx),
      'file' => FormioFileComponent(contextData: ctx),
      'datagrid' ||
      'editgrid' ||
      'survey' => FormioDataGridComponent(contextData: ctx),
      'panel' ||
      'fieldset' ||
      'well' ||
      'columns' ||
      'tabs' ||
      'table' ||
      'container' ||
      'htmlelement' ||
      'content' ||
      'button' => FormioLayoutComponent(contextData: ctx),
      _ =>
        widget.registry.fallbackBuilder != null
            ? widget.registry.fallbackBuilder!(ctx)
            : FormioTextComponent(
                contextData: ctx,
                focusNode: ctx.controller.focusNodeFor(comp.key),
              ),
    };
  }
}
