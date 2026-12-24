import 'dart:async';
import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../models/formio_select_option.dart';
import '../registry/formio_component_build_context.dart';
import '../theme/formio_visual_style.dart';
import 'formio_field_chrome.dart';

/// Built-in renderer for Form.io `checkbox`, `switch`, `radio` (inline &
/// stacked), `selectboxes`, and `select` (single, multi-select, and
/// `Choices.js`-style inline anchored searchable dropdown) fields.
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
      _ => _FormioAnchoredSelectField(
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
    final checked = contextData.fieldState.value == true;
    final scheme = Theme.of(context).colorScheme;
    final requiredFlag =
        contextData.fieldState.isRequired ?? comp.validation.required;

    final row = InkWell(
      borderRadius: BorderRadius.circular(contextData.theme.inputBorderRadius),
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
                activeColor: contextData.theme.primaryColor ?? scheme.primary,
                onChanged: contextData.isReadOnly
                    ? null
                    : (val) => contextData.onChanged(val ?? false),
              ),
            ),
            if (!suppressChrome) ...<Widget>[
              const SizedBox(width: 8),
              Expanded(
                child: RichText(
                  text: TextSpan(
                    text: comp.label,
                    style:
                        contextData.theme.labelTextStyle ??
                        Theme.of(context).textTheme.bodyMedium
                            ?.copyWith(color: scheme.onSurface),
                    children: <InlineSpan>[
                      if (requiredFlag)
                        TextSpan(
                          text: ' *',
                          style: TextStyle(
                            color:
                                contextData.theme.requiredIndicatorColor ??
                                scheme.error,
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
    final active = contextData.fieldState.value == true;
    final useCupertino = _resolveCupertinoControls(
      context,
      contextData.theme.visualStyle,
    );

    final control = useCupertino
        ? CupertinoSwitch(
            value: active,
            onChanged: contextData.isReadOnly
                ? null
                : (val) => contextData.onChanged(val),
          )
        : Switch(
            value: active,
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
              style:
                  contextData.theme.labelTextStyle ??
                  Theme.of(context).textTheme.bodyMedium,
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

    final Widget groupBody;
    if (comp.inline) {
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
    final scheme = Theme.of(context).colorScheme;
    final activeColor = contextData.theme.primaryColor ?? scheme.primary;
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
                      ? (contextData.theme.disabledFillColor ??
                            const Color(0xFFF1F4F9))
                      : Colors.white,
                  border: Border.all(
                    color: isSelected
                        ? activeColor
                        : (contextData.theme.borderColor ??
                              scheme.outlineVariant),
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
                  style: contextData.theme
                      .effectiveInputTextStyle(context, isReadOnly: false)
                      .copyWith(fontSize: 13.5),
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
    final scheme = Theme.of(context).colorScheme;
    final activeColor = contextData.theme.primaryColor ?? scheme.primary;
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
          borderRadius: BorderRadius.circular(
            contextData.theme.inputBorderRadius,
          ),
          onTap: disabled ? null : () => contextData.onChanged(option.value),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: 12,
              vertical: 9,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(
                contextData.theme.inputBorderRadius,
              ),
              color: isSelected
                  ? activeColor.withValues(alpha: 0.08)
                  : (disabled
                        ? (contextData.theme.disabledFillColor ??
                              const Color(0xFFF1F4F9))
                        : (contextData.theme.inputFillColor ??
                              scheme.surfaceContainerLowest)),
              border: Border.all(
                color: isSelected
                    ? activeColor
                    : (contextData.theme.borderColor ?? scheme.outlineVariant),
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
                    style: contextData.theme.effectiveInputTextStyle(
                      context,
                      isReadOnly: false,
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
            label: Text(opt.label),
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
    if (widget.contextData.isReadOnly ||
        widget.contextData.fieldState.isLoadingOptions) {
      return;
    }
    if (_isOpen) {
      _closeMenu();
      return;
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
    final val = widget.contextData.fieldState.value;
    final selected = <String>{};
    if (widget.contextData.component.multiple && val is List) {
      for (final item in val) {
        if (item != null && item.toString().isNotEmpty) {
          selected.add(item.toString());
        }
      }
    } else if (val != null && val.toString().isNotEmpty) {
      selected.add(val.toString());
    }
    return selected;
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

    final scheme = Theme.of(context).colorScheme;
    final activePrimary = theme.primaryColor ?? scheme.primary;
    final activeError = theme.errorColor ?? scheme.error;
    final restingBorder = theme.borderColor ?? scheme.outlineVariant;
    final inactiveBorder =
        theme.disabledBorderColor ?? restingBorder.withValues(alpha: 0.75);
    final editableFill = theme.inputFillColor ?? Colors.white;
    final inactiveFill =
        theme.disabledFillColor ??
        (Theme.of(context).brightness == Brightness.dark
            ? scheme.surfaceContainerHighest.withValues(alpha: 0.30)
            : const Color(0xFFF1F4F9));

    final borderColor = hasError
        ? activeError
        : (_isOpen
              ? activePrimary
              : (isReadOnly ? inactiveBorder : restingBorder));

    final placeholder = comp.placeholder.isNotEmpty
        ? comp.placeholder
        : ctx.localizations.selectPlaceholder;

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

    final triggerBox = OverlayPortal(
      controller: _overlayController,
      overlayChildBuilder: (overlayContext) {
        return _FormioAnchoredSelectOverlay(
          layerLink: _layerLink,
          width: _triggerWidth,
          openAbove: _openAbove,
          maxListHeight: _maxListHeight,
          options: options,
          selectedKeys: selectedKeys,
          multiple: comp.multiple,
          query: _query,
          searchController: _searchController,
          searchFocusNode: _searchFocusNode,
          searchHint: ctx.localizations.searchHint,
          noResultsLabel: ctx.localizations.noResultsLabel,
          primaryColor: activePrimary,
          surfaceColor: theme.surfaceColor ?? Colors.white,
          onQueryChanged: (q) => setState(() => _query = q),
          onOptionTapped: (opt) => _selectOption(opt, options),
          onDismiss: _closeMenu,
        );
      },
      child: CompositedTransformTarget(
        link: _layerLink,
        child: Material(
          key: _triggerKey,
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(theme.inputBorderRadius),
            onTap: (isReadOnly || isLoading) ? null : _toggleMenu,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              constraints: const BoxConstraints(minHeight: 44),
              padding: theme.contentPadding,
              decoration: BoxDecoration(
                color: isReadOnly ? inactiveFill : editableFill,
                borderRadius: BorderRadius.circular(theme.inputBorderRadius),
                border: Border.all(
                  color: borderColor,
                  width: (_isOpen || hasError) ? 1.5 : 1.0,
                ),
                boxShadow: _isOpen
                    ? <BoxShadow>[
                        BoxShadow(
                          color: (hasError ? activeError : activePrimary)
                              .withValues(alpha: 0.15),
                          spreadRadius: 3,
                        ),
                      ]
                    : (hasError
                          ? <BoxShadow>[
                              BoxShadow(
                                color: activeError.withValues(alpha: 0.12),
                                spreadRadius: 2.5,
                              ),
                            ]
                          : null),
              ),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: comp.multiple && selectedKeys.isNotEmpty
                        ? _FormioMultiSelectChips(
                            options: options,
                            selectedKeys: selectedKeys,
                            primaryColor: activePrimary,
                            isReadOnly: isReadOnly,
                            onRemoveKey: (k) =>
                                _removeSingleMultiChip(k, options),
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
                        onTap: _clearSelection,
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
                      turns: _isOpen ? 0.5 : 0.0,
                      duration: const Duration(milliseconds: 160),
                      child: Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 20,
                        color: _isOpen
                            ? activePrimary
                            : scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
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

class _FormioMultiSelectChips extends StatelessWidget {
  const _FormioMultiSelectChips({
    required this.options,
    required this.selectedKeys,
    required this.primaryColor,
    required this.isReadOnly,
    required this.onRemoveKey,
  });

  final List<FormioSelectOption> options;
  final Set<String> selectedKeys;
  final Color primaryColor;
  final bool isReadOnly;
  final ValueChanged<String> onRemoveKey;

  @override
  Widget build(BuildContext context) {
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
    required this.onRemove,
  });

  final String label;
  final Color primaryColor;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: 9,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        color: primaryColor.withValues(alpha: 0.11),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: primaryColor.withValues(alpha: 0.32)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelMedium
                  ?.copyWith(color: primaryColor, fontWeight: FontWeight.w700),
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
    required this.multiple,
    required this.query,
    required this.searchController,
    required this.searchFocusNode,
    required this.searchHint,
    required this.noResultsLabel,
    required this.primaryColor,
    required this.surfaceColor,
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
  final bool multiple;
  final String query;
  final TextEditingController searchController;
  final FocusNode searchFocusNode;
  final String searchHint;
  final String noResultsLabel;
  final Color primaryColor;
  final Color surfaceColor;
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

    final showSearchBox = options.length > 4 || trimmedQuery.isNotEmpty;
    final computedListHeight = filtered.isEmpty
        ? 56.0
        : math.min(filtered.length * _itemExtent + 8.0, maxListHeight);
    final scheme = Theme.of(context).colorScheme;
    final ambientDir = Directionality.of(context);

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
          child: Directionality(
            textDirection: ambientDir,
            child: Material(
              color: surfaceColor,
              elevation: 0,
              borderRadius: BorderRadius.circular(10),
              child: Container(
                width: width,
                decoration: BoxDecoration(
                  color: surfaceColor,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: primaryColor.withValues(alpha: 0.34),
                  ),
                  boxShadow: <BoxShadow>[
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.12),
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
                          color: scheme.surfaceContainerLowest,
                          border: Border(
                            bottom: BorderSide(
                              color: scheme.outlineVariant.withValues(
                                alpha: 0.6,
                              ),
                            ),
                          ),
                        ),
                        child: SizedBox(
                          height: 36,
                          child: TextField(
                            controller: searchController,
                            focusNode: searchFocusNode,
                            style: Theme.of(context).textTheme.bodyMedium,
                            textInputAction: TextInputAction.search,
                            decoration: InputDecoration(
                              isDense: true,
                              filled: true,
                              fillColor: surfaceColor,
                              hintText: searchHint,
                              hintStyle: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(color: scheme.onSurfaceVariant),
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
                                borderSide: BorderSide(
                                  color: scheme.outlineVariant,
                                ),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                                borderSide: BorderSide(
                                  color: scheme.outlineVariant,
                                ),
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
                      child: filtered.isEmpty
                          ? Center(
                              child: Padding(
                                padding: const EdgeInsetsDirectional.symmetric(
                                  horizontal: 12,
                                ),
                                child: Text(
                                  noResultsLabel,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.bodySmall
                                      ?.copyWith(
                                        color: scheme.onSurfaceVariant,
                                      ),
                                ),
                              ),
                            )
                          : ListView.builder(
                              padding: const EdgeInsets.symmetric(vertical: 4),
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
                                  primaryColor: primaryColor,
                                  onTap: () => onOptionTapped(opt),
                                );
                              },
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _FormioDropdownOptionRow extends StatelessWidget {
  const _FormioDropdownOptionRow({
    required this.option,
    required this.isSelected,
    required this.primaryColor,
    required this.onTap,
  });

  final FormioSelectOption option;
  final bool isSelected;
  final Color primaryColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final labelText = option.label.trim();

    return InkWell(
      onTap: option.disabled ? null : onTap,
      child: Container(
        padding: const EdgeInsetsDirectional.symmetric(horizontal: 12),
        color: isSelected
            ? primaryColor.withValues(alpha: 0.11)
            : Colors.transparent,
        alignment: AlignmentDirectional.centerStart,
        child: Row(
          children: <Widget>[
            Expanded(
              child: Text(
                labelText,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: option.disabled
                      ? scheme.onSurfaceVariant.withValues(alpha: 0.5)
                      : (isSelected ? primaryColor : scheme.onSurface),
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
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
