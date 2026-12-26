import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import '../core/formio_currency_preset.dart';
import '../core/formio_decimal.dart';
import '../core/formio_tafqeet.dart';
import '../core/formio_timezone.dart';
import '../core/western_digits_normalizer.dart';
import '../engine/formio_custom_function.dart';
import '../engine/formio_expression_evaluator.dart';
import '../engine/formio_file_data.dart';
import '../engine/json_logic_evaluator.dart';
import '../localization/formio_localizations.dart';
import '../models/formio_component_schema.dart';
import '../models/formio_conditional_rule.dart';
import '../models/formio_schema.dart';
import '../models/formio_select_option.dart';
import '../models/formio_viewer_field_data.dart';
import '../theme/formio_style_scope.dart';
import '../theme/formio_theme.dart';
import '../theme/formio_theme_data.dart';

/// Zero-latency read-only Form.io submission renderer.
///
/// Displays raw submission data **immediately** (using intelligent key
/// humanization and type auto-detection) even before a remote [FormioSchema]
/// finishes loading, then upgrades seamlessly to schema-driven section cards,
/// conditional visibility filtering, option labels, currency presets, optional
/// bilingual amount-in-words ([FormioTafqeet]), and repeating grid rows once
/// [schema] is available.
class FormioSubmissionViewer extends StatelessWidget {
  /// Creates a read-only viewer from a decoded [data] map and optional [schema].
  const FormioSubmissionViewer({
    required this.data,
    this.schema,
    this.theme,
    this.timezone = FormioTimezone.deviceLocal,
    this.hiddenSystemKeys = const <String>{'submit', 'metadata'},
    this.hideEmptyFields = true,
    this.respectConditionals = true,
    this.deduplicateKeys = true,
    this.showCurrencyInWords = false,
    this.padding = EdgeInsets.zero,
    this.optionOverrides = const <String, List<FormioSelectOption>>{},
    this.customFunctions = const <String, FormioCustomFunction>{},
    this.fieldFilter,
    this.fieldRowBuilder,
    this.headerBuilder,
    this.footerBuilder,
    super.key,
  });

  /// Creates a read-only viewer by decoding a raw [jsonString] payload safely.
  factory FormioSubmissionViewer.fromJsonString({
    required String jsonString,
    FormioSchema? schema,
    FormioThemeData? theme,
    FormioTimezone timezone = FormioTimezone.deviceLocal,
    Set<String> hiddenSystemKeys = const <String>{'submit', 'metadata'},
    bool hideEmptyFields = true,
    bool respectConditionals = true,
    bool deduplicateKeys = true,
    bool showCurrencyInWords = false,
    EdgeInsetsGeometry padding = EdgeInsets.zero,
    Map<String, List<FormioSelectOption>> optionOverrides =
        const <String, List<FormioSelectOption>>{},
    Map<String, FormioCustomFunction> customFunctions =
        const <String, FormioCustomFunction>{},
    bool Function(FormioViewerFieldData field)? fieldFilter,
    Widget Function(BuildContext context, FormioViewerFieldData field)?
    fieldRowBuilder,
    WidgetBuilder? headerBuilder,
    WidgetBuilder? footerBuilder,
    Key? key,
  }) {
    Map<String, Object?> parsed = const <String, Object?>{};
    final trimmed = jsonString.trim();
    if (trimmed.isNotEmpty) {
      try {
        final decoded = jsonDecode(trimmed);
        if (decoded is Map) {
          final inner = decoded['data'] is Map
              ? decoded['data'] as Map
              : decoded;
          parsed = inner.map(
            (k, v) => MapEntry<String, Object?>(k.toString(), v),
          );
        }
      } on FormatException {
        parsed = const <String, Object?>{};
      }
    }
    return FormioSubmissionViewer(
      key: key,
      data: parsed,
      schema: schema,
      theme: theme,
      timezone: timezone,
      hiddenSystemKeys: hiddenSystemKeys,
      hideEmptyFields: hideEmptyFields,
      respectConditionals: respectConditionals,
      deduplicateKeys: deduplicateKeys,
      showCurrencyInWords: showCurrencyInWords,
      padding: padding,
      optionOverrides: optionOverrides,
      customFunctions: customFunctions,
      fieldFilter: fieldFilter,
      fieldRowBuilder: fieldRowBuilder,
      headerBuilder: headerBuilder,
      footerBuilder: footerBuilder,
    );
  }

  /// Submission payload (`submission.data`) to present.
  final Map<String, Object?> data;

  /// Optional Form.io schema enriching labels, panels, options, and currencies.
  final FormioSchema? schema;

  /// Optional design tokens overriding `FormioTheme.of(context)`.
  final FormioThemeData? theme;

  /// Display timezone boundary applied to ISO-8601 timestamps.
  final FormioTimezone timezone;

  /// Keys omitted from read-only display (such as `'submit'` or `'metadata'`).
  final Set<String> hiddenSystemKeys;

  /// Whether null, blank, or empty fields and empty grid rows are hidden.
  final bool hideEmptyFields;

  /// Whether components whose Form.io `conditional` evaluates to `false`
  /// against [data] are suppressed from the read-only display.
  final bool respectConditionals;

  /// Whether duplicate visible schema components bound to the same submission
  /// `key` are deduplicated so the same value is not repeated twice in
  /// read-only summaries.
  final bool deduplicateKeys;

  /// Whether `currency` fields automatically display a localized Arabic/English
  /// amount-in-words subtitle ([FormioTafqeet]) beneath the numeric amount.
  final bool showCurrencyInWords;

  /// Outer padding around the viewer container.
  final EdgeInsetsGeometry padding;

  /// Resolved option lists keyed by component `key`, used to translate stored
  /// values into labels for remote (`dataSrc: 'url'`) selects whose options are
  /// not embedded in the schema.
  final Map<String, List<FormioSelectOption>> optionOverrides;

  /// Optional custom pure-Dart functions available when evaluating
  /// `customConditional` scripts in read-only mode.
  final Map<String, FormioCustomFunction> customFunctions;

  /// Optional predicate returning `false` to omit specific fields (for example
  /// deduplicating fields already displayed in a parent applicant header).
  final bool Function(FormioViewerFieldData field)? fieldFilter;

  /// Optional custom row widget builder overriding the default key/value row
  /// presentation (for example adding copy buttons, status pills, or badges).
  final Widget Function(BuildContext context, FormioViewerFieldData field)?
  fieldRowBuilder;

  /// Optional widget rendered at the top of the viewer (for example a
  /// highlighted Financial Payment & Tafqeet banner).
  final WidgetBuilder? headerBuilder;

  /// Optional widget rendered at the bottom of the viewer (for example a Leave
  /// Balance KPI summary or verification checklist).
  final WidgetBuilder? footerBuilder;

  static final RegExp _isoTimestampRegex = RegExp(
    r'^\d{4}-\d{2}-\d{2}(?:T|\s)\d{2}:\d{2}',
  );
  static final RegExp _isoDateOnlyRegex = RegExp(r'^\d{4}-\d{2}-\d{2}$');
  static final RegExp _unsetZeroDateRegex = RegExp(
    r'^0{1,4}[/-]0{1,2}[/-]0{1,4}',
  );

  @override
  Widget build(BuildContext context) {
    final loc = FormioLocalizations.of(context);
    final effectiveTheme = theme ?? FormioTheme.of(context);
    final evaluator = FormioExpressionEvaluator(
      customFunctions: customFunctions,
    );

    final hasSchema = schema != null && schema!.components.isNotEmpty;
    final unwrappedData = _unwrapSubmissionEnvelope(
      data,
      hasSchema ? schema!.components : null,
    );
    final effectiveData = hasSchema
        ? _hydrateViewerData(schema!.components, unwrappedData, evaluator)
        : unwrappedData;
    final entries = hasSchema
        ? _collectSchemaEntries(
            schema!.components,
            effectiveData,
            loc,
            evaluator,
            <String>{},
          )
        : _collectFallbackEntries(unwrappedData, loc);

    return FormioStyleScope(
      theme: effectiveTheme,
      provideFormioTheme: theme != null,
      child: _FormioViewerBody(
        entries: entries,
        padding: padding,
        emptyLabel: loc.emptySubmissionLabel,
        fieldRowBuilder: fieldRowBuilder,
        headerBuilder: headerBuilder,
        footerBuilder: footerBuilder,
      ),
    );
  }

  static Map<String, Object?> _unwrapSubmissionEnvelope(
    Map<String, Object?> raw,
    List<FormioComponentSchema>? rootNodes,
  ) {
    final nested = raw['data'];
    if (nested is! Map) return raw;
    if (rootNodes != null && _schemaDefinesInputKey(rootNodes, 'data')) {
      return raw;
    }
    final isEnvelope =
        raw.length == 1 ||
        raw.containsKey('state') ||
        raw.containsKey('metadata') ||
        raw.containsKey('_id') ||
        raw.containsKey('form');
    if (!isEnvelope) return raw;
    return nested.map((k, v) => MapEntry<String, Object?>(k.toString(), v));
  }

  static bool _schemaDefinesInputKey(
    List<FormioComponentSchema> nodes,
    String targetKey,
  ) {
    for (final node in nodes) {
      if (node.input && node.key == targetKey) return true;
      if (!node.isRepeatingGrid) {
        if (_schemaDefinesInputKey(node.components, targetKey)) return true;
        for (final col in node.columns) {
          if (_schemaDefinesInputKey(col.components, targetKey)) return true;
        }
        for (final row in node.tableRows) {
          for (final cell in row) {
            if (_schemaDefinesInputKey(cell, targetKey)) return true;
          }
        }
      }
    }
    return false;
  }

  bool _isNodeVisible(
    FormioComponentSchema node,
    Map<String, Object?> effectiveData,
    FormioExpressionEvaluator evaluator,
  ) {
    if (node.type == 'hidden') return false;
    var effectiveHidden = node.hidden;
    if (node.logicRules.isNotEmpty) {
      effectiveHidden = _resolveLogicHiddenState(
        node,
        effectiveData,
        evaluator,
        initialHidden: effectiveHidden,
      );
    }
    if (effectiveHidden) return false;
    if (!respectConditionals) return true;
    return node.conditional.isVisible(effectiveData, evaluator: evaluator);
  }

  static bool _resolveLogicHiddenState(
    FormioComponentSchema node,
    Map<String, Object?> effectiveData,
    FormioExpressionEvaluator evaluator, {
    required bool initialHidden,
  }) {
    var hidden = initialHidden;
    for (final rule in node.logicRules) {
      final triggerRaw = rule['trigger'];
      if (triggerRaw is! Map) continue;
      final triggerType = (triggerRaw['type']?.toString() ?? '')
          .trim()
          .toLowerCase();
      final actionsRaw = rule['actions'];
      final actions = actionsRaw is List ? actionsRaw : const <Object?>[];

      var triggered = false;
      try {
        if (triggerType == 'javascript') {
          final js = triggerRaw['javascript']?.toString() ?? '';
          if (js.trim().isNotEmpty) {
            final res = evaluator.evaluateAssignment(js, <String, Object?>{
              'data': effectiveData,
              'row': effectiveData,
            }, targetVariable: 'result');
            triggered = JsonLogicEvaluator.isTruthy(res);
          }
        } else if (triggerType == 'simple') {
          final simple = triggerRaw['simple'];
          if (simple is Map) {
            final cond = FormioConditionalRule(
              show: simple['show'] != false,
              whenField: simple['when']?.toString(),
              equalsValue: simple['eq']?.toString(),
            );
            triggered = cond.isVisible(effectiveData, evaluator: evaluator);
          }
        } else if (triggerType == 'json') {
          final Object? jsonRule = triggerRaw['json'];
          if (jsonRule != null) {
            final res = const JsonLogicEvaluator().evaluate(
              jsonRule,
              <String, Object?>{
                'data': effectiveData,
                'row': effectiveData,
                ...effectiveData,
              },
            );
            triggered = JsonLogicEvaluator.isTruthy(res);
          }
        }
      } on Object {
        triggered = false;
      }

      if (!triggered) continue;
      for (final act in actions) {
        if (act is! Map) continue;
        final actType = (act['type']?.toString() ?? '').trim().toLowerCase();
        if (actType != 'property') continue;
        final propSpec = act['property'];
        final propName =
            (propSpec is Map
                ? propSpec['value']?.toString()
                : propSpec?.toString()) ??
            '';
        if (propName == 'hidden') {
          final stateRaw = act['state'];
          hidden =
              stateRaw == true ||
              stateRaw?.toString().trim().toLowerCase() == 'true';
        }
      }
    }
    return hidden;
  }

  List<_ViewerEntry> _collectSchemaEntries(
    List<FormioComponentSchema> nodes,
    Map<String, Object?> effectiveData,
    FormioLocalizations loc,
    FormioExpressionEvaluator evaluator,
    Set<String> renderedInputKeys,
  ) {
    final entries = <_ViewerEntry>[];

    for (final node in nodes) {
      if (node.type == 'button' ||
          hiddenSystemKeys.contains(node.key) ||
          !_isNodeVisible(node, effectiveData, evaluator)) {
        continue;
      }

      if (node.type == 'panel' ||
          node.type == 'fieldset' ||
          node.type == 'well' ||
          node.type == 'tabs') {
        final inner = _collectSchemaEntries(
          node.components,
          effectiveData,
          loc,
          evaluator,
          renderedInputKeys,
        );
        if (inner.isEmpty) continue;
        entries.add(
          _ViewerSectionEntry(title: node.label.trim(), children: inner),
        );
        continue;
      }

      if (node.type == 'columns') {
        for (final col in node.columns) {
          entries.addAll(
            _collectSchemaEntries(
              col.components,
              effectiveData,
              loc,
              evaluator,
              renderedInputKeys,
            ),
          );
        }
        continue;
      }

      if (node.type == 'table') {
        for (final row in node.tableRows) {
          for (final cell in row) {
            entries.addAll(
              _collectSchemaEntries(
                cell,
                effectiveData,
                loc,
                evaluator,
                renderedInputKeys,
              ),
            );
          }
        }
        continue;
      }

      if (node.isRepeatingGrid) {
        if (deduplicateKeys &&
            node.key.isNotEmpty &&
            renderedInputKeys.contains(node.key)) {
          continue;
        }
        final rawRows = effectiveData[node.key];
        if (rawRows is! List || rawRows.isEmpty) continue;
        final gridEntry = _collectGridEntry(node, rawRows, loc);
        if (gridEntry != null) {
          if (deduplicateKeys && node.key.isNotEmpty) {
            renderedInputKeys.add(node.key);
          }
          entries.add(gridEntry);
        }
        continue;
      }

      if (!node.input) continue;
      if (deduplicateKeys &&
          node.key.isNotEmpty &&
          renderedInputKeys.contains(node.key)) {
        continue;
      }

      final rawValue = effectiveData[node.key];
      final formatted = _formatSchemaValue(node, rawValue, loc);
      if (hideEmptyFields && formatted.isEmpty) continue;

      final label = node.label.trim().isNotEmpty
          ? node.label
          : _humanizeKey(node.key);
      final tafqeet = _resolveAmountInWords(node, rawValue, loc);
      final descriptor = FormioViewerFieldData(
        key: node.key,
        label: label,
        formattedValue: formatted,
        rawValue: rawValue,
        component: node,
        amountInWords: tafqeet,
      );
      if (fieldFilter != null && !fieldFilter!(descriptor)) continue;

      if (deduplicateKeys && node.key.isNotEmpty) {
        renderedInputKeys.add(node.key);
      }
      entries.add(_ViewerFieldEntry(field: descriptor));
    }

    return entries;
  }

  _ViewerGridEntry? _collectGridEntry(
    FormioComponentSchema grid,
    List<Object?> rows,
    FormioLocalizations loc,
  ) {
    final parsedRows = <List<FormioViewerFieldData>>[];

    for (var i = 0; i < rows.length; i++) {
      final item = rows[i];
      if (item is! Map) continue;
      final rowMap = item.map(
        (k, v) => MapEntry<String, Object?>(k.toString(), v),
      );
      final rowFields = <FormioViewerFieldData>[];
      final renderedCellKeys = <String>{};
      for (final child in grid.components) {
        if (!child.input) continue;
        if (deduplicateKeys &&
            child.key.isNotEmpty &&
            renderedCellKeys.contains(child.key)) {
          continue;
        }
        final rawCell = rowMap[child.key];
        final val = _formatSchemaValue(child, rawCell, loc);
        if (hideEmptyFields && val.isEmpty) continue;
        final label = child.label.trim().isNotEmpty
            ? child.label
            : _humanizeKey(child.key);
        final descriptor = FormioViewerFieldData(
          key: child.key,
          label: label,
          formattedValue: val,
          rawValue: rawCell,
          component: child,
          amountInWords: _resolveAmountInWords(child, rawCell, loc),
        );
        if (fieldFilter != null && !fieldFilter!(descriptor)) continue;
        if (deduplicateKeys && child.key.isNotEmpty) {
          renderedCellKeys.add(child.key);
        }
        rowFields.add(descriptor);
      }
      if (rowFields.isNotEmpty) {
        parsedRows.add(rowFields);
      }
    }

    if (parsedRows.isEmpty) return null;
    final title = grid.label.trim().isNotEmpty
        ? grid.label.trim()
        : _humanizeKey(grid.key);
    return _ViewerGridEntry(title: title, rows: parsedRows);
  }

  List<_ViewerEntry> _collectFallbackEntries(
    Map<String, Object?> rawMap,
    FormioLocalizations loc,
  ) {
    final fields = <_ViewerEntry>[];
    for (final entry in rawMap.entries) {
      if (hiddenSystemKeys.contains(entry.key)) continue;
      final formatted = _formatRawFallbackValue(entry.value, loc);
      if (hideEmptyFields && formatted.isEmpty) continue;
      final descriptor = FormioViewerFieldData(
        key: entry.key,
        label: _humanizeKey(entry.key),
        formattedValue: formatted,
        rawValue: entry.value,
      );
      if (fieldFilter != null && !fieldFilter!(descriptor)) continue;
      fields.add(_ViewerFieldEntry(field: descriptor));
    }
    if (fields.isEmpty) return const <_ViewerEntry>[];
    return <_ViewerEntry>[_ViewerSectionEntry(title: '', children: fields)];
  }

  /// Promotes `number` and `currency` values (at root level and inside
  /// repeating `datagrid`/`editgrid` row maps) to exact [FormioDecimal]
  /// instances and resolves omitted/null calculated fields across up to 3
  /// passes so chained expressions such as `data.subtotal + data.vatAmount`
  /// add numerically instead of concatenating strings.
  Map<String, Object?> _hydrateViewerData(
    List<FormioComponentSchema> rootNodes,
    Map<String, Object?> rawData,
    FormioExpressionEvaluator evaluator,
  ) {
    final numericKeys = <String>{};
    final gridNumericChildKeys = <String, Set<String>>{};
    final calculatedNodes = <FormioComponentSchema>[];

    void collectGridNumeric(FormioComponentSchema grid, Set<String> out) {
      void walkGrid(List<FormioComponentSchema> items) {
        for (final item in items) {
          if ((item.type == 'number' || item.type == 'currency') &&
              item.key.isNotEmpty) {
            out.add(item.key);
          }
          if (!item.isRepeatingGrid) {
            if (item.components.isNotEmpty) walkGrid(item.components);
            for (final col in item.columns) {
              walkGrid(col.components);
            }
            for (final r in item.tableRows) {
              for (final c in r) {
                walkGrid(c);
              }
            }
          }
        }
      }

      walkGrid(grid.components);
    }

    void walk(List<FormioComponentSchema> items) {
      for (final node in items) {
        if ((node.type == 'number' || node.type == 'currency') &&
            node.key.isNotEmpty) {
          numericKeys.add(node.key);
        }
        if (node.input &&
            node.key.isNotEmpty &&
            node.calculateValue != null &&
            !node.isPermanentlyHidden) {
          calculatedNodes.add(node);
        }
        if (node.isRepeatingGrid && node.key.isNotEmpty) {
          final childKeys = gridNumericChildKeys.putIfAbsent(
            node.key,
            () => <String>{},
          );
          collectGridNumeric(node, childKeys);
        } else if (!node.isRepeatingGrid) {
          if (node.components.isNotEmpty) walk(node.components);
          for (final col in node.columns) {
            walk(col.components);
          }
          for (final r in node.tableRows) {
            for (final c in r) {
              walk(c);
            }
          }
        }
      }
    }

    walk(rootNodes);
    if (calculatedNodes.isEmpty) return rawData;

    final effective = Map<String, Object?>.of(rawData);
    final originallyMissingKeys = <String>{
      for (final node in calculatedNodes)
        if (effective[node.key] == null ||
            (effective[node.key] is String &&
                (effective[node.key]! as String).trim().isEmpty))
          node.key,
    };
    if (originallyMissingKeys.isEmpty) return rawData;

    Map<String, Object?> buildTypedSnapshot() {
      final typed = Map<String, Object?>.of(effective);
      for (final key in numericKeys) {
        final raw = typed[key];
        if (raw == null || raw is FormioDecimal) continue;
        final parsed = FormioDecimal.tryParse(raw);
        if (parsed != null) typed[key] = parsed;
      }
      for (final gridEntry in gridNumericChildKeys.entries) {
        final rawList = typed[gridEntry.key];
        if (rawList is! List || gridEntry.value.isEmpty) continue;
        typed[gridEntry.key] = rawList
            .map((row) {
              if (row is! Map) return row;
              final rowCopy = row.map(
                (k, v) => MapEntry<String, Object?>(k.toString(), v),
              );
              for (final childKey in gridEntry.value) {
                final cellVal = rowCopy[childKey];
                if (cellVal == null || cellVal is FormioDecimal) continue;
                final parsed = FormioDecimal.tryParse(cellVal);
                if (parsed != null) rowCopy[childKey] = parsed;
              }
              return rowCopy;
            })
            .toList(growable: false);
      }
      return typed;
    }

    const maxPasses = 3;
    for (var pass = 0; pass < maxPasses; pass++) {
      var anyUpdated = false;
      final typed = buildTypedSnapshot();
      for (final node in calculatedNodes) {
        if (!originallyMissingKeys.contains(node.key)) continue;
        final computed = _evaluateViewerCalculation(
          node.calculateValue,
          typed,
          evaluator,
        );
        if (computed == null) continue;
        if (computed is double && (computed.isNaN || computed.isInfinite)) {
          continue;
        }
        if (hideEmptyFields) {
          final str = computed.toString().trim();
          if (str.isEmpty) continue;
          final dec = FormioDecimal.tryParse(computed);
          if (dec != null && dec.isZero) continue;
        }
        if (effective[node.key] != computed) {
          effective[node.key] = computed;
          if (node.type == 'number' || node.type == 'currency') {
            final parsed = FormioDecimal.tryParse(computed);
            if (parsed != null) typed[node.key] = parsed;
          } else {
            typed[node.key] = computed;
          }
          anyUpdated = true;
        }
      }
      if (!anyUpdated) break;
    }
    return effective;
  }

  static Object? _evaluateViewerCalculation(
    Object? calcRule,
    Map<String, Object?> typedData,
    FormioExpressionEvaluator evaluator,
  ) {
    try {
      if (calcRule is String && calcRule.trim().isNotEmpty) {
        return evaluator.evaluateAssignment(calcRule, <String, Object?>{
          'data': typedData,
          'row': typedData,
        });
      }
      if (calcRule is Map) {
        return const JsonLogicEvaluator().evaluate(calcRule, <String, Object?>{
          'data': typedData,
          'row': typedData,
          ...typedData,
        });
      }
    } on Object {
      return null;
    }
    return null;
  }

  String? _resolveAmountInWords(
    FormioComponentSchema node,
    Object? rawValue,
    FormioLocalizations loc,
  ) {
    if (node.type != 'currency') return null;
    final enabled = showCurrencyInWords || node.raw['spellOutCurrency'] == true;
    if (!enabled) return null;
    final words = FormioTafqeet.format(
      rawValue,
      currencyCode: node.currencyCode,
      locale: loc.localeName,
      overrideDecimalDigits: node.decimalLimit,
    );
    return words.isEmpty ? null : words;
  }

  String _formatSchemaValue(
    FormioComponentSchema node,
    Object? raw,
    FormioLocalizations loc,
  ) {
    if (raw == null) return '';
    if (node.type == 'checkbox' || node.type == 'switch') {
      if (raw == false && hideEmptyFields) return '';
      return raw == true ? loc.yesLabel : loc.noLabel;
    }
    if (node.type == 'currency') {
      final dec = FormioDecimal.tryParse(raw);
      if (dec == null) return '';
      final preset = FormioCurrencyPreset.fromCode(
        node.currencyCode,
        overrideDecimalDigits: node.decimalLimit,
      );
      return preset.format(dec);
    }
    if (node.type == 'number') {
      final dec = FormioDecimal.tryParse(raw);
      if (dec == null) return WesternDigitsNormalizer.normalize(raw.toString());
      return dec.format(
        decimalDigits: node.decimalLimit,
        thousandSeparator: ',',
      );
    }
    if (node.type == 'select' || node.type == 'radio') {
      final options = optionOverrides[node.key] ?? node.options;
      if (raw is List) {
        final mapped = raw
            .map((item) {
              final match = options
                  .where((o) => o.value.toString() == item.toString())
                  .firstOrNull;
              return match?.label ?? item.toString();
            })
            .where((s) => s.trim().isNotEmpty);
        return WesternDigitsNormalizer.normalize(mapped.join(' • '));
      }
      final str = raw.toString().trim();
      if (str.isEmpty || str.toLowerCase() == 'null') return '';
      final match = options.where((o) => o.value.toString() == str).firstOrNull;
      if (match == null && str == '0' && node.dataSrc == 'url') return '';
      return WesternDigitsNormalizer.normalize(match?.label ?? str);
    }
    if (node.type == 'selectboxes' && raw is Map) {
      final chosen = <String>[];
      for (final entry in raw.entries) {
        if (entry.value == true) {
          final match = node.options
              .where((o) => o.value.toString() == entry.key.toString())
              .firstOrNull;
          chosen.add(match?.label ?? entry.key.toString());
        }
      }
      return WesternDigitsNormalizer.normalize(chosen.join(' • '));
    }
    if (node.type == 'signature') {
      final str = raw.toString().trim();
      return str.startsWith('data:image') ? '✓' : '';
    }
    if (node.type == 'file') {
      final files = FormioFileData.parseValue(raw);
      if (files.isEmpty) return '';
      return files
          .map((f) => f.name)
          .where((name) => name.trim().isNotEmpty)
          .join(' • ');
    }
    if (node.usesCalendarPicker && node.type != 'time') {
      if (raw is Map) {
        return _formatRawFallbackValue(raw, loc);
      }
      return _formatDateOrRaw(
        raw.toString().trim(),
        includeTime: node.enableTime,
      );
    }
    return _formatRawFallbackValue(raw, loc);
  }

  String _formatRawFallbackValue(Object? raw, FormioLocalizations loc) {
    if (raw == null) return '';
    if (raw is bool) {
      if (!raw && hideEmptyFields) return '';
      return raw ? loc.yesLabel : loc.noLabel;
    }
    if (raw is Map) {
      if (raw.containsKey('Year') &&
          raw.containsKey('Month') &&
          raw.containsKey('Day')) {
        final y = int.tryParse(raw['Year']?.toString() ?? '') ?? 0;
        final m = int.tryParse(raw['Month']?.toString() ?? '') ?? 0;
        final d = int.tryParse(raw['Day']?.toString() ?? '') ?? 0;
        if (y <= 1 || m < 1 || d < 1) return '';
        return '${WesternDigitsNormalizer.padInt(y, 4)}/'
            '${WesternDigitsNormalizer.padInt(m)}/'
            '${WesternDigitsNormalizer.padInt(d)}';
      }
      final parts = <String>[];
      for (final entry in raw.entries) {
        if (entry.value == true) {
          parts.add(_humanizeKey(entry.key.toString()));
        } else if (entry.value != null && entry.value != false) {
          final formatted = _formatRawFallbackValue(entry.value, loc);
          if (formatted.isNotEmpty) {
            parts.add('${_humanizeKey(entry.key.toString())}: $formatted');
          }
        }
      }
      return parts.join(' • ');
    }
    if (raw is List) {
      final parts = raw
          .map((item) => _formatRawFallbackValue(item, loc))
          .where((s) => s.isNotEmpty)
          .toList(growable: false);
      return parts.join(' • ');
    }
    if (raw is num) {
      final dec = FormioDecimal.tryParse(raw);
      if (dec != null) {
        return dec.format(
          thousandSeparator: dec.unscaled.abs() > BigInt.from(99999999)
              ? ''
              : ',',
        );
      }
    }

    final str = raw.toString().trim();
    if (str.isEmpty || str == 'null') return '';
    if (str.startsWith('data:image')) return '✓';
    return _formatDateOrRaw(str);
  }

  String _formatDateOrRaw(String str, {bool includeTime = false}) {
    if (_unsetZeroDateRegex.hasMatch(str) || str.startsWith('0001-01-01')) {
      return '';
    }
    if (_isoTimestampRegex.hasMatch(str)) {
      final formatted = timezone.formatIsoString(str, includeTime: includeTime);
      if (formatted != null) return formatted;
    }
    if (_isoDateOnlyRegex.hasMatch(str)) {
      return WesternDigitsNormalizer.normalize(str.replaceAll('-', '/'));
    }
    return WesternDigitsNormalizer.normalize(str);
  }

  /// Splits `camelCase`, `snake_case`, and `kebab-case` keys into title-cased
  /// words without regex lookbehind (unsupported by older Safari web engines).
  static String _humanizeKey(String rawKey) {
    if (rawKey.isEmpty) return rawKey;
    final words = <String>[];
    final buffer = StringBuffer();
    void flush() {
      if (buffer.isEmpty) return;
      words.add(buffer.toString());
      buffer.clear();
    }

    for (var i = 0; i < rawKey.length; i++) {
      final char = rawKey[i];
      if (char == '_' || char == '-' || char == ' ') {
        flush();
        continue;
      }
      final isUpper = char != char.toLowerCase() && char == char.toUpperCase();
      final previous = i > 0 ? rawKey[i - 1] : '';
      final previousIsLower =
          previous.isNotEmpty &&
          previous != previous.toUpperCase() &&
          previous == previous.toLowerCase();
      if (isUpper && previousIsLower) flush();
      buffer.write(char);
    }
    flush();

    return words
        .map(
          (w) => w.length > 1
              ? '${w[0].toUpperCase()}${w.substring(1)}'
              : w.toUpperCase(),
        )
        .join(' ');
  }
}

sealed class _ViewerEntry {
  const _ViewerEntry();
}

final class _ViewerSectionEntry extends _ViewerEntry {
  const _ViewerSectionEntry({required this.title, required this.children});

  final String title;
  final List<_ViewerEntry> children;
}

final class _ViewerGridEntry extends _ViewerEntry {
  const _ViewerGridEntry({required this.title, required this.rows});

  final String title;
  final List<List<FormioViewerFieldData>> rows;
}

final class _ViewerFieldEntry extends _ViewerEntry {
  const _ViewerFieldEntry({required this.field});

  final FormioViewerFieldData field;
}

class _FormioViewerBody extends StatelessWidget {
  const _FormioViewerBody({
    required this.entries,
    required this.padding,
    required this.emptyLabel,
    required this.fieldRowBuilder,
    required this.headerBuilder,
    required this.footerBuilder,
  });

  final List<_ViewerEntry> entries;
  final EdgeInsetsGeometry padding;
  final String emptyLabel;
  final Widget Function(BuildContext context, FormioViewerFieldData field)?
  fieldRowBuilder;
  final WidgetBuilder? headerBuilder;
  final WidgetBuilder? footerBuilder;

  @override
  Widget build(BuildContext context) {
    final formTheme = FormioTheme.of(context);
    final header = headerBuilder?.call(context);
    final footer = footerBuilder?.call(context);

    if (entries.isEmpty && header == null && footer == null) {
      return Padding(
        padding: padding,
        child: Container(
          padding: formTheme.panelPadding,
          decoration: BoxDecoration(
            color: formTheme.resolveSurfaceColor(context),
            borderRadius: BorderRadius.circular(formTheme.panelBorderRadius),
            border: Border.all(color: formTheme.resolveBorderColor(context)),
          ),
          child: Text(
            emptyLabel,
            style: formTheme.effectiveHintTextStyle(context),
          ),
        ),
      );
    }

    return Padding(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (header != null) ...<Widget>[
            header,
            if (entries.isNotEmpty || footer != null)
              const SizedBox(height: 12),
          ],
          for (final entry in entries)
            _FormioViewerEntryWidget(
              entry: entry,
              fieldRowBuilder: fieldRowBuilder,
            ),
          if (footer != null) ...<Widget>[
            if (entries.isNotEmpty) const SizedBox(height: 12),
            footer,
          ],
        ],
      ),
    );
  }
}

class _FormioViewerEntryWidget extends StatelessWidget {
  const _FormioViewerEntryWidget({
    required this.entry,
    required this.fieldRowBuilder,
  });

  final _ViewerEntry entry;
  final Widget Function(BuildContext context, FormioViewerFieldData field)?
  fieldRowBuilder;

  @override
  Widget build(BuildContext context) {
    return switch (entry) {
      _ViewerSectionEntry(:final title, :final children) =>
        _FormioViewerSectionCard(
          title: title,
          children: children,
          fieldRowBuilder: fieldRowBuilder,
        ),
      _ViewerGridEntry(:final title, :final rows) => _FormioViewerGridSection(
        title: title,
        rows: rows,
        fieldRowBuilder: fieldRowBuilder,
      ),
      _ViewerFieldEntry(:final field) => _FormioViewerFieldRow(
        field: field,
        fieldRowBuilder: fieldRowBuilder,
      ),
    };
  }
}

class _FormioViewerSectionCard extends StatelessWidget {
  const _FormioViewerSectionCard({
    required this.title,
    required this.children,
    required this.fieldRowBuilder,
  });

  final String title;
  final List<_ViewerEntry> children;
  final Widget Function(BuildContext context, FormioViewerFieldData field)?
  fieldRowBuilder;

  @override
  Widget build(BuildContext context) {
    final formTheme = FormioTheme.of(context);
    final borderColor = formTheme.resolveBorderColor(context);

    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: 12),
      child: Container(
        padding: formTheme.panelPadding,
        decoration: BoxDecoration(
          color: formTheme.resolveSurfaceColor(context),
          borderRadius: BorderRadius.circular(formTheme.panelBorderRadius),
          border: Border.all(color: borderColor),
          boxShadow: formTheme.panelBoxShadow,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            if (title.isNotEmpty) ...<Widget>[
              Text(
                title,
                style: formTheme.panelTitleTextStyle != null
                    ? formTheme.effectivePanelTitleTextStyle(context)
                    : formTheme
                          .effectivePanelTitleTextStyle(context)
                          .copyWith(
                            color: formTheme.resolvePrimaryColor(context),
                            fontSize: 14,
                          ),
              ),
              const SizedBox(height: 10),
              Divider(height: 1, color: borderColor),
              const SizedBox(height: 10),
            ],
            for (final child in children)
              _FormioViewerEntryWidget(
                entry: child,
                fieldRowBuilder: fieldRowBuilder,
              ),
          ],
        ),
      ),
    );
  }
}

class _FormioViewerGridSection extends StatelessWidget {
  const _FormioViewerGridSection({
    required this.title,
    required this.rows,
    required this.fieldRowBuilder,
  });

  final String title;
  final List<List<FormioViewerFieldData>> rows;
  final Widget Function(BuildContext context, FormioViewerFieldData field)?
  fieldRowBuilder;

  @override
  Widget build(BuildContext context) {
    final formTheme = FormioTheme.of(context);
    final borderColor = formTheme.resolveBorderColor(context);
    final primary = formTheme.resolvePrimaryColor(context);
    final badgeStyle = formTheme.applyFont(
      (Theme.of(context).textTheme.labelSmall ?? const TextStyle()).copyWith(
        fontWeight: FontWeight.w700,
        color: primary,
      ),
      overrideExistingFamily: true,
    );

    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(title, style: formTheme.effectiveLabelTextStyle(context)),
          for (var i = 0; i < rows.length; i++)
            Container(
              margin: const EdgeInsetsDirectional.only(top: 8),
              padding: const EdgeInsetsDirectional.all(12),
              decoration: BoxDecoration(
                color: formTheme.resolveInputFillColor(context),
                borderRadius: BorderRadius.circular(
                  formTheme.inputBorderRadius,
                ),
                border: Border.all(color: borderColor),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Text(
                    '#${WesternDigitsNormalizer.normalize((i + 1).toString())}',
                    textDirection: TextDirection.ltr,
                    style: badgeStyle,
                  ),
                  const SizedBox(height: 6),
                  for (final field in rows[i])
                    _FormioViewerFieldRow(
                      field: field,
                      fieldRowBuilder: fieldRowBuilder,
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _FormioViewerFieldRow extends StatelessWidget {
  const _FormioViewerFieldRow({
    required this.field,
    required this.fieldRowBuilder,
  });

  static final RegExp _latinOnlyRegex = RegExp(r'^[\x00-\x7F]+$');

  final FormioViewerFieldData field;
  final Widget Function(BuildContext context, FormioViewerFieldData field)?
  fieldRowBuilder;

  @override
  Widget build(BuildContext context) {
    if (fieldRowBuilder != null) {
      return fieldRowBuilder!(context, field);
    }
    final formTheme = FormioTheme.of(context);
    final isLtrValue = _latinOnlyRegex.hasMatch(field.formattedValue);
    final ambientRtl = Directionality.of(context) == TextDirection.rtl;
    final wordsStyle = formTheme.applyFont(
      (Theme.of(context).textTheme.labelSmall ?? const TextStyle()).copyWith(
        color: formTheme.resolvePrimaryColor(context),
        fontWeight: FontWeight.w600,
      ),
      overrideExistingFamily: true,
    );

    return Padding(
      padding: const EdgeInsetsDirectional.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                flex: 2,
                child: Text(
                  field.label,
                  style: formTheme.effectiveViewerLabelTextStyle(context),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 3,
                child: Text(
                  field.formattedValue,
                  textDirection: isLtrValue ? TextDirection.ltr : null,
                  textAlign: isLtrValue
                      ? (ambientRtl ? TextAlign.left : TextAlign.right)
                      : TextAlign.end,
                  style: formTheme.effectiveViewerValueTextStyle(context),
                ),
              ),
            ],
          ),
          if (field.amountInWords != null) ...<Widget>[
            const SizedBox(height: 3),
            Text(
              field.amountInWords!,
              textAlign: TextAlign.end,
              style: wordsStyle,
            ),
          ],
        ],
      ),
    );
  }
}
