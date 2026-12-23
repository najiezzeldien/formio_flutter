import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../models/formio_select_option.dart';
import '../registry/formio_component_build_context.dart';
import '../theme/formio_visual_style.dart';
import 'formio_field_chrome.dart';

/// Built-in renderer for Form.io `checkbox`, `switch`, `radio`, `selectboxes`,
/// and `select` (single, multi-select, and searchable remote dropdown) fields.
class FormioChoiceComponent extends StatelessWidget {
  /// Creates a choice or selection Form.io component.
  const FormioChoiceComponent({required this.contextData, super.key});

  /// Component build context supplying schema, state, theme, and callbacks.
  final FormioComponentBuildContext contextData;

  bool _useCupertinoControls(BuildContext context) {
    return switch (contextData.theme.visualStyle) {
      FormioVisualStyle.cupertino => true,
      FormioVisualStyle.material => false,
      FormioVisualStyle.adaptive => switch (Theme.of(context).platform) {
        TargetPlatform.iOS || TargetPlatform.macOS => true,
        _ => false,
      },
    };
  }

  @override
  Widget build(BuildContext context) {
    return switch (contextData.component.type) {
      'checkbox' => _buildCheckbox(context),
      'switch' => _buildSwitch(context),
      'radio' => _buildRadioGroup(context),
      'selectboxes' => _buildSelectBoxes(context),
      _ => _buildSelectDropdown(context),
    };
  }

  Widget _buildCheckbox(BuildContext context) {
    final comp = contextData.component;
    final checked = contextData.fieldState.value == true;
    final scheme = Theme.of(context).colorScheme;

    return FormioFieldChrome(
      component: comp,
      suppressLabel: true,
      errorText: contextData.fieldState.errorText,
      child: InkWell(
        borderRadius: BorderRadius.circular(
          contextData.theme.inputBorderRadius,
        ),
        onTap: contextData.isReadOnly
            ? null
            : () => contextData.onChanged(!checked),
        child: Padding(
          padding: const EdgeInsetsDirectional.symmetric(vertical: 6),
          child: Row(
            children: <Widget>[
              Checkbox(
                value: checked,
                onChanged: contextData.isReadOnly
                    ? null
                    : (val) => contextData.onChanged(val ?? false),
              ),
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
                      if (comp.validation.required)
                        TextSpan(
                          text: ' *',
                          style: TextStyle(color: scheme.error),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSwitch(BuildContext context) {
    final comp = contextData.component;
    final active = contextData.fieldState.value == true;
    final useCupertino = _useCupertinoControls(context);

    return FormioFieldChrome(
      component: comp,
      suppressLabel: true,
      errorText: contextData.fieldState.errorText,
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
          if (useCupertino)
            CupertinoSwitch(
              value: active,
              onChanged: contextData.isReadOnly
                  ? null
                  : (val) => contextData.onChanged(val),
            )
          else
            Switch(
              value: active,
              onChanged: contextData.isReadOnly
                  ? null
                  : (val) => contextData.onChanged(val),
            ),
        ],
      ),
    );
  }

  Widget _buildRadioGroup(BuildContext context) {
    final comp = contextData.component;
    final current = contextData.fieldState.value;
    final scheme = Theme.of(context).colorScheme;
    final activeColor = contextData.theme.primaryColor ?? scheme.primary;

    return FormioFieldChrome(
      component: comp,
      errorText: contextData.fieldState.errorText,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: comp.options
            .map((opt) {
              final isSelected =
                  current != null && current.toString() == opt.value.toString();
              final disabled = contextData.isReadOnly || opt.disabled;

              return Padding(
                padding: const EdgeInsetsDirectional.only(bottom: 6),
                child: Semantics(
                  inMutuallyExclusiveGroup: true,
                  selected: isSelected,
                  enabled: !disabled,
                  button: true,
                  label: opt.label,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(
                      contextData.theme.inputBorderRadius,
                    ),
                    onTap: disabled
                        ? null
                        : () => contextData.onChanged(opt.value),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      padding: const EdgeInsetsDirectional.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(
                          contextData.theme.inputBorderRadius,
                        ),
                        color: isSelected
                            ? activeColor.withValues(alpha: 0.09)
                            : (contextData.theme.inputFillColor ??
                                  scheme.surfaceContainerLowest),
                        border: Border.all(
                          color: isSelected
                              ? activeColor
                              : (contextData.theme.borderColor ??
                                    scheme.outlineVariant),
                          width: isSelected ? 1.5 : 1.0,
                        ),
                      ),
                      child: Row(
                        children: <Widget>[
                          Container(
                            width: 20,
                            height: 20,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: isSelected
                                    ? activeColor
                                    : scheme.onSurfaceVariant,
                                width: 2,
                              ),
                            ),
                            alignment: Alignment.center,
                            child: isSelected
                                ? Container(
                                    width: 10,
                                    height: 10,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: activeColor,
                                    ),
                                  )
                                : null,
                          ),
                          const SizedBox(width: 10),
                          Expanded(child: Text(opt.label)),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            })
            .toList(growable: false),
      ),
    );
  }

  Widget _buildSelectBoxes(BuildContext context) {
    final comp = contextData.component;
    final rawMap = contextData.fieldState.value;
    final currentMap = <String, bool>{
      for (final opt in comp.options)
        opt.value.toString():
            rawMap is Map && rawMap[opt.value.toString()] == true,
    };

    return FormioFieldChrome(
      component: comp,
      errorText: contextData.fieldState.errorText,
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: comp.options
            .map((opt) {
              final key = opt.value.toString();
              final selected = currentMap[key] ?? false;
              final disabled = contextData.isReadOnly || opt.disabled;
              return FilterChip(
                label: Text(opt.label),
                selected: selected,
                onSelected: disabled
                    ? null
                    : (val) {
                        contextData.onChanged(<String, bool>{
                          ...currentMap,
                          key: val,
                        });
                      },
              );
            })
            .toList(growable: false),
      ),
    );
  }

  Widget _buildSelectDropdown(BuildContext context) {
    final comp = contextData.component;
    final state = contextData.fieldState;
    final options = state.remoteOptions ?? comp.options;
    final scheme = Theme.of(context).colorScheme;
    final isLoading = state.isLoadingOptions;

    String displaySummary() {
      final val = state.value;
      if (val == null) return '';
      if (comp.multiple && val is List) {
        if (val.isEmpty) return '';
        final labels = val
            .map((item) {
              final matched = options
                  .where((o) => o.value.toString() == item.toString())
                  .firstOrNull;
              return matched?.label ?? item.toString();
            })
            .toList(growable: false);
        return labels.join(' • ');
      }
      final valStr = val.toString();
      if (valStr.isEmpty) return '';
      final matched = options
          .where((o) => o.value.toString() == valStr)
          .firstOrNull;
      return matched?.label ?? valStr;
    }

    final summary = displaySummary();
    final placeholder = comp.placeholder.isNotEmpty
        ? comp.placeholder
        : contextData.localizations.selectPlaceholder;

    return FormioFieldChrome(
      component: comp,
      errorText: state.errorText,
      child: InkWell(
        borderRadius: BorderRadius.circular(
          contextData.theme.inputBorderRadius,
        ),
        onTap: (contextData.isReadOnly || isLoading)
            ? null
            : () => _openSearchableSheet(context, options),
        child: InputDecorator(
          decoration: contextData.theme.buildInputDecoration(
            context,
            hasError: state.errorText != null,
            enabled: !contextData.isReadOnly,
            suffixIcon: isLoading
                ? Padding(
                    padding: const EdgeInsetsDirectional.all(12),
                    child: SizedBox(
                      width: 18,
                      height: 18,
                      child: _useCupertinoControls(context)
                          ? const CupertinoActivityIndicator()
                          : const CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                : const Icon(Icons.keyboard_arrow_down_rounded),
          ),
          child: Text(
            summary.isEmpty ? placeholder : summary,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: summary.isEmpty
                  ? scheme.onSurfaceVariant
                  : scheme.onSurface,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
    );
  }

  Future<void> _openSearchableSheet(
    BuildContext context,
    List<FormioSelectOption> options,
  ) async {
    final comp = contextData.component;
    final loc = contextData.localizations;
    final initialValue = contextData.fieldState.value;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (sheetContext) => _SearchableSelectSheet(
        title: comp.label.isNotEmpty ? comp.label : loc.selectPlaceholder,
        searchHint: loc.searchHint,
        noResultsLabel: loc.noResultsLabel,
        clearLabel: loc.clearLabel,
        doneLabel: loc.submitLabel,
        options: options,
        multiple: comp.multiple,
        initialValue: initialValue,
        onSelectionChanged: contextData.onChanged,
      ),
    );
  }
}

class _SearchableSelectSheet extends StatefulWidget {
  const _SearchableSelectSheet({
    required this.title,
    required this.searchHint,
    required this.noResultsLabel,
    required this.clearLabel,
    required this.doneLabel,
    required this.options,
    required this.multiple,
    required this.initialValue,
    required this.onSelectionChanged,
  });

  final String title;
  final String searchHint;
  final String noResultsLabel;
  final String clearLabel;
  final String doneLabel;
  final List<FormioSelectOption> options;
  final bool multiple;
  final Object? initialValue;
  final ValueChanged<Object?> onSelectionChanged;

  @override
  State<_SearchableSelectSheet> createState() => _SearchableSelectSheetState();
}

class _SearchableSelectSheetState extends State<_SearchableSelectSheet> {
  final TextEditingController _searchController = TextEditingController();
  late final Set<String> _selectedKeys;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _selectedKeys = <String>{};
    final raw = widget.initialValue;
    if (widget.multiple && raw is List) {
      for (final item in raw) {
        if (item != null) _selectedKeys.add(item.toString());
      }
    } else if (raw != null && raw.toString().isNotEmpty) {
      _selectedKeys.add(raw.toString());
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _query.trim().isEmpty
        ? widget.options
        : widget.options
              .where(
                (o) =>
                    o.label.toLowerCase().contains(_query.trim().toLowerCase()),
              )
              .toList(growable: false);

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.72,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 8),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      widget.title,
                      style: Theme.of(context).textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                  if (_selectedKeys.isNotEmpty)
                    TextButton(
                      onPressed: () {
                        setState(_selectedKeys.clear);
                        widget.onSelectionChanged(
                          widget.multiple ? const <Object?>[] : null,
                        );
                        if (!widget.multiple) {
                          Navigator.of(context).pop();
                        }
                      },
                      child: Text(widget.clearLabel),
                    ),
                  if (widget.multiple)
                    FilledButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text(widget.doneLabel),
                    ),
                ],
              ),
            ),
            if (widget.options.length > 5)
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 10),
                child: TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    isDense: true,
                    prefixIcon: const Icon(Icons.search_rounded),
                    hintText: widget.searchHint,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onChanged: (q) => setState(() => _query = q),
                ),
              ),
            Flexible(
              child: filtered.isEmpty
                  ? Padding(
                      padding: const EdgeInsetsDirectional.all(24),
                      child: Center(child: Text(widget.noResultsLabel)),
                    )
                  : ListView.builder(
                      shrinkWrap: true,
                      itemCount: filtered.length,
                      itemBuilder: (itemContext, index) {
                        final opt = filtered[index];
                        final key = opt.value.toString();
                        final isSelected = _selectedKeys.contains(key);
                        return ListTile(
                          enabled: !opt.disabled,
                          title: Text(opt.label),
                          trailing: isSelected
                              ? Icon(
                                  Icons.check_circle_rounded,
                                  color: Theme.of(context).colorScheme.primary,
                                )
                              : null,
                          onTap: () {
                            if (widget.multiple) {
                              setState(() {
                                if (isSelected) {
                                  _selectedKeys.remove(key);
                                } else {
                                  _selectedKeys.add(key);
                                }
                              });
                              final chosenValues = widget.options
                                  .where(
                                    (o) => _selectedKeys.contains(
                                      o.value.toString(),
                                    ),
                                  )
                                  .map((o) => o.value)
                                  .toList(growable: false);
                              widget.onSelectionChanged(chosenValues);
                            } else {
                              widget.onSelectionChanged(opt.value);
                              Navigator.of(context).pop();
                            }
                          },
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
