import 'package:flutter/foundation.dart';

import 'formio_column_definition.dart';
import 'formio_conditional_rule.dart';
import 'formio_persistence_mode.dart';
import 'formio_select_option.dart';
import 'formio_validation_rules.dart';

/// Normalized immutable model representing a single Form.io component node.
@immutable
class FormioComponentSchema {
  /// Creates an immutable Form.io component schema node.
  const FormioComponentSchema({
    required this.key,
    required this.type,
    this.widgetType,
    this.label = '',
    this.hideLabel = false,
    this.placeholder = '',
    this.description = '',
    this.tooltip = '',
    this.prefix = '',
    this.suffix = '',
    this.prefixIconName,
    this.suffixIconName,
    this.defaultValue,
    this.customDefaultValue,
    this.disabled = false,
    this.hidden = false,
    this.clearOnHide = true,
    this.multiple = false,
    this.inline = false,
    this.input = true,
    this.persistence = FormioPersistenceMode.server,
    this.tableView = true,
    this.decimalLimit,
    this.currencyCode,
    this.rowsCount = 3,
    this.action = 'submit',
    this.eventName,
    this.htmlContent = '',
    this.enableDate = true,
    this.enableTime = false,
    this.dateFormat,
    this.dataSrc = 'values',
    this.dataUrl,
    this.lazyLoad = false,
    this.refreshOn,
    this.clearOnRefresh = false,
    this.filterQuery,
    this.searchField,
    this.selectFields,
    this.valueProperty = 'value',
    this.labelProperty = 'label',
    this.itemTemplate,
    this.selectValuesPath,
    this.options = const <FormioSelectOption>[],
    this.surveyQuestions = const <FormioSelectOption>[],
    this.validation = FormioValidationRules.empty,
    this.conditional = const FormioConditionalRule(),
    this.calculateValue,
    this.logicRules = const <Map<String, Object?>>[],
    this.components = const <FormioComponentSchema>[],
    this.columns = const <FormioColumnDefinition>[],
    this.tableRows = const <List<List<FormioComponentSchema>>>[],
    this.raw = const <String, Object?>{},
  });

  /// Parses a [FormioComponentSchema] from a decoded JSON map.
  factory FormioComponentSchema.fromJson(Map<String, Object?> json) {
    final type = (json['type']?.toString() ?? 'textfield').trim();
    final key = (json['key']?.toString() ?? type).trim();
    final validateMap = _asStringKeyedMap(json['validate']);
    final conditionalMap = _asStringKeyedMap(json['conditional']);
    final dataMap = _asStringKeyedMap(json['data']);
    final widgetMap = _asStringKeyedMap(json['widget']);
    final resolvedWidgetType = _resolveWidgetType(json['widget'], widgetMap);

    final dataSrc = (_nonEmpty(json['dataSrc']) ?? 'values').toLowerCase();
    final hasExplicitEmptyValueProp =
        dataSrc == 'url' &&
        json['valueProperty'] is String &&
        (json['valueProperty']! as String).trim().isEmpty;
    final valueProp = hasExplicitEmptyValueProp
        ? ''
        : (_nonEmpty(json['valueProperty']) ?? 'value');
    final templateStr = _nonEmpty(json['template']);
    final labelProp = _extractLabelPropFromTemplate(templateStr) ?? 'label';

    final parsedOptions = _parseOptions(
      json: json,
      dataMap: dataMap,
      dataSrc: dataSrc,
      valueProperty: valueProp,
      labelProperty: labelProp,
    );

    final surveyQuestions = _parseOptionArray(
      json['questions'],
      valueProperty: 'value',
      labelProperty: 'label',
    );

    final rawTabs = json['tabs'];
    final nestedComponents = rawTabs is List
        ? _parseTabPanels(rawTabs)
        : parseList(json['components']);

    final parsedColumns = _parseColumns(json['columns']);
    final parsedTableRows = _parseTableRows(json['rows']);

    final datePickerMap = _asStringKeyedMap(json['datePicker']);
    final dateFormat =
        _nonEmpty(json['format']) ?? _nonEmpty(widgetMap?['format']);
    final formatImpliesTime =
        dateFormat != null && RegExp(r'[hHk]').hasMatch(dateFormat);
    final isCalendarField =
        type == 'datetime' || resolvedWidgetType == 'calendar';
    final enableTime =
        type == 'time' ||
        json['enableTime'] == true ||
        widgetMap?['enableTime'] == true ||
        (isCalendarField &&
            json['enableTime'] != false &&
            widgetMap?['enableTime'] != false &&
            formatImpliesTime);
    final enableDate =
        type != 'time' &&
        json['enableDate'] != false &&
        widgetMap?['enableDate'] != false &&
        datePickerMap?['disable'] != true;

    final rawPrefix = (json['prefix'] ?? '').toString();
    final rawSuffix = (json['suffix'] ?? '').toString();

    return FormioComponentSchema(
      key: key,
      type: type,
      widgetType: resolvedWidgetType,
      label: _resolveDisplayLabel(type, json),
      hideLabel: json['hideLabel'] == true,
      placeholder: (json['placeholder'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      tooltip: (json['tooltip'] ?? '').toString(),
      prefix: _stripAffixHtml(rawPrefix),
      suffix: _stripAffixHtml(rawSuffix),
      prefixIconName: _extractIconNameFromHtml(rawPrefix),
      suffixIconName: _extractIconNameFromHtml(rawSuffix),
      defaultValue: _normalizeDefaultValue(
        type,
        json['defaultValue'],
        dataSrc: dataSrc,
        isCalendarField: isCalendarField,
      ),
      customDefaultValue: _nonEmpty(json['customDefaultValue']),
      disabled: json['disabled'] == true,
      hidden: json['hidden'] == true,
      clearOnHide: json['clearOnHide'] != false,
      multiple: json['multiple'] == true,
      inline: json['inline'] == true,
      input: json['input'] != false && !_isLayoutOnlyType(type),
      persistence: FormioPersistenceMode.fromJson(json['persistent']),
      tableView: json['tableView'] != false,
      decimalLimit: _asInt(json['decimalLimit']),
      currencyCode: _nonEmpty(json['currency']),
      rowsCount: (_asInt(json['rows']) ?? 3).clamp(2, 16),
      action: (_nonEmpty(json['action']) ?? 'submit').toLowerCase(),
      eventName: _nonEmpty(json['event']),
      htmlContent: (json['html'] ?? json['content'] ?? '').toString(),
      enableDate: enableDate,
      enableTime: enableTime,
      dateFormat: dateFormat,
      dataSrc: dataSrc,
      dataUrl: _nonEmpty(dataMap?['url']) ?? _nonEmpty(json['url']),
      lazyLoad: json['lazyLoad'] == true,
      refreshOn: _nonEmpty(json['refreshOn']),
      clearOnRefresh: json['clearOnRefresh'] == true,
      filterQuery: _nonEmpty(json['filter']),
      searchField: _nonEmpty(json['searchField']),
      selectFields: _nonEmpty(json['selectFields']),
      valueProperty: valueProp,
      labelProperty: labelProp,
      itemTemplate: templateStr,
      selectValuesPath: _nonEmpty(json['selectValues']),
      options: parsedOptions,
      surveyQuestions: surveyQuestions,
      validation: FormioValidationRules.fromJson(validateMap),
      conditional: FormioConditionalRule.fromJson(
        conditionalMap,
        customConditionalJson: json['customConditional'],
      ),
      calculateValue: _normalizeCalculateValue(json['calculateValue']),
      logicRules: _parseLogicRules(json['logic']),
      components: nestedComponents,
      columns: parsedColumns,
      tableRows: parsedTableRows,
      raw: json,
    );
  }

  /// Unique field identifier inside the submission data map.
  final String key;

  /// Form.io component type (such as `textfield`, `select`, `currency`, `panel`).
  final String type;

  /// Optional Form.io `widget.type` override (such as `'calendar'` on a
  /// `textfield` configured as a Flatpickr date/time picker).
  final String? widgetType;

  /// Primary user-facing field or section title.
  final String label;

  /// Whether [label] should be visually suppressed above the component.
  final bool hideLabel;

  /// Hint text shown inside empty inputs.
  final String placeholder;

  /// Supporting helper text rendered beneath the input.
  final String description;

  /// Contextual help text triggered from an info icon next to [label].
  final String tooltip;

  /// Clean plain-text leading prefix adornment (for example `+966`), with any
  /// embedded HTML icon markup stripped out into [prefixIconName].
  final String prefix;

  /// Clean plain-text trailing suffix adornment (for example `kg` or `%`), with
  /// any embedded HTML icon markup stripped out into [suffixIconName].
  final String suffix;

  /// Optional semantic icon name extracted when the raw Form.io `prefix`
  /// contains FontAwesome / Bootstrap icon HTML (e.g. `<i class="fa fa-user">`).
  final String? prefixIconName;

  /// Optional semantic icon name extracted when the raw Form.io `suffix`
  /// contains FontAwesome / Bootstrap icon HTML (e.g. `<i class="fa fa-calendar">`).
  final String? suffixIconName;

  /// Initial value applied when submission data omits [key].
  final Object? defaultValue;

  /// Optional Form.io JavaScript expression computing the initial default value
  /// (for example `value = new Date()`).
  final String? customDefaultValue;

  /// Whether user editing of this component is disabled.
  final bool disabled;

  /// Whether this component starts hidden before evaluating [logicRules].
  final bool hidden;

  /// Whether hiding this field via [conditional] clears its value from output.
  final bool clearOnHide;

  /// Whether this component stores a `List` of values.
  final bool multiple;

  /// Whether choice options (such as `radio` items) lay out horizontally inline.
  final bool inline;

  /// Whether this component participates in submission data binding.
  final bool input;

  /// Server persistence policy parsed from the schema's `persistent` property
  /// (`true`, `false`, or `'client-only'`).
  final FormioPersistenceMode persistence;

  /// Whether this component is shown in summary/table views.
  final bool tableView;

  /// Optional fractional digit limit for `number` and `currency` components.
  final int? decimalLimit;

  /// Optional ISO 4217 currency code for `currency` components.
  final String? currencyCode;

  /// Visible line count for `textarea` inputs.
  final int rowsCount;

  /// Button action (`submit`, `reset`, `event`, `custom`).
  final String action;

  /// Custom event name emitted when [action] equals `'event'`.
  final String? eventName;

  /// Raw HTML or rich text body for `htmlelement` and `content` components.
  final String htmlContent;

  /// Whether `datetime` opens a calendar date picker.
  final bool enableDate;

  /// Whether `datetime` or `time` opens a clock time picker.
  final bool enableTime;

  /// Optional Form.io date/time format pattern (such as `yyyy-MM-dd hh:mm a`).
  final String? dateFormat;

  /// Option source for `select` (`values`, `json`, `url`).
  final String dataSrc;

  /// Endpoint URL when [dataSrc] equals `'url'`.
  final String? dataUrl;

  /// Whether remote options (`dataSrc == 'url'`) should defer loading until
  /// the user opens the selector (unless an initial value requires label
  /// resolution).
  final bool lazyLoad;

  /// Optional sibling field key (or `'data'` / `'any'`) triggering a remote
  /// options refresh whenever its value changes.
  final String? refreshOn;

  /// Whether refreshing remote options via [refreshOn] clears the current
  /// selection.
  final bool clearOnRefresh;

  /// Optional Form.io query filter template appended to [dataUrl] (for example
  /// `ProjectId={{row.ProjectId}}` or `$filter=Project eq {{data.ProjectId}}`).
  final String? filterQuery;

  /// Optional server-side search query parameter name.
  final String? searchField;

  /// Optional comma-separated list of fields requested from remote endpoints.
  final String? selectFields;

  /// JSON property extracted as the wire value of remote/custom options.
  final String valueProperty;

  /// JSON property extracted as the display label of remote/custom options.
  final String labelProperty;

  /// Optional Form.io item template (such as `<span>{{ item.name }}</span>`).
  final String? itemTemplate;

  /// Dot-separated path to the array inside a remote JSON payload.
  final String? selectValuesPath;

  /// Static options for `select`, `radio`, `selectboxes`, or `survey` answers.
  final List<FormioSelectOption> options;

  /// Question rows for a `survey` component.
  final List<FormioSelectOption> surveyQuestions;

  /// Validation rules enforced on this component.
  final FormioValidationRules validation;

  /// Dynamic visibility condition evaluated against live form data.
  final FormioConditionalRule conditional;

  /// Optional JSONLogic map or Form.io expression string computing this field's value.
  final Object? calculateValue;

  /// Form.io `logic` trigger/action rules dynamically toggling `hidden`,
  /// `disabled`, `validate.required`, or calculated values.
  final List<Map<String, Object?>> logicRules;

  /// Nested child components (for `panel`, `fieldset`, `well`, `datagrid`, `tabs`).
  final List<FormioComponentSchema> components;

  /// Responsive column slots when [type] equals `'columns'`.
  final List<FormioColumnDefinition> columns;

  /// 2D matrix of cells when [type] equals `'table'`.
  final List<List<List<FormioComponentSchema>>> tableRows;

  /// Original decoded Form.io component JSON map for custom component builders.
  final Map<String, Object?> raw;

  /// Whether this component is a layout container rather than a value leaf.
  bool get isLayoutContainer => _isLayoutOnlyType(type);

  /// Whether this component creates a nested array scope (`datagrid`, `editgrid`).
  bool get isRepeatingGrid => type == 'datagrid' || type == 'editgrid';

  /// Whether this component should render as a date/time picker control
  /// (`datetime`, `day`, `time`, or a `textfield` configured with
  /// `widget.type == 'calendar'`).
  bool get usesCalendarPicker =>
      type == 'datetime' ||
      type == 'day' ||
      type == 'time' ||
      (type == 'textfield' && widgetType == 'calendar');

  /// Whether this component is permanently non-visual (has `type == 'hidden'`,
  /// or starts with `hidden == true` and has no dynamic [logicRules] capable of
  /// revealing it).
  bool get isPermanentlyHidden =>
      type == 'hidden' || (hidden && logicRules.isEmpty);

  /// Returns a localized copy of this component schema by translating labels,
  /// placeholders, descriptions, tooltips, and option labels via [dictionary].
  FormioComponentSchema localize(Map<String, String> dictionary) {
    if (dictionary.isEmpty) return this;
    String tr(String source) =>
        source.isEmpty ? source : (dictionary[source] ?? source);

    return FormioComponentSchema(
      key: key,
      type: type,
      widgetType: widgetType,
      label: tr(label),
      hideLabel: hideLabel,
      placeholder: tr(placeholder),
      description: tr(description),
      tooltip: tr(tooltip),
      prefix: tr(prefix),
      suffix: tr(suffix),
      prefixIconName: prefixIconName,
      suffixIconName: suffixIconName,
      defaultValue: defaultValue,
      customDefaultValue: customDefaultValue,
      disabled: disabled,
      hidden: hidden,
      clearOnHide: clearOnHide,
      multiple: multiple,
      inline: inline,
      input: input,
      persistence: persistence,
      tableView: tableView,
      decimalLimit: decimalLimit,
      currencyCode: currencyCode,
      rowsCount: rowsCount,
      action: action,
      eventName: eventName,
      htmlContent: tr(htmlContent),
      enableDate: enableDate,
      enableTime: enableTime,
      dateFormat: dateFormat,
      dataSrc: dataSrc,
      dataUrl: dataUrl,
      lazyLoad: lazyLoad,
      refreshOn: refreshOn,
      clearOnRefresh: clearOnRefresh,
      filterQuery: filterQuery,
      searchField: searchField,
      selectFields: selectFields,
      valueProperty: valueProperty,
      labelProperty: labelProperty,
      itemTemplate: itemTemplate,
      selectValuesPath: selectValuesPath,
      options: options
          .map(
            (o) => FormioSelectOption(
              value: o.value,
              label: tr(o.label),
              disabled: o.disabled,
              raw: o.raw,
            ),
          )
          .toList(growable: false),
      surveyQuestions: surveyQuestions
          .map(
            (q) => FormioSelectOption(
              value: q.value,
              label: tr(q.label),
              disabled: q.disabled,
              raw: q.raw,
            ),
          )
          .toList(growable: false),
      validation: validation.customMessage != null
          ? FormioValidationRules(
              required: validation.required,
              minLength: validation.minLength,
              maxLength: validation.maxLength,
              minWords: validation.minWords,
              maxWords: validation.maxWords,
              min: validation.min,
              max: validation.max,
              pattern: validation.pattern,
              customMessage: tr(validation.customMessage!),
              jsonLogic: validation.jsonLogic,
              customExpression: validation.customExpression,
            )
          : validation,
      conditional: conditional,
      calculateValue: calculateValue,
      logicRules: logicRules,
      components: components
          .map((c) => c.localize(dictionary))
          .toList(growable: false),
      columns: columns
          .map(
            (col) => FormioColumnDefinition(
              width: col.width,
              offset: col.offset,
              components: col.components
                  .map((c) => c.localize(dictionary))
                  .toList(growable: false),
            ),
          )
          .toList(growable: false),
      tableRows: tableRows
          .map(
            (row) => row
                .map(
                  (cell) => cell
                      .map((c) => c.localize(dictionary))
                      .toList(growable: false),
                )
                .toList(growable: false),
          )
          .toList(growable: false),
      raw: raw,
    );
  }

  /// Recursively parses a JSON array of component maps.
  static List<FormioComponentSchema> parseList(Object? rawList) {
    if (rawList is! List) return const <FormioComponentSchema>[];
    final results = <FormioComponentSchema>[];
    for (final item in rawList) {
      final map = _asStringKeyedMap(item);
      if (map != null) {
        results.add(FormioComponentSchema.fromJson(map));
      }
    }
    return List<FormioComponentSchema>.unmodifiable(results);
  }

  static final RegExp _htmlTagRegex = RegExp(r'<[^>]*>');
  static final RegExp _iconClassRegex = RegExp(
    r'\b(?:fa|bi)-([a-z0-9-]+)\b',
    caseSensitive: false,
  );
  static final RegExp _unsetZeroDateRegex = RegExp(
    r'^0{1,4}[/-]0{1,2}[/-]0{1,4}$',
  );

  static String? _resolveWidgetType(
    Object? rawWidget,
    Map<String, Object?>? widgetMap,
  ) {
    final fromMap = _nonEmpty(widgetMap?['type']);
    if (fromMap != null) return fromMap.toLowerCase();
    if (rawWidget is String && rawWidget.trim().isNotEmpty) {
      return rawWidget.trim().toLowerCase();
    }
    return null;
  }

  static String _stripAffixHtml(String raw) {
    if (raw.isEmpty || !raw.contains('<')) return raw;
    return raw
        .replaceAll(_htmlTagRegex, '')
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&quot;', '"')
        .trim();
  }

  static String? _extractIconNameFromHtml(String raw) {
    if (raw.isEmpty || !raw.contains('<')) return null;
    for (final match in _iconClassRegex.allMatches(raw)) {
      final token = match.group(1)!.toLowerCase();
      if (token == 'fw' ||
          token == 'lg' ||
          token == 'sm' ||
          token == 'xs' ||
          token == '2x' ||
          token == '3x' ||
          token == 'spin') {
        continue;
      }
      return token;
    }
    return null;
  }

  static String _resolveDisplayLabel(String type, Map<String, Object?> json) {
    if (type == 'panel') {
      if (json.containsKey('title')) {
        return (json['title'] ?? '').toString();
      }
      final rawLabel = (json['label'] ?? '').toString();
      return rawLabel.trim() == 'Panel' ? '' : rawLabel;
    }
    if (type == 'fieldset') {
      final legend = _nonEmpty(json['legend']);
      if (legend != null) return legend;
      final rawLabel = (json['label'] ?? '').toString();
      if (rawLabel.trim().isNotEmpty && rawLabel.trim() != 'Field Set') {
        return rawLabel;
      }
      return (json['title'] ?? '').toString();
    }
    if (type == 'table') {
      return '';
    }
    if (type == 'datagrid' || type == 'editgrid') {
      final rawLabel = (json['label'] ?? json['title'] ?? '').toString();
      final trimmed = rawLabel.trim();
      if (trimmed == 'Data Grid' || trimmed == 'Edit Grid') {
        return '';
      }
      return rawLabel;
    }
    return (json['label'] ?? json['title'] ?? '').toString();
  }

  static Object? _normalizeDefaultValue(
    String type,
    Object? raw, {
    required String dataSrc,
    required bool isCalendarField,
  }) {
    if (raw == null) return null;
    if (raw is String) {
      final trimmed = raw.trim();
      if (trimmed.isEmpty) {
        if (isCalendarField ||
            type == 'select' ||
            type == 'datetime' ||
            type == 'day' ||
            type == 'time' ||
            type == 'number' ||
            type == 'currency' ||
            type == 'radio') {
          return null;
        }
      }
      if ((isCalendarField || type == 'day' || type == 'datetime') &&
          _unsetZeroDateRegex.hasMatch(trimmed)) {
        return null;
      }
      if (type == 'select' && trimmed.toLowerCase() == 'null') {
        return null;
      }
    }
    if (type == 'select' && dataSrc == 'url' && (raw == 0 || raw == '0')) {
      return null;
    }
    return raw;
  }

  static Object? _normalizeCalculateValue(Object? raw) {
    if (raw == null) return null;
    if (raw is String) {
      return raw.trim().isEmpty ? null : raw.trim();
    }
    if (raw is Map) {
      return raw.isEmpty ? null : raw;
    }
    return null;
  }

  static List<Map<String, Object?>> _parseLogicRules(Object? rawLogic) {
    if (rawLogic is! List || rawLogic.isEmpty) {
      return const <Map<String, Object?>>[];
    }
    final rules = <Map<String, Object?>>[];
    for (final entry in rawLogic) {
      final map = _asStringKeyedMap(entry);
      if (map != null && map.isNotEmpty) {
        rules.add(map);
      }
    }
    return List<Map<String, Object?>>.unmodifiable(rules);
  }

  static bool _isLayoutOnlyType(String type) => switch (type) {
    'panel' ||
    'fieldset' ||
    'well' ||
    'columns' ||
    'tabs' ||
    'table' ||
    'htmlelement' ||
    'content' ||
    'button' => true,
    _ => false,
  };

  static Map<String, Object?>? _asStringKeyedMap(Object? raw) {
    if (raw is Map<String, Object?>) return raw;
    if (raw is Map) {
      return raw.map(
        (key, value) => MapEntry<String, Object?>(key.toString(), value),
      );
    }
    return null;
  }

  static int? _asInt(Object? raw) {
    if (raw is int) return raw;
    if (raw is num) return raw.toInt();
    if (raw is String) return int.tryParse(raw.trim());
    return null;
  }

  static String? _nonEmpty(Object? raw) {
    if (raw is String && raw.trim().isNotEmpty) {
      return raw.trim();
    }
    return null;
  }

  static String? _extractLabelPropFromTemplate(String? template) {
    if (template == null) return null;
    final match = RegExp(r'\{\{\s*item\.([a-zA-Z0-9_]+)\s*\}\}')
        .firstMatch(template);
    return match?.group(1);
  }

  static List<FormioSelectOption> _parseOptions({
    required Map<String, Object?> json,
    required Map<String, Object?>? dataMap,
    required String dataSrc,
    required String valueProperty,
    required String labelProperty,
  }) {
    final directValues = json['values'];
    if (directValues is List && directValues.isNotEmpty) {
      return _parseOptionArray(
        directValues,
        valueProperty: valueProperty,
        labelProperty: labelProperty,
      );
    }
    if (dataSrc == 'json') {
      final rawJson = dataMap?['json'];
      if (rawJson is List) {
        return _parseOptionArray(
          rawJson,
          valueProperty: valueProperty,
          labelProperty: labelProperty,
        );
      }
    }
    final dataValues = dataMap?['values'];
    if (dataValues is List) {
      return _parseOptionArray(
        dataValues,
        valueProperty: valueProperty,
        labelProperty: labelProperty,
      );
    }
    return const <FormioSelectOption>[];
  }

  static List<FormioSelectOption> _parseOptionArray(
    Object? rawList, {
    required String valueProperty,
    required String labelProperty,
  }) {
    if (rawList is! List) return const <FormioSelectOption>[];
    final items = <FormioSelectOption>[];
    for (final Object? entry in rawList) {
      final map = _asStringKeyedMap(entry);
      if (map != null) {
        items.add(
          FormioSelectOption.fromJson(
            map,
            valueProperty: valueProperty,
            labelProperty: labelProperty,
          ),
        );
      } else if (entry != null) {
        items.add(FormioSelectOption(value: entry, label: entry.toString()));
      }
    }
    return List<FormioSelectOption>.unmodifiable(items);
  }

  static List<FormioComponentSchema> _parseTabPanels(List<Object?> rawTabs) {
    final panels = <FormioComponentSchema>[];
    for (var i = 0; i < rawTabs.length; i++) {
      final map = _asStringKeyedMap(rawTabs[i]);
      if (map == null) continue;
      panels.add(
        FormioComponentSchema(
          key: _nonEmpty(map['key']) ?? 'tab_$i',
          type: 'panel',
          label: (map['label'] ?? 'Tab ${i + 1}').toString(),
          input: false,
          components: parseList(map['components']),
          raw: map,
        ),
      );
    }
    return List<FormioComponentSchema>.unmodifiable(panels);
  }

  static List<FormioColumnDefinition> _parseColumns(Object? rawColumns) {
    if (rawColumns is! List) return const <FormioColumnDefinition>[];
    final cols = <FormioColumnDefinition>[];
    for (final item in rawColumns) {
      final map = _asStringKeyedMap(item);
      if (map != null) {
        cols.add(FormioColumnDefinition.fromJson(map));
      }
    }
    return List<FormioColumnDefinition>.unmodifiable(cols);
  }

  static List<List<List<FormioComponentSchema>>> _parseTableRows(
    Object? rawRows,
  ) {
    if (rawRows is! List) {
      return const <List<List<FormioComponentSchema>>>[];
    }
    final matrix = <List<List<FormioComponentSchema>>>[];
    for (final row in rawRows) {
      if (row is! List) continue;
      final parsedRow = <List<FormioComponentSchema>>[];
      for (final cell in row) {
        final cellMap = _asStringKeyedMap(cell);
        parsedRow.add(
          cellMap != null
              ? parseList(cellMap['components'])
              : const <FormioComponentSchema>[],
        );
      }
      matrix.add(List<List<FormioComponentSchema>>.unmodifiable(parsedRow));
    }
    return List<List<List<FormioComponentSchema>>>.unmodifiable(matrix);
  }
}
