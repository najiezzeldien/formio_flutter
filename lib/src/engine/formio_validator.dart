import '../core/formio_decimal.dart';
import '../localization/formio_localizations.dart';
import '../models/formio_component_schema.dart';
import 'formio_expression_evaluator.dart';
import 'json_logic_evaluator.dart';

/// Stateless validation engine checking [FormioComponentSchema] values against
/// required, format, length, exact [FormioDecimal] bounds, regex, JSONLogic,
/// and custom Form.io expression constraints.
class FormioValidator {
  /// Creates a validation engine using [jsonLogic] and [expressionEvaluator].
  const FormioValidator({
    this.jsonLogic = const JsonLogicEvaluator(),
    this.expressionEvaluator = const FormioExpressionEvaluator(),
  });

  /// JSONLogic evaluator used when `validate.json` is configured.
  final JsonLogicEvaluator jsonLogic;

  /// Safe expression evaluator used when `validate.custom` is configured.
  final FormioExpressionEvaluator expressionEvaluator;

  static final RegExp _emailRegex = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$');

  static final RegExp _whitespaceSplit = RegExp(r'\s+');

  static const int _maxCachedPatterns = 64;
  static final Map<String, RegExp?> _patternCache = <String, RegExp?>{};

  /// Returns a cached compiled [RegExp] for [pattern], or `null` when the
  /// remote pattern is malformed.
  static RegExp? _compilePattern(String pattern) {
    if (_patternCache.containsKey(pattern)) {
      return _patternCache[pattern];
    }
    RegExp? compiled;
    try {
      compiled = RegExp(pattern);
    } on FormatException {
      compiled = null;
    }
    if (_patternCache.length >= _maxCachedPatterns) {
      _patternCache.remove(_patternCache.keys.first);
    }
    _patternCache[pattern] = compiled;
    return compiled;
  }

  /// Validates [value] for [component] within full form [data] and returns a
  /// localized error message, or `null` when valid.
  String? validate({
    required FormioComponentSchema component,
    required Object? value,
    required Map<String, Object?> data,
    required FormioLocalizations localizations,
    bool? isDisabledOverride,
    bool? isHiddenOverride,
    bool? isRequiredOverride,
  }) {
    final effectivelyDisabled = isDisabledOverride ?? component.disabled;
    final effectivelyHidden = isHiddenOverride ?? component.hidden;
    if (!component.input || effectivelyDisabled || effectivelyHidden) {
      return null;
    }

    final rules = component.validation;
    final effectivelyRequired = isRequiredOverride ?? rules.required;
    final fieldLabel = component.label.trim().isNotEmpty
        ? component.label.trim()
        : component.key;
    final empty = isValueEmpty(component, value);

    if (effectivelyRequired && empty) {
      return rules.customMessage ??
          localizations.formatFieldError(
            localizations.requiredErrorTemplate,
            fieldLabel,
          );
    }

    if (empty) {
      return _runCustomRules(
        component: component,
        value: value,
        data: data,
        fieldLabel: fieldLabel,
        localizations: localizations,
      );
    }

    if (component.type == 'email') {
      final text = value.toString().trim();
      if (!_emailRegex.hasMatch(text)) {
        return rules.customMessage ??
            localizations.formatFieldError(
              localizations.invalidEmailTemplate,
              fieldLabel,
            );
      }
    }

    if (component.type == 'url') {
      final uri = Uri.tryParse(value.toString().trim());
      final validUrl =
          uri != null && uri.hasScheme && uri.host.trim().isNotEmpty;
      if (!validUrl) {
        return rules.customMessage ??
            localizations.formatFieldError(
              localizations.invalidUrlTemplate,
              fieldLabel,
            );
      }
    }

    if (component.type == 'number' || component.type == 'currency') {
      final decimal = FormioDecimal.tryParse(value);
      if (decimal == null) {
        return rules.customMessage ??
            localizations.formatFieldError(
              localizations.invalidNumberTemplate,
              fieldLabel,
            );
      }
      if (rules.min != null && decimal < rules.min!) {
        return rules.customMessage ??
            localizations.formatLimitError(
              localizations.minValueTemplate,
              fieldLabel,
              rules.min!.format(),
            );
      }
      if (rules.max != null && decimal > rules.max!) {
        return rules.customMessage ??
            localizations.formatLimitError(
              localizations.maxValueTemplate,
              fieldLabel,
              rules.max!.format(),
            );
      }
    }

    if (value is String) {
      if (rules.minLength != null && value.length < rules.minLength!) {
        return rules.customMessage ??
            localizations.formatLimitError(
              localizations.minLengthTemplate,
              fieldLabel,
              rules.minLength!,
            );
      }
      if (rules.maxLength != null && value.length > rules.maxLength!) {
        return rules.customMessage ??
            localizations.formatLimitError(
              localizations.maxLengthTemplate,
              fieldLabel,
              rules.maxLength!,
            );
      }
      if (rules.minWords != null || rules.maxWords != null) {
        final trimmed = value.trim();
        final wordCount = trimmed.isEmpty
            ? 0
            : trimmed.split(_whitespaceSplit).length;
        if (rules.minWords != null && wordCount < rules.minWords!) {
          return rules.customMessage ??
              localizations.formatLimitError(
                localizations.minWordsTemplate,
                fieldLabel,
                rules.minWords!,
              );
        }
        if (rules.maxWords != null && wordCount > rules.maxWords!) {
          return rules.customMessage ??
              localizations.formatLimitError(
                localizations.maxWordsTemplate,
                fieldLabel,
                rules.maxWords!,
              );
        }
      }
      if (rules.pattern != null) {
        final regex = _compilePattern(rules.pattern!);
        if (regex != null && !regex.hasMatch(value)) {
          return rules.customMessage ??
              localizations.formatFieldError(
                localizations.invalidPatternTemplate,
                fieldLabel,
              );
        }
      }
    }

    return _runCustomRules(
      component: component,
      value: value,
      data: data,
      fieldLabel: fieldLabel,
      localizations: localizations,
    );
  }

  String? _runCustomRules({
    required FormioComponentSchema component,
    required Object? value,
    required Map<String, Object?> data,
    required String fieldLabel,
    required FormioLocalizations localizations,
  }) {
    final rules = component.validation;
    if (rules.jsonLogic != null) {
      final result = jsonLogic.evaluate(rules.jsonLogic, <String, Object?>{
        'data': data,
        'input': value,
      });
      if (result is String && result.trim().isNotEmpty) {
        return result.trim();
      }
      if (!JsonLogicEvaluator.isTruthy(result)) {
        return rules.customMessage ??
            localizations.formatFieldError(
              localizations.invalidPatternTemplate,
              fieldLabel,
            );
      }
    }

    if (rules.customExpression != null) {
      final result = expressionEvaluator.evaluateAssignment(
        rules.customExpression!,
        <String, Object?>{'data': data, 'input': value, 'valid': true},
        targetVariable: 'valid',
      );
      if (result is String && result.trim().isNotEmpty) {
        return result.trim();
      }
      if (result == false) {
        return rules.customMessage ??
            localizations.formatFieldError(
              localizations.invalidPatternTemplate,
              fieldLabel,
            );
      }
    }

    return null;
  }

  /// Whether [value] counts as empty according to Form.io semantics for
  /// [component].
  static bool isValueEmpty(FormioComponentSchema component, Object? value) {
    if (value == null) return true;
    if (component.type == 'checkbox' || component.type == 'switch') {
      return value != true;
    }
    if (component.type == 'selectboxes') {
      if (value is Map) {
        return !value.values.any((v) => v == true);
      }
      return true;
    }
    if (component.type == 'survey') {
      if (value is! Map) return true;
      if (component.surveyQuestions.isEmpty) return value.isEmpty;
      return component.surveyQuestions.any((q) {
        final answer = value[q.value.toString()];
        return answer == null || answer.toString().trim().isEmpty;
      });
    }
    if (value is String) return value.trim().isEmpty;
    if (value is List) return value.isEmpty;
    if (value is Map) return value.isEmpty;
    return false;
  }
}
