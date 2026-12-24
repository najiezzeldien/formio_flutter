import 'package:flutter/foundation.dart';

import 'formio_component_schema.dart';

/// Immutable descriptor passed to `FormioSubmissionViewer` row filters and
/// custom field row builders.
@immutable
class FormioViewerFieldData {
  /// Creates a read-only viewer field descriptor.
  const FormioViewerFieldData({
    required this.key,
    required this.label,
    required this.formattedValue,
    required this.rawValue,
    this.component,
    this.amountInWords,
  });

  /// Submission map key (for example `'grandTotal'` or `'ConstractorAccountId'`).
  final String key;

  /// Resolved user-facing label (from [component] or humanized from [key]).
  final String label;

  /// Formatted display string normalized to Western numerals (`0123456789`).
  final String formattedValue;

  /// Original raw value stored inside the submission payload.
  final Object? rawValue;

  /// Backing schema node when rendered in schema-enriched mode, or `null` in
  /// zero-schema fallback mode.
  final FormioComponentSchema? component;

  /// Optional localized monetary spelling ("Tafqeet") when currency spelling is
  /// enabled on a `currency` component.
  final String? amountInWords;
}
