import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../controller/formio_field_state.dart';
import '../core/western_digits_normalizer.dart';
import '../models/formio_component_schema.dart';
import '../models/formio_select_option.dart';
import '../registry/formio_component_build_context.dart';
import '../theme/formio_data_grid_presentation.dart';
import '../theme/formio_survey_presentation.dart';
import 'formio_choice_component.dart';
import 'formio_date_time_component.dart';
import 'formio_field_chrome.dart';
import 'formio_file_component.dart';
import 'formio_number_component.dart';
import 'formio_primary_action_button.dart';
import 'formio_signature_component.dart';
import 'formio_text_component.dart';

/// Built-in renderer for Form.io `datagrid`, `editgrid`, and `survey`
/// matrix/repeating-row components.
///
/// Supports `FormioDataGridPresentation` (`adaptive`, `table`, `cards`) and
/// `FormioSurveyPresentation` (`adaptive`, `matrix`, `cards`) across Light and
/// Dark themes.
class FormioDataGridComponent extends StatelessWidget {
  /// Creates a repeating grid or survey matrix component.
  const FormioDataGridComponent({required this.contextData, super.key});

  /// Component build context supplying schema, state, theme, and callbacks.
  final FormioComponentBuildContext contextData;

  @override
  Widget build(BuildContext context) {
    if (contextData.component.type == 'survey') {
      return _FormioSurveyField(contextData: contextData);
    }
    return _FormioRepeatingGridField(contextData: contextData);
  }
}

class _FormioRepeatingGridField extends StatelessWidget {
  const _FormioRepeatingGridField({required this.contextData});

  final FormioComponentBuildContext contextData;

  List<Map<String, Object?>> _extractRows() {
    final raw = contextData.fieldState.value;
    if (raw is! List) return const <Map<String, Object?>>[];
    return raw
        .whereType<Map<Object?, Object?>>()
        .map((m) => m.map((k, v) => MapEntry<String, Object?>(k.toString(), v)))
        .toList();
  }

  void _addRow(List<Map<String, Object?>> rows) {
    final blankRow = <String, Object?>{
      for (final child in contextData.component.components)
        if (child.input) child.key: child.defaultValue,
    };
    contextData.onChanged(<Map<String, Object?>>[...rows, blankRow]);
  }

  void _updateCell(
    List<Map<String, Object?>> rows,
    int rowIndex,
    String childKey,
    Object? cellValue,
  ) {
    final nextRows = List<Map<String, Object?>>.of(rows);
    nextRows[rowIndex] = <String, Object?>{
      ...nextRows[rowIndex],
      childKey: cellValue,
    };
    contextData.onChanged(nextRows);
  }

  void _removeRow(List<Map<String, Object?>> rows, int rowIndex) {
    final nextRows = List<Map<String, Object?>>.of(rows)..removeAt(rowIndex);
    contextData.onChanged(nextRows);
  }

  @override
  Widget build(BuildContext context) {
    final comp = contextData.component;
    final columns = comp.components
        .where((c) => !c.isPermanentlyHidden)
        .toList(growable: false);
    if (columns.isEmpty) return const SizedBox.shrink();

    final rows = _extractRows();
    final theme = contextData.theme;

    return FormioFieldChrome(
      component: comp,
      errorText: contextData.fieldState.errorText,
      isRequiredOverride: contextData.fieldState.isRequired,
      child: LayoutBuilder(
        builder: (boxContext, constraints) {
          final useTable = switch (theme.dataGridPresentation) {
            FormioDataGridPresentation.table => true,
            FormioDataGridPresentation.cards => false,
            FormioDataGridPresentation.adaptive =>
              constraints.maxWidth > theme.compactBreakpoint,
          };

          if (useTable) {
            return _FormioDataGridTable(
              contextData: contextData,
              columns: columns,
              rows: rows,
              availableWidth: constraints.maxWidth,
              onAddRow: () => _addRow(rows),
              onUpdateCell: (r, k, v) => _updateCell(rows, r, k, v),
              onRemoveRow: (r) => _removeRow(rows, r),
            );
          }

          return _FormioDataGridCards(
            contextData: contextData,
            columns: columns,
            rows: rows,
            onAddRow: () => _addRow(rows),
            onUpdateCell: (r, k, v) => _updateCell(rows, r, k, v),
            onRemoveRow: (r) => _removeRow(rows, r),
          );
        },
      ),
    );
  }
}

class _FormioDataGridAddButton extends StatelessWidget {
  const _FormioDataGridAddButton({
    required this.contextData,
    required this.onAddRow,
  });

  final FormioComponentBuildContext contextData;
  final VoidCallback onAddRow;

  @override
  Widget build(BuildContext context) {
    final theme = contextData.theme;
    final label = contextData.localizations.addRowLabel;

    if (theme.primaryButtonGradient != null) {
      return Align(
        alignment: AlignmentDirectional.centerStart,
        child: FormioPrimaryActionButton(
          label: label,
          icon: Icons.add_rounded,
          onPressed: onAddRow,
        ),
      );
    }

    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: OutlinedButton.icon(
        onPressed: onAddRow,
        icon: const Icon(Icons.add_rounded, size: 18),
        label: Text(label),
        style: OutlinedButton.styleFrom(
          foregroundColor: theme.resolvePrimaryColor(context),
          side: BorderSide(color: theme.resolveBorderColor(context)),
          textStyle: theme.effectiveButtonTextStyle(context),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(theme.inputBorderRadius),
          ),
        ),
      ),
    );
  }
}

class _FormioDataGridTable extends StatelessWidget {
  const _FormioDataGridTable({
    required this.contextData,
    required this.columns,
    required this.rows,
    required this.availableWidth,
    required this.onAddRow,
    required this.onUpdateCell,
    required this.onRemoveRow,
  });

  final FormioComponentBuildContext contextData;
  final List<FormioComponentSchema> columns;
  final List<Map<String, Object?>> rows;
  final double availableWidth;
  final VoidCallback onAddRow;
  final void Function(int rowIndex, String childKey, Object? value)
  onUpdateCell;
  final ValueChanged<int> onRemoveRow;

  @override
  Widget build(BuildContext context) {
    final comp = contextData.component;
    final theme = contextData.theme;
    final canEdit = !contextData.isReadOnly;
    final showRemoveColumn =
        canEdit && (comp.type == 'editgrid' || rows.length > 1);
    final safeWidth = availableWidth.isFinite ? availableWidth : 360.0;
    final removeColWidth = showRemoveColumn ? 48.0 : 0.0;
    final computedColWidth = math.max(
      theme.dataGridMinColumnWidth,
      (safeWidth - removeColWidth - 2.0) / columns.length,
    );
    final tableBorderColor = theme.resolveTableBorderColor(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Container(
          decoration: BoxDecoration(
            color: theme.resolveSurfaceColor(context),
            borderRadius: BorderRadius.circular(theme.inputBorderRadius),
            border: Border.all(color: tableBorderColor),
          ),
          clipBehavior: Clip.antiAlias,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                _FormioDataGridTableHeader(
                  columns: columns,
                  columnWidth: computedColWidth,
                  removeColumnWidth: removeColWidth,
                  contextData: contextData,
                ),
                for (var r = 0; r < rows.length; r++)
                  _FormioDataGridTableBodyRow(
                    key: ValueKey<String>('${comp.key}_trow_$r'),
                    rowData: rows[r],
                    columns: columns,
                    columnWidth: computedColWidth,
                    removeColumnWidth: removeColWidth,
                    isLastRow: r == rows.length - 1,
                    contextData: contextData,
                    onCellChanged: (childKey, val) =>
                        onUpdateCell(r, childKey, val),
                    onRemoveRow: showRemoveColumn ? () => onRemoveRow(r) : null,
                  ),
              ],
            ),
          ),
        ),
        if (canEdit) ...<Widget>[
          const SizedBox(height: 10),
          _FormioDataGridAddButton(
            contextData: contextData,
            onAddRow: onAddRow,
          ),
        ],
      ],
    );
  }
}

class _FormioDataGridTableHeader extends StatelessWidget {
  const _FormioDataGridTableHeader({
    required this.columns,
    required this.columnWidth,
    required this.removeColumnWidth,
    required this.contextData,
  });

  final List<FormioComponentSchema> columns;
  final double columnWidth;
  final double removeColumnWidth;
  final FormioComponentBuildContext contextData;

  @override
  Widget build(BuildContext context) {
    final theme = contextData.theme;
    final tableBorderColor = theme.resolveTableBorderColor(context);
    final headerStyle = theme.effectiveTableHeaderTextStyle(context);

    return Container(
      decoration: BoxDecoration(
        color: theme.tableHeaderGradient == null
            ? theme.resolveTableHeaderBackgroundColor(context)
            : null,
        gradient: theme.tableHeaderGradient,
        border: Border(bottom: BorderSide(color: tableBorderColor)),
      ),
      child: Row(
        children: <Widget>[
          for (var c = 0; c < columns.length; c++)
            Container(
              width: columnWidth,
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: 12,
                vertical: 10,
              ),
              decoration: BoxDecoration(
                border: c < columns.length - 1 || removeColumnWidth > 0
                    ? BorderDirectional(
                        end: BorderSide(color: tableBorderColor),
                      )
                    : null,
              ),
              child: Row(
                children: <Widget>[
                  Flexible(
                    child: Text(
                      columns[c].label.trim().isNotEmpty
                          ? columns[c].label.trim()
                          : columns[c].key,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: headerStyle,
                    ),
                  ),
                  if (columns[c].validation.required) ...<Widget>[
                    const SizedBox(width: 3),
                    Text(
                      '*',
                      style: headerStyle.copyWith(
                        color: theme.resolveRequiredIndicatorColor(context),
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          if (removeColumnWidth > 0) SizedBox(width: removeColumnWidth),
        ],
      ),
    );
  }
}

class _FormioDataGridTableBodyRow extends StatelessWidget {
  const _FormioDataGridTableBodyRow({
    required this.rowData,
    required this.columns,
    required this.columnWidth,
    required this.removeColumnWidth,
    required this.isLastRow,
    required this.contextData,
    required this.onCellChanged,
    required this.onRemoveRow,
    super.key,
  });

  final Map<String, Object?> rowData;
  final List<FormioComponentSchema> columns;
  final double columnWidth;
  final double removeColumnWidth;
  final bool isLastRow;
  final FormioComponentBuildContext contextData;
  final void Function(String childKey, Object? value) onCellChanged;
  final VoidCallback? onRemoveRow;

  @override
  Widget build(BuildContext context) {
    final theme = contextData.theme;
    final cellDivider = theme
        .resolveTableBorderColor(context)
        .withValues(alpha: 0.75);

    return Container(
      decoration: BoxDecoration(
        color: theme.resolveSurfaceColor(context),
        border: isLastRow
            ? null
            : Border(bottom: BorderSide(color: cellDivider)),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            for (var c = 0; c < columns.length; c++)
              Container(
                width: columnWidth,
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  border: c < columns.length - 1 || removeColumnWidth > 0
                      ? BorderDirectional(end: BorderSide(color: cellDivider))
                      : null,
                ),
                alignment: AlignmentDirectional.topStart,
                child: _FormioDataGridCellInput(
                  childSchema: columns[c],
                  cellValue: rowData[columns[c].key],
                  rowData: rowData,
                  parentContext: contextData,
                  suppressChrome: true,
                  onChanged: (val) => onCellChanged(columns[c].key, val),
                ),
              ),
            if (removeColumnWidth > 0)
              SizedBox(
                width: removeColumnWidth,
                child: Center(
                  child: IconButton(
                    tooltip: contextData.localizations.removeRowTooltip,
                    visualDensity: VisualDensity.compact,
                    onPressed: onRemoveRow,
                    icon: Icon(
                      Icons.close_rounded,
                      color: theme.resolveErrorColor(context),
                      size: 18,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _FormioDataGridCards extends StatelessWidget {
  const _FormioDataGridCards({
    required this.contextData,
    required this.columns,
    required this.rows,
    required this.onAddRow,
    required this.onUpdateCell,
    required this.onRemoveRow,
  });

  final FormioComponentBuildContext contextData;
  final List<FormioComponentSchema> columns;
  final List<Map<String, Object?>> rows;
  final VoidCallback onAddRow;
  final void Function(int rowIndex, String childKey, Object? value)
  onUpdateCell;
  final ValueChanged<int> onRemoveRow;

  @override
  Widget build(BuildContext context) {
    final comp = contextData.component;
    final canRemove =
        !contextData.isReadOnly && (comp.type == 'editgrid' || rows.length > 1);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        for (var i = 0; i < rows.length; i++)
          _FormioDataGridCardItem(
            key: ValueKey<String>('${comp.key}_row_$i'),
            rowIndex: i,
            rowData: rows[i],
            columns: columns,
            contextData: contextData,
            onCellChanged: (childKey, val) => onUpdateCell(i, childKey, val),
            onRemove: canRemove ? () => onRemoveRow(i) : null,
          ),
        if (!contextData.isReadOnly)
          _FormioDataGridAddButton(
            contextData: contextData,
            onAddRow: onAddRow,
          ),
      ],
    );
  }
}

class _FormioDataGridCardItem extends StatelessWidget {
  const _FormioDataGridCardItem({
    required this.rowIndex,
    required this.rowData,
    required this.columns,
    required this.contextData,
    required this.onCellChanged,
    required this.onRemove,
    super.key,
  });

  final int rowIndex;
  final Map<String, Object?> rowData;
  final List<FormioComponentSchema> columns;
  final FormioComponentBuildContext contextData;
  final void Function(String childKey, Object? value) onCellChanged;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final theme = contextData.theme;
    final primary = theme.resolvePrimaryColor(context);
    final badgeStyle = theme.applyFont(
      (Theme.of(context).textTheme.labelMedium ?? const TextStyle()).copyWith(
        color: primary,
        fontWeight: FontWeight.w700,
      ),
      overrideExistingFamily: true,
    );

    return Container(
      margin: const EdgeInsetsDirectional.only(bottom: 12),
      padding: theme.panelPadding,
      decoration: BoxDecoration(
        color: theme.resolveSurfaceColor(context),
        borderRadius: BorderRadius.circular(theme.panelBorderRadius),
        border: Border.all(color: theme.resolveBorderColor(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '#${WesternDigitsNormalizer.normalize((rowIndex + 1).toString())}',
                  textDirection: TextDirection.ltr,
                  style: badgeStyle,
                ),
              ),
              const Spacer(),
              if (onRemove != null)
                IconButton(
                  tooltip: contextData.localizations.removeRowTooltip,
                  visualDensity: VisualDensity.compact,
                  onPressed: onRemove,
                  icon: Icon(
                    Icons.delete_outline_rounded,
                    color: theme.resolveErrorColor(context),
                    size: 20,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          for (var c = 0; c < columns.length; c++) ...<Widget>[
            _FormioDataGridCellInput(
              childSchema: columns[c],
              cellValue: rowData[columns[c].key],
              rowData: rowData,
              parentContext: contextData,
              suppressChrome: false,
              onChanged: (val) => onCellChanged(columns[c].key, val),
            ),
            if (c < columns.length - 1)
              SizedBox(height: theme.fieldSpacing * 0.75),
          ],
        ],
      ),
    );
  }
}

class _FormioDataGridCellInput extends StatelessWidget {
  const _FormioDataGridCellInput({
    required this.childSchema,
    required this.cellValue,
    required this.rowData,
    required this.parentContext,
    required this.suppressChrome,
    required this.onChanged,
  });

  final FormioComponentSchema childSchema;
  final Object? cellValue;
  final Map<String, Object?> rowData;
  final FormioComponentBuildContext parentContext;
  final bool suppressChrome;
  final ValueChanged<Object?> onChanged;

  @override
  Widget build(BuildContext context) {
    if (childSchema.type == 'select' && childSchema.dataSrc == 'url') {
      return ValueListenableBuilder<FormioFieldState>(
        valueListenable: parentContext.controller.nodeListenable(childSchema),
        builder: (cellCtx, colState, _) {
          final remoteCellContext = FormioComponentBuildContext(
            buildContext: cellCtx,
            component: childSchema,
            controller: parentContext.controller,
            rowData: rowData,
            fieldState: FormioFieldState(
              value: cellValue,
              isDisabled: parentContext.isReadOnly || childSchema.disabled,
              isLoadingOptions: colState.isLoadingOptions,
              remoteOptions: colState.remoteOptions,
            ),
            theme: parentContext.theme,
            localizations: parentContext.localizations,
            fileAdapter: parentContext.fileAdapter,
            onChanged: onChanged,
            buildChild: parentContext.buildChild,
          );
          return FormioChoiceComponent(
            contextData: remoteCellContext,
            suppressChrome: suppressChrome,
          );
        },
      );
    }

    final cellContext = FormioComponentBuildContext(
      buildContext: context,
      component: childSchema,
      controller: parentContext.controller,
      rowData: rowData,
      fieldState: FormioFieldState(
        value: cellValue,
        isDisabled: parentContext.isReadOnly || childSchema.disabled,
      ),
      theme: parentContext.theme,
      localizations: parentContext.localizations,
      fileAdapter: parentContext.fileAdapter,
      onChanged: onChanged,
      buildChild: parentContext.buildChild,
    );

    if (childSchema.usesCalendarPicker) {
      return FormioDateTimeComponent(
        contextData: cellContext,
        suppressChrome: suppressChrome,
      );
    }

    return switch (childSchema.type) {
      'number' || 'currency' => FormioNumberComponent(
        contextData: cellContext,
        suppressChrome: suppressChrome,
      ),
      'checkbox' ||
      'switch' ||
      'radio' ||
      'selectboxes' ||
      'select' => FormioChoiceComponent(
        contextData: cellContext,
        suppressChrome: suppressChrome,
      ),
      'datetime' || 'day' || 'time' => FormioDateTimeComponent(
        contextData: cellContext,
        suppressChrome: suppressChrome,
      ),
      'file' => FormioFileComponent(
        contextData: cellContext,
        suppressChrome: suppressChrome,
      ),
      'signature' => FormioSignatureComponent(
        contextData: cellContext,
        suppressChrome: suppressChrome,
      ),
      _ => FormioTextComponent(
        contextData: cellContext,
        suppressChrome: suppressChrome,
      ),
    };
  }
}

class _FormioSurveyField extends StatelessWidget {
  const _FormioSurveyField({required this.contextData});

  final FormioComponentBuildContext contextData;

  @override
  Widget build(BuildContext context) {
    final comp = contextData.component;
    if (comp.surveyQuestions.isEmpty || comp.options.isEmpty) {
      return const SizedBox.shrink();
    }

    final rawVal = contextData.fieldState.value;
    final answers = <String, String>{
      if (rawVal is Map)
        for (final entry in rawVal.entries)
          if (entry.value != null) entry.key.toString(): entry.value.toString(),
    };
    final theme = contextData.theme;

    return FormioFieldChrome(
      component: comp,
      errorText: contextData.fieldState.errorText,
      isRequiredOverride: contextData.fieldState.isRequired,
      child: LayoutBuilder(
        builder: (boxContext, constraints) {
          final useMatrix = switch (theme.surveyPresentation) {
            FormioSurveyPresentation.matrix => true,
            FormioSurveyPresentation.cards => false,
            FormioSurveyPresentation.adaptive =>
              constraints.maxWidth > theme.compactBreakpoint,
          };

          if (useMatrix) {
            return _FormioSurveyMatrixTable(
              contextData: contextData,
              answers: answers,
            );
          }

          return _FormioSurveyCards(contextData: contextData, answers: answers);
        },
      ),
    );
  }
}

class _FormioSurveyMatrixTable extends StatelessWidget {
  const _FormioSurveyMatrixTable({
    required this.contextData,
    required this.answers,
  });

  final FormioComponentBuildContext contextData;
  final Map<String, String> answers;

  @override
  Widget build(BuildContext context) {
    final comp = contextData.component;
    final theme = contextData.theme;
    final tableBorderColor = theme.resolveTableBorderColor(context);
    final headerStyle = theme.effectiveTableHeaderTextStyle(context);

    return Container(
      decoration: BoxDecoration(
        color: theme.resolveSurfaceColor(context),
        borderRadius: BorderRadius.circular(theme.inputBorderRadius),
        border: Border.all(color: tableBorderColor),
      ),
      clipBehavior: Clip.antiAlias,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Container(
              decoration: BoxDecoration(
                color: theme.tableHeaderGradient == null
                    ? theme.resolveTableHeaderBackgroundColor(context)
                    : null,
                gradient: theme.tableHeaderGradient,
                border: Border(bottom: BorderSide(color: tableBorderColor)),
              ),
              child: Row(
                children: <Widget>[
                  const SizedBox(width: 200, height: 38),
                  for (final opt in comp.options)
                    Container(
                      width: 92,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 10,
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        opt.label,
                        textAlign: TextAlign.center,
                        style: headerStyle,
                      ),
                    ),
                ],
              ),
            ),
            for (var q = 0; q < comp.surveyQuestions.length; q++)
              _FormioSurveyMatrixRow(
                question: comp.surveyQuestions[q],
                options: comp.options,
                selectedValue:
                    answers[comp.surveyQuestions[q].value.toString()],
                isLastRow: q == comp.surveyQuestions.length - 1,
                contextData: contextData,
                onSelect: (optVal) {
                  contextData.onChanged(<String, String>{
                    ...answers,
                    comp.surveyQuestions[q].value.toString(): optVal,
                  });
                },
              ),
          ],
        ),
      ),
    );
  }
}

class _FormioSurveyMatrixRow extends StatelessWidget {
  const _FormioSurveyMatrixRow({
    required this.question,
    required this.options,
    required this.selectedValue,
    required this.isLastRow,
    required this.contextData,
    required this.onSelect,
  });

  final FormioSelectOption question;
  final List<FormioSelectOption> options;
  final String? selectedValue;
  final bool isLastRow;
  final FormioComponentBuildContext contextData;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    final theme = contextData.theme;
    final dividerColor = theme
        .resolveTableBorderColor(context)
        .withValues(alpha: 0.7);

    return Container(
      decoration: BoxDecoration(
        border: isLastRow
            ? null
            : Border(bottom: BorderSide(color: dividerColor)),
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 200,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Text(
              question.label,
              style: theme.effectiveLabelTextStyle(context),
            ),
          ),
          for (final opt in options)
            SizedBox(
              width: 92,
              child: Center(
                child: _FormioSurveyRadioDot(
                  isSelected: selectedValue == opt.value.toString(),
                  isDisabled: contextData.isReadOnly || opt.disabled,
                  contextData: contextData,
                  onTap: () => onSelect(opt.value.toString()),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _FormioSurveyRadioDot extends StatelessWidget {
  const _FormioSurveyRadioDot({
    required this.isSelected,
    required this.isDisabled,
    required this.contextData,
    required this.onTap,
  });

  final bool isSelected;
  final bool isDisabled;
  final FormioComponentBuildContext contextData;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = contextData.theme;
    final activeColor = theme.resolvePrimaryColor(context);

    return InkWell(
      customBorder: const CircleBorder(),
      onTap: isDisabled ? null : onTap,
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Container(
          width: 18,
          height: 18,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isDisabled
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
                  width: 9,
                  height: 9,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: activeColor,
                  ),
                )
              : null,
        ),
      ),
    );
  }
}

class _FormioSurveyCards extends StatelessWidget {
  const _FormioSurveyCards({required this.contextData, required this.answers});

  final FormioComponentBuildContext contextData;
  final Map<String, String> answers;

  @override
  Widget build(BuildContext context) {
    final comp = contextData.component;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        for (final question in comp.surveyQuestions)
          _FormioSurveyQuestionCard(
            question: question,
            options: comp.options,
            selectedAnswer: answers[question.value.toString()],
            contextData: contextData,
            onSelect: (optVal) {
              contextData.onChanged(<String, String>{
                ...answers,
                question.value.toString(): optVal,
              });
            },
          ),
      ],
    );
  }
}

class _FormioSurveyQuestionCard extends StatelessWidget {
  const _FormioSurveyQuestionCard({
    required this.question,
    required this.options,
    required this.selectedAnswer,
    required this.contextData,
    required this.onSelect,
  });

  final FormioSelectOption question;
  final List<FormioSelectOption> options;
  final String? selectedAnswer;
  final FormioComponentBuildContext contextData;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    final theme = contextData.theme;
    return Container(
      margin: const EdgeInsetsDirectional.only(bottom: 10),
      padding: const EdgeInsetsDirectional.all(12),
      decoration: BoxDecoration(
        color: theme.resolveSurfaceColor(context),
        borderRadius: BorderRadius.circular(theme.inputBorderRadius),
        border: Border.all(color: theme.resolveBorderColor(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(question.label, style: theme.effectiveLabelTextStyle(context)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              for (final opt in options)
                ChoiceChip(
                  label: Text(
                    opt.label,
                    style: theme.effectiveOptionTextStyle(
                      context,
                      isSelected: selectedAnswer == opt.value.toString(),
                      isDisabled: contextData.isReadOnly || opt.disabled,
                    ),
                  ),
                  selected: selectedAnswer == opt.value.toString(),
                  onSelected: (contextData.isReadOnly || opt.disabled)
                      ? null
                      : (_) => onSelect(opt.value.toString()),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
