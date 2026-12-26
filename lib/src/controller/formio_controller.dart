import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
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

/// Internal `ValueNotifier` exposing whether external listeners remain attached
/// so dead non-schema keys can be reclaimed safely during `updateSchema`/`reset`.
final class _FieldValueNotifier extends ValueNotifier<FormioFieldState> {
  _FieldValueNotifier(super._value);

  bool get hasActiveListeners => hasListeners;
}

/// Per-node runtime slot decoupling widget-tree node identity (`GlobalKey`,
/// `FocusNode`, parent visibility cascade, per-node `disabled`/`errorText`, and
/// remote select request lifecycle) from shared `submission.data[key]` binding.
final class _NodeSlot {
  _NodeSlot({
    required this.structuralId,
    required this.node,
    required this.parent,
    required this.notifier,
    required this.isReactive,
    this.isGridColumnTemplate = false,
    this.remoteDependencyKeys = const <String>{},
  });

  final String structuralId;
  FormioComponentSchema node;
  _NodeSlot? parent;
  final _FieldValueNotifier notifier;
  final bool isReactive;
  final bool isGridColumnTemplate;
  final Set<String> remoteDependencyKeys;
  FocusNode? focusNode;
  GlobalKey? anchorKey;
  int remoteRequestId = 0;
  String? lastResolvedRemoteUrl;
}

final class _ResolvedRemoteUrl {
  const _ResolvedRemoteUrl({
    required this.url,
    this.hasUnresolvedFilter = false,
  });

  final String? url;
  final bool hasUnresolvedFilter;
}

/// High-performance `O(1)` granular reactive state controller for a
/// [FormioSchema].
///
/// Separates **per-node widget identity** ([nodeListenable],
/// [anchorKeyForComponent], [focusNodeForComponent]) from **shared data-key
/// binding** ([fieldListenable], [setValue], [toSubmissionMap]), so enterprise
/// Form.io schemas that reuse the same `key` across multiple panels, summary
/// headers, conditional branches, or default layout containers (`panel`,
/// `columns`, `table`) render with zero `GlobalKey`, `FocusNode`, or visibility
/// collisions while keeping two-way values synchronized in `O(1)`.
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

  final Map<String, _FieldValueNotifier> _fieldNotifiers =
      <String, _FieldValueNotifier>{};
  final Map<FormioComponentSchema, _NodeSlot> _slotByNode =
      Map<FormioComponentSchema, _NodeSlot>.identity();
  final Map<String, List<_NodeSlot>> _slotsByKey = <String, List<_NodeSlot>>{};
  final Map<String, FormioComponentSchema> _componentsByKey =
      <String, FormioComponentSchema>{};
  final List<_NodeSlot> _reactiveSlots = <_NodeSlot>[];
  final List<_NodeSlot> _dependentRemoteSlots = <_NodeSlot>[];
  final Map<String, FocusNode> _fallbackFocusNodes = <String, FocusNode>{};
  final Map<String, GlobalKey> _fallbackAnchorKeys = <String, GlobalKey>{};

  final Set<_FieldValueNotifier> _pendingNotifiersToDispose =
      <_FieldValueNotifier>{};
  final Set<FocusNode> _pendingFocusNodesToDispose = <FocusNode>{};
  bool _retirementScheduled = false;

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

  /// Returns the granular per-node [ValueListenable] for a specific
  /// [component] instance in the schema tree.
  ///
  /// When [component]'s `key` is unique in the schema, this returns the exact
  /// same underlying notifier as [fieldListenable] with zero extra allocation.
  /// When multiple components share the same `key`, each node receives isolated
  /// visibility, disabled, remote-options, and validation state while sharing
  /// synchronized submission values.
  ValueListenable<FormioFieldState> nodeListenable(
    FormioComponentSchema component,
  ) {
    return _ensureSlotForComponent(component).notifier;
  }

  /// Reads the current per-node [FormioFieldState] snapshot of [component].
  FormioFieldState nodeStateOf(FormioComponentSchema component) =>
      _slotByNode[component]?.notifier.value ?? stateOf(component.key);

  /// Returns the granular [ValueListenable] for data key [key].
  ValueListenable<FormioFieldState> fieldListenable(String key) {
    return _fieldNotifiers.putIfAbsent(
      key,
      () => _FieldValueNotifier(const FormioFieldState()),
    );
  }

  /// Reads the current [FormioFieldState] snapshot of data key [key].
  FormioFieldState stateOf(String key) =>
      _fieldNotifiers[key]?.value ?? const FormioFieldState();

  /// Reads the current raw value of data key [key].
  Object? getValue(String key) => stateOf(key).value;

  /// Returns a lazily allocated, per-node managed [FocusNode] for [component],
  /// disposed automatically by this controller.
  FocusNode focusNodeForComponent(FormioComponentSchema component) {
    final slot = _ensureSlotForComponent(component);
    return slot.focusNode ??= FocusNode(
      debugLabel: 'formio_focus_${component.key}_${slot.structuralId}',
    );
  }

  /// Returns a managed [FocusNode] for the primary visible component matching
  /// [key], disposed automatically with this controller.
  FocusNode focusNodeFor(String key) {
    final slot = _primarySlotForKey(key);
    if (slot != null) {
      return focusNodeForComponent(slot.node);
    }
    return _fallbackFocusNodes.putIfAbsent(
      key,
      () => FocusNode(debugLabel: 'formio_$key'),
    );
  }

  /// Returns a lazily allocated, per-node stable [GlobalKey] used to scroll
  /// [component] into view without colliding across duplicate schema keys.
  GlobalKey anchorKeyForComponent(FormioComponentSchema component) {
    final slot = _ensureSlotForComponent(component);
    return slot.anchorKey ??= GlobalKey(
      debugLabel: 'formio_anchor_${component.key}_${slot.structuralId}',
    );
  }

  /// Returns a stable [GlobalKey] for the primary visible component matching
  /// [key].
  GlobalKey anchorKeyFor(String key) {
    final slot = _primarySlotForKey(key);
    if (slot != null) {
      return anchorKeyForComponent(slot.node);
    }
    return _fallbackAnchorKeys.putIfAbsent(
      key,
      () => GlobalKey(debugLabel: 'formio_anchor_$key'),
    );
  }

  _NodeSlot _ensureSlotForComponent(FormioComponentSchema component) {
    final existing = _slotByNode[component];
    if (existing != null) return existing;
    final seedState = component.key.isNotEmpty
        ? stateOf(component.key).copyWith(
            isVisible: !component.hidden,
            isDisabled: readOnly || component.disabled,
          )
        : FormioFieldState(
            isVisible: !component.hidden,
            isDisabled: readOnly || component.disabled,
          );
    final synthetic = _NodeSlot(
      structuralId: 'synthetic_${identityHashCode(component)}',
      node: component,
      parent: null,
      notifier: _FieldValueNotifier(seedState),
      isReactive: false,
    );
    _slotByNode[component] = synthetic;
    return synthetic;
  }

  _NodeSlot? _primarySlotForKey(String key) {
    final slots = _slotsByKey[key];
    if (slots == null || slots.isEmpty) return null;
    if (slots.length == 1) return slots.first;

    for (final slot in slots) {
      final state = slot.notifier.value;
      if (slot.node.input && state.isVisible && state.errorText != null) {
        return slot;
      }
    }
    for (final slot in slots) {
      if (slot.node.input &&
          slot.notifier.value.isVisible &&
          slot.anchorKey?.currentContext != null) {
        return slot;
      }
    }
    for (final slot in slots) {
      if (slot.node.input && slot.notifier.value.isVisible) {
        return slot;
      }
    }
    for (final slot in slots) {
      if (slot.node.input) {
        return slot;
      }
    }
    return slots.first;
  }

  /// Updates component [key] with [newValue], synchronizes any sibling nodes
  /// sharing [key], recalculates dependent conditionals and calculated fields,
  /// and triggers live validation if touched.
  void setValue(String key, Object? newValue, {bool markTouched = true}) {
    if (_disposed || readOnly) return;
    final slots = _slotsByKey[key];
    final keyNotifier = _fieldNotifiers.putIfAbsent(
      key,
      () => _FieldValueNotifier(const FormioFieldState()),
    );

    var anyChanged = false;
    var hadExistingError = keyNotifier.value.errorText != null;

    if (slots != null && slots.isNotEmpty) {
      for (final slot in slots) {
        final current = slot.notifier.value;
        if (current.errorText != null) {
          hadExistingError = true;
        }
        final next = current.copyWith(
          value: newValue,
          setValueNull: newValue == null,
          isTouched: markTouched ? true : current.isTouched,
          isDirty: true,
        );
        if (next != current) {
          slot.notifier.value = next;
          anyChanged = true;
        }
      }
      if (slots.length > 1) {
        _syncKeyAggregateState(key);
      }
    } else {
      final current = keyNotifier.value;
      final next = current.copyWith(
        value: newValue,
        setValueNull: newValue == null,
        isTouched: markTouched ? true : current.isTouched,
        isDirty: true,
      );
      if (next != current) {
        keyNotifier.value = next;
        anyChanged = true;
      }
    }

    if (!anyChanged) return;

    _recomputeConditionalsAndCalculations();
    _refreshDependentRemoteSelects(<String>{key});

    if (autoValidateOnChange &&
        (markTouched || hadExistingError) &&
        slots != null &&
        slots.isNotEmpty) {
      Map<String, Object?>? submissionSnapshot;
      for (final slot in slots) {
        if (!slot.node.input) continue;
        final slotState = slot.notifier.value;
        if (!slotState.isVisible) {
          if (slotState.errorText != null) {
            slot.notifier.value = slotState.copyWith(clearError: true);
          }
          continue;
        }
        if (!markTouched && slotState.errorText == null) continue;

        final needsData =
            slot.node.validation.jsonLogic != null ||
            slot.node.validation.customExpression != null;
        if (needsData) {
          submissionSnapshot ??= toSubmissionMap();
        }
        final err = _safeValidate(
          component: slot.node,
          value: slotState.value,
          data: needsData ? submissionSnapshot! : const <String, Object?>{},
          localizations: _activeLocalizations,
          isDisabledOverride: slotState.isDisabled,
          isHiddenOverride: !slotState.isVisible,
          isRequiredOverride: slotState.isRequired,
        );
        slot.notifier.value = slotState.copyWith(
          errorText: err,
          clearError: err == null,
        );
      }
      if (slots.length > 1) {
        _syncKeyAggregateState(key);
      }
    }

    _emitDataMutation();
  }

  /// Merges [patch] values into the form state in a single batch pass.
  void patchData(Map<String, Object?> patch) {
    if (_disposed || patch.isEmpty) return;
    for (final entry in patch.entries) {
      final slots = _slotsByKey[entry.key];
      if (slots != null && slots.isNotEmpty) {
        for (final slot in slots) {
          slot.notifier.value = slot.notifier.value.copyWith(
            value: entry.value,
            setValueNull: entry.value == null,
            isDirty: true,
          );
        }
        if (slots.length > 1) {
          _syncKeyAggregateState(entry.key);
        }
      } else {
        final notifier = _fieldNotifiers.putIfAbsent(
          entry.key,
          () => _FieldValueNotifier(const FormioFieldState()),
        );
        notifier.value = notifier.value.copyWith(
          value: entry.value,
          setValueNull: entry.value == null,
          isDirty: true,
        );
      }
    }
    _recomputeConditionalsAndCalculations();
    _refreshDependentRemoteSelects(patch.keys.toSet());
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
  /// unless [includeHidden] is `true`. When multiple input nodes share the same
  /// `key`, the value is preserved as long as at least one bound input node is
  /// visible or specifies `clearOnHide: false`.
  Map<String, Object?> toSubmissionMap({bool includeHidden = false}) {
    final output = <String, Object?>{};
    for (final entry in _fieldNotifiers.entries) {
      final slots = _slotsByKey[entry.key];
      if (slots != null && slots.isNotEmpty) {
        var hasInputNode = false;
        var anyInputVisible = false;
        var anyInputPreservesOnHide = false;
        for (final slot in slots) {
          if (!slot.node.input) continue;
          hasInputNode = true;
          if (slot.notifier.value.isVisible) {
            anyInputVisible = true;
          }
          if (!slot.node.clearOnHide) {
            anyInputPreservesOnHide = true;
          }
        }
        if (!hasInputNode) continue;
        if (!includeHidden && !anyInputVisible && !anyInputPreservesOnHide) {
          continue;
        }
      }
      final val = entry.value.value.value;
      if (val != null) {
        output[entry.key] = val;
      }
    }
    return output;
  }

  /// Whether the current submission contains at least one meaningful user value.
  bool get hasMeaningfulData => _mapHasMeaningfulData(toSubmissionMap());

  /// Validates all currently visible components across the entire form.
  ///
  /// When [autoScrollToFirstError] is `true`, smoothly scrolls the viewport to
  /// reveal the first invalid field instance.
  FormioValidationResult validateAll({
    FormioLocalizations? localizations,
    bool autoScrollToFirstError = true,
  }) {
    final loc = localizations ?? _activeLocalizations;
    final result = _validateNodes(_schema.components, loc);
    if (!result.isValid && autoScrollToFirstError) {
      if (result.firstInvalidComponent != null) {
        unawaited(scrollToComponent(result.firstInvalidComponent!));
      } else if (result.firstInvalidKey != null) {
        unawaited(scrollToField(result.firstInvalidKey!));
      }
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
      if (autoScrollToFirstError) {
        if (stepResult.firstInvalidComponent != null) {
          unawaited(scrollToComponent(stepResult.firstInvalidComponent!));
        } else if (stepResult.firstInvalidKey != null) {
          unawaited(scrollToField(stepResult.firstInvalidKey!));
        }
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
    } else if (currentValid.firstInvalidComponent != null) {
      unawaited(scrollToComponent(currentValid.firstInvalidComponent!));
    } else if (currentValid.firstInvalidKey != null) {
      unawaited(scrollToField(currentValid.firstInvalidKey!));
    }
  }

  /// Smoothly scrolls the enclosing [Scrollable] to reveal the specific
  /// [component] node above the soft keyboard and requests input focus if
  /// applicable.
  Future<void> scrollToComponent(FormioComponentSchema component) {
    final compDelegate = revealComponentDelegate;
    if (compDelegate != null) return compDelegate(component);
    final keyDelegate = revealFieldDelegate;
    if (keyDelegate != null && component.key.isNotEmpty) {
      return keyDelegate(component.key);
    }
    return ensureComponentVisible(component);
  }

  /// Smoothly scrolls the enclosing [Scrollable] to reveal the primary visible
  /// component matching [key] above the soft keyboard and requests input focus.
  ///
  /// When a mounted `FormioForm` is attached it supplies
  /// [revealComponentDelegate] and [revealFieldDelegate], handling lazily built
  /// lists and wizard step transitions automatically.
  Future<void> scrollToField(String key) {
    final slot = _primarySlotForKey(key);
    final compDelegate = revealComponentDelegate;
    if (compDelegate != null && slot != null) {
      return compDelegate(slot.node);
    }
    final keyDelegate = revealFieldDelegate;
    if (keyDelegate != null) return keyDelegate(key);
    return ensureFieldVisible(key);
  }

  /// Optional per-node reveal strategy assigned automatically by `FormioForm`
  /// while mounted. Applications normally never set this themselves.
  Future<void> Function(FormioComponentSchema component)?
  revealComponentDelegate;

  /// Optional key-based reveal strategy assigned automatically by `FormioForm`
  /// while mounted. Applications normally never set this themselves.
  Future<void> Function(String key)? revealFieldDelegate;

  /// Scrolls an already-mounted [component] node into view and focuses it.
  Future<void> ensureComponentVisible(FormioComponentSchema component) async {
    if (_disposed) return;
    final slot = _slotByNode[component];
    final anchorContext = slot?.anchorKey?.currentContext;
    if (anchorContext != null && anchorContext.mounted) {
      await Scrollable.ensureVisible(
        anchorContext,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
        alignment: 0.18,
      );
    }
    final focusNode = slot?.focusNode;
    if (focusNode != null && focusNode.canRequestFocus) {
      focusNode.requestFocus();
    }
  }

  /// Scrolls an already-mounted primary component matching [key] into view and
  /// focuses it.
  Future<void> ensureFieldVisible(String key) async {
    if (_disposed) return;
    final slot = _primarySlotForKey(key);
    if (slot != null) {
      return ensureComponentVisible(slot.node);
    }
    final anchorContext = _fallbackAnchorKeys[key]?.currentContext;
    if (anchorContext != null && anchorContext.mounted) {
      await Scrollable.ensureVisible(
        anchorContext,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
        alignment: 0.18,
      );
    }
    final focusNode = _fallbackFocusNodes[key];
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
    final multiSlotKeysToSync = <String>{};
    String? firstInvalidKey;
    FormioComponentSchema? firstInvalidComponent;

    void walk(
      List<FormioComponentSchema> items, {
      required bool parentVisible,
    }) {
      for (final node in items) {
        final slot = _slotByNode[node];
        final isSlotVisible =
            slot?.notifier.value.isVisible ??
            (_fieldNotifiers[node.key]?.value.isVisible ?? true);
        final nodeVisible =
            parentVisible && !node.isPermanentlyHidden && isSlotVisible;

        if (!nodeVisible) {
          if (slot != null && slot.notifier.value.errorText != null) {
            slot.notifier.value = slot.notifier.value.copyWith(
              clearError: true,
            );
            if ((_slotsByKey[node.key]?.length ?? 0) > 1) {
              multiSlotKeysToSync.add(node.key);
            }
          }
          continue;
        }

        if (node.input && node.key.isNotEmpty) {
          final targetNotifier =
              slot?.notifier ??
              _fieldNotifiers.putIfAbsent(
                node.key,
                () => _FieldValueNotifier(const FormioFieldState()),
              );
          final currentValue = targetNotifier.value.value;

          final slotState = targetNotifier.value;
          var err = _safeValidate(
            component: node,
            value: currentValue,
            data: data,
            localizations: localizations,
            isDisabledOverride: slotState.isDisabled,
            isHiddenOverride: !nodeVisible,
            isRequiredOverride: slotState.isRequired,
          );
          if (err == null && node.isRepeatingGrid) {
            err = _validateRepeatingGridRows(
              node,
              currentValue,
              data,
              localizations,
            );
          }
          targetNotifier.value = targetNotifier.value.copyWith(
            isTouched: true,
            errorText: err,
            clearError: err == null,
          );
          if ((_slotsByKey[node.key]?.length ?? 0) > 1) {
            multiSlotKeysToSync.add(node.key);
          }
          if (err != null) {
            errors.putIfAbsent(node.key, () => err!);
            if (firstInvalidComponent == null) {
              firstInvalidComponent = node;
              firstInvalidKey = node.key;
            }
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
    for (final key in multiSlotKeysToSync) {
      _syncKeyAggregateState(key);
    }

    return FormioValidationResult(
      isValid: errors.isEmpty,
      isEmpty: !_mapHasMeaningfulData(data),
      fieldErrors: Map<String, String>.unmodifiable(errors),
      firstInvalidKey: firstInvalidKey,
      firstInvalidComponent: firstInvalidComponent,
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
    final previousSlotsByStructuralId = <String, _NodeSlot>{
      for (final slot in _slotByNode.values) slot.structuralId: slot,
    };
    final previousAllSlots = _slotByNode.values.toList(growable: false);

    _slotByNode.clear();
    _slotsByKey.clear();
    _componentsByKey.clear();
    _reactiveSlots.clear();
    _dependentRemoteSlots.clear();

    final keyCounts = <String, int>{};
    final firstNodeWithDefaultByKey = <String, FormioComponentSchema>{};
    final primaryNodeByKey = <String, FormioComponentSchema>{};

    void scanSchema(List<FormioComponentSchema> nodes) {
      for (final node in nodes) {
        if (node.key.isNotEmpty) {
          keyCounts[node.key] = (keyCounts[node.key] ?? 0) + 1;
          final existingPrimary = primaryNodeByKey[node.key];
          if (existingPrimary == null ||
              (!existingPrimary.input && node.input)) {
            primaryNodeByKey[node.key] = node;
          }
          if (node.defaultValue != null &&
              (!firstNodeWithDefaultByKey.containsKey(node.key) ||
                  (!firstNodeWithDefaultByKey[node.key]!.input &&
                      node.input))) {
            firstNodeWithDefaultByKey[node.key] = node;
          }
        }
        if (!node.isRepeatingGrid) {
          if (node.components.isNotEmpty) scanSchema(node.components);
          for (final col in node.columns) {
            scanSchema(col.components);
          }
          for (final row in node.tableRows) {
            for (final cell in row) {
              scanSchema(cell);
            }
          }
        }
      }
    }

    scanSchema(_schema.components);

    final initialValuesByKey = <String, Object?>{};
    for (final entry in primaryNodeByKey.entries) {
      final key = entry.key;
      final primaryNode = entry.value;
      if (seedData.containsKey(key)) {
        initialValuesByKey[key] = _normalizeSeedValue(
          primaryNode,
          seedData[key],
        );
      } else {
        final defaultBearer = firstNodeWithDefaultByKey[key] ?? primaryNode;
        initialValuesByKey[key] = _defaultValueFor(
          defaultBearer,
          seedSnapshot: seedData,
        );
      }
      _componentsByKey[key] = primaryNode;
    }

    final retainedNotifiers = <_FieldValueNotifier>{};
    final retainedFocusNodes = <FocusNode>{};
    final candidateRemoteSlots = <_NodeSlot>[];
    final gridInitialPresence = <FormioComponentSchema, bool>{};

    void indexGridRemoteColumns(
      List<FormioComponentSchema> gridChildren, {
      required String pathPrefix,
      required _NodeSlot parentGridSlot,
      required Object? gridInitialRows,
    }) {
      for (var i = 0; i < gridChildren.length; i++) {
        final child = gridChildren[i];
        final childPath = '$pathPrefix/g$i';
        if (child.type == 'select' &&
            child.dataSrc == 'url' &&
            child.dataUrl != null) {
          final structuralId =
              '$childPath\u0000${child.type}\u0000${child.key}';
          final prevSlot = previousSlotsByStructuralId.remove(structuralId);
          final freshState = FormioFieldState(
            isVisible: !child.hidden,
            isDisabled: readOnly || child.disabled,
            remoteOptions: prevSlot?.notifier.value.remoteOptions,
          );
          final slotNotifier =
              (prevSlot != null &&
                  !retainedNotifiers.contains(prevSlot.notifier))
              ? (prevSlot.notifier..value = freshState)
              : _FieldValueNotifier(freshState);
          retainedNotifiers.add(slotNotifier);

          final depKeys = _extractRemoteDependencyKeys(child);
          final colSlot = _NodeSlot(
            structuralId: structuralId,
            node: child,
            parent: parentGridSlot,
            notifier: slotNotifier,
            isReactive: false,
            isGridColumnTemplate: true,
            remoteDependencyKeys: depKeys,
          )..lastResolvedRemoteUrl = prevSlot?.lastResolvedRemoteUrl;

          _slotByNode[child] = colSlot;
          if (depKeys.isNotEmpty) {
            _dependentRemoteSlots.add(colSlot);
          }
          if (networkAdapter != null) {
            var hasInitialCell = false;
            if (gridInitialRows is List) {
              for (final r in gridInitialRows) {
                if (r is Map && _hasMeaningfulSelectSeed(r[child.key])) {
                  hasInitialCell = true;
                  break;
                }
              }
            }
            gridInitialPresence[child] = hasInitialCell;
            candidateRemoteSlots.add(colSlot);
          }
        }
        if (!child.isRepeatingGrid) {
          if (child.components.isNotEmpty) {
            indexGridRemoteColumns(
              child.components,
              pathPrefix: '$childPath/c',
              parentGridSlot: parentGridSlot,
              gridInitialRows: gridInitialRows,
            );
          }
          for (var c = 0; c < child.columns.length; c++) {
            indexGridRemoteColumns(
              child.columns[c].components,
              pathPrefix: '$childPath/col$c',
              parentGridSlot: parentGridSlot,
              gridInitialRows: gridInitialRows,
            );
          }
          for (var r = 0; r < child.tableRows.length; r++) {
            for (var c = 0; c < child.tableRows[r].length; c++) {
              indexGridRemoteColumns(
                child.tableRows[r][c],
                pathPrefix: '$childPath/t$r.$c',
                parentGridSlot: parentGridSlot,
                gridInitialRows: gridInitialRows,
              );
            }
          }
        }
      }
    }

    void indexNodes(
      List<FormioComponentSchema> nodes, {
      required String pathPrefix,
      required _NodeSlot? parentSlot,
      required bool cascadeVisibility,
    }) {
      for (var i = 0; i < nodes.length; i++) {
        final node = nodes[i];
        final nodePath = '$pathPrefix/$i';
        final structuralId = '$nodePath\u0000${node.type}\u0000${node.key}';
        final prevSlot = previousSlotsByStructuralId.remove(structuralId);

        final hasCondition = node.conditional.hasCondition;
        final hasLogic = node.logicRules.isNotEmpty;
        final isReactive =
            hasCondition ||
            hasLogic ||
            node.calculateValue != null ||
            cascadeVisibility;
        final isSharedKey = (keyCounts[node.key] ?? 0) > 1;
        final initialValue = node.key.isNotEmpty
            ? initialValuesByKey[node.key]
            : _defaultValueFor(node, seedSnapshot: seedData);

        final existingKeyNotifier = node.key.isNotEmpty
            ? _fieldNotifiers[node.key]
            : null;
        final preservedRemoteOptions =
            prevSlot?.notifier.value.remoteOptions ??
            (!isSharedKey ? existingKeyNotifier?.value.remoteOptions : null);

        final freshState = FormioFieldState(
          value: initialValue,
          isVisible: !node.hidden && node.type != 'hidden',
          isDisabled: readOnly || node.disabled,
          remoteOptions: preservedRemoteOptions,
        );

        _FieldValueNotifier slotNotifier;
        if (!isSharedKey && node.key.isNotEmpty) {
          slotNotifier = existingKeyNotifier ?? _FieldValueNotifier(freshState);
          slotNotifier.value = freshState;
          _fieldNotifiers[node.key] = slotNotifier;
          retainedNotifiers.add(slotNotifier);
        } else {
          if (node.key.isNotEmpty) {
            final aggNotifier =
                existingKeyNotifier ?? _FieldValueNotifier(freshState);
            _fieldNotifiers[node.key] = aggNotifier;
            retainedNotifiers.add(aggNotifier);
          }
          final canReusePrevNotifier =
              prevSlot != null &&
              (node.key.isEmpty ||
                  !identical(prevSlot.notifier, _fieldNotifiers[node.key])) &&
              !retainedNotifiers.contains(prevSlot.notifier);
          if (canReusePrevNotifier) {
            slotNotifier = prevSlot.notifier..value = freshState;
          } else {
            slotNotifier = _FieldValueNotifier(freshState);
          }
          retainedNotifiers.add(slotNotifier);
        }

        final depKeys =
            (node.type == 'select' &&
                node.dataSrc == 'url' &&
                node.dataUrl != null)
            ? _extractRemoteDependencyKeys(node)
            : const <String>{};

        final slot = _NodeSlot(
          structuralId: structuralId,
          node: node,
          parent: parentSlot,
          notifier: slotNotifier,
          isReactive: isReactive,
          remoteDependencyKeys: depKeys,
        );

        if (prevSlot != null) {
          if (prevSlot.focusNode != null &&
              !retainedFocusNodes.contains(prevSlot.focusNode)) {
            slot.focusNode = prevSlot.focusNode;
            retainedFocusNodes.add(prevSlot.focusNode!);
          }
          slot.anchorKey = prevSlot.anchorKey;
          slot.lastResolvedRemoteUrl = prevSlot.lastResolvedRemoteUrl;
        }

        _slotByNode[node] = slot;
        if (node.key.isNotEmpty) {
          (_slotsByKey[node.key] ??= <_NodeSlot>[]).add(slot);
        }
        if (isReactive) {
          _reactiveSlots.add(slot);
        }
        if (depKeys.isNotEmpty) {
          _dependentRemoteSlots.add(slot);
        }

        if (node.type == 'select' &&
            node.dataSrc == 'url' &&
            node.dataUrl != null &&
            networkAdapter != null) {
          candidateRemoteSlots.add(slot);
        }

        if (node.isRepeatingGrid) {
          indexGridRemoteColumns(
            node.components,
            pathPrefix: nodePath,
            parentGridSlot: slot,
            gridInitialRows: initialValue,
          );
        } else {
          final childCascade =
              cascadeVisibility || hasCondition || hasLogic || node.hidden;
          if (node.components.isNotEmpty) {
            indexNodes(
              node.components,
              pathPrefix: '$nodePath/c',
              parentSlot: slot,
              cascadeVisibility: childCascade,
            );
          }
          for (var colIdx = 0; colIdx < node.columns.length; colIdx++) {
            indexNodes(
              node.columns[colIdx].components,
              pathPrefix: '$nodePath/col$colIdx',
              parentSlot: slot,
              cascadeVisibility: childCascade,
            );
          }
          for (var rIdx = 0; rIdx < node.tableRows.length; rIdx++) {
            final row = node.tableRows[rIdx];
            for (var cIdx = 0; cIdx < row.length; cIdx++) {
              indexNodes(
                row[cIdx],
                pathPrefix: '$nodePath/t$rIdx.$cIdx',
                parentSlot: slot,
                cascadeVisibility: childCascade,
              );
            }
          }
        }
      }
    }

    indexNodes(
      _schema.components,
      pathPrefix: 'r',
      parentSlot: null,
      cascadeVisibility: false,
    );

    for (final extraEntry in seedData.entries) {
      if (!primaryNodeByKey.containsKey(extraEntry.key)) {
        final existing = _fieldNotifiers[extraEntry.key];
        final extraState = FormioFieldState(value: extraEntry.value);
        if (existing != null) {
          existing.value = extraState;
          retainedNotifiers.add(existing);
        } else {
          final created = _FieldValueNotifier(extraState);
          _fieldNotifiers[extraEntry.key] = created;
          retainedNotifiers.add(created);
        }
      }
    }

    final staleKeys = <String>[];
    _fieldNotifiers.forEach((key, notifier) {
      if (!retainedNotifiers.contains(notifier)) {
        if (notifier.hasActiveListeners) {
          notifier.value = const FormioFieldState(isVisible: false);
          retainedNotifiers.add(notifier);
        } else {
          staleKeys.add(key);
        }
      }
    });
    for (final staleKey in staleKeys) {
      final removed = _fieldNotifiers.remove(staleKey);
      if (removed != null) {
        _pendingNotifiersToDispose.add(removed);
      }
    }

    for (final oldSlot in previousAllSlots) {
      if (!retainedNotifiers.contains(oldSlot.notifier)) {
        _pendingNotifiersToDispose.add(oldSlot.notifier);
      }
      if (oldSlot.focusNode != null &&
          !retainedFocusNodes.contains(oldSlot.focusNode)) {
        _pendingFocusNodesToDispose.add(oldSlot.focusNode!);
      }
    }
    _scheduleRetiredResourceCleanup();

    for (final entry in _slotsByKey.entries) {
      if (entry.value.length > 1) {
        _syncKeyAggregateState(entry.key);
      }
    }

    _recomputeConditionalsAndCalculations();

    if (candidateRemoteSlots.isNotEmpty && networkAdapter != null) {
      final hydrationSnapshot = toSubmissionMap(includeHidden: true);
      final eagerGroups = <String, ({String url, List<_NodeSlot> slots})>{};

      for (final slot in candidateRemoteSlots) {
        final node = slot.node;
        final hasInitialValue = slot.isGridColumnTemplate
            ? (gridInitialPresence[node] ?? false)
            : _hasMeaningfulSelectSeed(slot.notifier.value.value);

        if ((node.lazyLoad || readOnly) && !hasInitialValue) {
          continue;
        }

        final resolved = _resolveEffectiveRemoteUrl(node, hydrationSnapshot);
        if (resolved.hasUnresolvedFilter || resolved.url == null) {
          slot.lastResolvedRemoteUrl = null;
          slot.notifier.value = slot.notifier.value.copyWith(
            isLoadingOptions: false,
            remoteOptions: const <FormioSelectOption>[],
          );
          continue;
        }

        if (slot.lastResolvedRemoteUrl == resolved.url &&
            slot.notifier.value.remoteOptions != null) {
          continue;
        }

        final sig =
            '${resolved.url!}\u0000${node.selectValuesPath ?? ''}\u0000'
            '${node.valueProperty}\u0000${node.labelProperty}\u0000'
            '${node.itemTemplate ?? ''}';
        final bucket = eagerGroups.putIfAbsent(
          sig,
          () => (url: resolved.url!, slots: <_NodeSlot>[]),
        );
        bucket.slots.add(slot);
      }

      for (final group in eagerGroups.values) {
        unawaited(
          _fetchRemoteOptionsForSlots(group.slots, resolvedUrl: group.url),
        );
      }
    }
  }

  void _scheduleRetiredResourceCleanup() {
    if (_disposed ||
        _retirementScheduled ||
        (_pendingNotifiersToDispose.isEmpty &&
            _pendingFocusNodesToDispose.isEmpty)) {
      return;
    }
    try {
      final scheduler = SchedulerBinding.instance;
      _retirementScheduled = true;
      scheduler.addPostFrameCallback((_) {
        _retirementScheduled = false;
        if (_disposed) return;
        _flushRetiredResources();
      });
      scheduler.ensureVisualUpdate();
    } on Object {
      _retirementScheduled = false;
      _flushRetiredResources();
    }
  }

  void _flushRetiredResources() {
    for (final notifier in _pendingNotifiersToDispose) {
      notifier.dispose();
    }
    _pendingNotifiersToDispose.clear();
    for (final focusNode in _pendingFocusNodesToDispose) {
      focusNode.dispose();
    }
    _pendingFocusNodesToDispose.clear();
  }

  void _syncKeyAggregateState(String key) {
    final slots = _slotsByKey[key];
    final aggNotifier = _fieldNotifiers[key];
    if (slots == null || slots.isEmpty || aggNotifier == null) return;
    if (slots.length == 1) {
      if (!identical(aggNotifier, slots.first.notifier)) {
        aggNotifier.value = slots.first.notifier.value;
      }
      return;
    }

    final inputSlots = slots.where((s) => s.node.input).toList(growable: false);
    final relevant = inputSlots.isNotEmpty ? inputSlots : slots;

    final sharedValue = relevant.first.notifier.value.value;
    var anyVisible = false;
    var allVisibleDisabled = true;
    var allSlotsDisabled = true;
    var anyTouched = false;
    var anyDirty = false;
    var anyLoadingOptions = false;
    bool? resolvedRequired;
    String? firstVisibleError;
    List<FormioSelectOption>? resolvedRemoteOptions;

    for (final slot in relevant) {
      final st = slot.notifier.value;
      if (!st.isDisabled) {
        allSlotsDisabled = false;
      }
      if (st.isTouched) anyTouched = true;
      if (st.isDirty) anyDirty = true;
      if (st.isVisible) {
        anyVisible = true;
        if (!st.isDisabled) {
          allVisibleDisabled = false;
        }
        resolvedRequired ??= st.isRequired;
        firstVisibleError ??= st.errorText;
        if (st.isLoadingOptions) anyLoadingOptions = true;
        resolvedRemoteOptions ??= st.remoteOptions;
      }
    }
    if (!anyVisible) {
      for (final slot in relevant) {
        final st = slot.notifier.value;
        resolvedRequired ??= st.isRequired;
        if (st.isLoadingOptions) anyLoadingOptions = true;
        resolvedRemoteOptions ??= st.remoteOptions;
      }
    }

    final aggregated = FormioFieldState(
      value: sharedValue,
      errorText: firstVisibleError,
      isVisible: anyVisible,
      isDisabled: anyVisible ? allVisibleDisabled : allSlotsDisabled,
      isRequired: resolvedRequired,
      isTouched: anyTouched,
      isDirty: anyDirty,
      isLoadingOptions: anyLoadingOptions,
      remoteOptions: resolvedRemoteOptions,
    );
    if (aggNotifier.value != aggregated) {
      aggNotifier.value = aggregated;
    }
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

  Object? _defaultValueFor(
    FormioComponentSchema node, {
    Map<String, Object?> seedSnapshot = const <String, Object?>{},
  }) {
    if (node.defaultValue != null) {
      return node.defaultValue;
    }
    if (node.customDefaultValue != null) {
      final customComputed = _safeCalculation(
        node.customDefaultValue!,
        seedSnapshot,
      );
      if (customComputed != null) {
        return _quantizeCalculatedValue(node, customComputed);
      }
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
            if (child.input)
              child.key: _defaultValueFor(child, seedSnapshot: seedSnapshot),
        },
      ],
      'editgrid' => <Map<String, Object?>>[],
      'tags' => node.multiple ? <String>[] : '',
      _ => node.multiple ? <Object?>[] : null,
    };
  }

  void _recomputeConditionalsAndCalculations() {
    if (_reactiveSlots.isEmpty) return;
    const maxPasses = 4;
    final multiSlotKeysToSync = <String>{};

    for (var pass = 0; pass < maxPasses; pass++) {
      var anyMutated = false;
      multiSlotKeysToSync.clear();
      final snapshot = toSubmissionMap();
      Map<String, Object?>? calcData;

      for (final slot in _reactiveSlots) {
        final node = slot.node;
        final current = slot.notifier.value;
        final parentVisible =
            slot.parent == null || slot.parent!.notifier.value.isVisible;

        var effectiveHidden = node.hidden;
        var effectiveDisabled = readOnly || node.disabled;
        var effectiveRequired = current.isRequired;
        var nextValue = current.value;
        var valueComputed = false;

        if (node.logicRules.isNotEmpty) {
          for (final rule in node.logicRules) {
            final triggerRaw = rule['trigger'];
            if (triggerRaw is! Map<Object?, Object?>) continue;
            final triggerType = (triggerRaw['type']?.toString() ?? '')
                .trim()
                .toLowerCase();
            final actionsRaw = rule['actions'];
            final actions = actionsRaw is List<Object?>
                ? actionsRaw
                : const <Object?>[];

            var triggered = false;
            if (triggerType == 'javascript') {
              final js = triggerRaw['javascript']?.toString() ?? '';
              if (js.trim().isNotEmpty) {
                final res = _safeLogicTriggerJs(js, snapshot);
                triggered = JsonLogicEvaluator.isTruthy(res);
              }
            } else if (triggerType == 'simple') {
              final simple = triggerRaw['simple'];
              if (simple is Map<Object?, Object?>) {
                final cond = FormioConditionalRule(
                  show: simple['show'] != false,
                  whenField: simple['when']?.toString(),
                  equalsValue: simple['eq']?.toString(),
                );
                triggered = _safeVisibility(cond, snapshot);
              }
            } else if (triggerType == 'json') {
              final Object? jsonRule = triggerRaw['json'];
              if (jsonRule != null) {
                calcData ??= _numericTypedData(snapshot);
                final jsonRes = _safeLogicJson(jsonRule, calcData);
                triggered = JsonLogicEvaluator.isTruthy(jsonRes);
                if (actions.isEmpty &&
                    node.calculateValue == null &&
                    jsonRes != null &&
                    jsonRes is! bool) {
                  nextValue = _quantizeCalculatedValue(node, jsonRes);
                  valueComputed = true;
                }
              }
            }

            if (triggered) {
              for (final act in actions) {
                if (act is! Map) continue;
                final actType = (act['type']?.toString() ?? '')
                    .trim()
                    .toLowerCase();
                if (actType == 'property') {
                  final propSpec = act['property'];
                  final propName =
                      (propSpec is Map
                          ? propSpec['value']?.toString()
                          : propSpec?.toString()) ??
                      '';
                  final stateRaw = act['state'];
                  final boolState =
                      stateRaw == true ||
                      stateRaw?.toString().trim().toLowerCase() == 'true';
                  if (propName == 'hidden') {
                    effectiveHidden = boolState;
                  } else if (propName == 'disabled') {
                    effectiveDisabled = readOnly || boolState;
                  } else if (propName == 'validate.required' ||
                      propName == 'required') {
                    effectiveRequired = boolState;
                  }
                } else if (actType == 'value') {
                  final valScript = act['value']?.toString() ?? '';
                  if (valScript.trim().isNotEmpty) {
                    calcData ??= _numericTypedData(snapshot);
                    final computedAct = _safeCalculation(valScript, calcData);
                    if (computedAct != null) {
                      nextValue = _quantizeCalculatedValue(node, computedAct);
                      valueComputed = true;
                    }
                  }
                }
              }
            }
          }
        }

        final nextVisible =
            parentVisible &&
            node.type != 'hidden' &&
            !effectiveHidden &&
            _safeVisibility(node.conditional, snapshot);

        if (nextVisible && node.calculateValue != null) {
          calcData ??= _numericTypedData(snapshot);
          final computed = _safeCalculation(node.calculateValue!, calcData);
          if (computed != null) {
            nextValue = _quantizeCalculatedValue(node, computed);
            valueComputed = true;
          }
        }

        final updated = current.copyWith(
          isVisible: nextVisible,
          isDisabled: effectiveDisabled,
          isRequired: effectiveRequired,
          value: nextValue,
          setValueNull: nextValue == null && current.value != null,
          clearError: !nextVisible && current.errorText != null,
        );
        if (updated != current) {
          slot.notifier.value = updated;
          anyMutated = true;

          if (node.key.isNotEmpty) {
            final siblings = _slotsByKey[node.key];
            if (siblings != null && siblings.length > 1) {
              if (valueComputed) {
                for (final sibling in siblings) {
                  if (identical(sibling, slot)) continue;
                  sibling.notifier.value = sibling.notifier.value.copyWith(
                    value: nextValue,
                    setValueNull: nextValue == null,
                  );
                }
              }
              multiSlotKeysToSync.add(node.key);
            }
          }
        }
      }

      for (final key in multiSlotKeysToSync) {
        _syncKeyAggregateState(key);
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

  Object? _safeLogicTriggerJs(String script, Map<String, Object?> data) {
    try {
      return validator.expressionEvaluator.evaluateAssignment(
        script,
        <String, Object?>{'data': data, 'row': data},
        targetVariable: 'result',
      );
    } on Object catch (error) {
      _debugReport('logic.javascript', error);
      return false;
    }
  }

  Object? _safeLogicJson(Object jsonRule, Map<String, Object?> data) {
    try {
      return validator.jsonLogic.evaluate(jsonRule, <String, Object?>{
        'data': data,
        'row': data,
        ...data,
      });
    } on Object catch (error) {
      _debugReport('logic.json', error);
      return null;
    }
  }

  String? _safeValidate({
    required FormioComponentSchema component,
    required Object? value,
    required Map<String, Object?> data,
    required FormioLocalizations localizations,
    bool? isDisabledOverride,
    bool? isHiddenOverride,
    bool? isRequiredOverride,
  }) {
    try {
      return validator.validate(
        component: component,
        value: value,
        data: data,
        localizations: localizations,
        isDisabledOverride: isDisabledOverride,
        isHiddenOverride: isHiddenOverride,
        isRequiredOverride: isRequiredOverride,
      );
    } on Object catch (error) {
      _debugReport('validate', error);
      return null;
    }
  }

  static void _debugReport(String phase, Object error) {
    assert(() {
      debugPrint('formio_kit: $phase evaluation failed: $error');
      return true;
    }());
  }

  bool _evaluateVisibility(
    FormioConditionalRule rule,
    Map<String, Object?> data,
  ) {
    return rule.isVisible(data, evaluator: validator.expressionEvaluator);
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

  static final RegExp _remoteTemplateTokenRegex = RegExp(
    r'\{\{\s*([a-zA-Z0-9_.$]+)\s*\}\}',
  );
  static final RegExp _singleItemFieldTemplateRegex = RegExp(
    r'^item\.([a-zA-Z0-9_]+)$',
  );
  static final RegExp _htmlWrapperRegex = RegExp(r'<[^>]*>');

  static bool _hasMeaningfulSelectSeed(Object? val) {
    if (val == null) return false;
    if (val is List) return val.any(_hasMeaningfulSelectSeed);
    final s = val.toString().trim();
    return s.isNotEmpty && s != '0' && s.toLowerCase() != 'null';
  }

  static Set<String> _extractRemoteDependencyKeys(FormioComponentSchema node) {
    final deps = <String>{};
    final refresh = node.refreshOn?.trim() ?? '';
    if (refresh.isNotEmpty) {
      if (refresh == 'data' || refresh == 'any') {
        deps.add('*');
      } else {
        for (final part in refresh.split(',')) {
          final cleaned = part
              .trim()
              .replaceFirst(RegExp(r'^(?:data|row)\.'), '')
              .trim();
          if (cleaned.isNotEmpty) deps.add(cleaned);
        }
      }
    }

    void collectFromTemplate(String? source) {
      if (source == null || !source.contains('{{')) return;
      for (final m in _remoteTemplateTokenRegex.allMatches(source)) {
        final rawPath = m.group(1)!.trim();
        final stripped = rawPath.replaceFirst(RegExp(r'^(?:data|row)\.'), '');
        final rootKey = stripped.split('.').first.trim();
        if (rootKey.isNotEmpty && rootKey != 'item') {
          deps.add(rootKey);
        }
      }
    }

    collectFromTemplate(node.filterQuery);
    collectFromTemplate(node.dataUrl);
    return deps.isEmpty ? const <String>{} : Set<String>.unmodifiable(deps);
  }

  _ResolvedRemoteUrl _resolveEffectiveRemoteUrl(
    FormioComponentSchema node,
    Map<String, Object?> dataSnapshot, {
    Map<String, Object?>? rowData,
  }) {
    final rawBase = node.dataUrl?.trim() ?? '';
    if (rawBase.isEmpty) {
      return const _ResolvedRemoteUrl(url: null);
    }

    final effectiveRow = rowData ?? dataSnapshot;
    final contextMap = <String, Object?>{
      'data': dataSnapshot,
      'row': effectiveRow,
      ...dataSnapshot,
      ...?rowData,
    };

    var resolvedBase = rawBase;
    if (rawBase.contains('{{')) {
      var missingUrlToken = false;
      resolvedBase = rawBase.replaceAllMapped(_remoteTemplateTokenRegex, (m) {
        final val = JsonLogicEvaluator.lookupPath(contextMap, m.group(1)!);
        final str = val?.toString().trim() ?? '';
        if (str.isEmpty || str.toLowerCase() == 'null') {
          missingUrlToken = true;
          return '';
        }
        return Uri.encodeComponent(str);
      });
      if (missingUrlToken) {
        return const _ResolvedRemoteUrl(url: null, hasUnresolvedFilter: true);
      }
    }

    final queryAdditions = <String>[];
    final rawFilter = node.filterQuery?.trim() ?? '';
    if (rawFilter.isNotEmpty) {
      var missingFilterToken = false;
      final interpolatedFilter = rawFilter.replaceAllMapped(
        _remoteTemplateTokenRegex,
        (m) {
          final val = JsonLogicEvaluator.lookupPath(contextMap, m.group(1)!);
          final str = val?.toString().trim() ?? '';
          if (str.isEmpty || str.toLowerCase() == 'null') {
            missingFilterToken = true;
            return '';
          }
          return str;
        },
      ).trim();
      if (missingFilterToken) {
        return const _ResolvedRemoteUrl(url: null, hasUnresolvedFilter: true);
      }
      if (interpolatedFilter.isNotEmpty) {
        final normalizedFilter =
            interpolatedFilter.startsWith('?') ||
                interpolatedFilter.startsWith('&')
            ? interpolatedFilter.substring(1)
            : interpolatedFilter;
        queryAdditions.add(normalizedFilter.replaceAll(' ', '%20'));
      }
    }

    final rawSelectFields = node.selectFields?.trim() ?? '';
    if (rawSelectFields.isNotEmpty &&
        !resolvedBase.toLowerCase().contains('select=')) {
      queryAdditions.add('select=${Uri.encodeQueryComponent(rawSelectFields)}');
    }

    if (queryAdditions.isEmpty) {
      return _ResolvedRemoteUrl(url: resolvedBase);
    }
    final separator = resolvedBase.contains('?') ? '&' : '?';
    return _ResolvedRemoteUrl(
      url: '$resolvedBase$separator${queryAdditions.join('&')}',
    );
  }

  void _refreshDependentRemoteSelects(Set<String> changedKeys) {
    if (_disposed ||
        networkAdapter == null ||
        _dependentRemoteSlots.isEmpty ||
        changedKeys.isEmpty) {
      return;
    }

    Map<String, Object?>? snapshot;
    final multiSlotKeysToSync = <String>{};
    final fetchGroups = <String, ({String url, List<_NodeSlot> slots})>{};

    for (final slot in _dependentRemoteSlots) {
      if (identical(_slotByNode[slot.node], slot) == false) continue;
      final deps = slot.remoteDependencyKeys;
      final matches = deps.contains('*') || deps.any(changedKeys.contains);
      if (!matches) continue;

      final node = slot.node;
      var nextState = slot.notifier.value;
      if (node.clearOnRefresh &&
          !slot.isGridColumnTemplate &&
          nextState.value != null) {
        nextState = nextState.copyWith(value: null, setValueNull: true);
      }

      snapshot ??= toSubmissionMap(includeHidden: true);
      final resolved = _resolveEffectiveRemoteUrl(node, snapshot);

      if (resolved.hasUnresolvedFilter || resolved.url == null) {
        slot.remoteRequestId++;
        slot.lastResolvedRemoteUrl = null;
        slot.notifier.value = nextState.copyWith(
          isLoadingOptions: false,
          remoteOptions: const <FormioSelectOption>[],
        );
        if (!slot.isGridColumnTemplate &&
            node.key.isNotEmpty &&
            (_slotsByKey[node.key]?.length ?? 0) > 1) {
          multiSlotKeysToSync.add(node.key);
        }
        continue;
      }

      if (node.lazyLoad) {
        if (slot.lastResolvedRemoteUrl != resolved.url) {
          slot.remoteRequestId++;
          slot.lastResolvedRemoteUrl = null;
          slot.notifier.value = FormioFieldState(
            value: nextState.value,
            errorText: nextState.errorText,
            isVisible: nextState.isVisible,
            isDisabled: nextState.isDisabled,
            isRequired: nextState.isRequired,
            isTouched: nextState.isTouched,
            isDirty: nextState.isDirty,
          );
          if (!slot.isGridColumnTemplate &&
              node.key.isNotEmpty &&
              (_slotsByKey[node.key]?.length ?? 0) > 1) {
            multiSlotKeysToSync.add(node.key);
          }
        } else if (nextState != slot.notifier.value) {
          slot.notifier.value = nextState;
        }
        continue;
      }

      if (nextState != slot.notifier.value) {
        slot.notifier.value = nextState;
      }

      if (slot.lastResolvedRemoteUrl == resolved.url &&
          slot.notifier.value.remoteOptions != null &&
          node.filterQuery != null &&
          node.filterQuery!.isNotEmpty) {
        continue;
      }

      final sig =
          '${resolved.url!}\u0000${node.selectValuesPath ?? ''}\u0000'
          '${node.valueProperty}\u0000${node.labelProperty}\u0000'
          '${node.itemTemplate ?? ''}';
      final bucket = fetchGroups.putIfAbsent(
        sig,
        () => (url: resolved.url!, slots: <_NodeSlot>[]),
      );
      bucket.slots.add(slot);
    }

    for (final key in multiSlotKeysToSync) {
      _syncKeyAggregateState(key);
    }
    for (final group in fetchGroups.values) {
      unawaited(
        _fetchRemoteOptionsForSlots(group.slots, resolvedUrl: group.url),
      );
    }
  }

  /// Ensures remote options for a `dataSrc: 'url'` [component] (including
  /// `lazyLoad: true` fields and row-scoped `datagrid` columns) are loaded for
  /// the current form / [rowData] state.
  Future<void> ensureRemoteOptionsLoaded(
    FormioComponentSchema component, {
    Map<String, Object?>? rowData,
  }) async {
    if (_disposed ||
        networkAdapter == null ||
        component.type != 'select' ||
        component.dataSrc != 'url' ||
        component.dataUrl == null) {
      return;
    }

    final slot = _ensureSlotForComponent(component);
    final snapshot = toSubmissionMap(includeHidden: true);
    final resolved = _resolveEffectiveRemoteUrl(
      component,
      snapshot,
      rowData: rowData,
    );

    if (resolved.hasUnresolvedFilter || resolved.url == null) {
      slot.lastResolvedRemoteUrl = null;
      slot.notifier.value = slot.notifier.value.copyWith(
        isLoadingOptions: false,
        remoteOptions: const <FormioSelectOption>[],
      );
      if (!slot.isGridColumnTemplate &&
          component.key.isNotEmpty &&
          (_slotsByKey[component.key]?.length ?? 0) > 1) {
        _syncKeyAggregateState(component.key);
      }
      return;
    }

    final current = slot.notifier.value;
    if (slot.lastResolvedRemoteUrl == resolved.url &&
        (current.isLoadingOptions || current.remoteOptions != null)) {
      return;
    }

    await _fetchRemoteOptionsForSlots(<_NodeSlot>[
      slot,
    ], resolvedUrl: resolved.url!);
  }

  Future<void> _fetchRemoteOptionsForSlots(
    List<_NodeSlot> targetSlots, {
    String? resolvedUrl,
  }) async {
    final adapter = networkAdapter;
    if (adapter == null || targetSlots.isEmpty || _disposed) return;
    final representative = targetSlots.first.node;
    final url = resolvedUrl ?? representative.dataUrl;
    if (url == null) return;

    final expectedRequestIds = <_NodeSlot, int>{};
    final multiSlotKeysToSync = <String>{};

    for (final slot in targetSlots) {
      final nextId = slot.remoteRequestId + 1;
      slot.remoteRequestId = nextId;
      slot.lastResolvedRemoteUrl = url;
      expectedRequestIds[slot] = nextId;
      slot.notifier.value = slot.notifier.value.copyWith(
        isLoadingOptions: true,
      );
      if (!slot.isGridColumnTemplate &&
          slot.node.key.isNotEmpty &&
          (_slotsByKey[slot.node.key]?.length ?? 0) > 1) {
        multiSlotKeysToSync.add(slot.node.key);
      }
    }
    for (final key in multiSlotKeysToSync) {
      _syncKeyAggregateState(key);
    }

    bool isSlotActive(_NodeSlot slot) =>
        !_disposed &&
        identical(_slotByNode[slot.node], slot) &&
        slot.remoteRequestId == expectedRequestIds[slot];

    try {
      final payload = await adapter.fetchJson(
        url: url,
        component: representative,
        headers: networkHeaders,
      );
      if (_disposed) return;

      Object? rawArray = payload;
      if (representative.selectValuesPath != null &&
          representative.selectValuesPath!.isNotEmpty &&
          payload is Map) {
        rawArray = JsonLogicEvaluator.lookupPath(
          payload,
          representative.selectValuesPath!,
        );
      }
      if (rawArray is! List && payload is Map) {
        for (final candidateKey in const <String>[
          'value',
          'data',
          'Data',
          'items',
          'Items',
        ]) {
          if (payload[candidateKey] is List) {
            rawArray = payload[candidateKey];
            break;
          }
        }
      }

      // Pre-strip HTML tags and detect simple `{{ item.Field }}` templates once
      // before iterating so 1,000+ options parse in sub-millisecond O(N) time.
      final rawTemplate = representative.itemTemplate;
      final strippedTemplate = rawTemplate == null
          ? null
          : (rawTemplate.contains('<')
                    ? rawTemplate.replaceAll(_htmlWrapperRegex, '')
                    : rawTemplate)
                .trim();
      String? directItemField;
      var isDirectWholeItemTemplate = false;
      if (strippedTemplate != null && strippedTemplate.isNotEmpty) {
        final tokens = _remoteTemplateTokenRegex
            .allMatches(strippedTemplate)
            .toList(growable: false);
        if (tokens.length == 1 &&
            tokens.first.start == 0 &&
            tokens.first.end == strippedTemplate.length) {
          final expr = tokens.first.group(1)!.trim();
          if (expr == 'item') {
            isDirectWholeItemTemplate = true;
          } else {
            directItemField = _singleItemFieldTemplateRegex
                .firstMatch(expr)
                ?.group(1);
          }
        }
      }

      final options = <FormioSelectOption>[];
      if (rawArray is List<Object?>) {
        for (final Object? item in rawArray) {
          if (item is Map) {
            final map = item is Map<String, Object?>
                ? item
                : item.map(
                    (k, v) => MapEntry<String, Object?>(k.toString(), v),
                  );
            String? label;
            if (directItemField != null) {
              label = map[directItemField]?.toString().trim();
            } else if (strippedTemplate != null &&
                strippedTemplate.isNotEmpty &&
                !isDirectWholeItemTemplate) {
              label = FormioExpressionEvaluator.interpolateTemplate(
                strippedTemplate,
                <String, Object?>{'item': map},
                stripHtml: false,
              ).trim();
            }
            final parsed = FormioSelectOption.fromJson(
              map,
              valueProperty: representative.valueProperty,
              labelProperty: representative.labelProperty,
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
          } else if (item != null) {
            final label = isDirectWholeItemTemplate || strippedTemplate == null
                ? item.toString()
                : FormioExpressionEvaluator.interpolateTemplate(
                    strippedTemplate,
                    <String, Object?>{'item': item},
                    stripHtml: false,
                  ).trim();
            options.add(
              FormioSelectOption(
                value: item,
                label: label.isNotEmpty ? label : item.toString(),
              ),
            );
          }
        }
      }

      final immutableOptions = List<FormioSelectOption>.unmodifiable(options);
      multiSlotKeysToSync.clear();
      for (final slot in targetSlots) {
        if (!isSlotActive(slot)) continue;
        slot.notifier.value = slot.notifier.value.copyWith(
          isLoadingOptions: false,
          remoteOptions: immutableOptions,
        );
        if (!slot.isGridColumnTemplate &&
            slot.node.key.isNotEmpty &&
            (_slotsByKey[slot.node.key]?.length ?? 0) > 1) {
          multiSlotKeysToSync.add(slot.node.key);
        }
      }
      for (final key in multiSlotKeysToSync) {
        _syncKeyAggregateState(key);
      }
    } catch (_) {
      if (_disposed) return;
      multiSlotKeysToSync.clear();
      for (final slot in targetSlots) {
        if (!isSlotActive(slot)) continue;
        slot.lastResolvedRemoteUrl = null;
        slot.notifier.value = slot.notifier.value.copyWith(
          isLoadingOptions: false,
        );
        if (!slot.isGridColumnTemplate &&
            slot.node.key.isNotEmpty &&
            (_slotsByKey[slot.node.key]?.length ?? 0) > 1) {
          multiSlotKeysToSync.add(slot.node.key);
        }
      }
      for (final key in multiSlotKeysToSync) {
        _syncKeyAggregateState(key);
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

    final disposedNotifiers = Set<_FieldValueNotifier>.identity();
    for (final notifier in _pendingNotifiersToDispose) {
      if (disposedNotifiers.add(notifier)) {
        notifier.dispose();
      }
    }
    _pendingNotifiersToDispose.clear();

    for (final notifier in _fieldNotifiers.values) {
      if (disposedNotifiers.add(notifier)) {
        notifier.dispose();
      }
    }
    _fieldNotifiers.clear();

    final disposedFocusNodes = Set<FocusNode>.identity();
    for (final focusNode in _pendingFocusNodesToDispose) {
      if (disposedFocusNodes.add(focusNode)) {
        focusNode.dispose();
      }
    }
    _pendingFocusNodesToDispose.clear();

    for (final slot in _slotByNode.values) {
      if (disposedNotifiers.add(slot.notifier)) {
        slot.notifier.dispose();
      }
      if (slot.focusNode != null && disposedFocusNodes.add(slot.focusNode!)) {
        slot.focusNode!.dispose();
      }
      slot.focusNode = null;
      slot.anchorKey = null;
    }
    _slotByNode.clear();
    _slotsByKey.clear();
    _componentsByKey.clear();
    _reactiveSlots.clear();
    _dependentRemoteSlots.clear();

    for (final focusNode in _fallbackFocusNodes.values) {
      if (disposedFocusNodes.add(focusNode)) {
        focusNode.dispose();
      }
    }
    _fallbackFocusNodes.clear();
    _fallbackAnchorKeys.clear();

    _wizardStepNotifier.dispose();
    unawaited(_customEventController.close());
    super.dispose();
  }
}
