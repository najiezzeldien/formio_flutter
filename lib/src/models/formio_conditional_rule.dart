import 'package:flutter/foundation.dart';

import '../core/formio_decimal.dart';
import '../engine/formio_expression_evaluator.dart';
import '../engine/json_logic_evaluator.dart';

/// Visibility rule parsed from a Form.io component's `conditional` block.
///
/// Supports the legacy simple form (`when` / `eq` / `show`), the Form.io v5
/// multi-condition form (`conjunction` + `conditions[]` with `operator`),
/// JSONLogic (`conditional.json`), and JavaScript `customConditional` scripts.
@immutable
class FormioConditionalRule {
  /// Creates a conditional visibility rule.
  const FormioConditionalRule({
    this.show,
    this.whenField,
    this.equalsValue,
    this.jsonLogic,
    this.conjunction = 'all',
    this.conditions = const <Map<String, Object?>>[],
  });

  /// Parses a conditional visibility block from Form.io JSON.
  factory FormioConditionalRule.fromJson(
    Map<String, Object?>? json, {
    Object? customConditionalJson,
  }) {
    if ((json == null || json.isEmpty) && customConditionalJson == null) {
      return const FormioConditionalRule();
    }
    final rawWhen = json?['when']?.toString().trim();
    final rawShow = json?['show'];
    bool? parsedShow;
    if (rawShow is bool) {
      parsedShow = rawShow;
    } else if (rawShow is String && rawShow.trim().isNotEmpty) {
      if (rawShow.trim().toLowerCase() == 'true') parsedShow = true;
      if (rawShow.trim().toLowerCase() == 'false') parsedShow = false;
    }
    final rawConditions = json?['conditions'];
    final parsedConditions = <Map<String, Object?>>[
      if (rawConditions is List)
        for (final c in rawConditions)
          if (c is Map && (c['component']?.toString().trim() ?? '').isNotEmpty)
            c.map((k, v) => MapEntry<String, Object?>(k.toString(), v)),
    ];
    final rawJson = json?['json'];
    final hasJsonLogic =
        rawJson != null && !(rawJson is String && rawJson.trim().isEmpty);
    final rawCustom = customConditionalJson;
    final hasCustom =
        rawCustom != null && !(rawCustom is String && rawCustom.trim().isEmpty);
    return FormioConditionalRule(
      show: parsedShow,
      whenField: (rawWhen != null && rawWhen.isNotEmpty) ? rawWhen : null,
      equalsValue: json?['eq'],
      jsonLogic: hasJsonLogic ? rawJson : (hasCustom ? rawCustom : null),
      conjunction: json?['conjunction']?.toString() == 'any' ? 'any' : 'all',
      conditions: List<Map<String, Object?>>.unmodifiable(parsedConditions),
    );
  }

  /// Whether this rule carries any active condition.
  bool get hasCondition =>
      (show != null && (whenField != null || conditions.isNotEmpty)) ||
      jsonLogic != null;

  /// Target visibility state (`true` to show, `false` to hide) when matched.
  final bool? show;

  /// Key of the sibling component inspected by a simple Form.io condition.
  final String? whenField;

  /// Expected value of [whenField] that triggers [show].
  final Object? equalsValue;

  /// JSONLogic expression or JavaScript `customConditional` script returning a
  /// truthy or falsy visibility value.
  final Object? jsonLogic;

  /// Form.io v5 combinator for [conditions]: `'all'` (AND) or `'any'` (OR).
  final String conjunction;

  /// Form.io v5 condition entries (`component`, `operator`, `value`).
  final List<Map<String, Object?>> conditions;

  static const JsonLogicEvaluator _jsonLogic = JsonLogicEvaluator();

  /// Evaluates whether the component is visible against submission [data]
  /// (and optional repeating-grid [row]) using [evaluator] for scripts.
  ///
  /// Malformed rules never throw; they fall back to visible.
  bool isVisible(
    Map<String, Object?> data, {
    Map<String, Object?>? row,
    FormioExpressionEvaluator evaluator = const FormioExpressionEvaluator(),
  }) {
    if (!hasCondition) return true;
    try {
      final logic = jsonLogic;
      if (logic != null) {
        if (logic is String) {
          final res = evaluator.evaluateAssignment(logic, <String, Object?>{
            'data': data,
            'row': row ?? data,
            'show': true,
          }, targetVariable: 'show');
          return JsonLogicEvaluator.isTruthy(res);
        }
        final res = _jsonLogic.evaluate(logic, <String, Object?>{
          'data': data,
          'row': row ?? data,
          ...data,
        });
        return JsonLogicEvaluator.isTruthy(res);
      }
      final target = show!;
      if (conditions.isNotEmpty) {
        final matches = conditions.map(
          (c) => _matchesOperator(
            _resolve(data, row, c['component'].toString()),
            c['operator']?.toString() ?? 'isEqual',
            c['value'],
          ),
        );
        final matched = conjunction == 'any'
            ? matches.any((m) => m)
            : matches.every((m) => m);
        return matched ? target : !target;
      }
      final actual = _resolve(data, row, whenField!);
      final matched = _matchesOperator(actual, 'isEqual', equalsValue);
      return matched ? target : !target;
    } on Object {
      return true;
    }
  }

  static Object? _resolve(
    Map<String, Object?> data,
    Map<String, Object?>? row,
    String path,
  ) {
    final normalized = path.startsWith('data.') ? path.substring(5) : path;
    if (row != null) {
      final fromRow = JsonLogicEvaluator.lookupPath(row, normalized);
      if (fromRow != null) return fromRow;
      final dot = normalized.lastIndexOf('.');
      if (dot != -1) {
        final leaf = JsonLogicEvaluator.lookupPath(
          row,
          normalized.substring(dot + 1),
        );
        if (leaf != null) return leaf;
      }
    }
    return JsonLogicEvaluator.lookupPath(data, normalized);
  }

  static bool _isEmptyValue(Object? v) {
    if (v == null) return true;
    if (v is String) return v.trim().isEmpty;
    if (v is List) return v.isEmpty;
    if (v is Map) return v.isEmpty || !v.values.any((e) => e == true);
    return false;
  }

  static bool _equalsScalar(Object? actual, Object? expected) {
    if (actual is bool || expected is bool) {
      return actual?.toString() == expected?.toString();
    }
    final a = FormioDecimal.tryParse(actual);
    final b = FormioDecimal.tryParse(expected);
    if (a != null && b != null) return a == b;
    return (actual?.toString() ?? '') == (expected?.toString() ?? '');
  }

  static bool _isEqual(Object? actual, Object? expected) {
    if (actual is List) return actual.any((e) => _equalsScalar(e, expected));
    if (actual is Map) {
      final key = expected?.toString() ?? '';
      if (actual.containsKey(key)) return actual[key] == true;
      return false;
    }
    return _equalsScalar(actual, expected);
  }

  static bool _matchesOperator(Object? actual, String op, Object? expected) {
    switch (op) {
      case 'isEqual':
        return _isEqual(actual, expected);
      case 'isNotEqual':
        return !_isEqual(actual, expected);
      case 'isEmpty':
        return _isEmptyValue(actual);
      case 'isNotEmpty':
        return !_isEmptyValue(actual);
      case 'includes':
        if (actual is List) {
          return actual.any((e) => _equalsScalar(e, expected));
        }
        return (actual?.toString() ?? '').contains(expected?.toString() ?? '');
      case 'notIncludes':
        if (actual is List) {
          return !actual.any((e) => _equalsScalar(e, expected));
        }
        return !(actual?.toString() ?? '').contains(expected?.toString() ?? '');
      case 'startsWith':
        return (actual?.toString() ?? '').startsWith(
          expected?.toString() ?? '',
        );
      case 'endsWith':
        return (actual?.toString() ?? '').endsWith(expected?.toString() ?? '');
      case 'lessThan' ||
          'lessThanOrEqual' ||
          'greaterThan' ||
          'greaterThanOrEqual':
        final a = FormioDecimal.tryParse(actual);
        final b = FormioDecimal.tryParse(expected);
        if (a == null || b == null) return false;
        final c = a.compareTo(b);
        return switch (op) {
          'lessThan' => c < 0,
          'lessThanOrEqual' => c <= 0,
          'greaterThan' => c > 0,
          _ => c >= 0,
        };
      case 'isDateEqual' ||
          'isNotDateEqual' ||
          'dateLessThan' ||
          'dateGreaterThan' ||
          'dateLessThanOrEqual' ||
          'dateGreaterThanOrEqual':
        final a = DateTime.tryParse(actual?.toString() ?? '');
        final b = DateTime.tryParse(expected?.toString() ?? '');
        if (a == null || b == null) return false;
        final c = a.compareTo(b);
        return switch (op) {
          'isDateEqual' => c == 0,
          'isNotDateEqual' => c != 0,
          'dateLessThan' => c < 0,
          'dateGreaterThan' => c > 0,
          'dateLessThanOrEqual' => c <= 0,
          _ => c >= 0,
        };
      default:
        return _isEqual(actual, expected);
    }
  }
}
