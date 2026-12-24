import 'package:flutter/foundation.dart';

import 'formio_component_schema.dart';

/// Outcome returned when validating a form or wizard step via `FormioController`.
@immutable
class FormioValidationResult {
  /// Creates an immutable validation outcome.
  const FormioValidationResult({
    required this.isValid,
    required this.isEmpty,
    this.fieldErrors = const <String, String>{},
    this.firstInvalidKey,
    this.firstInvalidComponent,
  });

  /// Whether every visible component satisfied all validation constraints.
  final bool isValid;

  /// Whether the submission contains no meaningful user-entered values.
  final bool isEmpty;

  /// Map of invalid component `key`s to localized user-facing error messages.
  final Map<String, String> fieldErrors;

  /// Key of the first invalid component in visual order, used for auto-scroll.
  final String? firstInvalidKey;

  /// Exact schema node of the first invalid component in visual order, allowing
  /// `FormioForm` to scroll to the precise widget instance even when multiple
  /// components in the schema share [firstInvalidKey].
  final FormioComponentSchema? firstInvalidComponent;

  /// Ordered list of all validation error messages.
  List<String> get errors => fieldErrors.values.toList(growable: false);
}
