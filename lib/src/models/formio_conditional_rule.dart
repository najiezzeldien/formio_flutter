import 'package:flutter/foundation.dart';

/// Visibility rule parsed from a Form.io component's `conditional` block.
@immutable
class FormioConditionalRule {
  /// Creates a conditional visibility rule.
  const FormioConditionalRule({
    this.show,
    this.whenField,
    this.equalsValue,
    this.jsonLogic,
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
    return FormioConditionalRule(
      show: parsedShow,
      whenField: (rawWhen != null && rawWhen.isNotEmpty) ? rawWhen : null,
      equalsValue: json?['eq'],
      jsonLogic: json?['json'] ?? customConditionalJson,
    );
  }

  /// Whether this rule carries any active condition.
  bool get hasCondition =>
      (show != null && whenField != null) || jsonLogic != null;

  /// Target visibility state (`true` to show, `false` to hide) when matched.
  final bool? show;

  /// Key of the sibling component inspected by a simple Form.io condition.
  final String? whenField;

  /// Expected value of [whenField] that triggers [show].
  final Object? equalsValue;

  /// JSONLogic expression returning a truthy or falsy visibility value.
  final Object? jsonLogic;
}
