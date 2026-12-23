import 'package:flutter/foundation.dart';

/// Outcome returned when validating a form or wizard step via `FormioController`.
@immutable
class FormioValidationResult {
  /// Creates an immutable validation outcome.
  const FormioValidationResult({
    required this.isValid,
    required this.isEmpty,
    this.fieldErrors = const <String, String>{},
    this.firstInvalidKey,
  });

  /// Whether every visible component satisfied all validation constraints.
  final bool isValid;

  /// Whether the submission contains no meaningful user-entered values.
  final bool isEmpty;

  /// Map of invalid component `key`s to localized user-facing error messages.
  final Map<String, String> fieldErrors;

  /// Key of the first invalid component in visual order, used for auto-scroll.
  final String? firstInvalidKey;

  /// Ordered list of all validation error messages.
  List<String> get errors => fieldErrors.values.toList(growable: false);
}
