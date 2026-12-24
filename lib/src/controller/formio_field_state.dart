import 'package:flutter/foundation.dart';

import '../models/formio_select_option.dart';

/// Immutable snapshot of a single Form.io component's runtime state inside
/// `FormioController`.
@immutable
class FormioFieldState {
  /// Creates an immutable field state snapshot.
  const FormioFieldState({
    this.value,
    this.errorText,
    this.isVisible = true,
    this.isDisabled = false,
    this.isRequired,
    this.isTouched = false,
    this.isDirty = false,
    this.isLoadingOptions = false,
    this.remoteOptions,
  });

  /// Current bound value (`String`, `num`, `bool`, `Map`, `List`, or `null`).
  final Object? value;

  /// Active localized validation error message, or `null` when valid.
  final String? errorText;

  /// Whether this component is currently visible after evaluating conditionals.
  final bool isVisible;

  /// Whether user editing is disabled on this component.
  final bool isDisabled;

  /// Optional dynamic override for `validate.required` driven by Form.io `logic`.
  final bool? isRequired;

  /// Whether the user has interacted with or blurred this component.
  final bool isTouched;

  /// Whether [value] differs from the initial/default value.
  final bool isDirty;

  /// Whether remote options (`dataSrc: 'url'`) are currently being fetched.
  final bool isLoadingOptions;

  /// Asynchronously loaded options when `dataSrc` equals `'url'`.
  final List<FormioSelectOption>? remoteOptions;

  /// Creates a copy of this state with updated fields.
  ///
  /// Pass [clearError] as `true` to reset [errorText] to `null`, or
  /// [setValueNull] as `true` to clear [value] to `null`.
  FormioFieldState copyWith({
    Object? value,
    bool setValueNull = false,
    String? errorText,
    bool clearError = false,
    bool? isVisible,
    bool? isDisabled,
    bool? isRequired,
    bool? isTouched,
    bool? isDirty,
    bool? isLoadingOptions,
    List<FormioSelectOption>? remoteOptions,
  }) {
    return FormioFieldState(
      value: setValueNull ? null : (value ?? this.value),
      errorText: clearError ? null : (errorText ?? this.errorText),
      isVisible: isVisible ?? this.isVisible,
      isDisabled: isDisabled ?? this.isDisabled,
      isRequired: isRequired ?? this.isRequired,
      isTouched: isTouched ?? this.isTouched,
      isDirty: isDirty ?? this.isDirty,
      isLoadingOptions: isLoadingOptions ?? this.isLoadingOptions,
      remoteOptions: remoteOptions ?? this.remoteOptions,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FormioFieldState &&
          _deepValueEquals(other.value, value) &&
          other.errorText == errorText &&
          other.isVisible == isVisible &&
          other.isDisabled == isDisabled &&
          other.isRequired == isRequired &&
          other.isTouched == isTouched &&
          other.isDirty == isDirty &&
          other.isLoadingOptions == isLoadingOptions &&
          listEquals(other.remoteOptions, remoteOptions));

  @override
  int get hashCode => Object.hash(
    value is List || value is Map ? value.toString() : value,
    errorText,
    isVisible,
    isDisabled,
    isRequired,
    isTouched,
    isDirty,
    isLoadingOptions,
    remoteOptions == null ? null : Object.hashAll(remoteOptions!),
  );

  static bool _deepValueEquals(Object? a, Object? b) {
    if (identical(a, b)) return true;
    if (a is List && b is List) return listEquals(a, b);
    if (a is Map && b is Map) return mapEquals(a, b);
    return a == b;
  }
}
