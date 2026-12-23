import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'formio_component_schema.dart';
import 'formio_display_mode.dart';

/// Root immutable representation of a Form.io JSON form or wizard definition.
@immutable
class FormioSchema {
  /// Creates a root [FormioSchema] with top-level [components] and [display].
  const FormioSchema({
    required this.components,
    this.id,
    this.title = '',
    this.name = '',
    this.path = '',
    this.display = FormioDisplayMode.form,
    this.raw = const <String, Object?>{},
  });

  /// Parses a [FormioSchema] from a decoded JSON map.
  factory FormioSchema.fromJson(Map<String, Object?> json) {
    return FormioSchema(
      id: (json['_id'] ?? json['id'])?.toString(),
      title: (json['title'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      path: (json['path'] ?? '').toString(),
      display: FormioDisplayMode.fromJson(json['display']),
      components: FormioComponentSchema.parseList(json['components']),
      raw: json,
    );
  }

  /// Decodes a JSON string into a [FormioSchema].
  ///
  /// Throws a [FormatException] if [jsonSource] is not a JSON object.
  factory FormioSchema.fromJsonString(String jsonSource) {
    final decoded = jsonDecode(jsonSource);
    if (decoded is Map<String, Object?>) {
      return FormioSchema.fromJson(decoded);
    }
    if (decoded is Map) {
      return FormioSchema.fromJson(
        decoded.map((k, v) => MapEntry<String, Object?>(k.toString(), v)),
      );
    }
    throw const FormatException('Form.io schema root must be a JSON object.');
  }

  /// Optional Form.io document identifier (`_id` or `id`).
  final String? id;

  /// Human-readable form title.
  final String title;

  /// Machine-friendly form name.
  final String name;

  /// Form API path slug.
  final String path;

  /// Presentation mode (`form`, `wizard`, or `pdf`).
  final FormioDisplayMode display;

  /// Top-level component tree.
  final List<FormioComponentSchema> components;

  /// Raw decoded root JSON map.
  final Map<String, Object?> raw;

  /// Whether this schema renders as a multi-step wizard.
  bool get isWizard =>
      display == FormioDisplayMode.wizard && wizardPages.isNotEmpty;

  /// Wizard page panels extracted from [components] when [display] is
  /// [FormioDisplayMode.wizard].
  List<FormioComponentSchema> get wizardPages {
    if (display != FormioDisplayMode.wizard) {
      return const <FormioComponentSchema>[];
    }
    final panels = components
        .where((c) => c.type == 'panel' && !c.hidden)
        .toList(growable: false);
    if (panels.isNotEmpty) return panels;
    if (components.isEmpty) return const <FormioComponentSchema>[];
    return <FormioComponentSchema>[
      FormioComponentSchema(
        key: 'page_1',
        type: 'panel',
        label: title,
        input: false,
        components: components,
      ),
    ];
  }

  /// Returns a translated copy of this schema using [dictionary] phrase pairs.
  FormioSchema localize(Map<String, String> dictionary) {
    if (dictionary.isEmpty) return this;
    return FormioSchema(
      id: id,
      title: dictionary[title] ?? title,
      name: name,
      path: path,
      display: display,
      components: components
          .map((c) => c.localize(dictionary))
          .toList(growable: false),
      raw: raw,
    );
  }

  /// Collects all data-bound leaf and container components in depth-first order.
  ///
  /// Components nested inside `datagrid` or `editgrid` rows are excluded from
  /// the root flat map because their values live inside each row's map.
  List<FormioComponentSchema> flattenDataComponents() {
    final result = <FormioComponentSchema>[];
    void visit(List<FormioComponentSchema> nodes) {
      for (final node in nodes) {
        if (node.input && node.key.isNotEmpty) {
          result.add(node);
        }
        if (node.isRepeatingGrid) {
          continue;
        }
        if (node.components.isNotEmpty) {
          visit(node.components);
        }
        for (final column in node.columns) {
          visit(column.components);
        }
        for (final row in node.tableRows) {
          for (final cell in row) {
            visit(cell);
          }
        }
      }
    }

    visit(components);
    return result;
  }
}
