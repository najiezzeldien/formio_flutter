import 'formio_custom_function.dart';
import 'formio_js_interpreter.dart';
import 'json_logic_evaluator.dart';

/// Safe, pure-Dart expression, multi-line JavaScript subset, `moment(...)`, and
/// template evaluator for Form.io `calculateValue`, `customConditional`,
/// `validate.custom`, and `{{ item.field }}` templates.
///
/// Supports multi-line control flow (`if`/`else`, `for`, `for..of`, `while`),
/// closures and array reducers (`data.items.reduce(...)`, `.map`, `.filter`),
/// Moment.js date arithmetic (`moment(a).diff(moment(b), 'days')`, `.add`,
/// `.isBefore`, `.format`), `Math.*`, `RegExp`, exact `FormioDecimal` monetary
/// arithmetic, `tafqeet(...)`, and host-registered [customFunctions] — all
/// under a deterministic [maxExecutionSteps] budget with zero native JS/FFI
/// dependencies (100% compatible with Android 15/16 16KB ELF pages and WASM).
class FormioExpressionEvaluator {
  /// Creates a safe pure-Dart expression evaluator with optional
  /// [customFunctions] and deterministic operation budget [maxExecutionSteps].
  const FormioExpressionEvaluator({
    this.customFunctions = const <String, FormioCustomFunction>{},
    this.maxExecutionSteps = 4000,
  });

  /// Host-supplied pure-Dart functions callable directly inside Form.io
  /// JavaScript expressions (for example `workingDays(data.from, data.to)`).
  final Map<String, FormioCustomFunction> customFunctions;

  /// Maximum AST operations permitted per script evaluation before aborting
  /// safely (prevents runaway `while (true)` scripts from blocking the UI).
  final int maxExecutionSteps;

  FormioJsInterpreter get _interpreter => FormioJsInterpreter(
    maxSteps: maxExecutionSteps,
    customFunctions: customFunctions,
  );

  /// Evaluates a Form.io script or assignment expression (such as
  /// `value = data.price * data.qty;`, `value = moment(data.to).diff(moment(data.from), 'days');`,
  /// or multi-line `if / for` scripts) against [context] (`data`, `row`,
  /// `input`) and returns the assigned [targetVariable] or returned result.
  Object? evaluateAssignment(
    String expression,
    Map<String, Object?> context, {
    String targetVariable = 'value',
  }) {
    final trimmed = expression.trim();
    if (trimmed.isEmpty) return null;
    try {
      return _interpreter.executeProgram(
        trimmed,
        context,
        targetVariable: targetVariable,
      );
    } on Object {
      return null;
    }
  }

  /// Evaluates a pure expression or script [source] against [context].
  Object? evaluateExpression(String source, Map<String, Object?> context) {
    final trimmed = source.trim();
    if (trimmed.isEmpty) return null;
    try {
      return _interpreter.executeProgram(trimmed, context);
    } on Object {
      return null;
    }
  }

  static final RegExp _templatePlaceholderRegex = RegExp(
    r'\{\{\s*([a-zA-Z0-9_.$]+)\s*\}\}',
  );
  static final RegExp _htmlTagStripRegex = RegExp(r'<[^>]*>');

  /// Interpolates `{{ path.to.value }}` placeholders inside [template] using
  /// [context], stripping HTML wrapper tags when [stripHtml] is `true`.
  static String interpolateTemplate(
    String template,
    Map<String, Object?> context, {
    bool stripHtml = true,
  }) {
    final source = stripHtml && template.contains('<')
        ? template.replaceAll(_htmlTagStripRegex, '')
        : template;
    final replaced = source.replaceAllMapped(_templatePlaceholderRegex, (
      match,
    ) {
      final path = match.group(1)!;
      final resolved = JsonLogicEvaluator.lookupPath(context, path);
      return resolved?.toString() ?? '';
    });
    return stripHtml ? replaced.trim() : replaced;
  }
}
