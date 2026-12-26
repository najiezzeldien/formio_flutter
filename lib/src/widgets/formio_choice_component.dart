import 'dart:async';
import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../controller/formio_field_state.dart';
import '../models/formio_select_option.dart';
import '../registry/formio_component_build_context.dart';
import '../theme/formio_presentation_styles.dart';
import '../theme/formio_theme.dart';
import '../theme/formio_theme_data.dart';
import '../theme/formio_visual_style.dart';
import 'formio_field_chrome.dart';

/// Built-in renderer for Form.io `checkbox`, `switch`, `radio` (inline &
/// stacked), `selectboxes`, and `select` (single, multi-select, inline anchored
/// `Choices.js`-style dropdown, and modal bottom-sheet selector) fields.
class FormioChoiceComponent extends StatelessWidget {
  /// Creates a choice or selection Form.io component.
  const FormioChoiceComponent({
    required this.contextData,
    this.suppressChrome = false,
    super.key,
  });

  /// Component build context supplying schema, state, theme, and callbacks.
  final FormioComponentBuildContext contextData;

  /// Whether to omit the outer [FormioFieldChrome] label wrapper (used inside
  /// compact `datagrid` table cells).
  final bool suppressChrome;

  @override
  Widget build(BuildContext context) {
    return switch (contextData.component.type) {
      'checkbox' => _FormioCheckboxField(
        contextData: contextData,
        suppressChrome: suppressChrome,
      ),
      'switch' => _FormioSwitchField(
        contextData: contextData,
        suppressChrome: suppressChrome,
      ),
      'radio' => _FormioRadioGroupField(
        contextData: contextData,
        suppressChrome: suppressChrome,
      ),
      'selectboxes' => _FormioSelectBoxesField(
        contextData: contextData,
        suppressChrome: suppressChrome,
      ),
      _ =>
        contextData.theme.selectPresentation ==
                FormioSelectPresentation.bottomSheet
            ? _FormioBottomSheetSelectField(
                contextData: contextData,
                suppressChrome: suppressChrome,
              )
            : _FormioAnchoredSelectField(
                contextData: contextData,
                suppressChrome: suppressChrome,
              ),
    };
  }
}

bool _resolveCupertinoControls(
  BuildContext context,
  FormioVisualStyle visualStyle,
) {
  return switch (visualStyle) {
    FormioVisualStyle.cupertino => true,
    FormioVisualStyle.material => false,
    FormioVisualStyle.adaptive => switch (Theme.of(context).platform) {
      TargetPlatform.iOS || TargetPlatform.macOS => true,
      _ => false,
    },
  };
}

Set<String> _extractSelectedKeys(
  Object? val, {
  required bool multiple,
  List<FormioSelectOption> options = const <FormioSelectOption>[],
  String dataSrc = 'values',
}) {
  bool isSelectableToken(Object? item) {
    if (item == null) return false;
    final token = item.toString().trim();
    if (token.isEmpty || token.toLowerCase() == 'null') return false;
    if (dataSrc == 'url' &&
        token == '0' &&
        !options.any((o) => o.value.toString() == '0')) {
      return false;
    }
    return true;
  }

  final selected = <String>{};
  if (multiple && val is List) {
    for (final item in val) {
      if (isSelectableToken(item)) {
        selected.add(item.toString().trim());
      }
    }
  } else if (isSelectableToken(val)) {
    selected.add(val.toString().trim());
  }
  return selected;
}

class _FormioCheckboxField extends StatelessWidget {
  const _FormioCheckboxField({
    required this.contextData,
    required this.suppressChrome,
  });

  final FormioComponentBuildContext contextData;
  final bool suppressChrome;

  @override
  Widget build(BuildContext context) {
    final comp = contextData.component;
    final theme = contextData.theme;
    final checked = contextData.fieldState.value == true;
    final requiredFlag =
        contextData.fieldState.isRequired ?? comp.validation.required;
    final labelStyle = theme.effectiveLabelTextStyle(context);

    final row = InkWell(
      borderRadius: BorderRadius.circular(theme.inputBorderRadius),
      onTap: contextData.isReadOnly
          ? null
          : () => contextData.onChanged(!checked),
      child: Padding(
        padding: const EdgeInsetsDirectional.symmetric(vertical: 4),
        child: Row(
          mainAxisSize: suppressChrome ? MainAxisSize.min : MainAxisSize.max,
          children: <Widget>[
            SizedBox(
              width: 24,
              height: 24,
              child: Checkbox(
                value: checked,
                activeColor: theme.resolvePrimaryColor(context),
                onChanged: contextData.isReadOnly
                    ? null
                    : (val) => contextData.onChanged(val ?? false),
              ),
            ),
            if (!suppressChrome) ...<Widget>[
              const SizedBox(width: 8),
              Expanded(
                child: Text.rich(
                  TextSpan(
                    text: comp.label,
                    style: labelStyle,
                    children: <InlineSpan>[
                      if (requiredFlag)
                        TextSpan(
                          text: ' *',
                          style: labelStyle.copyWith(
                            color: theme.resolveRequiredIndicatorColor(context),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );

    if (suppressChrome) return row;
    return FormioFieldChrome(
      component: comp,
      suppressLabel: true,
      errorText: contextData.fieldState.errorText,
      isRequiredOverride: contextData.fieldState.isRequired,
      child: row,
    );
  }
}

class _FormioSwitchField extends StatelessWidget {
  const _FormioSwitchField({
    required this.contextData,
    required this.suppressChrome,
  });

  final FormioComponentBuildContext contextData;
  final bool suppressChrome;

  @override
  Widget build(BuildContext context) {
    final comp = contextData.component;
    final theme = contextData.theme;
    final active = contextData.fieldState.value == true;
    final useCupertino = _resolveCupertinoControls(context, theme.visualStyle);
    final activeColor = theme.resolvePrimaryColor(context);

    final control = useCupertino
        ? CupertinoSwitch(
            value: active,
            activeTrackColor: activeColor,
            onChanged: contextData.isReadOnly
                ? null
                : (val) => contextData.onChanged(val),
          )
        : Switch(
            value: active,
            activeThumbColor: activeColor,
            onChanged: contextData.isReadOnly
                ? null
                : (val) => contextData.onChanged(val),
          );

    if (suppressChrome) return control;

    return FormioFieldChrome(
      component: comp,
      suppressLabel: true,
      errorText: contextData.fieldState.errorText,
      isRequiredOverride: contextData.fieldState.isRequired,
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              comp.label,
              style: theme.effectiveLabelTextStyle(context),
            ),
          ),
          control,
        ],
      ),
    );
  }
}

class _FormioRadioGroupField extends StatelessWidget {
  const _FormioRadioGroupField({
    required this.contextData,
    required this.suppressChrome,
  });

  final FormioComponentBuildContext contextData;
  final bool suppressChrome;

  @override
  Widget build(BuildContext context) {
    final comp = contextData.component;
    final current = contextData.fieldState.value;
    final useInline = switch (contextData.theme.radioLayout) {
      FormioRadioLayout.inline => true,
      FormioRadioLayout.stacked => false,
      FormioRadioLayout.auto => comp.inline,
    };

    final Widget groupBody;
    if (useInline) {
      groupBody = Padding(
        padding: const EdgeInsetsDirectional.only(top: 4, bottom: 2),
        child: Wrap(
          spacing: 18,
          runSpacing: 10,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            for (final opt in comp.options)
              _FormioInlineRadioOption(
                option: opt,
                isSelected:
                    current != null &&
                    current.toString() == opt.value.toString(),
                disabled: contextData.isReadOnly || opt.disabled,
                contextData: contextData,
              ),
          ],
        ),
      );
    } else {
      groupBody = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          for (final opt in comp.options)
            _FormioStackedRadioOption(
              option: opt,
              isSelected:
                  current != null && current.toString() == opt.value.toString(),
              disabled: contextData.isReadOnly || opt.disabled,
              contextData: contextData,
            ),
        ],
      );
    }

    if (suppressChrome) return groupBody;

    return FormioFieldChrome(
      component: comp,
      errorText: contextData.fieldState.errorText,
      isRequiredOverride: contextData.fieldState.isRequired,
      child: groupBody,
    );
  }
}

class _FormioInlineRadioOption extends StatelessWidget {
  const _FormioInlineRadioOption({
    required this.option,
    required this.isSelected,
    required this.disabled,
    required this.contextData,
  });

  final FormioSelectOption option;
  final bool isSelected;
  final bool disabled;
  final FormioComponentBuildContext contextData;

  @override
  Widget build(BuildContext context) {
    final theme = contextData.theme;
    final activeColor = theme.resolvePrimaryColor(context);
    final labelText = option.label.trim();

    return Semantics(
      inMutuallyExclusiveGroup: true,
      selected: isSelected,
      enabled: !disabled,
      button: true,
      label: labelText,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: disabled ? null : () => contextData.onChanged(option.value),
        child: Padding(
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: 4,
            vertical: 4,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Container(
                width: 19,
                height: 19,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: disabled
                      ? theme.resolveDisabledFillColor(context)
                      : theme.resolveInputFillColor(context),
                  border: Border.all(
                    color: isSelected
                        ? activeColor
                        : theme.resolveBorderColor(context),
                    width: isSelected ? 2.0 : 1.6,
                  ),
                ),
                alignment: Alignment.center,
                child: isSelected
                    ? Container(
                        width: 9.5,
                        height: 9.5,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: activeColor,
                        ),
                      )
                    : null,
              ),
              const SizedBox(width: 7),
              Flexible(
                child: Text(
                  labelText,
                  style: theme.effectiveOptionTextStyle(
                    context,
                    isSelected: isSelected,
                    isDisabled: disabled && !isSelected,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FormioStackedRadioOption extends StatelessWidget {
  const _FormioStackedRadioOption({
    required this.option,
    required this.isSelected,
    required this.disabled,
    required this.contextData,
  });

  final FormioSelectOption option;
  final bool isSelected;
  final bool disabled;
  final FormioComponentBuildContext contextData;

  @override
  Widget build(BuildContext context) {
    final theme = contextData.theme;
    final scheme = Theme.of(context).colorScheme;
    final activeColor = theme.resolvePrimaryColor(context);
    final labelText = option.label.trim();

    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: 6),
      child: Semantics(
        inMutuallyExclusiveGroup: true,
        selected: isSelected,
        enabled: !disabled,
        button: true,
        label: labelText,
        child: InkWell(
          borderRadius: BorderRadius.circular(theme.inputBorderRadius),
          onTap: disabled ? null : () => contextData.onChanged(option.value),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: 12,
              vertical: 9,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(theme.inputBorderRadius),
              color: isSelected
                  ? activeColor.withValues(alpha: 0.10)
                  : (disabled
                        ? theme.resolveDisabledFillColor(context)
                        : theme.resolveInputFillColor(context)),
              border: Border.all(
                color: isSelected
                    ? activeColor
                    : theme.resolveBorderColor(context),
                width: isSelected ? 1.5 : 1.0,
              ),
            ),
            child: Row(
              children: <Widget>[
                Container(
                  width: 19,
                  height: 19,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isSelected ? activeColor : scheme.onSurfaceVariant,
                      width: 1.8,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: isSelected
                      ? Container(
                          width: 9.5,
                          height: 9.5,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: activeColor,
                          ),
                        )
                      : null,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    labelText,
                    style: theme.effectiveOptionTextStyle(
                      context,
                      isSelected: isSelected,
                      isDisabled: disabled && !isSelected,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FormioSelectBoxesField extends StatelessWidget {
  const _FormioSelectBoxesField({
    required this.contextData,
    required this.suppressChrome,
  });

  final FormioComponentBuildContext contextData;
  final bool suppressChrome;

  @override
  Widget build(BuildContext context) {
    final comp = contextData.component;
    final theme = contextData.theme;
    final rawMap = contextData.fieldState.value;
    final currentMap = <String, bool>{
      for (final opt in comp.options)
        opt.value.toString():
            rawMap is Map && rawMap[opt.value.toString()] == true,
    };

    final wrap = Wrap(
      spacing: 8,
      runSpacing: 8,
      children: <Widget>[
        for (final opt in comp.options)
          FilterChip(
            label: Text(
              opt.label,
              style: theme.effectiveOptionTextStyle(
                context,
                isSelected: currentMap[opt.value.toString()] ?? false,
                isDisabled: contextData.isReadOnly || opt.disabled,
              ),
            ),
            selected: currentMap[opt.value.toString()] ?? false,
            onSelected: (contextData.isReadOnly || opt.disabled)
                ? null
                : (val) {
                    contextData.onChanged(<String, bool>{
                      ...currentMap,
                      opt.value.toString(): val,
                    });
                  },
          ),
      ],
    );

    if (suppressChrome) return wrap;

    return FormioFieldChrome(
      component: comp,
      errorText: contextData.fieldState.errorText,
      isRequiredOverride: contextData.fieldState.isRequired,
      child: wrap,
    );
  }
}

/// `Choices.js`-parity inline anchored select dropdown with instant search,
/// active focus glow ring, one-tap clear button, multi-select removable chips,
/// and `O(1)` virtualized scrolling (`itemExtent: 44`).
class _FormioAnchoredSelectField extends StatefulWidget {
  const _FormioAnchoredSelectField({
    required this.contextData,
    required this.suppressChrome,
  });

  final FormioComponentBuildContext contextData;
  final bool suppressChrome;

  @override
  State<_FormioAnchoredSelectField> createState() =>
      _FormioAnchoredSelectFieldState();
}

class _FormioAnchoredSelectFieldState
    extends State<_FormioAnchoredSelectField> {
  final OverlayPortalController _overlayController = OverlayPortalController();
  final LayerLink _layerLink = LayerLink();
  final GlobalKey _triggerKey = GlobalKey();
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();

  String _query = '';
  double _triggerWidth = 280;
  bool _openAbove = false;
  double _maxListHeight = 228;

  bool get _isOpen => _overlayController.isShowing;

  @override
  void didUpdateWidget(covariant _FormioAnchoredSelectField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.contextData.isReadOnly && _isOpen) {
      _closeMenu();
    }
  }

  @override
  void dispose() {
    if (_overlayController.isShowing) {
      _overlayController.hide();
    }
    _searchFocusNode.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _toggleMenu() {
    if (widget.contextData.isReadOnly) {
      return;
    }
    if (_isOpen) {
      _closeMenu();
      return;
    }
    final comp = widget.contextData.component;
    if (comp.dataSrc == 'url') {
      unawaited(
        widget.contextData.controller.ensureRemoteOptionsLoaded(
          comp,
          rowData: widget.contextData.rowData,
        ),
      );
    }
    FocusManager.instance.primaryFocus?.unfocus();
    _measureTriggerGeometry();
    _query = '';
    _searchController.clear();
    _overlayController.show();
    setState(() {});

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_isOpen) return;
      final triggerCtx = _triggerKey.currentContext;
      if (triggerCtx != null && triggerCtx.mounted) {
        unawaited(
          Scrollable.ensureVisible(
            triggerCtx,
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
          ),
        );
      }
      if (mounted && _isOpen) {
        setState(_measureTriggerGeometry);
      }
    });
  }

  void _closeMenu() {
    if (!_isOpen) return;
    _searchFocusNode.unfocus();
    _overlayController.hide();
    if (mounted) {
      setState(() {
        _query = '';
        _searchController.clear();
      });
    }
  }

  void _measureTriggerGeometry() {
    final triggerCtx = _triggerKey.currentContext;
    if (triggerCtx == null || !triggerCtx.mounted) return;
    final box = triggerCtx.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return;

    final mq = MediaQuery.maybeOf(triggerCtx);
    final screenHeight = mq?.size.height ?? 720;
    final topInset = mq?.padding.top ?? 24;
    final bottomInset = math.max(
      mq?.viewInsets.bottom ?? 0,
      mq?.padding.bottom ?? 16,
    );

    final topLeft = box.localToGlobal(Offset.zero);
    final bottomY = topLeft.dy + box.size.height;
    final availableBelow = screenHeight - bottomInset - bottomY - 12;
    final availableAbove = topLeft.dy - topInset - 12;

    _triggerWidth = box.size.width;
    _openAbove = availableBelow < 176 && availableAbove > availableBelow;
    final available = _openAbove ? availableAbove : availableBelow;
    _maxListHeight = (available - 56).clamp(110.0, 232.0);
  }

  Set<String> _currentSelectedKeys() {
    final comp = widget.contextData.component;
    final options = widget.contextData.fieldState.remoteOptions ?? comp.options;
    return _extractSelectedKeys(
      widget.contextData.fieldState.value,
      multiple: comp.multiple,
      options: options,
      dataSrc: comp.dataSrc,
    );
  }

  void _clearSelection() {
    final comp = widget.contextData.component;
    widget.contextData.onChanged(comp.multiple ? const <Object?>[] : null);
    if (_isOpen) {
      setState(() {});
    }
  }

  void _removeSingleMultiChip(String valueKey, List<FormioSelectOption> opts) {
    final nextKeys = _currentSelectedKeys()..remove(valueKey);
    final chosen = opts
        .where((o) => nextKeys.contains(o.value.toString()))
        .map((o) => o.value)
        .toList(growable: false);
    widget.contextData.onChanged(chosen);
  }

  void _selectOption(
    FormioSelectOption opt,
    List<FormioSelectOption> allOptions,
  ) {
    if (opt.disabled) return;
    final comp = widget.contextData.component;
    if (comp.multiple) {
      final keys = _currentSelectedKeys();
      final k = opt.value.toString();
      if (keys.contains(k)) {
        keys.remove(k);
      } else {
        keys.add(k);
      }
      final chosen = allOptions
          .where((o) => keys.contains(o.value.toString()))
          .map((o) => o.value)
          .toList(growable: false);
      widget.contextData.onChanged(chosen);
      setState(() {});
    } else {
      widget.contextData.onChanged(opt.value);
      _closeMenu();
    }
  }

  @override
  Widget build(BuildContext context) {
    final ctx = widget.contextData;
    final comp = ctx.component;
    final state = ctx.fieldState;
    final theme = ctx.theme;
    final isReadOnly = ctx.isReadOnly;
    final isLoading = state.isLoadingOptions;
    final hasError = state.errorText != null;
    final options = state.remoteOptions ?? comp.options;
    final selectedKeys = _currentSelectedKeys();

    final capturedMaterialTheme = Theme.of(context);
    final capturedDirection = Directionality.of(context);

    final triggerBox = OverlayPortal(
      controller: _overlayController,
      overlayChildBuilder: (overlayContext) {
        return Directionality(
          textDirection: capturedDirection,
          child: FormioStyleScope(
            theme: theme,
            capturedMaterialTheme: capturedMaterialTheme,
            child: _FormioAnchoredSelectOverlay(
              layerLink: _layerLink,
              width: _triggerWidth,
              openAbove: _openAbove,
              maxListHeight: _maxListHeight,
              options: options,
              selectedKeys: selectedKeys,
              isLoading: isLoading,
              query: _query,
              searchController: _searchController,
              searchFocusNode: _searchFocusNode,
              searchHint: ctx.localizations.searchHint,
              noResultsLabel: ctx.localizations.noResultsLabel,
              formTheme: theme,
              onQueryChanged: (q) => setState(() => _query = q),
              onOptionTapped: (opt) => _selectOption(opt, options),
              onDismiss: _closeMenu,
            ),
          ),
        );
      },
      child: CompositedTransformTarget(
        link: _layerLink,
        child: _FormioSelectTriggerSurface(
          key: _triggerKey,
          contextData: ctx,
          options: options,
          selectedKeys: selectedKeys,
          isOpen: _isOpen,
          isLoading: isLoading,
          hasError: hasError,
          onTap: isReadOnly ? null : _toggleMenu,
          onClear: _clearSelection,
          onRemoveChipKey: (k) => _removeSingleMultiChip(k, options),
        ),
      ),
    );

    if (widget.suppressChrome) {
      return triggerBox;
    }

    return FormioFieldChrome(
      component: comp,
      errorText: state.errorText,
      isRequiredOverride: state.isRequired,
      child: triggerBox,
    );
  }
}

/// Modal bottom-sheet `select` alternative configured via
/// `FormioSelectPresentation.bottomSheet`.
class _FormioBottomSheetSelectField extends StatelessWidget {
  const _FormioBottomSheetSelectField({
    required this.contextData,
    required this.suppressChrome,
  });

  final FormioComponentBuildContext contextData;
  final bool suppressChrome;

  Future<void> _openSheet(BuildContext context) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final capturedMaterial = Theme.of(context);
    final capturedDir = Directionality.of(context);
    final comp = contextData.component;
    final theme = contextData.theme;
    if (comp.dataSrc == 'url') {
      unawaited(
        contextData.controller.ensureRemoteOptionsLoaded(
          comp,
          rowData: contextData.rowData,
        ),
      );
    }

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return Directionality(
          textDirection: capturedDir,
          child: FormioStyleScope(
            theme: theme,
            capturedMaterialTheme: capturedMaterial,
            child: ValueListenableBuilder<FormioFieldState>(
              valueListenable: contextData.controller.nodeListenable(comp),
              builder: (listenableCtx, liveState, _) {
                final liveOptions = liveState.remoteOptions ?? comp.options;
                return _FormioModalSelectSheet(
                  title: comp.label.trim().isNotEmpty
                      ? comp.label.trim()
                      : contextData.localizations.selectPlaceholder,
                  options: liveOptions,
                  isLoading: liveState.isLoadingOptions,
                  initialSelectedKeys: _extractSelectedKeys(
                    liveState.value ?? contextData.fieldState.value,
                    multiple: comp.multiple,
                    options: liveOptions,
                    dataSrc: comp.dataSrc,
                  ),
                  multiple: comp.multiple,
                  searchHint: contextData.localizations.searchHint,
                  noResultsLabel: contextData.localizations.noResultsLabel,
                  doneLabel: contextData.localizations.doneLabel,
                  formTheme: theme,
                  onSelectionChanged: contextData.onChanged,
                );
              },
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final comp = contextData.component;
    final state = contextData.fieldState;
    final isReadOnly = contextData.isReadOnly;
    final isLoading = state.isLoadingOptions;
    final options = state.remoteOptions ?? comp.options;
    final selectedKeys = _extractSelectedKeys(
      state.value,
      multiple: comp.multiple,
      options: options,
      dataSrc: comp.dataSrc,
    );

    final trigger = _FormioSelectTriggerSurface(
      contextData: contextData,
      options: options,
      selectedKeys: selectedKeys,
      isOpen: false,
      isLoading: isLoading,
      hasError: state.errorText != null,
      onTap: isReadOnly ? null : () => _openSheet(context),
      onClear: () =>
          contextData.onChanged(comp.multiple ? const <Object?>[] : null),
      onRemoveChipKey: (key) {
        final next = Set<String>.of(selectedKeys)..remove(key);
        final chosen = options
            .where((o) => next.contains(o.value.toString()))
            .map((o) => o.value)
            .toList(growable: false);
        contextData.onChanged(chosen);
      },
    );

    if (suppressChrome) return trigger;

    return FormioFieldChrome(
      component: comp,
      errorText: state.errorText,
      isRequiredOverride: state.isRequired,
      child: trigger,
    );
  }
}

class _FormioSelectTriggerSurface extends StatelessWidget {
  const _FormioSelectTriggerSurface({
    required this.contextData,
    required this.options,
    required this.selectedKeys,
    required this.isOpen,
    required this.isLoading,
    required this.hasError,
    required this.onTap,
    required this.onClear,
    required this.onRemoveChipKey,
    super.key,
  });

  final FormioComponentBuildContext contextData;
  final List<FormioSelectOption> options;
  final Set<String> selectedKeys;
  final bool isOpen;
  final bool isLoading;
  final bool hasError;
  final VoidCallback? onTap;
  final VoidCallback onClear;
  final ValueChanged<String> onRemoveChipKey;

  @override
  Widget build(BuildContext context) {
    final comp = contextData.component;
    final theme = contextData.theme;
    final isReadOnly = contextData.isReadOnly;
    final scheme = Theme.of(context).colorScheme;

    final activePrimary = theme.resolvePrimaryColor(context);
    final activeFocused = theme.resolveFocusedBorderColor(context);
    final activeError = theme.resolveErrorColor(context);
    final restingBorder = theme.resolveBorderColor(context);
    final inactiveBorder = theme.resolveDisabledBorderColor(context);
    final editableFill = theme.resolveInputFillColor(context);
    final inactiveFill = theme.resolveDisabledFillColor(context);

    final borderColor = hasError
        ? activeError
        : (isOpen
              ? activeFocused
              : (isReadOnly ? inactiveBorder : restingBorder));

    final placeholder = comp.placeholder.isNotEmpty
        ? comp.placeholder
        : contextData.localizations.selectPlaceholder;

    var singleDisplay = '';
    if (!comp.multiple && selectedKeys.isNotEmpty) {
      final target = selectedKeys.first;
      final match = options
          .where((o) => o.value.toString() == target)
          .firstOrNull;
      singleDisplay = (match?.label ?? target).trim();
    }

    final useCupertinoSpinner = _resolveCupertinoControls(
      context,
      theme.visualStyle,
    );

    List<BoxShadow>? focusRing;
    if (theme.showFocusRing) {
      if (isOpen) {
        focusRing = <BoxShadow>[
          BoxShadow(
            color: (hasError ? activeError : activeFocused).withValues(
              alpha: 0.15,
            ),
            spreadRadius: 3,
          ),
        ];
      } else if (hasError) {
        focusRing = <BoxShadow>[
          BoxShadow(
            color: activeError.withValues(alpha: 0.12),
            spreadRadius: 2.5,
          ),
        ];
      }
    }

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(theme.inputBorderRadius),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          constraints: const BoxConstraints(minHeight: 44),
          padding: theme.contentPadding,
          decoration: BoxDecoration(
            color: isReadOnly ? inactiveFill : editableFill,
            borderRadius: BorderRadius.circular(theme.inputBorderRadius),
            border: Border.all(
              color: borderColor,
              width: (isOpen || hasError) ? theme.focusedBorderWidth : 1.0,
            ),
            boxShadow: focusRing,
          ),
          child: Row(
            children: <Widget>[
              Expanded(
                child: comp.multiple && selectedKeys.isNotEmpty
                    ? _FormioMultiSelectChips(
                        options: options,
                        selectedKeys: selectedKeys,
                        formTheme: theme,
                        isReadOnly: isReadOnly,
                        onRemoveKey: onRemoveChipKey,
                      )
                    : Text(
                        singleDisplay.isEmpty ? placeholder : singleDisplay,
                        style: singleDisplay.isEmpty
                            ? theme.effectiveHintTextStyle(context)
                            : theme.effectiveInputTextStyle(
                                context,
                                isReadOnly: isReadOnly,
                              ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
              ),
              const SizedBox(width: 6),
              if (isLoading)
                SizedBox(
                  width: 18,
                  height: 18,
                  child: useCupertinoSpinner
                      ? const CupertinoActivityIndicator()
                      : CircularProgressIndicator(
                          strokeWidth: 2,
                          color: activePrimary,
                        ),
                )
              else ...<Widget>[
                if (!isReadOnly && selectedKeys.isNotEmpty)
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: onClear,
                    child: Padding(
                      padding: const EdgeInsetsDirectional.symmetric(
                        horizontal: 4,
                        vertical: 2,
                      ),
                      child: Icon(
                        Icons.close_rounded,
                        size: 16,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                AnimatedRotation(
                  turns: isOpen ? 0.5 : 0.0,
                  duration: const Duration(milliseconds: 160),
                  child: Icon(
                    Icons.keyboard_arrow_down_rounded,
                    size: 20,
                    color: isOpen ? activeFocused : scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _FormioMultiSelectChips extends StatelessWidget {
  const _FormioMultiSelectChips({
    required this.options,
    required this.selectedKeys,
    required this.formTheme,
    required this.isReadOnly,
    required this.onRemoveKey,
  });

  final List<FormioSelectOption> options;
  final Set<String> selectedKeys;
  final FormioThemeData formTheme;
  final bool isReadOnly;
  final ValueChanged<String> onRemoveKey;

  @override
  Widget build(BuildContext context) {
    final primaryColor = formTheme.resolvePrimaryColor(context);
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: <Widget>[
        for (final key in selectedKeys)
          _FormioSelectedChipItem(
            label:
                (options
                            .where((o) => o.value.toString() == key)
                            .firstOrNull
                            ?.label ??
                        key)
                    .trim(),
            primaryColor: primaryColor,
            formTheme: formTheme,
            onRemove: isReadOnly ? null : () => onRemoveKey(key),
          ),
      ],
    );
  }
}

class _FormioSelectedChipItem extends StatelessWidget {
  const _FormioSelectedChipItem({
    required this.label,
    required this.primaryColor,
    required this.formTheme,
    required this.onRemove,
  });

  final String label;
  final Color primaryColor;
  final FormioThemeData formTheme;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final chipStyle = formTheme.applyFont(
      (Theme.of(context).textTheme.labelMedium ?? const TextStyle()).copyWith(
        color: primaryColor,
        fontWeight: FontWeight.w700,
      ),
      overrideExistingFamily: true,
    );

    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: 9,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        color: primaryColor.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: primaryColor.withValues(alpha: 0.34)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: chipStyle,
            ),
          ),
          if (onRemove != null) ...<Widget>[
            const SizedBox(width: 4),
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onRemove,
              child: Icon(Icons.close_rounded, size: 14, color: primaryColor),
            ),
          ],
        ],
      ),
    );
  }
}

class _FormioAnchoredSelectOverlay extends StatelessWidget {
  const _FormioAnchoredSelectOverlay({
    required this.layerLink,
    required this.width,
    required this.openAbove,
    required this.maxListHeight,
    required this.options,
    required this.selectedKeys,
    required this.isLoading,
    required this.query,
    required this.searchController,
    required this.searchFocusNode,
    required this.searchHint,
    required this.noResultsLabel,
    required this.formTheme,
    required this.onQueryChanged,
    required this.onOptionTapped,
    required this.onDismiss,
  });

  final LayerLink layerLink;
  final double width;
  final bool openAbove;
  final double maxListHeight;
  final List<FormioSelectOption> options;
  final Set<String> selectedKeys;
  final bool isLoading;
  final String query;
  final TextEditingController searchController;
  final FocusNode searchFocusNode;
  final String searchHint;
  final String noResultsLabel;
  final FormioThemeData formTheme;
  final ValueChanged<String> onQueryChanged;
  final ValueChanged<FormioSelectOption> onOptionTapped;
  final VoidCallback onDismiss;

  static const double _itemExtent = 44.0;

  @override
  Widget build(BuildContext context) {
    final trimmedQuery = query.trim().toLowerCase();
    final filtered = trimmedQuery.isEmpty
        ? options
        : options
              .where((o) => o.label.toLowerCase().contains(trimmedQuery))
              .toList(growable: false);

    final showSearchBox =
        !isLoading && (options.length > 4 || trimmedQuery.isNotEmpty);
    final computedListHeight = (isLoading && options.isEmpty)
        ? 76.0
        : (filtered.isEmpty
              ? 56.0
              : math.min(filtered.length * _itemExtent + 8.0, maxListHeight));
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryColor = formTheme.resolvePrimaryColor(context);
    final surfaceColor = formTheme.resolveSurfaceColor(context);
    final inputFillColor = formTheme.resolveInputFillColor(context);
    final borderColor = formTheme.resolveBorderColor(context);

    return Stack(
      children: <Widget>[
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTap: onDismiss,
            onPanDown: (_) => onDismiss(),
          ),
        ),
        CompositedTransformFollower(
          link: layerLink,
          showWhenUnlinked: false,
          targetAnchor: openAbove ? Alignment.topLeft : Alignment.bottomLeft,
          followerAnchor: openAbove ? Alignment.bottomLeft : Alignment.topLeft,
          offset: Offset(0, openAbove ? -4 : 4),
          child: Material(
            color: surfaceColor,
            elevation: 0,
            borderRadius: BorderRadius.circular(formTheme.inputBorderRadius),
            child: Container(
              width: width,
              decoration: BoxDecoration(
                color: surfaceColor,
                borderRadius: BorderRadius.circular(
                  formTheme.inputBorderRadius,
                ),
                border: Border.all(
                  color: primaryColor.withValues(alpha: isDark ? 0.50 : 0.34),
                ),
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: formTheme.resolveDropdownShadowColor(context),
                    blurRadius: 22,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  if (showSearchBox)
                    Container(
                      padding: const EdgeInsetsDirectional.fromSTEB(
                        10,
                        8,
                        10,
                        8,
                      ),
                      decoration: BoxDecoration(
                        color: isDark
                            ? scheme.surfaceContainer
                            : scheme.surfaceContainerLowest,
                        border: Border(
                          bottom: BorderSide(
                            color: borderColor.withValues(alpha: 0.65),
                          ),
                        ),
                      ),
                      child: SizedBox(
                        height: 36,
                        child: TextField(
                          controller: searchController,
                          focusNode: searchFocusNode,
                          style: formTheme.effectiveInputTextStyle(
                            context,
                            isReadOnly: false,
                          ),
                          textInputAction: TextInputAction.search,
                          decoration: InputDecoration(
                            isDense: true,
                            filled: true,
                            fillColor: inputFillColor,
                            hintText: searchHint,
                            hintStyle: formTheme.effectiveHintTextStyle(
                              context,
                            ),
                            prefixIcon: Icon(
                              Icons.search_rounded,
                              size: 18,
                              color: scheme.onSurfaceVariant,
                            ),
                            prefixIconConstraints: const BoxConstraints(
                              minWidth: 34,
                              minHeight: 34,
                            ),
                            suffixIcon: query.isNotEmpty
                                ? GestureDetector(
                                    onTap: () {
                                      searchController.clear();
                                      onQueryChanged('');
                                    },
                                    child: Icon(
                                      Icons.close_rounded,
                                      size: 16,
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  )
                                : null,
                            suffixIconConstraints: const BoxConstraints(
                              minWidth: 30,
                              minHeight: 30,
                            ),
                            contentPadding:
                                const EdgeInsetsDirectional.symmetric(
                                  horizontal: 10,
                                  vertical: 8,
                                ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                              borderSide: BorderSide(color: borderColor),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                              borderSide: BorderSide(color: borderColor),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                              borderSide: BorderSide(
                                color: primaryColor,
                                width: 1.4,
                              ),
                            ),
                          ),
                          onChanged: onQueryChanged,
                        ),
                      ),
                    ),
                  SizedBox(
                    height: computedListHeight,
                    child: (isLoading && options.isEmpty)
                        ? Center(
                            child: SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                                color: primaryColor,
                              ),
                            ),
                          )
                        : (filtered.isEmpty
                              ? Center(
                                  child: Padding(
                                    padding:
                                        const EdgeInsetsDirectional.symmetric(
                                          horizontal: 12,
                                        ),
                                    child: Text(
                                      noResultsLabel,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: formTheme.effectiveHintTextStyle(
                                        context,
                                      ),
                                    ),
                                  ),
                                )
                              : ListView.builder(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 4,
                                  ),
                                  itemExtent: _itemExtent,
                                  itemCount: filtered.length,
                                  itemBuilder: (itemContext, index) {
                                    final opt = filtered[index];
                                    final isSelected = selectedKeys.contains(
                                      opt.value.toString(),
                                    );
                                    return _FormioDropdownOptionRow(
                                      option: opt,
                                      isSelected: isSelected,
                                      formTheme: formTheme,
                                      onTap: () => onOptionTapped(opt),
                                    );
                                  },
                                )),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _FormioModalSelectSheet extends StatefulWidget {
  const _FormioModalSelectSheet({
    required this.title,
    required this.options,
    required this.isLoading,
    required this.initialSelectedKeys,
    required this.multiple,
    required this.searchHint,
    required this.noResultsLabel,
    required this.doneLabel,
    required this.formTheme,
    required this.onSelectionChanged,
  });

  final String title;
  final List<FormioSelectOption> options;
  final bool isLoading;
  final Set<String> initialSelectedKeys;
  final bool multiple;
  final String searchHint;
  final String noResultsLabel;
  final String doneLabel;
  final FormioThemeData formTheme;
  final ValueChanged<Object?> onSelectionChanged;

  @override
  State<_FormioModalSelectSheet> createState() =>
      _FormioModalSelectSheetState();
}

class _FormioModalSelectSheetState extends State<_FormioModalSelectSheet> {
  final TextEditingController _searchController = TextEditingController();
  late final Set<String> _selectedKeys;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _selectedKeys = Set<String>.of(widget.initialSelectedKeys);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _handleOptionTap(FormioSelectOption opt) {
    if (opt.disabled) return;
    if (!widget.multiple) {
      widget.onSelectionChanged(opt.value);
      Navigator.of(context).pop();
      return;
    }
    setState(() {
      final k = opt.value.toString();
      if (_selectedKeys.contains(k)) {
        _selectedKeys.remove(k);
      } else {
        _selectedKeys.add(k);
      }
    });
    final chosen = widget.options
        .where((o) => _selectedKeys.contains(o.value.toString()))
        .map((o) => o.value)
        .toList(growable: false);
    widget.onSelectionChanged(chosen);
  }

  @override
  Widget build(BuildContext context) {
    final formTheme = widget.formTheme;
    final surfaceColor = formTheme.resolveSurfaceColor(context);
    final borderColor = formTheme.resolveBorderColor(context);
    final primaryColor = formTheme.resolvePrimaryColor(context);
    final trimmedQuery = _query.trim().toLowerCase();
    final filtered = trimmedQuery.isEmpty
        ? widget.options
        : widget.options
              .where((o) => o.label.toLowerCase().contains(trimmedQuery))
              .toList(growable: false);

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.72,
        ),
        decoration: BoxDecoration(
          color: surfaceColor,
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(formTheme.panelBorderRadius),
          ),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(16, 14, 12, 10),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        widget.title,
                        style: formTheme.effectivePanelTitleTextStyle(context),
                      ),
                    ),
                    if (widget.multiple)
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: Text(
                          widget.doneLabel,
                          style: formTheme.effectiveButtonTextStyle(
                            context,
                            foregroundColor: primaryColor,
                          ),
                        ),
                      )
                    else
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.close_rounded, size: 20),
                      ),
                  ],
                ),
              ),
              if (widget.options.length > 4 || trimmedQuery.isNotEmpty)
                Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 10),
                  child: TextField(
                    controller: _searchController,
                    style: formTheme.effectiveInputTextStyle(
                      context,
                      isReadOnly: false,
                    ),
                    decoration: formTheme.buildInputDecoration(
                      context,
                      hintText: widget.searchHint,
                      prefixIcon: const Icon(Icons.search_rounded, size: 19),
                    ),
                    onChanged: (q) => setState(() => _query = q),
                  ),
                ),
              Divider(height: 1, color: borderColor),
              Flexible(
                child: (widget.isLoading && widget.options.isEmpty)
                    ? Padding(
                        padding: const EdgeInsets.all(32),
                        child: Center(
                          child: SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.2,
                              color: primaryColor,
                            ),
                          ),
                        ),
                      )
                    : (filtered.isEmpty
                          ? Padding(
                              padding: const EdgeInsets.all(28),
                              child: Center(
                                child: Text(
                                  widget.noResultsLabel,
                                  style: formTheme.effectiveHintTextStyle(
                                    context,
                                  ),
                                ),
                              ),
                            )
                          : ListView.builder(
                              shrinkWrap: true,
                              itemExtent: 48.0,
                              itemCount: filtered.length,
                              itemBuilder: (itemContext, index) {
                                final opt = filtered[index];
                                return _FormioDropdownOptionRow(
                                  option: opt,
                                  isSelected: _selectedKeys.contains(
                                    opt.value.toString(),
                                  ),
                                  formTheme: formTheme,
                                  onTap: () => _handleOptionTap(opt),
                                );
                              },
                            )),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FormioDropdownOptionRow extends StatelessWidget {
  const _FormioDropdownOptionRow({
    required this.option,
    required this.isSelected,
    required this.formTheme,
    required this.onTap,
  });

  final FormioSelectOption option;
  final bool isSelected;
  final FormioThemeData formTheme;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final primaryColor = formTheme.resolvePrimaryColor(context);
    final labelText = option.label.trim();

    return InkWell(
      onTap: option.disabled ? null : onTap,
      child: Container(
        padding: const EdgeInsetsDirectional.symmetric(horizontal: 12),
        color: isSelected
            ? primaryColor.withValues(alpha: 0.12)
            : Colors.transparent,
        alignment: AlignmentDirectional.centerStart,
        child: Row(
          children: <Widget>[
            Expanded(
              child: Text(
                labelText,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: formTheme.effectiveOptionTextStyle(
                  context,
                  isSelected: isSelected,
                  isDisabled: option.disabled,
                ),
              ),
            ),
            if (isSelected) ...<Widget>[
              const SizedBox(width: 8),
              Icon(Icons.check_rounded, size: 18, color: primaryColor),
            ],
          ],
        ),
      ),
    );
  }
}
