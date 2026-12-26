import 'package:flutter/foundation.dart';

/// Selectable item inside a Form.io `select`, `radio`, or `selectboxes` field.
@immutable
class FormioSelectOption {
  /// Creates an immutable option with a wire [value] and user-facing [label].
  const FormioSelectOption({
    required this.value,
    required this.label,
    this.disabled = false,
    this.raw = const <String, Object?>{},
  });

  /// Parses an option from a Form.io `values` entry or remote JSON map.
  factory FormioSelectOption.fromJson(
    Map<String, Object?> json, {
    String valueProperty = 'value',
    String labelProperty = 'label',
  }) {
    final rawValue =
        (valueProperty.isEmpty ? json : json[valueProperty]) ??
        json['value'] ??
        json['Id'] ??
        json['id'] ??
        '';
    final rawLabel =
        json[labelProperty] ??
        json['label'] ??
        json['Name'] ??
        json['name'] ??
        (rawValue is Map ? '' : rawValue);
    return FormioSelectOption(
      value: rawValue,
      label: rawLabel.toString(),
      disabled: json['disabled'] == true,
      raw: json,
    );
  }

  /// Wire value stored in the submission payload when selected.
  final Object value;

  /// Human-readable label shown to the user.
  final String label;

  /// Whether selection of this option is disabled.
  final bool disabled;

  /// Underlying raw JSON map for template interpolation (such as `{{ item.code }}`).
  final Map<String, Object?> raw;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FormioSelectOption &&
          other.value.toString() == value.toString() &&
          other.label == label &&
          other.disabled == disabled);

  @override
  int get hashCode => Object.hash(value.toString(), label, disabled);
}
