import 'package:flutter/foundation.dart';

import 'formio_component_schema.dart';

/// Column slot inside a 12-column Form.io `columns` layout component.
@immutable
class FormioColumnDefinition {
  /// Creates a column slot with Bootstrap-compatible 12-grid [width] and
  /// [offset] plus child [components].
  const FormioColumnDefinition({
    required this.components,
    this.width = 6,
    this.offset = 0,
  });

  /// Parses a column definition from a Form.io `columns` item map.
  factory FormioColumnDefinition.fromJson(Map<String, Object?> json) {
    final rawWidth = json['width'] ?? json['currentWidth'];
    final rawOffset = json['offset'];
    final width = rawWidth is num
        ? rawWidth.toInt().clamp(1, 12)
        : (int.tryParse(rawWidth?.toString() ?? '') ?? 6).clamp(1, 12);
    final offset = rawOffset is num
        ? rawOffset.toInt().clamp(0, 11)
        : (int.tryParse(rawOffset?.toString() ?? '') ?? 0).clamp(0, 11);
    return FormioColumnDefinition(
      width: width,
      offset: offset,
      components: FormioComponentSchema.parseList(json['components']),
    );
  }

  /// Column span out of 12 grid units.
  final int width;

  /// Leading grid unit offset before this column (`0`–`11`).
  final int offset;

  /// Child components rendered inside this column.
  final List<FormioComponentSchema> components;
}
