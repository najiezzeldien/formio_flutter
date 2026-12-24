/// Signature for a pure-Dart custom function callable inside Form.io
/// `calculateValue`, `customConditional`, and `validate.custom` expressions.
///
/// Register custom functions on `FormioExpressionEvaluator`, `FormioValidator`,
/// `FormioController`, `FormioForm`, or `FormioSubmissionViewer` to expose
/// domain helpers (such as custom working-day calendars or ERP lookups) across
/// all platforms including WebAssembly without native JS engines.
typedef FormioCustomFunction = Object? Function(List<Object?> args);
