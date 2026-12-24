import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import '../core/formio_currency_preset.dart';
import '../core/formio_decimal.dart';
import '../core/formio_tafqeet.dart';
import '../core/formio_timezone.dart';
import '../core/western_digits_normalizer.dart';
import '../engine/formio_custom_function.dart';
import '../engine/formio_expression_evaluator.dart';
import '../localization/formio_localizations.dart';
import '../models/formio_component_schema.dart';
import '../models/formio_schema.dart';
import '../models/formio_select_option.dart';
import '../models/formio_viewer_field_data.dart';
import '../theme/formio_theme.dart';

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
  static final RegExp _latinOnlyRegex = RegExp(r'^[\x00-\x7F]+$');

  @override
  Widget build(BuildContext context) {
    final loc = FormioLocalizations.of(context);
    final formTheme = FormioTheme.of(context);
    final scheme = Theme.of(context).colorScheme;
    final evaluator = FormioExpressionEvaluator(
      customFunctions: customFunctions,
    );

    final header = headerBuilder?.call(context);
    final footer = footerBuilder?.call(context);
    final entries = schema != null && schema!.components.isNotEmpty
        ? _buildSchemaDrivenWidgets(
            context,
            schema!.components,
            loc,
            evaluator,
            <String>{},
          )
        : _buildFallbackWidgets(context, data, loc);

    if (entries.isEmpty && header == null && footer == null) {
      return Padding(
        padding: padding,
        child: Container(
          padding: formTheme.panelPadding,
          decoration: BoxDecoration(
            color: formTheme.surfaceColor ?? scheme.surface,
            borderRadius: BorderRadius.circular(formTheme.panelBorderRadius),
            border: Border.all(
              color: formTheme.borderColor ?? scheme.outlineVariant,
            ),
          ),
          child: Text(
            loc.emptySubmissionLabel,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: scheme.onSurfaceVariant),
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
          ...entries,
          if (footer != null) ...<Widget>[
            if (entries.isNotEmpty) const SizedBox(height: 12),
            footer,
          ],
        ],
      ),
    );
  }

  bool _isNodeVisible(
    FormioComponentSchema node,
    FormioExpressionEvaluator evaluator,
  ) {
    if (node.hidden || node.type == 'hidden') return false;
    if (!respectConditionals) return true;
    return node.conditional.isVisible(data, evaluator: evaluator);
  }

  List<Widget> _buildSchemaDrivenWidgets(
    BuildContext context,
    List<FormioComponentSchema> nodes,
    FormioLocalizations loc,
    FormioExpressionEvaluator evaluator,
    Set<String> renderedInputKeys,
  ) {
    final widgets = <Widget>[];
    final formTheme = FormioTheme.of(context);
    final scheme = Theme.of(context).colorScheme;

    for (final node in nodes) {
      if (node.type == 'button' ||
          hiddenSystemKeys.contains(node.key) ||
          !_isNodeVisible(node, evaluator)) {
        continue;
      }

      if (node.type == 'panel' ||
          node.type == 'fieldset' ||
          node.type == 'well' ||
          node.type == 'tabs') {
        final inner = _buildSchemaDrivenWidgets(
          context,
          node.components,
          loc,
          evaluator,
          renderedInputKeys,
        );
        if (inner.isEmpty) continue;
        widgets.add(
          Padding(
            padding: const EdgeInsetsDirectional.only(bottom: 12),
            child: Container(
              padding: formTheme.panelPadding,
              decoration: BoxDecoration(
                color: formTheme.surfaceColor ?? scheme.surface,
                borderRadius: BorderRadius.circular(
                  formTheme.panelBorderRadius,
                ),
                border: Border.all(
                  color: formTheme.borderColor ?? scheme.outlineVariant,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  if (node.label.trim().isNotEmpty) ...<Widget>[
                    Text(
                      node.label,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: formTheme.primaryColor ?? scheme.primary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Divider(height: 1),
                    const SizedBox(height: 10),
                  ],
                  ...inner,
                ],
              ),
            ),
          ),
        );
        continue;
      }

      if (node.type == 'columns') {
        for (final col in node.columns) {
          widgets.addAll(
            _buildSchemaDrivenWidgets(
              context,
              col.components,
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
            widgets.addAll(
              _buildSchemaDrivenWidgets(
                context,
                cell,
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
        final rawRows = data[node.key];
        if (rawRows is! List || rawRows.isEmpty) continue;
        final summary = _buildGridSummary(context, node, rawRows, loc);
        if (summary != null) {
          if (deduplicateKeys && node.key.isNotEmpty) {
            renderedInputKeys.add(node.key);
          }
          widgets.add(summary);
        }
        continue;
      }

      if (!node.input) continue;
      if (deduplicateKeys &&
          node.key.isNotEmpty &&
          renderedInputKeys.contains(node.key)) {
        continue;
      }

      final rawValue = data[node.key];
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
      widgets.add(_renderFieldRow(context, descriptor));
    }

    return widgets;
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

  Widget? _buildGridSummary(
    BuildContext context,
    FormioComponentSchema grid,
    List<Object?> rows,
    FormioLocalizations loc,
  ) {
    final formTheme = FormioTheme.of(context);
    final scheme = Theme.of(context).colorScheme;
    final rowCards = <Widget>[];

    for (var i = 0; i < rows.length; i++) {
      final item = rows[i];
      if (item is! Map) continue;
      final rowMap = item.map(
        (k, v) => MapEntry<String, Object?>(k.toString(), v),
      );
      final cellRows = <Widget>[];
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
        cellRows.add(_renderFieldRow(context, descriptor));
      }
      if (cellRows.isEmpty) continue;
      rowCards.add(
        Container(
          margin: const EdgeInsetsDirectional.only(top: 8),
          padding: const EdgeInsetsDirectional.all(12),
          decoration: BoxDecoration(
            color: scheme.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(formTheme.inputBorderRadius),
            border: Border.all(
              color: formTheme.borderColor ?? scheme.outlineVariant,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(
                '#${WesternDigitsNormalizer.normalize((rowCards.length + 1).toString())}',
                textDirection: TextDirection.ltr,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: formTheme.primaryColor ?? scheme.primary,
                ),
              ),
              const SizedBox(height: 6),
              ...cellRows,
            ],
          ),
        ),
      );
    }

    if (rowCards.isEmpty) return null;
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            grid.label.trim().isNotEmpty ? grid.label : _humanizeKey(grid.key),
            style: Theme.of(context).textTheme.titleSmall
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          ...rowCards,
        ],
      ),
    );
  }

  List<Widget> _buildFallbackWidgets(
    BuildContext context,
    Map<String, Object?> rawMap,
    FormioLocalizations loc,
  ) {
    final rows = <Widget>[];
    final formTheme = FormioTheme.of(context);
    final scheme = Theme.of(context).colorScheme;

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
      rows.add(_renderFieldRow(context, descriptor));
    }

    if (rows.isEmpty) return const <Widget>[];
    return <Widget>[
      Container(
        padding: formTheme.panelPadding,
        decoration: BoxDecoration(
          color: formTheme.surfaceColor ?? scheme.surface,
          borderRadius: BorderRadius.circular(formTheme.panelBorderRadius),
          border: Border.all(
            color: formTheme.borderColor ?? scheme.outlineVariant,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: rows,
        ),
      ),
    ];
  }

  Widget _renderFieldRow(BuildContext context, FormioViewerFieldData field) {
    if (fieldRowBuilder != null) {
      return fieldRowBuilder!(context, field);
    }
    final scheme = Theme.of(context).colorScheme;
    final isLtrValue = _latinOnlyRegex.hasMatch(field.formattedValue);
    final ambientRtl = Directionality.of(context) == TextDirection.rtl;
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
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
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
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurface,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          if (field.amountInWords != null) ...<Widget>[
            const SizedBox(height: 3),
            Text(
              field.amountInWords!,
              textAlign: TextAlign.end,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: scheme.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ],
      ),
    );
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
      final str = raw.toString();
      if (str.trim().isEmpty) return '';
      final match = options.where((o) => o.value.toString() == str).firstOrNull;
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
    if (node.type == 'file' && raw is List) {
      final names = raw
          .map((item) {
            if (item is Map) {
              return (item['originalName'] ?? item['name'] ?? '').toString();
            }
            return item?.toString() ?? '';
          })
          .where((name) => name.trim().isNotEmpty);
      return names.join(' • ');
    }
    if (node.type == 'datetime' || node.type == 'day') {
      return _formatDateOrRaw(raw.toString(), includeTime: node.enableTime);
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
