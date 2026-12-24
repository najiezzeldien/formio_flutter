import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../core/formio_currency_preset.dart';
import '../core/formio_decimal.dart';
import '../core/formio_timezone.dart';
import '../engine/formio_custom_function.dart';
import '../engine/formio_expression_evaluator.dart';
import '../engine/formio_network_adapter.dart';
import '../engine/formio_validator.dart';
import '../engine/json_logic_evaluator.dart';
import '../localization/formio_localizations.dart';
import '../models/formio_component_schema.dart';
import '../models/formio_conditional_rule.dart';
import '../models/formio_schema.dart';
import '../models/formio_select_option.dart';
import '../models/formio_validation_result.dart';
import 'formio_field_state.dart';

/// High-performance `O(1)` granular reactive state controller for a
/// [FormioSchema].
///
/// Each component binds to its own [ValueListenable] via [fieldListenable], so
/// typing in a single input inside a 100-field form rebuilds **only** that
/// component and any calculated/conditional dependents—never the entire tree.
class FormioController extends ChangeNotifier {
  /// Creates a controller managing [_schema] initialized with [initialData].
  FormioController({
    required this._schema,
    Map<String, Object?> initialData = const <String, Object?>{},
    this.readOnly = false,
    this.timezone = FormioTimezone.deviceLocal,
    this.networkAdapter,
    this.networkHeaders = const <String, String>{},
    FormioValidator validator = const FormioValidator(),
    this.onChanged,
    this.onDraftChanged,
    this.draftDebounceDuration = const Duration(milliseconds: 450),
    this.autoValidateOnChange = true,
    Map<String, FormioCustomFunction> customFunctions =
        const <String, FormioCustomFunction>{},
  }) : validator = customFunctions.isEmpty
           ? validator
           : FormioValidator(
               jsonLogic: validator.jsonLogic,
               expressionEvaluator: FormioExpressionEvaluator(
                 customFunctions: customFunctions,
                 maxExecutionSteps:
                     validator.expressionEvaluator.maxExecutionSteps,
               ),
             ),
       _initialData = Map<String, Object?>.unmodifiable(initialData) {
    _hydrateSchema(initialData);
  }

  FormioSchema _schema;
  Map<String, Object?> _initialData;

  /// Whether all inputs managed by this controller render in read-only mode.
  final bool readOnly;

  /// Display timezone boundary used when formatting UTC timestamps.
  final FormioTimezone timezone;

  /// Optional HTTP adapter for `dataSrc: 'url'` select components.
  final FormioNetworkAdapter? networkAdapter;

  /// Headers forwarded to [networkAdapter] (such as `Authorization` or `X-Tenant`).
  final Map<String, String> networkHeaders;

  /// Validation engine applied to field values.
  final FormioValidator validator;

  /// Immediate callback fired whenever submission data mutates.
  final ValueChanged<Map<String, Object?>>? onChanged;

  /// Debounced callback fired after [draftDebounceDuration] of user inactivity
  /// for persisting local drafts.
  final ValueChanged<Map<String, Object?>>? onDraftChanged;

  /// Debounce interval applied before invoking [onDraftChanged].
  final Duration draftDebounceDuration;

  /// Whether touched fields re-validate immediately as the user edits them.
  final bool autoValidateOnChange;

  final Map<String, ValueNotifier<FormioFieldState>> _fieldNotifiers =
      <String, ValueNotifier<FormioFieldState>>{};
  final Map<String, FormioComponentSchema> _componentsByKey =
      <String, FormioComponentSchema>{};
  final List<FormioComponentSchema> _allNodes = <FormioComponentSchema>[];
  final List<FormioComponentSchema> _reactiveNodes = <FormioComponentSchema>[];
  final Map<String, String> _parentKeyOf = <String, String>{};
  final Map<String, int> _remoteRequestIds = <String, int>{};
  final Map<String, FocusNode> _focusNodes = <String, FocusNode>{};
  final Map<String, GlobalKey> _anchorKeys = <String, GlobalKey>{};
  final ValueNotifier<int> _wizardStepNotifier = ValueNotifier<int>(0);
  final StreamController<String> _customEventController =
      StreamController<String>.broadcast();

  FormioLocalizations _activeLocalizations = FormioLocalizations.en;
  Timer? _draftTimer;
  bool _disposed = false;

  /// Currently bound [FormioSchema].
  FormioSchema get schema => _schema;

  /// Reactive 0-based active wizard step index.
  ValueListenable<int> get wizardStepListenable => _wizardStepNotifier;

  /// Current 0-based wizard step index.
  int get currentWizardStep => _wizardStepNotifier.value;

  /// Broadcast stream emitting custom button event names (`action: 'event'`).
  Stream<String> get customEvents => _customEventController.stream;

  /// Updates the active [FormioLocalizations] used during live validation.
  void updateLocalizations(FormioLocalizations localizations) {
    _activeLocalizations = localizations;
  }

  /// Replaces the managed [newSchema] cleanly while preserving current values
  /// unless [newInitialData] is supplied.
  void updateSchema(
    FormioSchema newSchema, {
    Map<String, Object?>? newInitialData,
  }) {
    if (_disposed) return;
    final seed = newInitialData ?? toSubmissionMap(includeHidden: true);
    _schema = newSchema;
    if (newInitialData != null) {
      _initialData = Map<String, Object?>.unmodifiable(newInitialData);
    }
    final pageCount = newSchema.wizardPages.length;
    final preservedStep = _wizardStepNotifier.value;
    _wizardStepNotifier.value =
        (newInitialData == null && preservedStep < pageCount)
        ? preservedStep
        : 0;
    _hydrateSchema(seed);
    notifyListeners();
  }

  /// Returns the granular [ValueListenable] for component [key].
  ValueListenable<FormioFieldState> fieldListenable(String key) {
    return _fieldNotifiers.putIfAbsent(
      key,
      () => ValueNotifier<FormioFieldState>(const FormioFieldState()),
    );
  }

  /// Reads the current [FormioFieldState] snapshot of component [key].
  FormioFieldState stateOf(String key) =>
      _fieldNotifiers[key]?.value ?? const FormioFieldState();

  /// Reads the current raw value of component [key].
  Object? getValue(String key) => stateOf(key).value;

  /// Returns a managed [FocusNode] for component [key], disposed automatically
  /// with this controller.
  FocusNode focusNodeFor(String key) =>
      _focusNodes.putIfAbsent(key, () => FocusNode(debugLabel: 'formio_$key'));

  /// Returns a stable [GlobalKey] used to scroll component [key] into view.
  GlobalKey anchorKeyFor(String key) => _anchorKeys.putIfAbsent(
    key,
    () => GlobalKey(debugLabel: 'formio_anchor_$key'),
  );

  /// Updates component [key] with [newValue], recalculates dependent
  /// conditionals and calculated fields, and triggers live validation if touched.
  void setValue(String key, Object? newValue, {bool markTouched = true}) {
    if (_disposed || readOnly) return;
    final notifier = _fieldNotifiers.putIfAbsent(
      key,
      () => ValueNotifier<FormioFieldState>(const FormioFieldState()),
    );
    final current = notifier.value;
    final nextState = current.copyWith(
      value: newValue,
      setValueNull: newValue == null,
      isTouched: markTouched ? true : current.isTouched,
      isDirty: true,
    );
    if (nextState == current) return;
    notifier.value = nextState;

    _recomputeConditionalsAndCalculations();

    if (autoValidateOnChange && (markTouched || current.errorText != null)) {
      final component = _componentsByKey[key];
      if (component != null) {
        final needsData =
            component.validation.jsonLogic != null ||
            component.validation.customExpression != null;
        final err = _safeValidate(
          component: component,
          value: notifier.value.value,
          data: needsData ? toSubmissionMap() : const <String, Object?>{},
          localizations: _activeLocalizations,
        );
        notifier.value = notifier.value.copyWith(
          errorText: err,
          clearError: err == null,
        );
      }
    }

    _emitDataMutation();
  }

  /// Merges [patch] values into the form state in a single batch pass.
  void patchData(Map<String, Object?> patch) {
    if (_disposed) return;
    for (final entry in patch.entries) {
      final notifier = _fieldNotifiers.putIfAbsent(
        entry.key,
        () => ValueNotifier<FormioFieldState>(const FormioFieldState()),
      );
      notifier.value = notifier.value.copyWith(
        value: entry.value,
        setValueNull: entry.value == null,
        isDirty: true,
      );
    }
    _recomputeConditionalsAndCalculations();
    _emitDataMutation();
  }

  /// Resets every field back to the initial data and clears errors.
  void reset() {
    if (_disposed) return;
    _wizardStepNotifier.value = 0;
    _hydrateSchema(_initialData);
    _emitDataMutation();
    notifyListeners();
  }

  /// Emits a custom button event name on [customEvents].
  void emitCustomEvent(String eventName) {
    if (!_disposed && !_customEventController.isClosed) {
      _customEventController.add(eventName);
    }
  }

  /// Builds the sanitized Form.io `submission.data` map.
  ///
  /// Hidden fields whose schema specifies `clearOnHide: true` are omitted
  /// unless [includeHidden] is `true`.
  Map<String, Object?> toSubmissionMap({bool includeHidden = false}) {
    final output = <String, Object?>{};
    for (final entry in _fieldNotifiers.entries) {
      final component = _componentsByKey[entry.key];
      if (component != null && !component.input) {
        continue;
      }
      final fieldState = entry.value.value;
      if (!includeHidden &&
          !fieldState.isVisible &&
          (component?.clearOnHide ?? true)) {
        continue;
      }
      if (fieldState.value != null) {
        output[entry.key] = fieldState.value;
      }
    }
    return output;
  }

  /// Whether the current submission contains at least one meaningful user value.
  bool get hasMeaningfulData => _mapHasMeaningfulData(toSubmissionMap());

  /// Validates all currently visible components across the entire form.
  ///
  /// When [autoScrollToFirstError] is `true`, smoothly scrolls the viewport to
  /// reveal the first invalid field.
  FormioValidationResult validateAll({
    FormioLocalizations? localizations,
    bool autoScrollToFirstError = true,
  }) {
    final loc = localizations ?? _activeLocalizations;
    final result = _validateNodes(_schema.components, loc);
    if (!result.isValid &&
        autoScrollToFirstError &&
        result.firstInvalidKey != null) {
      unawaited(scrollToField(result.firstInvalidKey!));
    }
    return result;
  }

  /// Validates only the components inside the active wizard page, advancing to
  /// the next step when valid.
  ///
  /// Returns `true` if the current step passed validation and advanced.
  bool nextWizardStep({
    FormioLocalizations? localizations,
    bool autoScrollToFirstError = true,
  }) {
    if (_disposed || !_schema.isWizard) return false;
    final pages = _schema.wizardPages;
    final idx = _wizardStepNotifier.value;
    if (idx < 0 || idx >= pages.length) return false;

    final loc = localizations ?? _activeLocalizations;
    final stepResult = _validateNodes(pages[idx].components, loc);
    if (!stepResult.isValid) {
      if (autoScrollToFirstError && stepResult.firstInvalidKey != null) {
        unawaited(scrollToField(stepResult.firstInvalidKey!));
      }
      return false;
    }

    if (idx + 1 < pages.length) {
      _wizardStepNotifier.value = idx + 1;
      return true;
    }
    return false;
  }

  /// Moves backward one wizard step when current step is greater than `0`.
  void previousWizardStep() {
    if (_disposed || !_schema.isWizard) return;
    if (_wizardStepNotifier.value > 0) {
      _wizardStepNotifier.value = _wizardStepNotifier.value - 1;
    }
  }

  /// Jumps directly to wizard step [stepIndex] when valid or moving backward.
  void jumpToWizardStep(int stepIndex, {FormioLocalizations? localizations}) {
    if (_disposed || !_schema.isWizard) return;
    final pages = _schema.wizardPages;
    if (stepIndex < 0 || stepIndex >= pages.length) return;
    if (stepIndex <= _wizardStepNotifier.value) {
      _wizardStepNotifier.value = stepIndex;
      return;
    }
    final loc = localizations ?? _activeLocalizations;
    final currentValid = _validateNodes(
      pages[_wizardStepNotifier.value].components,
      loc,
    );
    if (currentValid.isValid) {
      _wizardStepNotifier.value = stepIndex;
    } else if (currentValid.firstInvalidKey != null) {
      unawaited(scrollToField(currentValid.firstInvalidKey!));
    }
  }

  /// Smoothly scrolls the enclosing [Scrollable] to reveal component [key]
  /// above the soft keyboard and requests input focus if applicable.
  ///
  /// When a mounted `FormioForm` is attached it supplies
  /// [revealFieldDelegate], which also handles lazily built lists (where the
  /// target is not mounted yet) and switches wizard pages when necessary.
  Future<void> scrollToField(String key) {
    final delegate = revealFieldDelegate;
    if (delegate != null) return delegate(key);
    return ensureFieldVisible(key);
  }

  /// Optional reveal strategy assigned automatically by `FormioForm` while it
  /// is mounted. Applications normally never set this themselves.
  Future<void> Function(String key)? revealFieldDelegate;

  /// Scrolls an already-mounted component [key] into view and focuses it.
  Future<void> ensureFieldVisible(String key) async {
    if (_disposed) return;
    final anchorContext = _anchorKeys[key]?.currentContext;
    if (anchorContext != null && anchorContext.mounted) {
      await Scrollable.ensureVisible(
        anchorContext,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
        alignment: 0.18,
      );
    }
    final focusNode = _focusNodes[key];
    if (focusNode != null && focusNode.canRequestFocus) {
      focusNode.requestFocus();
    }
  }

  FormioValidationResult _validateNodes(
    List<FormioComponentSchema> nodes,
    FormioLocalizations localizations,
  ) {
    final data = toSubmissionMap();
    final errors = <String, String>{};
    String? firstInvalidKey;

    void walk(
      List<FormioComponentSchema> items, {
      required bool parentVisible,
    }) {
      for (final node in items) {
        final nodeVisible =
            parentVisible &&
            !node.hidden &&
            (_fieldNotifiers[node.key]?.value.isVisible ?? true);
        if (!nodeVisible) continue;

        if (node.input && node.key.isNotEmpty) {
          final notifier = _fieldNotifiers.putIfAbsent(
            node.key,
            () => ValueNotifier<FormioFieldState>(const FormioFieldState()),
          );
          var err = _safeValidate(
            component: node,
            value: notifier.value.value,
            data: data,
            localizations: localizations,
          );
          if (err == null && node.isRepeatingGrid) {
            err = _validateRepeatingGridRows(
              node,
              notifier.value.value,
              data,
              localizations,
            );
          }
          notifier.value = notifier.value.copyWith(
            isTouched: true,
            errorText: err,
            clearError: err == null,
          );
          if (err != null) {
            errors[node.key] = err;
            firstInvalidKey ??= node.key;
          }
        }

        if (!node.isRepeatingGrid) {
          if (node.components.isNotEmpty) {
            walk(node.components, parentVisible: true);
          }
          for (final col in node.columns) {
            walk(col.components, parentVisible: true);
          }
          for (final row in node.tableRows) {
            for (final cell in row) {
              walk(cell, parentVisible: true);
            }
          }
        }
      }
    }

    walk(nodes, parentVisible: true);
    return FormioValidationResult(
      isValid: errors.isEmpty,
      isEmpty: !_mapHasMeaningfulData(data),
      fieldErrors: Map<String, String>.unmodifiable(errors),
      firstInvalidKey: firstInvalidKey,
    );
  }

  String? _validateRepeatingGridRows(
    FormioComponentSchema grid,
    Object? rawRows,
    Map<String, Object?> rootData,
    FormioLocalizations localizations,
  ) {
    if (rawRows is! List) return null;
    for (final item in rawRows) {
      if (item is! Map) continue;
      final rowMap = item.map(
        (k, v) => MapEntry<String, Object?>(k.toString(), v),
      );
      for (final child in grid.components) {
        if (!child.input) continue;
        final err = _safeValidate(
          component: child,
          value: rowMap[child.key],
          data: <String, Object?>{...rootData, ...rowMap},
          localizations: localizations,
        );
        if (err != null) return err;
      }
    }
    return null;
  }

  void _hydrateSchema(Map<String, Object?> seedData) {
    _componentsByKey.clear();
    _allNodes.clear();
    _reactiveNodes.clear();
    _parentKeyOf.clear();

    void indexNodes(
      List<FormioComponentSchema> nodes, {
      required String? parentKey,
      required bool cascadeVisibility,
    }) {
      for (final node in nodes) {
        _allNodes.add(node);
        if (node.key.isNotEmpty) {
          _componentsByKey[node.key] = node;
          if (parentKey != null && parentKey != node.key) {
            _parentKeyOf[node.key] = parentKey;
          }
        }
        final hasCondition = node.conditional.hasCondition;
        if (node.key.isNotEmpty &&
            (hasCondition ||
                node.calculateValue != null ||
                cascadeVisibility)) {
          _reactiveNodes.add(node);
        }
        final initialValue = seedData.containsKey(node.key)
            ? _normalizeSeedValue(node, seedData[node.key])
            : _defaultValueFor(node);

        final existing = _fieldNotifiers[node.key];
        final freshState = FormioFieldState(
          value: initialValue,
          isVisible: !node.hidden,
          isDisabled: readOnly || node.disabled,
          remoteOptions: existing?.value.remoteOptions,
        );
        if (existing != null) {
          existing.value = freshState;
        } else if (node.key.isNotEmpty) {
          _fieldNotifiers[node.key] = ValueNotifier<FormioFieldState>(
            freshState,
          );
        }

        if (node.type == 'select' &&
            node.dataSrc == 'url' &&
            node.dataUrl != null &&
            networkAdapter != null) {
          unawaited(_fetchRemoteOptions(node));
        }

        if (!node.isRepeatingGrid) {
          final childParent = node.key.isNotEmpty ? node.key : parentKey;
          final childCascade = cascadeVisibility || hasCondition || node.hidden;
          void visit(List<FormioComponentSchema> children) => indexNodes(
            children,
            parentKey: childParent,
            cascadeVisibility: childCascade,
          );
          if (node.components.isNotEmpty) visit(node.components);
          for (final col in node.columns) {
            visit(col.components);
          }
          for (final row in node.tableRows) {
            for (final cell in row) {
              visit(cell);
            }
          }
        }
      }
    }

    indexNodes(_schema.components, parentKey: null, cascadeVisibility: false);

    for (final extraEntry in seedData.entries) {
      if (!_fieldNotifiers.containsKey(extraEntry.key)) {
        _fieldNotifiers[extraEntry.key] = ValueNotifier<FormioFieldState>(
          FormioFieldState(value: extraEntry.value),
        );
      }
    }

    _recomputeConditionalsAndCalculations();
  }

  Object? _normalizeSeedValue(FormioComponentSchema node, Object? raw) {
    if (raw is Map &&
        raw.containsKey('Year') &&
        raw.containsKey('Month') &&
        raw.containsKey('Day')) {
      final y = int.tryParse(raw['Year']?.toString() ?? '') ?? 0;
      final m = int.tryParse(raw['Month']?.toString() ?? '') ?? 0;
      final d = int.tryParse(raw['Day']?.toString() ?? '') ?? 0;
      if (y <= 1 || m < 1 || d < 1) return null;
      return DateTime.utc(y, m, d).toIso8601String();
    }
    if (node.isRepeatingGrid && raw is List) {
      return raw
          .whereType<Map<Object?, Object?>>()
          .map(
            (m) => m.map((k, v) => MapEntry<String, Object?>(k.toString(), v)),
          )
          .toList();
    }
    return raw;
  }

  Object? _defaultValueFor(FormioComponentSchema node) {
    if (node.defaultValue != null) {
      return node.defaultValue;
    }
    return switch (node.type) {
      'checkbox' || 'switch' => false,
      'selectboxes' => <String, bool>{
        for (final opt in node.options) opt.value.toString(): false,
      },
      'survey' => <String, String>{},
      'datagrid' => <Map<String, Object?>>[
        <String, Object?>{
          for (final child in node.components)
            if (child.input) child.key: _defaultValueFor(child),
        },
      ],
      'editgrid' => <Map<String, Object?>>[],
      'tags' => node.multiple ? <String>[] : '',
      _ => node.multiple ? <Object?>[] : null,
    };
  }

  void _recomputeConditionalsAndCalculations() {
    if (_reactiveNodes.isEmpty) return;
    const maxPasses = 4;
    for (var pass = 0; pass < maxPasses; pass++) {
      var anyMutated = false;
      final snapshot = toSubmissionMap();
      Map<String, Object?>? calcData;

      for (final node in _reactiveNodes) {
        final notifier = _fieldNotifiers[node.key];
        if (notifier == null) continue;
        final current = notifier.value;

        final parentKey = _parentKeyOf[node.key];
        final parentVisible =
            parentKey == null ||
            (_fieldNotifiers[parentKey]?.value.isVisible ?? true);
        final nextVisible =
            parentVisible &&
            !node.hidden &&
            _safeVisibility(node.conditional, snapshot);
        var nextValue = current.value;

        if (nextVisible && node.calculateValue != null) {
          calcData ??= _numericTypedData(snapshot);
          final computed = _safeCalculation(node.calculateValue!, calcData);
          if (computed != null) {
            nextValue = _quantizeCalculatedValue(node, computed);
          }
        }

        final updated = current.copyWith(
          isVisible: nextVisible,
          value: nextValue,
          setValueNull: nextValue == null && current.value != null,
        );
        if (updated != current) {
          notifier.value = updated;
          anyMutated = true;
        }
      }

      if (!anyMutated) break;
    }
  }

  /// Evaluates visibility defensively: a malformed remote rule must never crash
  /// the host app, so failures fall back to showing the component.
  bool _safeVisibility(FormioConditionalRule rule, Map<String, Object?> data) {
    try {
      return _evaluateVisibility(rule, data);
    } on Object catch (error) {
      _debugReport('conditional', error);
      return true;
    }
  }

  Object? _safeCalculation(Object calcRule, Map<String, Object?> data) {
    try {
      return _evaluateCalculation(calcRule, data);
    } on Object catch (error) {
      _debugReport('calculateValue', error);
      return null;
    }
  }

  String? _safeValidate({
    required FormioComponentSchema component,
    required Object? value,
    required Map<String, Object?> data,
    required FormioLocalizations localizations,
  }) {
    try {
      return validator.validate(
        component: component,
        value: value,
        data: data,
        localizations: localizations,
      );
    } on Object catch (error) {
      _debugReport('validate', error);
      return null;
    }
  }

  static void _debugReport(String phase, Object error) {
    assert(() {
      debugPrint('formio_flutter: $phase evaluation failed: $error');
      return true;
    }());
  }

  bool _evaluateVisibility(
    FormioConditionalRule rule,
    Map<String, Object?> data,
  ) {
    if (!rule.hasCondition) return true;
    if (rule.jsonLogic != null) {
      if (rule.jsonLogic is String) {
        final rawExpr = (rule.jsonLogic! as String).trim();
        if (rawExpr.isEmpty) return true;
        final res = validator.expressionEvaluator.evaluateAssignment(
          rawExpr,
          <String, Object?>{'data': data, 'row': data, 'show': true},
          targetVariable: 'show',
        );
        return JsonLogicEvaluator.isTruthy(res);
      }
      final res = validator.jsonLogic.evaluate(
        rule.jsonLogic,
        <String, Object?>{'data': data, ...data},
      );
      return JsonLogicEvaluator.isTruthy(res);
    }

    if (rule.whenField != null && rule.show != null) {
      final actual = JsonLogicEvaluator.lookupPath(data, rule.whenField!);
      final expected = rule.equalsValue?.toString() ?? '';
      final actualStr = actual?.toString() ?? '';
      final matched = actualStr == expected;
      return matched ? rule.show! : !rule.show!;
    }
    return true;
  }

  Object? _evaluateCalculation(Object calcRule, Map<String, Object?> data) {
    if (calcRule is Map) {
      return validator.jsonLogic.evaluate(calcRule, <String, Object?>{
        'data': data,
        ...data,
      });
    }
    if (calcRule is String && calcRule.trim().isNotEmpty) {
      return validator.expressionEvaluator.evaluateAssignment(
        calcRule,
        <String, Object?>{'data': data, 'row': data},
        targetVariable: 'value',
      );
    }
    return null;
  }

  /// Returns [data] with `number` and `currency` values (both at the root level
  /// and inside repeating `datagrid`/`editgrid` row maps) promoted to exact
  /// [FormioDecimal] instances so expressions such as
  /// `data.subtotal + data.vatAmount` or `data.items.reduce((s, r) => s + r.amount, 0)`
  /// add numerically instead of concatenating string-encoded monetary values.
  Map<String, Object?> _numericTypedData(Map<String, Object?> data) {
    final typed = Map<String, Object?>.of(data);
    for (final entry in data.entries) {
      final comp = _componentsByKey[entry.key];
      final type = comp?.type;
      if (type == 'number' || type == 'currency') {
        final decimal = FormioDecimal.tryParse(entry.value);
        if (decimal != null) {
          typed[entry.key] = decimal;
        }
      } else if ((comp?.isRepeatingGrid ?? false) && entry.value is List) {
        final childTypes = <String, String>{
          for (final child in comp!.components)
            if (child.key.isNotEmpty) child.key: child.type,
        };
        final rawRows = entry.value! as List<Object?>;
        typed[entry.key] = rawRows
            .map((item) {
              if (item is! Map) return item;
              final rowCopy = <String, Object?>{};
              for (final cell in item.entries) {
                final k = cell.key.toString();
                final ct = childTypes[k];
                if (ct == 'number' || ct == 'currency') {
                  rowCopy[k] = FormioDecimal.tryParse(cell.value) ?? cell.value;
                } else {
                  rowCopy[k] = cell.value;
                }
              }
              return rowCopy;
            })
            .toList(growable: false);
      }
    }
    return typed;
  }

  /// Quantizes calculated monetary and fixed-precision numeric results so the
  /// stored submission value matches the displayed value exactly (for example
  /// VAT `562.725` becomes `562.73` under the ZATCA `SAR` preset).
  Object _quantizeCalculatedValue(FormioComponentSchema node, Object computed) {
    final isCurrency = node.type == 'currency';
    final isFixedNumber = node.type == 'number' && node.decimalLimit != null;
    if (!isCurrency && !isFixedNumber) return computed;
    final decimal = FormioDecimal.tryParse(computed);
    if (decimal == null) return computed;
    if (isCurrency) {
      final preset = FormioCurrencyPreset.fromCode(
        node.currencyCode,
        overrideDecimalDigits: node.decimalLimit,
      );
      return decimal.format(
        decimalDigits: preset.decimalDigits,
        roundingMode: preset.roundingMode,
      );
    }
    final digits = node.decimalLimit!;
    if (digits == 0) return decimal.round(decimalDigits: 0).toJsonValue();
    return decimal.format(decimalDigits: digits);
  }

  Future<void> _fetchRemoteOptions(FormioComponentSchema node) async {
    final adapter = networkAdapter;
    final url = node.dataUrl;
    if (adapter == null || url == null || _disposed) return;

    final notifier = _fieldNotifiers[node.key];
    if (notifier == null) return;
    final requestId = (_remoteRequestIds[node.key] ?? 0) + 1;
    _remoteRequestIds[node.key] = requestId;
    bool isStale() => _disposed || _remoteRequestIds[node.key] != requestId;
    notifier.value = notifier.value.copyWith(isLoadingOptions: true);

    try {
      final payload = await adapter.fetchJson(
        url: url,
        component: node,
        headers: networkHeaders,
      );
      if (isStale()) return;

      Object? rawArray = payload;
      if (node.selectValuesPath != null && payload is Map) {
        rawArray = JsonLogicEvaluator.lookupPath(
          payload,
          node.selectValuesPath!,
        );
      } else if (payload is Map && payload['value'] is List) {
        rawArray = payload['value'];
      } else if (payload is Map && payload['data'] is List) {
        rawArray = payload['data'];
      }

      final options = <FormioSelectOption>[];
      if (rawArray is List) {
        for (final item in rawArray) {
          if (item is Map) {
            final map = item.map(
              (k, v) => MapEntry<String, Object?>(k.toString(), v),
            );
            final label = node.itemTemplate != null
                ? FormioExpressionEvaluator.interpolateTemplate(
                    node.itemTemplate!,
                    <String, Object?>{'item': map},
                  )
                : null;
            final parsed = FormioSelectOption.fromJson(
              map,
              valueProperty: node.valueProperty,
              labelProperty: node.labelProperty,
            );
            options.add(
              (label != null && label.isNotEmpty)
                  ? FormioSelectOption(
                      value: parsed.value,
                      label: label,
                      disabled: parsed.disabled,
                      raw: map,
                    )
                  : parsed,
            );
          }
        }
      }
      notifier.value = notifier.value.copyWith(
        isLoadingOptions: false,
        remoteOptions: List<FormioSelectOption>.unmodifiable(options),
      );
    } catch (_) {
      if (!isStale()) {
        notifier.value = notifier.value.copyWith(isLoadingOptions: false);
      }
    }
  }

  void _emitDataMutation() {
    final changed = onChanged;
    if (changed != null) {
      changed(toSubmissionMap());
    }
    if (onDraftChanged != null) {
      _draftTimer?.cancel();
      _draftTimer = Timer(draftDebounceDuration, () {
        if (!_disposed) {
          onDraftChanged?.call(toSubmissionMap());
        }
      });
    }
  }

  static bool _mapHasMeaningfulData(Object? raw) {
    if (raw == null) return false;
    if (raw is bool) return raw;
    if (raw is String) return raw.trim().isNotEmpty;
    if (raw is num) return true;
    if (raw is List) {
      return raw.any(_mapHasMeaningfulData);
    }
    if (raw is Map) {
      for (final entry in raw.entries) {
        final k = entry.key.toString();
        if (k == 'submit' || k == 'metadata') continue;
        if (_mapHasMeaningfulData(entry.value)) return true;
      }
      return false;
    }
    return true;
  }

  @override
  void dispose() {
    _disposed = true;
    _draftTimer?.cancel();
    _draftTimer = null;
    for (final notifier in _fieldNotifiers.values) {
      notifier.dispose();
    }
    _fieldNotifiers.clear();
    for (final node in _focusNodes.values) {
      node.dispose();
    }
    _focusNodes.clear();
    _anchorKeys.clear();
    _wizardStepNotifier.dispose();
    unawaited(_customEventController.close());
    super.dispose();
  }
}
