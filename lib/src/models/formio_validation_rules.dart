import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../core/formio_decimal.dart';

/// Parsed validation constraints from a Form.io component's `validate` block.
@immutable
class FormioValidationRules {
  /// Creates immutable validation rules for a Form.io component.
  const FormioValidationRules({
    this.required = false,
    this.minLength,
    this.maxLength,
    this.minWords,
    this.maxWords,
    this.min,
    this.max,
    this.pattern,
    this.customMessage,
    this.jsonLogic,
    this.customExpression,
  });

  /// Parses validation rules from a Form.io `validate` map.
  factory FormioValidationRules.fromJson(Map<String, Object?>? json) {
    if (json == null || json.isEmpty) {
      return const FormioValidationRules();
    }
    return FormioValidationRules(
      required: json['required'] == true,
      minLength: _parseInt(json['minLength']),
      maxLength: _parseInt(json['maxLength']),
      minWords: _parseInt(json['minWords']),
      maxWords: _parseInt(json['maxWords']),
      min: FormioDecimal.tryParse(json['min']),
      max: FormioDecimal.tryParse(json['max']),
      pattern: _nonEmptyString(json['pattern']),
      customMessage: _nonEmptyString(json['customMessage']),
      jsonLogic: _nonEmptyJsonLogic(json['json']),
      customExpression: _nonEmptyString(json['custom']),
    );
  }

  /// Empty validation configuration with all checks disabled.
  static const FormioValidationRules empty = FormioValidationRules();

  /// Whether a non-empty value is mandatory before submission.
  final bool required;

  /// Minimum character length for text inputs.
  final int? minLength;

  /// Maximum character length for text inputs.
  final int? maxLength;

  /// Minimum whitespace-delimited word count.
  final int? minWords;

  /// Maximum whitespace-delimited word count.
  final int? maxWords;

  /// Minimum exact numeric or monetary bound.
  final FormioDecimal? min;

  /// Maximum exact numeric or monetary bound.
  final FormioDecimal? max;

  /// Regular expression pattern that string values must match.
  final String? pattern;

  /// Optional custom error message overriding the default localized message.
  final String? customMessage;

  /// Optional JSONLogic rule evaluated against `{"data": ..., "input": ...}`.
  final Object? jsonLogic;

  /// Optional Form.io expression (`valid = ...`) evaluated safely in pure Dart.
  final String? customExpression;

  static int? _parseInt(Object? raw) {
    if (raw is int) return raw;
    if (raw is num) return raw.toInt();
    if (raw is String && raw.trim().isNotEmpty) {
      return int.tryParse(raw.trim());
    }
    return null;
  }

  static String? _nonEmptyString(Object? raw) {
    if (raw is String && raw.trim().isNotEmpty) {
      return raw.trim();
    }
    return null;
  }

  static Object? _nonEmptyJsonLogic(Object? raw) {
    if (raw == null) return null;
    if (raw is Map) {
      return raw.isEmpty ? null : raw;
    }
    if (raw is String) {
      final trimmed = raw.trim();
      if (trimmed.isEmpty) return null;
      try {
        final decoded = jsonDecode(trimmed);
        if (decoded is Map && decoded.isNotEmpty) {
          return decoded;
        }
      } on FormatException {
        return null;
      }
      return null;
    }
    return null;
  }
}
