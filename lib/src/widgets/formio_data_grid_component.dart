import 'package:material_ui/material_ui.dart';

import '../controller/formio_field_state.dart';
import '../core/western_digits_normalizer.dart';
import '../models/formio_component_schema.dart';
import '../registry/formio_component_build_context.dart';
import 'formio_choice_component.dart';
import 'formio_date_time_component.dart';
import 'formio_field_chrome.dart';
import 'formio_number_component.dart';
import 'formio_signature_component.dart';
import 'formio_text_component.dart';

/// Built-in renderer for Form.io `datagrid`, `editgrid`, and `survey`
/// matrix/repeating-row components.
class FormioDataGridComponent extends StatelessWidget {
  /// Creates a repeating grid or survey matrix component.
  const FormioDataGridComponent({required this.contextData, super.key});

  /// Component build context supplying schema, state, theme, and callbacks.
  final FormioComponentBuildContext contextData;

  @override
  Widget build(BuildContext context) {
    if (contextData.component.type == 'survey') {
      return _buildSurveyMatrix(context);
    }
    return _buildRepeatingGrid(context);
  }

  List<Map<String, Object?>> _extractRows() {
    final raw = contextData.fieldState.value;
    if (raw is! List) return const <Map<String, Object?>>[];
    return raw
        .whereType<Map<Object?, Object?>>()
        .map((m) => m.map((k, v) => MapEntry<String, Object?>(k.toString(), v)))
        .toList();
  }

  Widget _buildRepeatingGrid(BuildContext context) {
    final comp = contextData.component;
    final rows = _extractRows();
    final scheme = Theme.of(context).colorScheme;
    final loc = contextData.localizations;

    void addRow() {
      final blankRow = <String, Object?>{
        for (final child in comp.components)
          if (child.input) child.key: child.defaultValue,
      };
      contextData.onChanged(<Map<String, Object?>>[...rows, blankRow]);
    }

    void updateCell(int rowIndex, String childKey, Object? cellValue) {
      final nextRows = List<Map<String, Object?>>.of(rows);
      nextRows[rowIndex] = <String, Object?>{
        ...nextRows[rowIndex],
        childKey: cellValue,
      };
      contextData.onChanged(nextRows);
    }

    void removeRow(int rowIndex) {
      final nextRows = List<Map<String, Object?>>.of(rows)..removeAt(rowIndex);
      contextData.onChanged(nextRows);
    }

    return FormioFieldChrome(
      component: comp,
      errorText: contextData.fieldState.errorText,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          for (var i = 0; i < rows.length; i++)
            Container(
              key: ValueKey<String>('${comp.key}_row_$i'),
              margin: const EdgeInsetsDirectional.only(bottom: 12),
              padding: contextData.theme.panelPadding,
              decoration: BoxDecoration(
                color: contextData.theme.surfaceColor ?? scheme.surface,
                borderRadius: BorderRadius.circular(
                  contextData.theme.panelBorderRadius,
                ),
                border: Border.all(
                  color: contextData.theme.borderColor ?? scheme.outlineVariant,
                ),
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
                          color:
                              (contextData.theme.primaryColor ?? scheme.primary)
                                  .withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '#${WesternDigitsNormalizer.normalize((i + 1).toString())}',
                          textDirection: TextDirection.ltr,
                          style: Theme.of(context).textTheme.labelMedium
                              ?.copyWith(
                                color:
                                    contextData.theme.primaryColor ??
                                    scheme.primary,
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                      ),
                      const Spacer(),
                      if (!contextData.isReadOnly &&
                          (comp.type == 'editgrid' || rows.length > 1))
                        IconButton(
                          tooltip: loc.removeRowTooltip,
                          visualDensity: VisualDensity.compact,
                          onPressed: () => removeRow(i),
                          icon: Icon(
                            Icons.delete_outline_rounded,
                            color: scheme.error,
                            size: 20,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  for (var c = 0; c < comp.components.length; c++) ...<Widget>[
                    _buildScopedCellWidget(
                      context: context,
                      childSchema: comp.components[c],
                      rowMap: rows[i],
                      onCellChanged: (val) =>
                          updateCell(i, comp.components[c].key, val),
                    ),
                    if (c < comp.components.length - 1)
                      SizedBox(height: contextData.theme.fieldSpacing * 0.75),
                  ],
                ],
              ),
            ),
          if (!contextData.isReadOnly)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: OutlinedButton.icon(
                onPressed: addRow,
                icon: const Icon(Icons.add_rounded, size: 18),
                label: Text(loc.addRowLabel),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildScopedCellWidget({
    required BuildContext context,
    required FormioComponentSchema childSchema,
    required Map<String, Object?> rowMap,
    required ValueChanged<Object?> onCellChanged,
  }) {
    final cellContext = FormioComponentBuildContext(
      buildContext: context,
      component: childSchema,
      controller: contextData.controller,
      fieldState: FormioFieldState(
        value: rowMap[childSchema.key],
        isDisabled: contextData.isReadOnly || childSchema.disabled,
      ),
      theme: contextData.theme,
      localizations: contextData.localizations,
      fileAdapter: contextData.fileAdapter,
      onChanged: onCellChanged,
      buildChild: contextData.buildChild,
    );

    return switch (childSchema.type) {
      'number' || 'currency' => FormioNumberComponent(contextData: cellContext),
      'checkbox' ||
      'switch' ||
      'radio' ||
      'selectboxes' ||
      'select' => FormioChoiceComponent(contextData: cellContext),
      'datetime' ||
      'day' ||
      'time' => FormioDateTimeComponent(contextData: cellContext),
      'signature' => FormioSignatureComponent(contextData: cellContext),
      _ => FormioTextComponent(contextData: cellContext),
    };
  }

  Widget _buildSurveyMatrix(BuildContext context) {
    final comp = contextData.component;
    final rawVal = contextData.fieldState.value;
    final answers = <String, String>{
      if (rawVal is Map)
        for (final entry in rawVal.entries)
          if (entry.value != null) entry.key.toString(): entry.value.toString(),
    };
    final scheme = Theme.of(context).colorScheme;

    return FormioFieldChrome(
      component: comp,
      errorText: contextData.fieldState.errorText,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: comp.surveyQuestions
            .map((question) {
              final qKey = question.value.toString();
              final selectedAnswer = answers[qKey];

              return Container(
                margin: const EdgeInsetsDirectional.only(bottom: 10),
                padding: const EdgeInsetsDirectional.all(12),
                decoration: BoxDecoration(
                  color:
                      contextData.theme.surfaceColor ??
                      scheme.surfaceContainerLowest,
                  borderRadius: BorderRadius.circular(
                    contextData.theme.inputBorderRadius,
                  ),
                  border: Border.all(
                    color:
                        contextData.theme.borderColor ?? scheme.outlineVariant,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      question.label,
                      style: Theme.of(context).textTheme.bodyMedium
                          ?.copyWith(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: comp.options
                          .map((opt) {
                            final optVal = opt.value.toString();
                            final selected = selectedAnswer == optVal;
                            return ChoiceChip(
                              label: Text(opt.label),
                              selected: selected,
                              onSelected: contextData.isReadOnly
                                  ? null
                                  : (_) {
                                      contextData.onChanged(<String, String>{
                                        ...answers,
                                        qKey: optVal,
                                      });
                                    },
                            );
                          })
                          .toList(growable: false),
                    ),
                  ],
                ),
              );
            })
            .toList(growable: false),
      ),
    );
  }
}
