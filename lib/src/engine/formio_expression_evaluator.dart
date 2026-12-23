import '../core/formio_decimal.dart';
import 'json_logic_evaluator.dart';

/// Safe, pure-Dart recursive-descent expression and template evaluator for
/// Form.io `calculateValue`, `customConditional`, `validate.custom`, and
/// `{{ item.field }}` templates.
///
/// Eliminates native QuickJS/FFI dependencies (`flutter_js`), ensuring full
/// Android 15+ 16KB ELF page alignment, WebAssembly compatibility, and zero
/// native heap leaks.
class FormioExpressionEvaluator {
  /// Creates a stateless safe expression evaluator.
  const FormioExpressionEvaluator();

  /// Evaluates a Form.io assignment expression (such as
  /// `value = data.price * data.qty;` or `show = data.country == 'SA'`) against
  /// [context] (`data`, `row`, `input`) and returns the assigned result.
  Object? evaluateAssignment(
    String expression,
    Map<String, Object?> context, {
    String targetVariable = 'value',
  }) {
    final trimmed = expression.trim();
    if (trimmed.isEmpty) return null;

    final statements = trimmed
        .split(';')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList(growable: false);
    if (statements.isEmpty) return null;

    final scope = Map<String, Object?>.of(context);
    Object? lastEvaluated;
    for (final stmt in statements) {
      var body = stmt;
      if (body.startsWith('return ')) {
        body = body.substring(7).trim();
        return evaluateExpression(body, scope);
      }
      final assignMatch = RegExp(
        r'^(?:var|let|const)?\s*([a-zA-Z_$][\w$]*)\s*=(?!=)\s*(.+)$',
      ).firstMatch(body);
      if (assignMatch != null) {
        final varName = assignMatch.group(1)!;
        final rhs = assignMatch.group(2)!;
        final val = evaluateExpression(rhs, scope);
        scope[varName] = val;
        lastEvaluated = val;
      } else {
        lastEvaluated = evaluateExpression(body, scope);
      }
    }
    return scope.containsKey(targetVariable)
        ? scope[targetVariable]
        : lastEvaluated;
  }

  /// Evaluates a pure expression [source] against [context].
  Object? evaluateExpression(String source, Map<String, Object?> context) {
    final tokens = _tokenize(source);
    if (tokens.isEmpty) return null;
    final parser = _ExprParser(tokens, context);
    return parser.parseTernary();
  }

  /// Interpolates `{{ path.to.value }}` placeholders inside [template] using
  /// [context], stripping HTML wrapper tags when [stripHtml] is `true`.
  static String interpolateTemplate(
    String template,
    Map<String, Object?> context, {
    bool stripHtml = true,
  }) {
    final replaced = template.replaceAllMapped(
      RegExp(r'\{\{\s*([a-zA-Z0-9_.$]+)\s*\}\}'),
      (match) {
        final path = match.group(1)!;
        final resolved = JsonLogicEvaluator.lookupPath(context, path);
        return resolved?.toString() ?? '';
      },
    );
    if (!stripHtml) return replaced;
    return replaced.replaceAll(RegExp(r'<[^>]*>'), '').trim();
  }

  static List<_Token> _tokenize(String input) {
    final tokens = <_Token>[];
    var i = 0;
    while (i < input.length) {
      final ch = input[i];
      if (ch.trim().isEmpty) {
        i++;
        continue;
      }
      if (ch == '"' || ch == "'") {
        final quote = ch;
        i++;
        final buf = StringBuffer();
        while (i < input.length && input[i] != quote) {
          if (input[i] == r'\' && i + 1 < input.length) {
            i++;
          }
          buf.write(input[i]);
          i++;
        }
        if (i < input.length) i++;
        tokens.add(_Token(_TokenKind.string, buf.toString()));
        continue;
      }
      if (_isDigit(ch) ||
          (ch == '.' && i + 1 < input.length && _isDigit(input[i + 1]))) {
        final start = i;
        var seenDot = false;
        while (i < input.length &&
            (_isDigit(input[i]) || (!seenDot && input[i] == '.'))) {
          if (input[i] == '.') seenDot = true;
          i++;
        }
        tokens.add(_Token(_TokenKind.number, input.substring(start, i)));
        continue;
      }
      if (_isIdentStart(ch)) {
        final start = i;
        while (i < input.length && _isIdentPart(input[i])) {
          i++;
        }
        tokens.add(_Token(_TokenKind.identifier, input.substring(start, i)));
        continue;
      }
      const threeCharOps = <String>{'===', '!=='};
      if (i + 3 <= input.length &&
          threeCharOps.contains(input.substring(i, i + 3))) {
        tokens.add(_Token(_TokenKind.op, input.substring(i, i + 3)));
        i += 3;
        continue;
      }
      const twoCharOps = <String>{'==', '!=', '>=', '<=', '&&', '||'};
      if (i + 2 <= input.length &&
          twoCharOps.contains(input.substring(i, i + 2))) {
        tokens.add(_Token(_TokenKind.op, input.substring(i, i + 2)));
        i += 2;
        continue;
      }
      tokens.add(_Token(_TokenKind.op, ch));
      i++;
    }
    return tokens;
  }

  static bool _isDigit(String c) {
    final u = c.codeUnitAt(0);
    return u >= 0x30 && u <= 0x39;
  }

  static bool _isIdentStart(String c) {
    final u = c.codeUnitAt(0);
    return (u >= 0x41 && u <= 0x5A) ||
        (u >= 0x61 && u <= 0x7A) ||
        u == 0x5F ||
        u == 0x24;
  }

  static bool _isIdentPart(String c) => _isIdentStart(c) || _isDigit(c);
}

enum _TokenKind { number, string, identifier, op }

class _Token {
  const _Token(this.kind, this.lexeme);
  final _TokenKind kind;
  final String lexeme;
}

class _ExprParser {
  _ExprParser(this._tokens, this._context);

  final List<_Token> _tokens;
  final Map<String, Object?> _context;
  int _pos = 0;

  _Token? get _peek => _pos < _tokens.length ? _tokens[_pos] : null;

  bool _matchOp(String op) {
    final current = _peek;
    if (current != null &&
        current.kind == _TokenKind.op &&
        current.lexeme == op) {
      _pos++;
      return true;
    }
    return false;
  }

  Object? parseTernary() {
    final condition = _parseLogicalOr();
    if (_matchOp('?')) {
      final whenTrue = parseTernary();
      _matchOp(':');
      final whenFalse = parseTernary();
      return JsonLogicEvaluator.isTruthy(condition) ? whenTrue : whenFalse;
    }
    return condition;
  }

  Object? _parseLogicalOr() {
    var left = _parseLogicalAnd();
    while (_matchOp('||')) {
      final right = _parseLogicalAnd();
      left = JsonLogicEvaluator.isTruthy(left) ? left : right;
    }
    return left;
  }

  Object? _parseLogicalAnd() {
    var left = _parseEquality();
    while (_matchOp('&&')) {
      final right = _parseEquality();
      left = !JsonLogicEvaluator.isTruthy(left) ? left : right;
    }
    return left;
  }

  Object? _parseEquality() {
    var left = _parseComparison();
    while (true) {
      if (_matchOp('==') || _matchOp('===')) {
        final right = _parseComparison();
        left = _equals(left, right);
      } else if (_matchOp('!=') || _matchOp('!==')) {
        final right = _parseComparison();
        left = !_equals(left, right);
      } else {
        break;
      }
    }
    return left;
  }

  Object? _parseComparison() {
    var left = _parseAdditive();
    while (true) {
      if (_matchOp('>')) {
        left = _compare(left, _parseAdditive(), (c) => c > 0);
      } else if (_matchOp('>=')) {
        left = _compare(left, _parseAdditive(), (c) => c >= 0);
      } else if (_matchOp('<')) {
        left = _compare(left, _parseAdditive(), (c) => c < 0);
      } else if (_matchOp('<=')) {
        left = _compare(left, _parseAdditive(), (c) => c <= 0);
      } else {
        break;
      }
    }
    return left;
  }

  Object? _parseAdditive() {
    var left = _parseMultiplicative();
    while (true) {
      if (_matchOp('+')) {
        final right = _parseMultiplicative();
        final decL = left is String ? null : FormioDecimal.tryParse(left);
        final decR = right is String ? null : FormioDecimal.tryParse(right);
        if (decL != null && decR != null) {
          left = _unwrap(decL + decR);
        } else if (left == null && decR != null) {
          left = _unwrap(decR);
        } else if (right == null && decL != null) {
          left = _unwrap(decL);
        } else {
          left = '${left ?? ''}${right ?? ''}';
        }
      } else if (_matchOp('-')) {
        final right = _parseMultiplicative();
        final decL = FormioDecimal.tryParse(left) ?? FormioDecimal.zero;
        final decR = FormioDecimal.tryParse(right) ?? FormioDecimal.zero;
        left = _unwrap(decL - decR);
      } else {
        break;
      }
    }
    return left;
  }

  Object? _parseMultiplicative() {
    var left = _parseUnary();
    while (true) {
      if (_matchOp('*')) {
        final right = _parseUnary();
        final decL = FormioDecimal.tryParse(left) ?? FormioDecimal.zero;
        final decR = FormioDecimal.tryParse(right) ?? FormioDecimal.zero;
        left = _unwrap(decL * decR);
      } else if (_matchOp('/')) {
        final right = _parseUnary();
        final decL = FormioDecimal.tryParse(left) ?? FormioDecimal.zero;
        final decR = FormioDecimal.tryParse(right);
        left = (decR == null || decR.isZero)
            ? null
            : _unwrap(decL.divide(decR));
      } else {
        break;
      }
    }
    return left;
  }

  Object? _parseUnary() {
    if (_matchOp('!')) {
      return !JsonLogicEvaluator.isTruthy(_parseUnary());
    }
    if (_matchOp('-')) {
      final val = FormioDecimal.tryParse(_parseUnary()) ?? FormioDecimal.zero;
      return _unwrap(-val);
    }
    if (_matchOp('+')) {
      final val = FormioDecimal.tryParse(_parseUnary()) ?? FormioDecimal.zero;
      return _unwrap(val);
    }
    return _parsePrimary();
  }

  Object? _parsePrimary() {
    if (_matchOp('(')) {
      final inner = parseTernary();
      _matchOp(')');
      return inner;
    }
    final tok = _peek;
    if (tok == null) return null;
    _pos++;

    switch (tok.kind) {
      case _TokenKind.number:
        final dec = FormioDecimal.tryParse(tok.lexeme);
        return dec == null ? 0 : _unwrap(dec);
      case _TokenKind.string:
        return tok.lexeme;
      case _TokenKind.identifier:
        if (tok.lexeme == 'true') return true;
        if (tok.lexeme == 'false') return false;
        if (tok.lexeme == 'null' || tok.lexeme == 'undefined') return null;

        final segments = <String>[tok.lexeme];
        while (_matchOp('.')) {
          final prop = _peek;
          if (prop != null && prop.kind == _TokenKind.identifier) {
            _pos++;
            segments.add(prop.lexeme);
          } else {
            break;
          }
        }
        return _resolveChain(segments);
      case _TokenKind.op:
        return null;
    }
  }

  Object? _resolveChain(List<String> segments) {
    if (segments.length >= 2 && segments.last == 'length') {
      final targetPath = segments.sublist(0, segments.length - 1).join('.');
      final target = JsonLogicEvaluator.lookupPath(_context, targetPath);
      if (target is String) return target.length;
      if (target is List) return target.length;
      if (target is Map) return target.length;
      return 0;
    }
    return JsonLogicEvaluator.lookupPath(_context, segments.join('.'));
  }

  static bool _equals(Object? a, Object? b) {
    if (a == null && b == null) return true;
    final decA = a is bool ? null : FormioDecimal.tryParse(a);
    final decB = b is bool ? null : FormioDecimal.tryParse(b);
    if (decA != null && decB != null) return decA == decB;
    return a?.toString() == b?.toString();
  }

  static bool _compare(Object? a, Object? b, bool Function(int) pred) {
    final decA = FormioDecimal.tryParse(a);
    final decB = FormioDecimal.tryParse(b);
    if (decA != null && decB != null) return pred(decA.compareTo(decB));
    if (a is String && b is String) return pred(a.compareTo(b));
    return false;
  }

  static Object _unwrap(FormioDecimal decimal) {
    if (decimal.scale == 0) {
      final asInt = int.tryParse(decimal.unscaled.toString());
      if (asInt != null) return asInt;
    }
    return decimal.format();
  }
}
