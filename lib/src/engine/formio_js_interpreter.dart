import 'dart:convert';
import 'dart:math' as math;

import '../core/formio_decimal.dart';
import '../core/formio_rounding_mode.dart';
import '../core/formio_tafqeet.dart';
import '../core/western_digits_normalizer.dart';
import 'formio_custom_function.dart';
import 'formio_js_date_value.dart';
import 'formio_moment_value.dart';
import 'json_logic_evaluator.dart';

/// Bounded, cached, pure-Dart interpreter for Form.io JavaScript scripts
/// (`calculateValue`, `customConditional`, `validate.custom`).
///
/// Compiles scripts once into an immutable AST cache and executes them under a
/// strict operation budget so untrusted schemas can never block the UI isolate.
class FormioJsInterpreter {
  /// Creates an interpreter with an operation budget [maxSteps] and optional
  /// [customFunctions].
  const FormioJsInterpreter({
    this.maxSteps = 4000,
    this.maxCallDepth = 28,
    this.customFunctions = const <String, FormioCustomFunction>{},
  });

  /// Maximum AST operations permitted per evaluation before aborting safely.
  final int maxSteps;

  /// Maximum nested function/closure call depth permitted.
  final int maxCallDepth;

  /// Host-registered pure-Dart functions callable from Form.io scripts.
  final Map<String, FormioCustomFunction> customFunctions;

  static const int _maxCachedPrograms = 128;
  static const int _maxCollectionSize = 2048;
  static const int _maxStringLength = 65536;
  static final Map<String, _BlockStmt> _programCache = <String, _BlockStmt>{};

  /// Executes a multi-statement Form.io script against [context] and returns
  /// the final `return` value, the assigned [targetVariable], or the last
  /// evaluated expression.
  Object? executeProgram(
    String source,
    Map<String, Object?> context, {
    String? targetVariable,
  }) {
    final trimmed = source.trim();
    if (trimmed.isEmpty) return null;

    final program = _compileCached(trimmed);
    final rootScope = _JsScope.root(context);
    final runner = _JsRunner(
      maxSteps: maxSteps,
      maxCallDepth: maxCallDepth,
      customFunctions: customFunctions,
    );

    final outcome = runner.execBlock(
      program,
      rootScope,
      createChildScope: false,
    );
    if (outcome.kind == _SignalKind.returned) {
      return _sanitizeOutput(outcome.value);
    }
    if (targetVariable != null && rootScope.hasOwn(targetVariable)) {
      return _sanitizeOutput(rootScope.get(targetVariable));
    }
    return _sanitizeOutput(runner.lastExpressionValue);
  }

  static _BlockStmt _compileCached(String source) {
    final cached = _programCache[source];
    if (cached != null) return cached;
    final tokens = _JsLexer(source).tokenize();
    final parsed = _JsParser(tokens).parseProgram();
    if (_programCache.length >= _maxCachedPrograms) {
      _programCache.remove(_programCache.keys.first);
    }
    _programCache[source] = parsed;
    return parsed;
  }

  static Object? _sanitizeOutput(Object? raw) {
    if (raw is FormioDecimal) return raw.toJsonValue();
    if (raw is FormioJsDateValue) {
      final dt = raw.dateTime;
      return dt == null
          ? null
          : WesternDigitsNormalizer.normalize(dt.toUtc().toIso8601String());
    }
    if (raw is FormioMomentValue) {
      final dt = raw.dateTime;
      return (!raw.isValidMoment || dt == null)
          ? null
          : WesternDigitsNormalizer.normalize(dt.toUtc().toIso8601String());
    }
    if (raw is _JsCallable || raw is _BuiltinNamespace) return null;
    if (raw is List) {
      return raw.map(_sanitizeOutput).toList(growable: false);
    }
    if (raw is Map) {
      return <String, Object?>{
        for (final entry in raw.entries)
          entry.key.toString(): _sanitizeOutput(entry.value),
      };
    }
    return raw;
  }
}

class _BudgetExceededException implements Exception {
  const _BudgetExceededException();
}

enum _TokKind { number, string, regex, ident, keyword, punct, eof }

class _Tok {
  const _Tok(
    this.kind,
    this.lexeme, {
    this.flags = '',
    this.newlineBefore = false,
  });

  final _TokKind kind;
  final String lexeme;
  final String flags;
  final bool newlineBefore;
}

class _JsLexer {
  _JsLexer(this._src);

  final String _src;
  int _i = 0;

  static const Set<String> _keywords = <String>{
    'var',
    'let',
    'const',
    'if',
    'else',
    'for',
    'while',
    'do',
    'function',
    'return',
    'break',
    'continue',
    'new',
    'typeof',
    'in',
    'of',
    'true',
    'false',
    'null',
    'undefined',
    'void',
  };

  static const Set<String> _threeOps = <String>{'===', '!==', '...'};
  static const Set<String> _twoOps = <String>{
    '=>',
    '?.',
    '??',
    '==',
    '!=',
    '<=',
    '>=',
    '&&',
    '||',
    '++',
    '--',
    '+=',
    '-=',
    '*=',
    '/=',
    '%=',
  };

  List<_Tok> tokenize() {
    final out = <_Tok>[];
    var sawNewline = false;

    while (_i < _src.length) {
      final ch = _src[_i];
      if (ch == '\n' || ch == '\r') {
        sawNewline = true;
        _i++;
        continue;
      }
      if (ch == ' ' || ch == '\t' || ch == '\u00A0') {
        _i++;
        continue;
      }
      // Single-line comment
      if (ch == '/' && _i + 1 < _src.length && _src[_i + 1] == '/') {
        _i += 2;
        while (_i < _src.length && _src[_i] != '\n' && _src[_i] != '\r') {
          _i++;
        }
        continue;
      }
      // Block comment
      if (ch == '/' && _i + 1 < _src.length && _src[_i + 1] == '*') {
        _i += 2;
        while (_i + 1 < _src.length &&
            !(_src[_i] == '*' && _src[_i + 1] == '/')) {
          if (_src[_i] == '\n' || _src[_i] == '\r') sawNewline = true;
          _i++;
        }
        _i = (_i + 2 <= _src.length) ? _i + 2 : _src.length;
        continue;
      }

      final nl = sawNewline;
      sawNewline = false;

      if (ch == '"' || ch == "'") {
        out.add(_readQuotedString(ch, nl));
        continue;
      }
      if (ch == '`') {
        _appendTemplateTokens(out, nl);
        continue;
      }
      if (ch == '/' && _canStartRegex(out.isEmpty ? null : out.last)) {
        final rx = _tryReadRegex(nl);
        if (rx != null) {
          out.add(rx);
          continue;
        }
      }
      if (_isDigit(ch) ||
          (ch == '.' && _i + 1 < _src.length && _isDigit(_src[_i + 1]))) {
        out.add(_readNumber(nl));
        continue;
      }
      if (_isIdentStart(ch)) {
        final start = _i;
        while (_i < _src.length && _isIdentPart(_src[_i])) {
          _i++;
        }
        final word = _src.substring(start, _i);
        out.add(
          _Tok(
            _keywords.contains(word) ? _TokKind.keyword : _TokKind.ident,
            word,
            newlineBefore: nl,
          ),
        );
        continue;
      }
      // Optional chaining `?.` vs ternary `? .5`
      if (ch == '?' &&
          _i + 1 < _src.length &&
          _src[_i + 1] == '.' &&
          (_i + 2 >= _src.length || !_isDigit(_src[_i + 2]))) {
        out.add(_Tok(_TokKind.punct, '?.', newlineBefore: nl));
        _i += 2;
        continue;
      }
      if (_i + 3 <= _src.length &&
          _threeOps.contains(_src.substring(_i, _i + 3))) {
        out.add(
          _Tok(_TokKind.punct, _src.substring(_i, _i + 3), newlineBefore: nl),
        );
        _i += 3;
        continue;
      }
      if (_i + 2 <= _src.length &&
          _twoOps.contains(_src.substring(_i, _i + 2))) {
        out.add(
          _Tok(_TokKind.punct, _src.substring(_i, _i + 2), newlineBefore: nl),
        );
        _i += 2;
        continue;
      }
      out.add(_Tok(_TokKind.punct, ch, newlineBefore: nl));
      _i++;
    }

    out.add(_Tok(_TokKind.eof, '', newlineBefore: sawNewline));
    return out;
  }

  _Tok _readQuotedString(String quote, bool nl) {
    _i++;
    final buf = StringBuffer();
    while (_i < _src.length && _src[_i] != quote) {
      if (_src[_i] == r'\' && _i + 1 < _src.length) {
        _i++;
        buf.write(_unescape(_src[_i]));
      } else {
        buf.write(_src[_i]);
      }
      _i++;
    }
    if (_i < _src.length) _i++;
    return _Tok(_TokKind.string, buf.toString(), newlineBefore: nl);
  }

  /// Desugars `` `prefix ${expr} suffix` `` into `("prefix " + (expr) + " suffix")`.
  void _appendTemplateTokens(List<_Tok> out, bool nl) {
    _i++; // skip opening `
    out.add(_Tok(_TokKind.punct, '(', newlineBefore: nl));
    out.add(const _Tok(_TokKind.string, ''));
    final literal = StringBuffer();

    void flushLiteral() {
      if (literal.isEmpty) return;
      out
        ..add(const _Tok(_TokKind.punct, '+'))
        ..add(_Tok(_TokKind.string, literal.toString()));
      literal.clear();
    }

    while (_i < _src.length && _src[_i] != '`') {
      if (_src[_i] == r'\' && _i + 1 < _src.length) {
        _i++;
        literal.write(_unescape(_src[_i]));
        _i++;
        continue;
      }
      if (_src[_i] == r'$' && _i + 1 < _src.length && _src[_i + 1] == '{') {
        flushLiteral();
        _i += 2;
        var braceDepth = 1;
        final exprStart = _i;
        while (_i < _src.length && braceDepth > 0) {
          final c = _src[_i];
          if (c == '"' || c == "'") {
            final q = c;
            _i++;
            while (_i < _src.length && _src[_i] != q) {
              if (_src[_i] == r'\') _i++;
              _i++;
            }
          } else if (c == '{') {
            braceDepth++;
          } else if (c == '}') {
            braceDepth--;
            if (braceDepth == 0) break;
          }
          _i++;
        }
        final innerSrc = _src.substring(exprStart, _i);
        if (_i < _src.length && _src[_i] == '}') _i++;
        final innerTokens = _JsLexer(innerSrc).tokenize();
        out
          ..add(const _Tok(_TokKind.punct, '+'))
          ..add(const _Tok(_TokKind.punct, '('));
        for (final t in innerTokens) {
          if (t.kind != _TokKind.eof) out.add(t);
        }
        out.add(const _Tok(_TokKind.punct, ')'));
        continue;
      }
      literal.write(_src[_i]);
      _i++;
    }
    flushLiteral();
    if (_i < _src.length && _src[_i] == '`') _i++;
    out.add(const _Tok(_TokKind.punct, ')'));
  }

  static bool _canStartRegex(_Tok? prev) {
    if (prev == null) return true;
    if (prev.kind == _TokKind.keyword) {
      return prev.lexeme != 'true' &&
          prev.lexeme != 'false' &&
          prev.lexeme != 'null' &&
          prev.lexeme != 'undefined';
    }
    if (prev.kind == _TokKind.punct) {
      return prev.lexeme != ')' &&
          prev.lexeme != ']' &&
          prev.lexeme != '}' &&
          prev.lexeme != '++' &&
          prev.lexeme != '--';
    }
    return false;
  }

  _Tok? _tryReadRegex(bool nl) {
    final saved = _i;
    _i++; // skip '/'
    final pattern = StringBuffer();
    var inClass = false;
    var closed = false;
    while (_i < _src.length) {
      final c = _src[_i];
      if (c == '\n' || c == '\r') break;
      if (c == r'\' && _i + 1 < _src.length) {
        pattern
          ..write(c)
          ..write(_src[_i + 1]);
        _i += 2;
        continue;
      }
      if (c == '[') inClass = true;
      if (c == ']') inClass = false;
      if (c == '/' && !inClass) {
        closed = true;
        _i++;
        break;
      }
      pattern.write(c);
      _i++;
    }
    if (!closed || pattern.isEmpty) {
      _i = saved;
      return null;
    }
    final flags = StringBuffer();
    while (_i < _src.length && _isIdentStart(_src[_i])) {
      flags.write(_src[_i]);
      _i++;
    }
    return _Tok(
      _TokKind.regex,
      pattern.toString(),
      flags: flags.toString(),
      newlineBefore: nl,
    );
  }

  _Tok _readNumber(bool nl) {
    final start = _i;
    var seenDot = false;
    while (_i < _src.length &&
        (_isDigit(_src[_i]) || (!seenDot && _src[_i] == '.'))) {
      if (_src[_i] == '.') seenDot = true;
      _i++;
    }
    if (_i < _src.length && (_src[_i] == 'e' || _src[_i] == 'E')) {
      final expPos = _i;
      _i++;
      if (_i < _src.length && (_src[_i] == '+' || _src[_i] == '-')) _i++;
      if (_i < _src.length && _isDigit(_src[_i])) {
        while (_i < _src.length && _isDigit(_src[_i])) {
          _i++;
        }
      } else {
        _i = expPos;
      }
    }
    return _Tok(_TokKind.number, _src.substring(start, _i), newlineBefore: nl);
  }

  static String _unescape(String c) => switch (c) {
    'n' => '\n',
    'r' => '\r',
    't' => '\t',
    '0' => '\x00',
    _ => c,
  };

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

// ───────────────────────────── AST Nodes ─────────────────────────────

sealed class _Stmt {
  const _Stmt();
}

class _BlockStmt extends _Stmt {
  const _BlockStmt(this.statements);
  final List<_Stmt> statements;
}

class _VarDeclStmt extends _Stmt {
  const _VarDeclStmt(this.declarations);
  final List<({String name, _Expr? init})> declarations;
}

class _IfStmt extends _Stmt {
  const _IfStmt(this.condition, this.thenBranch, this.elseBranch);
  final _Expr condition;
  final _Stmt thenBranch;
  final _Stmt? elseBranch;
}

class _WhileStmt extends _Stmt {
  const _WhileStmt(this.condition, this.body, {this.isDoWhile = false});
  final _Expr condition;
  final _Stmt body;
  final bool isDoWhile;
}

class _ForStmt extends _Stmt {
  const _ForStmt({required this.body, this.init, this.condition, this.update});
  final _Stmt? init;
  final _Expr? condition;
  final _Expr? update;
  final _Stmt body;
}

class _ForEachStmt extends _Stmt {
  const _ForEachStmt({
    required this.varName,
    required this.iterable,
    required this.body,
    required this.isForIn,
  });
  final String varName;
  final _Expr iterable;
  final _Stmt body;
  final bool isForIn;
}

class _FuncDeclStmt extends _Stmt {
  const _FuncDeclStmt(this.name, this.params, this.body);
  final String name;
  final List<String> params;
  final _BlockStmt body;
}

class _ReturnStmt extends _Stmt {
  const _ReturnStmt(this.value);
  final _Expr? value;
}

class _BreakStmt extends _Stmt {
  const _BreakStmt();
}

class _ContinueStmt extends _Stmt {
  const _ContinueStmt();
}

class _ExprStmt extends _Stmt {
  const _ExprStmt(this.expr);
  final _Expr expr;
}

sealed class _Expr {
  const _Expr();
}

class _LiteralExpr extends _Expr {
  const _LiteralExpr(this.value);
  final Object? value;
}

class _RegexLiteralExpr extends _Expr {
  const _RegexLiteralExpr(this.pattern, this.flags);
  final String pattern;
  final String flags;
}

class _IdentExpr extends _Expr {
  const _IdentExpr(this.name);
  final String name;
}

class _ArrayExpr extends _Expr {
  const _ArrayExpr(this.elements);
  final List<({bool spread, _Expr expr})> elements;
}

class _ObjectExpr extends _Expr {
  const _ObjectExpr(this.entries);
  final List<({String key, _Expr value})> entries;
}

class _UnaryExpr extends _Expr {
  const _UnaryExpr(this.op, this.operand);
  final String op;
  final _Expr operand;
}

class _UpdateExpr extends _Expr {
  const _UpdateExpr(this.op, this.target, {required this.prefix});
  final String op;
  final _Expr target;
  final bool prefix;
}

class _BinaryExpr extends _Expr {
  const _BinaryExpr(this.op, this.left, this.right);
  final String op;
  final _Expr left;
  final _Expr right;
}

class _TernaryExpr extends _Expr {
  const _TernaryExpr(this.condition, this.whenTrue, this.whenFalse);
  final _Expr condition;
  final _Expr whenTrue;
  final _Expr whenFalse;
}

class _AssignExpr extends _Expr {
  const _AssignExpr(this.op, this.target, this.value);
  final String op;
  final _Expr target;
  final _Expr value;
}

class _MemberExpr extends _Expr {
  const _MemberExpr(
    this.object,
    this.property, {
    required this.computed,
    required this.optional,
  });
  final _Expr object;
  final _Expr property;
  final bool computed;
  final bool optional;
}

class _CallExpr extends _Expr {
  const _CallExpr(this.callee, this.args, {this.isNew = false});
  final _Expr callee;
  final List<_Expr> args;
  final bool isNew;
}

class _FuncExpr extends _Expr {
  const _FuncExpr(this.params, this.body);
  final List<String> params;
  final _BlockStmt body;
}

// ───────────────────────────── Parser ─────────────────────────────

class _JsParser {
  _JsParser(this._tokens);

  final List<_Tok> _tokens;
  int _pos = 0;

  _Tok get _cur => _pos < _tokens.length ? _tokens[_pos] : _tokens.last;

  bool get _atEnd => _cur.kind == _TokKind.eof;

  bool _checkPunct(String p) => _cur.kind == _TokKind.punct && _cur.lexeme == p;

  bool _checkKw(String kw) =>
      _cur.kind == _TokKind.keyword && _cur.lexeme == kw;

  bool _matchPunct(String p) {
    if (_checkPunct(p)) {
      _pos++;
      return true;
    }
    return false;
  }

  bool _matchKw(String kw) {
    if (_checkKw(kw)) {
      _pos++;
      return true;
    }
    return false;
  }

  void _consumeSemicolonIfPresent() {
    while (_matchPunct(';')) {}
  }

  _BlockStmt parseProgram() {
    final stmts = <_Stmt>[];
    while (!_atEnd) {
      if (_matchPunct(';')) continue;
      final stmt = _parseStatement();
      if (stmt != null) stmts.add(stmt);
      _consumeSemicolonIfPresent();
    }
    return _BlockStmt(stmts);
  }

  _Stmt? _parseStatement() {
    if (_atEnd) return null;
    if (_checkPunct('{')) return _parseBlock();
    if (_checkKw('var') || _checkKw('let') || _checkKw('const')) {
      _pos++;
      return _parseVarDecl();
    }
    if (_matchKw('if')) return _parseIf();
    if (_matchKw('while')) return _parseWhile();
    if (_matchKw('do')) return _parseDoWhile();
    if (_matchKw('for')) return _parseFor();
    if (_checkKw('function') &&
        _pos + 1 < _tokens.length &&
        _tokens[_pos + 1].kind == _TokKind.ident) {
      _pos++;
      return _parseFuncDecl();
    }
    if (_matchKw('return')) {
      if (_atEnd ||
          _checkPunct(';') ||
          _checkPunct('}') ||
          _cur.newlineBefore) {
        return const _ReturnStmt(null);
      }
      return _ReturnStmt(_parseExpression());
    }
    if (_matchKw('break')) return const _BreakStmt();
    if (_matchKw('continue')) return const _ContinueStmt();

    final expr = _parseExpression();
    return _ExprStmt(expr);
  }

  _BlockStmt _parseBlock() {
    _matchPunct('{');
    final stmts = <_Stmt>[];
    while (!_atEnd && !_checkPunct('}')) {
      if (_matchPunct(';')) continue;
      final s = _parseStatement();
      if (s != null) stmts.add(s);
      _consumeSemicolonIfPresent();
    }
    _matchPunct('}');
    return _BlockStmt(stmts);
  }

  _VarDeclStmt _parseVarDecl() {
    final decls = <({String name, _Expr? init})>[];
    do {
      final nameTok = _cur;
      if (nameTok.kind != _TokKind.ident && nameTok.kind != _TokKind.keyword) {
        break;
      }
      _pos++;
      final init = _matchPunct('=') ? _parseAssignment() : null;
      decls.add((name: nameTok.lexeme, init: init));
    } while (_matchPunct(','));
    return _VarDeclStmt(decls);
  }

  _Stmt _parseIf() {
    _matchPunct('(');
    final cond = _parseExpression();
    _matchPunct(')');
    final thenBranch = _parseStatement() ?? const _BlockStmt(<_Stmt>[]);
    _consumeSemicolonIfPresent();
    final elseBranch = _matchKw('else')
        ? (_parseStatement() ?? const _BlockStmt(<_Stmt>[]))
        : null;
    return _IfStmt(cond, thenBranch, elseBranch);
  }

  _Stmt _parseWhile() {
    _matchPunct('(');
    final cond = _parseExpression();
    _matchPunct(')');
    final body = _parseStatement() ?? const _BlockStmt(<_Stmt>[]);
    return _WhileStmt(cond, body);
  }

  _Stmt _parseDoWhile() {
    final body = _parseStatement() ?? const _BlockStmt(<_Stmt>[]);
    _consumeSemicolonIfPresent();
    _matchKw('while');
    _matchPunct('(');
    final cond = _parseExpression();
    _matchPunct(')');
    return _WhileStmt(cond, body, isDoWhile: true);
  }

  _Stmt _parseFor() {
    _matchPunct('(');
    // Check for `for (var x of expr)` / `for (var x in expr)` / `for (x of expr)`
    final savedPos = _pos;
    if (_checkKw('var') || _checkKw('let') || _checkKw('const')) {
      _pos++;
    }
    if (_cur.kind == _TokKind.ident) {
      final varName = _cur.lexeme;
      _pos++;
      if (_matchKw('of') || _matchKw('in')) {
        final isForIn = _tokens[_pos - 1].lexeme == 'in';
        final iterable = _parseExpression();
        _matchPunct(')');
        final body = _parseStatement() ?? const _BlockStmt(<_Stmt>[]);
        return _ForEachStmt(
          varName: varName,
          iterable: iterable,
          body: body,
          isForIn: isForIn,
        );
      }
    }
    _pos = savedPos;

    _Stmt? init;
    if (!_matchPunct(';')) {
      if (_checkKw('var') || _checkKw('let') || _checkKw('const')) {
        _pos++;
        init = _parseVarDecl();
      } else {
        init = _ExprStmt(_parseExpression());
      }
      _matchPunct(';');
    }
    _Expr? cond;
    if (!_matchPunct(';')) {
      cond = _parseExpression();
      _matchPunct(';');
    }
    _Expr? update;
    if (!_checkPunct(')')) {
      update = _parseExpression();
    }
    _matchPunct(')');
    final body = _parseStatement() ?? const _BlockStmt(<_Stmt>[]);
    return _ForStmt(init: init, condition: cond, update: update, body: body);
  }

  _FuncDeclStmt _parseFuncDecl() {
    final name = _cur.lexeme;
    _pos++;
    final params = _parseParamList();
    final body = _parseBlock();
    return _FuncDeclStmt(name, params, body);
  }

  List<String> _parseParamList() {
    final params = <String>[];
    _matchPunct('(');
    while (!_atEnd && !_checkPunct(')')) {
      if (_cur.kind == _TokKind.ident || _cur.kind == _TokKind.keyword) {
        params.add(_cur.lexeme);
        _pos++;
      }
      if (!_matchPunct(',')) break;
    }
    _matchPunct(')');
    return params;
  }

  _Expr _parseExpression() => _parseAssignment();

  _Expr _parseAssignment() {
    // Single-parameter arrow function `x => ...`
    if (_cur.kind == _TokKind.ident &&
        _pos + 1 < _tokens.length &&
        _tokens[_pos + 1].kind == _TokKind.punct &&
        _tokens[_pos + 1].lexeme == '=>') {
      final param = _cur.lexeme;
      _pos += 2;
      return _parseArrowBody(<String>[param]);
    }

    // Parenthesized arrow function `(a, b) => ...` or `() => ...`
    final arrowParams = _tryParseArrowParamList();
    if (arrowParams != null) {
      return _parseArrowBody(arrowParams);
    }

    final left = _parseTernary();
    if (_cur.kind == _TokKind.punct) {
      const assignOps = <String>{'=', '+=', '-=', '*=', '/=', '%='};
      if (assignOps.contains(_cur.lexeme)) {
        final op = _cur.lexeme;
        _pos++;
        final rhs = _parseAssignment();
        return _AssignExpr(op, left, rhs);
      }
    }
    return left;
  }

  List<String>? _tryParseArrowParamList() {
    if (!_checkPunct('(')) return null;
    final saved = _pos;
    _pos++;
    final params = <String>[];
    var valid = true;
    while (!_atEnd && !_checkPunct(')')) {
      if (_cur.kind == _TokKind.ident) {
        params.add(_cur.lexeme);
        _pos++;
        if (!_checkPunct(')') && !_matchPunct(',')) {
          valid = false;
          break;
        }
      } else {
        valid = false;
        break;
      }
    }
    if (valid && _matchPunct(')') && _matchPunct('=>')) {
      return params;
    }
    _pos = saved;
    return null;
  }

  _FuncExpr _parseArrowBody(List<String> params) {
    if (_checkPunct('{')) {
      return _FuncExpr(params, _parseBlock());
    }
    final expr = _parseAssignment();
    return _FuncExpr(params, _BlockStmt(<_Stmt>[_ReturnStmt(expr)]));
  }

  _Expr _parseTernary() {
    final cond = _parseNullish();
    if (_matchPunct('?')) {
      final whenTrue = _parseAssignment();
      _matchPunct(':');
      final whenFalse = _parseAssignment();
      return _TernaryExpr(cond, whenTrue, whenFalse);
    }
    return cond;
  }

  _Expr _parseNullish() {
    var left = _parseLogicalOr();
    while (_matchPunct('??')) {
      left = _BinaryExpr('??', left, _parseLogicalOr());
    }
    return left;
  }

  _Expr _parseLogicalOr() {
    var left = _parseLogicalAnd();
    while (_matchPunct('||')) {
      left = _BinaryExpr('||', left, _parseLogicalAnd());
    }
    return left;
  }

  _Expr _parseLogicalAnd() {
    var left = _parseEquality();
    while (_matchPunct('&&')) {
      left = _BinaryExpr('&&', left, _parseEquality());
    }
    return left;
  }

  _Expr _parseEquality() {
    var left = _parseComparison();
    while (_cur.kind == _TokKind.punct &&
        (_cur.lexeme == '==' ||
            _cur.lexeme == '===' ||
            _cur.lexeme == '!=' ||
            _cur.lexeme == '!==')) {
      final op = _cur.lexeme;
      _pos++;
      left = _BinaryExpr(op, left, _parseComparison());
    }
    return left;
  }

  _Expr _parseComparison() {
    var left = _parseAdditive();
    while (true) {
      if (_cur.kind == _TokKind.punct &&
          (_cur.lexeme == '<' ||
              _cur.lexeme == '<=' ||
              _cur.lexeme == '>' ||
              _cur.lexeme == '>=')) {
        final op = _cur.lexeme;
        _pos++;
        left = _BinaryExpr(op, left, _parseAdditive());
      } else if (_matchKw('in')) {
        left = _BinaryExpr('in', left, _parseAdditive());
      } else {
        break;
      }
    }
    return left;
  }

  _Expr _parseAdditive() {
    var left = _parseMultiplicative();
    while (_cur.kind == _TokKind.punct &&
        (_cur.lexeme == '+' || _cur.lexeme == '-')) {
      final op = _cur.lexeme;
      _pos++;
      left = _BinaryExpr(op, left, _parseMultiplicative());
    }
    return left;
  }

  _Expr _parseMultiplicative() {
    var left = _parseUnary();
    while (_cur.kind == _TokKind.punct &&
        (_cur.lexeme == '*' || _cur.lexeme == '/' || _cur.lexeme == '%')) {
      final op = _cur.lexeme;
      _pos++;
      left = _BinaryExpr(op, left, _parseUnary());
    }
    return left;
  }

  _Expr _parseUnary() {
    if (_cur.kind == _TokKind.punct &&
        (_cur.lexeme == '++' || _cur.lexeme == '--')) {
      final op = _cur.lexeme;
      _pos++;
      return _UpdateExpr(op, _parseUnary(), prefix: true);
    }
    if (_cur.kind == _TokKind.punct &&
        (_cur.lexeme == '!' || _cur.lexeme == '-' || _cur.lexeme == '+')) {
      final op = _cur.lexeme;
      _pos++;
      return _UnaryExpr(op, _parseUnary());
    }
    if (_matchKw('typeof')) {
      return _UnaryExpr('typeof', _parseUnary());
    }
    if (_matchKw('void')) {
      return _UnaryExpr('void', _parseUnary());
    }
    if (_matchKw('new')) {
      final target = _parseMemberChain(allowCalls: false);
      final args = _checkPunct('(') ? _parseArgList() : const <_Expr>[];
      return _parsePostfixOn(_CallExpr(target, args, isNew: true));
    }
    return _parsePostfix();
  }

  _Expr _parsePostfix() {
    final expr = _parseMemberChain(allowCalls: true);
    if (!_cur.newlineBefore &&
        _cur.kind == _TokKind.punct &&
        (_cur.lexeme == '++' || _cur.lexeme == '--')) {
      final op = _cur.lexeme;
      _pos++;
      return _UpdateExpr(op, expr, prefix: false);
    }
    return expr;
  }

  _Expr _parseMemberChain({required bool allowCalls}) {
    final primary = _parsePrimary();
    return _parsePostfixOn(primary, allowCalls: allowCalls);
  }

  _Expr _parsePostfixOn(_Expr current, {bool allowCalls = true}) {
    var expr = current;
    while (!_atEnd) {
      if (_matchPunct('.') || _matchPunct('?.')) {
        final optional = _tokens[_pos - 1].lexeme == '?.';
        if (optional && _matchPunct('[')) {
          final indexExpr = _parseExpression();
          _matchPunct(']');
          expr = _MemberExpr(expr, indexExpr, computed: true, optional: true);
          continue;
        }
        if (_cur.kind == _TokKind.ident || _cur.kind == _TokKind.keyword) {
          final prop = _cur.lexeme;
          _pos++;
          expr = _MemberExpr(
            expr,
            _LiteralExpr(prop),
            computed: false,
            optional: optional,
          );
          continue;
        }
        break;
      }
      if (_matchPunct('[')) {
        final indexExpr = _parseExpression();
        _matchPunct(']');
        expr = _MemberExpr(expr, indexExpr, computed: true, optional: false);
        continue;
      }
      if (allowCalls && _checkPunct('(')) {
        final args = _parseArgList();
        expr = _CallExpr(expr, args);
        continue;
      }
      break;
    }
    return expr;
  }

  List<_Expr> _parseArgList() {
    final args = <_Expr>[];
    _matchPunct('(');
    while (!_atEnd && !_checkPunct(')')) {
      args.add(_parseAssignment());
      if (!_matchPunct(',')) break;
    }
    _matchPunct(')');
    return args;
  }

  _Expr _parsePrimary() {
    if (_matchPunct('(')) {
      if (_matchPunct(')')) return const _LiteralExpr(null);
      final inner = _parseExpression();
      _matchPunct(')');
      return inner;
    }
    if (_matchPunct('[')) {
      final items = <({bool spread, _Expr expr})>[];
      while (!_atEnd && !_checkPunct(']')) {
        final spread = _matchPunct('...');
        items.add((spread: spread, expr: _parseAssignment()));
        if (!_matchPunct(',')) break;
      }
      _matchPunct(']');
      return _ArrayExpr(items);
    }
    if (_matchPunct('{')) {
      final entries = <({String key, _Expr value})>[];
      while (!_atEnd && !_checkPunct('}')) {
        String key;
        if (_cur.kind == _TokKind.string || _cur.kind == _TokKind.number) {
          key = _cur.lexeme;
          _pos++;
        } else if (_cur.kind == _TokKind.ident ||
            _cur.kind == _TokKind.keyword) {
          key = _cur.lexeme;
          _pos++;
        } else {
          break;
        }
        if (_matchPunct(':')) {
          entries.add((key: key, value: _parseAssignment()));
        } else {
          entries.add((key: key, value: _IdentExpr(key)));
        }
        if (!_matchPunct(',')) break;
      }
      _matchPunct('}');
      return _ObjectExpr(entries);
    }
    if (_matchKw('function')) {
      if (_cur.kind == _TokKind.ident) _pos++; // optional function expr name
      final params = _parseParamList();
      final body = _parseBlock();
      return _FuncExpr(params, body);
    }

    final tok = _cur;
    if (_atEnd) return const _LiteralExpr(null);
    _pos++;

    switch (tok.kind) {
      case _TokKind.number:
        final dec = FormioDecimal.tryParse(tok.lexeme);
        return _LiteralExpr(dec ?? 0);
      case _TokKind.string:
        return _LiteralExpr(tok.lexeme);
      case _TokKind.regex:
        return _RegexLiteralExpr(tok.lexeme, tok.flags);
      case _TokKind.keyword:
        return switch (tok.lexeme) {
          'true' => const _LiteralExpr(true),
          'false' => const _LiteralExpr(false),
          'null' || 'undefined' => const _LiteralExpr(null),
          _ => _IdentExpr(tok.lexeme),
        };
      case _TokKind.ident:
        return _IdentExpr(tok.lexeme);
      case _TokKind.punct || _TokKind.eof:
        return const _LiteralExpr(null);
    }
  }
}

// ───────────────────────────── Runtime & Scope ─────────────────────────────

enum _SignalKind { normal, returned, broke, continued }

class _Signal {
  const _Signal(this.kind, [this.value]);
  static const _Signal normal = _Signal(_SignalKind.normal);
  static const _Signal broke = _Signal(_SignalKind.broke);
  static const _Signal continued = _Signal(_SignalKind.continued);

  final _SignalKind kind;
  final Object? value;
}

class _JsScope {
  _JsScope(this._values, this._parent);

  factory _JsScope.root(Map<String, Object?> seed) =>
      _JsScope(Map<String, Object?>.of(seed), null);

  final Map<String, Object?> _values;
  final _JsScope? _parent;

  bool hasOwn(String name) => _values.containsKey(name);

  bool contains(String name) =>
      _values.containsKey(name) || (_parent?.contains(name) ?? false);

  Object? get(String name) {
    if (_values.containsKey(name)) return _values[name];
    return _parent?.get(name);
  }

  void declare(String name, Object? value) {
    _values[name] = value;
  }

  void assign(String name, Object? value) {
    _JsScope? cursor = this;
    while (cursor != null) {
      if (cursor._values.containsKey(name)) {
        cursor._values[name] = value;
        return;
      }
      cursor = cursor._parent;
    }
    // Unqualified assignment (e.g. `value = 42;` or `show = false;`) writes to
    // the root scope just like Form.io's script sandbox.
    _JsScope root = this;
    while (root._parent != null) {
      root = root._parent;
    }
    root._values[name] = value;
  }
}

class _JsClosure implements _JsCallable {
  const _JsClosure(this.params, this.body, this.capturedScope);
  final List<String> params;
  final _BlockStmt body;
  final _JsScope capturedScope;
}

abstract interface class _JsCallable {}

enum _BuiltinNamespace {
  math,
  number,
  objectNs,
  arrayNs,
  jsonNs,
  dateNs,
  momentNs,
}

class _JsRegExp {
  _JsRegExp(this.pattern, this.flags) : _compiled = _tryCompile(pattern, flags);

  final String pattern;
  final String flags;
  final RegExp? _compiled;

  static RegExp? _tryCompile(String pattern, String flags) {
    try {
      return RegExp(
        pattern,
        caseSensitive: !flags.contains('i'),
        multiLine: flags.contains('m'),
        dotAll: flags.contains('s'),
      );
    } on FormatException {
      return null;
    }
  }

  bool test(String input) => _compiled?.hasMatch(input) ?? false;

  List<Object?>? exec(String input) {
    final m = _compiled?.firstMatch(input);
    if (m == null) return null;
    return List<Object?>.generate(m.groupCount + 1, m.group);
  }
}

class _JsRunner {
  _JsRunner({
    required this.maxSteps,
    required this.maxCallDepth,
    required this.customFunctions,
  });

  final int maxSteps;
  final int maxCallDepth;
  final Map<String, FormioCustomFunction> customFunctions;

  int _steps = 0;
  int _depth = 0;
  Object? lastExpressionValue;

  void _tick() {
    _steps++;
    if (_steps > maxSteps) {
      throw const _BudgetExceededException();
    }
  }

  _Signal execBlock(
    _BlockStmt block,
    _JsScope parentScope, {
    bool createChildScope = true,
  }) {
    final scope = createChildScope
        ? _JsScope(<String, Object?>{}, parentScope)
        : parentScope;
    // Hoist function declarations in this block
    for (final stmt in block.statements) {
      if (stmt is _FuncDeclStmt) {
        scope.declare(stmt.name, _JsClosure(stmt.params, stmt.body, scope));
      }
    }
    for (final stmt in block.statements) {
      if (stmt is _FuncDeclStmt) continue;
      final sig = _execStmt(stmt, scope);
      if (sig.kind != _SignalKind.normal) return sig;
    }
    return _Signal.normal;
  }

  _Signal _execStmt(_Stmt stmt, _JsScope scope) {
    _tick();
    switch (stmt) {
      case _BlockStmt():
        return execBlock(stmt, scope);
      case _VarDeclStmt():
        for (final d in stmt.declarations) {
          final val = d.init != null ? _eval(d.init!, scope) : null;
          scope.declare(d.name, val);
        }
        return _Signal.normal;
      case _FuncDeclStmt():
        scope.declare(stmt.name, _JsClosure(stmt.params, stmt.body, scope));
        return _Signal.normal;
      case _IfStmt():
        final cond = _eval(stmt.condition, scope);
        if (_isTruthy(cond)) {
          return _execStmt(stmt.thenBranch, scope);
        } else if (stmt.elseBranch != null) {
          return _execStmt(stmt.elseBranch!, scope);
        }
        return _Signal.normal;
      case _WhileStmt():
        if (stmt.isDoWhile) {
          do {
            _tick();
            final sig = _execStmt(stmt.body, scope);
            if (sig.kind == _SignalKind.returned) return sig;
            if (sig.kind == _SignalKind.broke) break;
          } while (_isTruthy(_eval(stmt.condition, scope)));
          return _Signal.normal;
        }
        while (_isTruthy(_eval(stmt.condition, scope))) {
          _tick();
          final sig = _execStmt(stmt.body, scope);
          if (sig.kind == _SignalKind.returned) return sig;
          if (sig.kind == _SignalKind.broke) break;
        }
        return _Signal.normal;
      case _ForStmt():
        final loopScope = _JsScope(<String, Object?>{}, scope);
        if (stmt.init != null) _execStmt(stmt.init!, loopScope);
        while (stmt.condition == null ||
            _isTruthy(_eval(stmt.condition!, loopScope))) {
          _tick();
          final sig = _execStmt(stmt.body, loopScope);
          if (sig.kind == _SignalKind.returned) return sig;
          if (sig.kind == _SignalKind.broke) break;
          if (stmt.update != null) _eval(stmt.update!, loopScope);
        }
        return _Signal.normal;
      case _ForEachStmt():
        final target = _eval(stmt.iterable, scope);
        final items = _extractIterableItems(target, isForIn: stmt.isForIn);
        for (final item in items) {
          _tick();
          final iterScope = _JsScope(<String, Object?>{
            stmt.varName: item,
          }, scope);
          final sig = _execStmt(stmt.body, iterScope);
          if (sig.kind == _SignalKind.returned) return sig;
          if (sig.kind == _SignalKind.broke) break;
        }
        return _Signal.normal;
      case _ReturnStmt():
        final val = stmt.value != null ? _eval(stmt.value!, scope) : null;
        return _Signal(_SignalKind.returned, val);
      case _BreakStmt():
        return _Signal.broke;
      case _ContinueStmt():
        return _Signal.continued;
      case _ExprStmt():
        lastExpressionValue = _eval(stmt.expr, scope);
        return _Signal.normal;
    }
  }

  List<Object?> _extractIterableItems(Object? target, {required bool isForIn}) {
    if (target is List) {
      if (isForIn) {
        return List<Object?>.generate(target.length, (i) => i.toString());
      }
      return List<Object?>.of(target);
    }
    if (target is Map) {
      final keys = target.keys.map((k) => k.toString()).toList(growable: false);
      return isForIn ? keys : target.values.toList(growable: false);
    }
    if (target is String) {
      if (isForIn) {
        return List<Object?>.generate(target.length, (i) => i.toString());
      }
      return target.split('');
    }
    return const <Object?>[];
  }

  Object? _eval(_Expr expr, _JsScope scope) {
    _tick();
    switch (expr) {
      case _LiteralExpr():
        return expr.value;
      case _RegexLiteralExpr():
        return _JsRegExp(expr.pattern, expr.flags);
      case _IdentExpr():
        return _resolveIdentifier(expr.name, scope);
      case _ArrayExpr():
        final out = <Object?>[];
        for (final el in expr.elements) {
          final v = _eval(el.expr, scope);
          if (el.spread && v is List) {
            out.addAll(v);
          } else {
            out.add(v);
          }
          if (out.length > FormioJsInterpreter._maxCollectionSize) {
            throw const _BudgetExceededException();
          }
        }
        return out;
      case _ObjectExpr():
        final map = <String, Object?>{};
        for (final entry in expr.entries) {
          map[entry.key] = _eval(entry.value, scope);
        }
        return map;
      case _FuncExpr():
        return _JsClosure(expr.params, expr.body, scope);
      case _UnaryExpr():
        return _evalUnary(expr, scope);
      case _UpdateExpr():
        return _evalUpdate(expr, scope);
      case _BinaryExpr():
        return _evalBinary(expr, scope);
      case _TernaryExpr():
        return _isTruthy(_eval(expr.condition, scope))
            ? _eval(expr.whenTrue, scope)
            : _eval(expr.whenFalse, scope);
      case _AssignExpr():
        return _evalAssign(expr, scope);
      case _MemberExpr():
        final obj = _eval(expr.object, scope);
        if (obj == null) return null;
        final prop = _eval(expr.property, scope);
        return _readProperty(obj, prop);
      case _CallExpr():
        return _evalCall(expr, scope);
    }
  }

  Object? _resolveIdentifier(String name, _JsScope scope) {
    if (scope.contains(name)) return scope.get(name);
    return switch (name) {
      'Math' => _BuiltinNamespace.math,
      'Number' => _BuiltinNamespace.number,
      'Object' => _BuiltinNamespace.objectNs,
      'Array' => _BuiltinNamespace.arrayNs,
      'JSON' => _BuiltinNamespace.jsonNs,
      'Date' => _BuiltinNamespace.dateNs,
      'moment' => _BuiltinNamespace.momentNs,
      'NaN' => double.nan,
      'Infinity' => double.infinity,
      _ => null,
    };
  }

  Object? _evalUnary(_UnaryExpr expr, _JsScope scope) {
    if (expr.op == 'typeof') {
      final val = expr.operand is _IdentExpr
          ? _resolveIdentifier((expr.operand as _IdentExpr).name, scope)
          : _eval(expr.operand, scope);
      if (val == null) {
        if (expr.operand is _IdentExpr &&
            !scope.contains((expr.operand as _IdentExpr).name)) {
          return 'undefined';
        }
        return 'object';
      }
      if (val is bool) return 'boolean';
      if (val is num || val is FormioDecimal) return 'number';
      if (val is String) return 'string';
      if (val is _JsCallable) return 'function';
      return 'object';
    }
    final val = _eval(expr.operand, scope);
    return switch (expr.op) {
      '!' => !_isTruthy(val),
      '-' => -(_coerceDecimal(val) ?? FormioDecimal.zero),
      '+' => _coerceDecimal(val) ?? double.nan,
      'void' => null,
      _ => null,
    };
  }

  Object? _evalUpdate(_UpdateExpr expr, _JsScope scope) {
    final current = _readLValue(expr.target, scope);
    final dec = FormioDecimal.tryParse(current) ?? FormioDecimal.zero;
    final next = expr.op == '++'
        ? dec + FormioDecimal.one
        : dec - FormioDecimal.one;
    _writeLValue(expr.target, next, scope);
    return expr.prefix ? next : dec;
  }

  Object? _evalAssign(_AssignExpr expr, _JsScope scope) {
    final rhs = _eval(expr.value, scope);
    if (expr.op == '=') {
      _writeLValue(expr.target, rhs, scope);
      return rhs;
    }
    final current = _readLValue(expr.target, scope);
    final binaryOp = expr.op.substring(0, 1);
    final computed = _applyArithmetic(binaryOp, current, rhs);
    _writeLValue(expr.target, computed, scope);
    return computed;
  }

  Object? _readLValue(_Expr target, _JsScope scope) {
    if (target is _IdentExpr) return scope.get(target.name);
    if (target is _MemberExpr) {
      final obj = _eval(target.object, scope);
      final prop = _eval(target.property, scope);
      return _readProperty(obj, prop);
    }
    return null;
  }

  void _writeLValue(_Expr target, Object? value, _JsScope scope) {
    if (target is _IdentExpr) {
      scope.assign(target.name, value);
      return;
    }
    if (target is _MemberExpr) {
      final obj = _eval(target.object, scope);
      final prop = _eval(target.property, scope);
      if (obj is Map && prop != null) {
        obj[prop.toString()] = value;
      } else if (obj is List) {
        final idx = FormioDecimal.tryParse(prop)?.toSafeInt();
        if (idx != null &&
            idx >= 0 &&
            idx < FormioJsInterpreter._maxCollectionSize) {
          while (obj.length <= idx) {
            obj.add(null);
          }
          obj[idx] = value;
        }
      }
    }
  }

  Object? _evalBinary(_BinaryExpr expr, _JsScope scope) {
    if (expr.op == '&&') {
      final left = _eval(expr.left, scope);
      return !_isTruthy(left) ? left : _eval(expr.right, scope);
    }
    if (expr.op == '||') {
      final left = _eval(expr.left, scope);
      return _isTruthy(left) ? left : _eval(expr.right, scope);
    }
    if (expr.op == '??') {
      final left = _eval(expr.left, scope);
      return left ?? _eval(expr.right, scope);
    }

    final left = _eval(expr.left, scope);
    final right = _eval(expr.right, scope);

    return switch (expr.op) {
      '==' => _looseEquals(left, right),
      '===' => _strictEquals(left, right),
      '!=' => !_looseEquals(left, right),
      '!==' => !_strictEquals(left, right),
      '>' => _compare(left, right, (c) => c > 0),
      '>=' => _compare(left, right, (c) => c >= 0),
      '<' => _compare(left, right, (c) => c < 0),
      '<=' => _compare(left, right, (c) => c <= 0),
      'in' => _evalIn(left, right),
      '+' || '-' || '*' || '/' || '%' => _applyArithmetic(expr.op, left, right),
      _ => null,
    };
  }

  Object? _applyArithmetic(String op, Object? left, Object? right) {
    if (op == '+') {
      final decL = left is String ? null : FormioDecimal.tryParse(left);
      final decR = right is String ? null : FormioDecimal.tryParse(right);
      if (decL != null && decR != null) return decL + decR;
      if (left == null && decR != null) return decR;
      if (right == null && decL != null) return decL;
      final lStr = left is FormioDecimal
          ? left.format()
          : (left?.toString() ?? '');
      final rStr = right is FormioDecimal
          ? right.format()
          : (right?.toString() ?? '');
      final combined = '$lStr$rStr';
      if (combined.length > FormioJsInterpreter._maxStringLength) {
        throw const _BudgetExceededException();
      }
      return combined;
    }
    final decL = _coerceDecimal(left) ?? FormioDecimal.zero;
    final decR = _coerceDecimal(right);
    return switch (op) {
      '-' => decL - (decR ?? FormioDecimal.zero),
      '*' => decL * (decR ?? FormioDecimal.zero),
      '/' => (decR == null || decR.isZero) ? null : decL.divide(decR),
      '%' => _modulo(decL, decR),
      _ => null,
    };
  }

  static FormioDecimal? _coerceDecimal(Object? raw) {
    if (raw is FormioJsDateValue) {
      final dt = raw.dateTime;
      return dt == null
          ? null
          : FormioDecimal.fromInt(dt.millisecondsSinceEpoch);
    }
    if (raw is FormioMomentValue) {
      final dt = raw.dateTime;
      return (!raw.isValidMoment || dt == null)
          ? null
          : FormioDecimal.fromInt(dt.millisecondsSinceEpoch);
    }
    return FormioDecimal.tryParse(raw);
  }

  static Object? _modulo(FormioDecimal left, FormioDecimal? right) {
    if (right == null || right.isZero) return null;
    final quotient = left.divide(
      right,
      scale: 0,
      roundingMode: FormioRoundingMode.downwardTruncation,
    );
    return left - (quotient * right);
  }

  static bool _evalIn(Object? needle, Object? haystack) {
    if (haystack is Map) return haystack.containsKey(needle?.toString());
    if (haystack is List) {
      final idx = FormioDecimal.tryParse(needle)?.toSafeInt();
      return idx != null && idx >= 0 && idx < haystack.length;
    }
    return false;
  }

  Object? _readProperty(Object? obj, Object? prop) {
    if (obj == null || prop == null) return null;
    final key = prop.toString();

    if (obj == _BuiltinNamespace.math) {
      if (key == 'PI') return math.pi;
      if (key == 'E') return math.e;
    }
    if (obj is List) {
      if (key == 'length') return obj.length;
      final idx = FormioDecimal.tryParse(prop)?.toSafeInt();
      if (idx != null && idx >= 0 && idx < obj.length) return obj[idx];
      return null;
    }
    if (obj is String) {
      if (key == 'length') return obj.length;
      final idx = FormioDecimal.tryParse(prop)?.toSafeInt();
      if (idx != null && idx >= 0 && idx < obj.length) return obj[idx];
      return null;
    }
    if (obj is Map) {
      if (obj.containsKey(key)) return obj[key];
      if (obj.containsKey(prop)) return obj[prop];
      if (key == 'length') return obj.length;
      return null;
    }
    return null;
  }

  Object? _evalCall(_CallExpr expr, _JsScope scope) {
    final args = expr.args.map((a) => _eval(a, scope)).toList(growable: false);

    // `new Date(...)` / `new RegExp(...)`
    if (expr.isNew) {
      if (expr.callee is _IdentExpr) {
        final ctor = (expr.callee as _IdentExpr).name;
        if (ctor == 'Date') return FormioJsDateValue.fromArgs(args);
        if (ctor == 'RegExp') {
          final p = args.isNotEmpty ? (args[0]?.toString() ?? '') : '';
          final f = args.length > 1 ? (args[1]?.toString() ?? '') : '';
          return _JsRegExp(p, f);
        }
      }
      return null;
    }

    // Method call `target.method(args)`
    if (expr.callee is _MemberExpr) {
      final member = expr.callee as _MemberExpr;
      final target = _eval(member.object, scope);
      if (target == null) {
        return member.optional ? null : null;
      }
      final methodName = _eval(member.property, scope)?.toString() ?? '';
      // If `target` is a Map containing a closure/custom function under `methodName`:
      if (target is Map && target[methodName] is _JsClosure) {
        return _invokeClosure(target[methodName]! as _JsClosure, args);
      }
      return _invokeMethod(target, methodName, args);
    }

    // Direct global or closure call `fn(args)`
    if (expr.callee is _IdentExpr) {
      final fnName = (expr.callee as _IdentExpr).name;
      if (scope.contains(fnName)) {
        final bound = scope.get(fnName);
        if (bound is _JsClosure) return _invokeClosure(bound, args);
        if (bound is FormioCustomFunction) {
          return bound(
            args
                .map(FormioJsInterpreter._sanitizeOutput)
                .toList(growable: false),
          );
        }
      }
      final custom = customFunctions[fnName];
      if (custom != null) {
        return custom(
          args.map(FormioJsInterpreter._sanitizeOutput).toList(growable: false),
        );
      }
      return _invokeGlobal(fnName, args);
    }

    final calleeVal = _eval(expr.callee, scope);
    if (calleeVal is _JsClosure) return _invokeClosure(calleeVal, args);
    return null;
  }

  Object? _invokeClosure(_JsClosure closure, List<Object?> args) {
    if (_depth >= maxCallDepth) {
      throw const _BudgetExceededException();
    }
    _depth++;
    try {
      final callScope = _JsScope(<String, Object?>{}, closure.capturedScope);
      for (var i = 0; i < closure.params.length; i++) {
        callScope.declare(closure.params[i], i < args.length ? args[i] : null);
      }
      final sig = execBlock(closure.body, callScope, createChildScope: false);
      return sig.kind == _SignalKind.returned ? sig.value : null;
    } finally {
      _depth--;
    }
  }

  Object? _invokeGlobal(String name, List<Object?> args) {
    switch (name) {
      case 'moment':
        if (args.isEmpty) {
          return FormioMomentValue.parse(FormioMomentValue.nowSentinel);
        }
        return FormioMomentValue.parse(
          args[0],
          args.length > 1 ? args[1]?.toString() : null,
        );
      case 'Number' || 'parseFloat':
        if (args.isEmpty) return 0;
        return FormioDecimal.tryParse(args[0]) ?? double.nan;
      case 'parseInt':
        if (args.isEmpty || args[0] == null) return double.nan;
        final raw = WesternDigitsNormalizer.normalize(args[0].toString())
            .trim();
        final radix = args.length > 1
            ? (FormioDecimal.tryParse(args[1])?.toSafeInt() ?? 10)
            : 10;
        if (radix == 10) {
          final leadMatch = RegExp(r'^[+-]?\d+').firstMatch(raw);
          if (leadMatch == null) return double.nan;
          return FormioDecimal.tryParse(leadMatch.group(0)) ?? double.nan;
        }
        return int.tryParse(raw, radix: radix.clamp(2, 36)) ?? double.nan;
      case 'String':
        if (args.isEmpty) return '';
        final a = args[0];
        if (a is FormioDecimal) return a.format();
        return a?.toString() ?? 'undefined';
      case 'Boolean':
        return args.isNotEmpty && _isTruthy(args[0]);
      case 'isNaN':
        if (args.isEmpty) return true;
        final a = args[0];
        if (a is double && a.isNaN) return true;
        return FormioDecimal.tryParse(a) == null;
      case 'isFinite':
        if (args.isEmpty) return false;
        final a = args[0];
        if (a is double && (a.isNaN || a.isInfinite)) return false;
        return FormioDecimal.tryParse(a) != null;
      case 'RegExp':
        final p = args.isNotEmpty ? (args[0]?.toString() ?? '') : '';
        final f = args.length > 1 ? (args[1]?.toString() ?? '') : '';
        return _JsRegExp(p, f);
      case 'Date':
        return DateTime.now().toIso8601String();
      case 'tafqeet' || 'amountInWords':
        if (args.isEmpty) return '';
        final currency = args.length > 1 ? args[1]?.toString() : 'SAR';
        final locale = args.length > 2 ? (args[2]?.toString() ?? 'ar') : 'ar';
        return FormioTafqeet.format(
          args[0],
          currencyCode: currency,
          locale: locale,
        );
      default:
        return null;
    }
  }

  Object? _invokeMethod(Object target, String name, List<Object?> args) {
    if (target is _BuiltinNamespace) {
      return _invokeNamespaceMethod(target, name, args);
    }
    if (target is FormioMomentValue) {
      return target.invokeMethod(name, args);
    }
    if (target is FormioJsDateValue) {
      return target.invokeMethod(name);
    }
    if (target is _JsRegExp) {
      final str = args.isNotEmpty ? (args[0]?.toString() ?? '') : '';
      return switch (name) {
        'test' => target.test(str),
        'exec' => target.exec(str),
        _ => null,
      };
    }
    if (target is List) {
      return _invokeArrayMethod(target, name, args);
    }
    if (target is String) {
      return _invokeStringMethod(target, name, args);
    }
    if (target is num || target is FormioDecimal) {
      final dec = FormioDecimal.tryParse(target);
      if (name == 'toFixed' && dec != null) {
        final digits = args.isNotEmpty
            ? (FormioDecimal.tryParse(args[0])?.toSafeInt() ?? 0).clamp(0, 20)
            : 0;
        return dec.format(decimalDigits: digits);
      }
      if (name == 'toString') {
        return dec?.format() ?? target.toString();
      }
    }
    if (target is Map && name == 'hasOwnProperty' && args.isNotEmpty) {
      return target.containsKey(args[0]?.toString());
    }
    return null;
  }

  Object? _invokeNamespaceMethod(
    _BuiltinNamespace ns,
    String name,
    List<Object?> args,
  ) {
    switch (ns) {
      case _BuiltinNamespace.momentNs:
        if (name == 'utc') {
          if (args.isEmpty) {
            return FormioMomentValue.parse(
              FormioMomentValue.nowSentinel,
              null,
              true,
            );
          }
          return FormioMomentValue.parse(
            args[0],
            args.length > 1 ? args[1]?.toString() : null,
            true,
          );
        }
        if (name == 'isMoment') {
          return args.isNotEmpty && args[0] is FormioMomentValue;
        }
        return null;
      case _BuiltinNamespace.dateNs:
        if (name == 'now') return DateTime.now().millisecondsSinceEpoch;
        if (name == 'parse' && args.isNotEmpty) {
          final m = FormioMomentValue.parse(args[0]);
          return m.isValidMoment && m.dateTime != null
              ? m.dateTime!.millisecondsSinceEpoch
              : double.nan;
        }
        return null;
      case _BuiltinNamespace.math:
        return _invokeMath(name, args);
      case _BuiltinNamespace.number:
        return switch (name) {
          'isNaN' =>
            args.isNotEmpty && args[0] is double && (args[0]! as double).isNaN,
          'isFinite' => _invokeGlobal('isFinite', args),
          'isInteger' =>
            args.isNotEmpty && (FormioDecimal.tryParse(args[0])?.scale == 0),
          'parseInt' => _invokeGlobal('parseInt', args),
          'parseFloat' => _invokeGlobal('parseFloat', args),
          _ => null,
        };
      case _BuiltinNamespace.arrayNs:
        if (name == 'isArray') return args.isNotEmpty && args[0] is List;
        return null;
      case _BuiltinNamespace.objectNs:
        if (args.isEmpty || args[0] is! Map) return const <Object?>[];
        final m = args[0]! as Map;
        return switch (name) {
          'keys' => m.keys.map((k) => k.toString()).toList(),
          'values' => m.values.toList(),
          'entries' =>
            m.entries.map((e) => <Object?>[e.key.toString(), e.value]).toList(),
          _ => null,
        };
      case _BuiltinNamespace.jsonNs:
        if (name == 'stringify' && args.isNotEmpty) {
          return jsonEncode(FormioJsInterpreter._sanitizeOutput(args[0]));
        }
        if (name == 'parse' && args.isNotEmpty && args[0] != null) {
          return jsonDecode(args[0].toString());
        }
        return null;
    }
  }

  Object? _invokeMath(String name, List<Object?> args) {
    if (name == 'min' || name == 'max') {
      if (args.isEmpty) {
        return name == 'min' ? double.infinity : -double.infinity;
      }
      FormioDecimal? best;
      for (final a in args) {
        final d = FormioDecimal.tryParse(a);
        if (d == null) return double.nan;
        if (best == null || (name == 'max' ? d > best : d < best)) {
          best = d;
        }
      }
      return best;
    }
    final first = args.isNotEmpty ? FormioDecimal.tryParse(args[0]) : null;
    if (first == null) return double.nan;
    switch (name) {
      case 'abs':
        return first.isNegative ? -first : first;
      case 'round':
        return first.round(
          decimalDigits: 0,
          roundingMode: FormioRoundingMode.awayFromZero,
        );
      case 'trunc':
        return first.round(
          decimalDigits: 0,
          roundingMode: FormioRoundingMode.downwardTruncation,
        );
      case 'floor':
        final trunc = first.round(
          decimalDigits: 0,
          roundingMode: FormioRoundingMode.downwardTruncation,
        );
        return first.isNegative && first.scale > 0
            ? trunc - FormioDecimal.one
            : trunc;
      case 'ceil':
        final trunc = first.round(
          decimalDigits: 0,
          roundingMode: FormioRoundingMode.downwardTruncation,
        );
        return !first.isNegative && first.scale > 0
            ? trunc + FormioDecimal.one
            : trunc;
      case 'sign':
        if (first.isZero) return 0;
        return first.isNegative ? -1 : 1;
      case 'sqrt':
        final asDouble = double.tryParse(first.format());
        if (asDouble == null || asDouble < 0) return double.nan;
        return FormioDecimal.tryParse(math.sqrt(asDouble)) ??
            math.sqrt(asDouble);
      case 'pow':
        final second = args.length > 1 ? FormioDecimal.tryParse(args[1]) : null;
        if (second == null) return double.nan;
        final expInt = second.toSafeInt();
        if (expInt != null && expInt >= 0 && expInt <= 12) {
          var acc = FormioDecimal.one;
          for (var i = 0; i < expInt; i++) {
            acc *= first;
          }
          return acc;
        }
        final b = double.tryParse(first.format());
        final e = double.tryParse(second.format());
        if (b == null || e == null) return double.nan;
        final p = math.pow(b, e);
        return FormioDecimal.tryParse(p) ?? p;
      default:
        return double.nan;
    }
  }

  Object? _invokeArrayMethod(
    List<Object?> list,
    String name,
    List<Object?> args,
  ) {
    switch (name) {
      case 'includes':
        if (args.isEmpty) return false;
        return list.any((e) => _looseEquals(e, args[0]));
      case 'indexOf':
        if (args.isEmpty) return -1;
        for (var i = 0; i < list.length; i++) {
          if (_looseEquals(list[i], args[0])) return i;
        }
        return -1;
      case 'join':
        final sep = args.isNotEmpty && args[0] != null
            ? args[0].toString()
            : ',';
        return list.map((e) => e?.toString() ?? '').join(sep);
      case 'slice':
        final len = list.length;
        var start = args.isNotEmpty
            ? (FormioDecimal.tryParse(args[0])?.toSafeInt() ?? 0)
            : 0;
        var end = args.length > 1 && args[1] != null
            ? (FormioDecimal.tryParse(args[1])?.toSafeInt() ?? len)
            : len;
        if (start < 0) start = (len + start).clamp(0, len);
        if (end < 0) end = (len + end).clamp(0, len);
        start = start.clamp(0, len);
        end = end.clamp(start, len);
        return list.sublist(start, end);
      case 'concat':
        final merged = List<Object?>.of(list);
        for (final a in args) {
          if (a is List) {
            merged.addAll(a);
          } else {
            merged.add(a);
          }
          if (merged.length > FormioJsInterpreter._maxCollectionSize) {
            throw const _BudgetExceededException();
          }
        }
        return merged;
      case 'push':
        if (list.length + args.length >
            FormioJsInterpreter._maxCollectionSize) {
          throw const _BudgetExceededException();
        }
        list.addAll(args);
        return list.length;
      case 'reverse':
        return list.reversed.toList();
      case 'map':
        final fn = args.isNotEmpty ? args[0] : null;
        if (fn is! _JsClosure) return const <Object?>[];
        final out = <Object?>[];
        for (var i = 0; i < list.length; i++) {
          _tick();
          out.add(_invokeClosure(fn, <Object?>[list[i], i, list]));
        }
        return out;
      case 'filter':
        final fn = args.isNotEmpty ? args[0] : null;
        if (fn is! _JsClosure) return const <Object?>[];
        final out = <Object?>[];
        for (var i = 0; i < list.length; i++) {
          _tick();
          if (_isTruthy(_invokeClosure(fn, <Object?>[list[i], i, list]))) {
            out.add(list[i]);
          }
        }
        return out;
      case 'reduce':
        final fn = args.isNotEmpty ? args[0] : null;
        if (fn is! _JsClosure) return null;
        final hasSeed = args.length > 1;
        if (list.isEmpty && !hasSeed) return null;
        var acc = hasSeed ? args[1] : list.first;
        final startIdx = hasSeed ? 0 : 1;
        for (var i = startIdx; i < list.length; i++) {
          _tick();
          acc = _invokeClosure(fn, <Object?>[acc, list[i], i, list]);
        }
        return acc;
      case 'find':
        final fn = args.isNotEmpty ? args[0] : null;
        if (fn is! _JsClosure) return null;
        for (var i = 0; i < list.length; i++) {
          _tick();
          if (_isTruthy(_invokeClosure(fn, <Object?>[list[i], i, list]))) {
            return list[i];
          }
        }
        return null;
      case 'findIndex':
        final fn = args.isNotEmpty ? args[0] : null;
        if (fn is! _JsClosure) return -1;
        for (var i = 0; i < list.length; i++) {
          _tick();
          if (_isTruthy(_invokeClosure(fn, <Object?>[list[i], i, list]))) {
            return i;
          }
        }
        return -1;
      case 'some':
        final fn = args.isNotEmpty ? args[0] : null;
        if (fn is! _JsClosure) return false;
        for (var i = 0; i < list.length; i++) {
          _tick();
          if (_isTruthy(_invokeClosure(fn, <Object?>[list[i], i, list]))) {
            return true;
          }
        }
        return false;
      case 'every':
        final fn = args.isNotEmpty ? args[0] : null;
        if (fn is! _JsClosure) return true;
        for (var i = 0; i < list.length; i++) {
          _tick();
          if (!_isTruthy(_invokeClosure(fn, <Object?>[list[i], i, list]))) {
            return false;
          }
        }
        return true;
      case 'forEach':
        final fn = args.isNotEmpty ? args[0] : null;
        if (fn is! _JsClosure) return null;
        for (var i = 0; i < list.length; i++) {
          _tick();
          _invokeClosure(fn, <Object?>[list[i], i, list]);
        }
        return null;
      default:
        return null;
    }
  }

  Object? _invokeStringMethod(String str, String name, List<Object?> args) {
    final arg0 = args.isNotEmpty ? (args[0]?.toString() ?? '') : '';
    switch (name) {
      case 'trim':
        return str.trim();
      case 'trimStart' || 'trimLeft':
        return str.trimLeft();
      case 'trimEnd' || 'trimRight':
        return str.trimRight();
      case 'toLowerCase':
        return str.toLowerCase();
      case 'toUpperCase':
        return str.toUpperCase();
      case 'startsWith':
        return str.startsWith(arg0);
      case 'endsWith':
        return str.endsWith(arg0);
      case 'includes':
        return str.contains(arg0);
      case 'indexOf':
        return str.indexOf(arg0);
      case 'lastIndexOf':
        return str.lastIndexOf(arg0);
      case 'charAt':
        final idx = args.isNotEmpty
            ? (FormioDecimal.tryParse(args[0])?.toSafeInt() ?? 0)
            : 0;
        return (idx >= 0 && idx < str.length) ? str[idx] : '';
      case 'substring':
        final len = str.length;
        var a = args.isNotEmpty
            ? (FormioDecimal.tryParse(args[0])?.toSafeInt() ?? 0).clamp(0, len)
            : 0;
        var b = args.length > 1 && args[1] != null
            ? (FormioDecimal.tryParse(args[1])?.toSafeInt() ?? len).clamp(
                0,
                len,
              )
            : len;
        if (a > b) {
          final tmp = a;
          a = b;
          b = tmp;
        }
        return str.substring(a, b);
      case 'slice':
        final len = str.length;
        var start = args.isNotEmpty
            ? (FormioDecimal.tryParse(args[0])?.toSafeInt() ?? 0)
            : 0;
        var end = args.length > 1 && args[1] != null
            ? (FormioDecimal.tryParse(args[1])?.toSafeInt() ?? len)
            : len;
        if (start < 0) start = (len + start).clamp(0, len);
        if (end < 0) end = (len + end).clamp(0, len);
        start = start.clamp(0, len);
        end = end.clamp(start, len);
        return str.substring(start, end);
      case 'split':
        if (args.isEmpty) return <Object?>[str];
        final sep = args[0];
        if (sep is _JsRegExp && sep._compiled != null) {
          return str.split(sep._compiled);
        }
        return str.split(arg0);
      case 'replace':
        if (args.length < 2) return str;
        final repl = args[1]?.toString() ?? '';
        final target = args[0];
        if (target is _JsRegExp && target._compiled != null) {
          return target.flags.contains('g')
              ? str.replaceAll(target._compiled, repl)
              : str.replaceFirst(target._compiled, repl);
        }
        return str.replaceFirst(arg0, repl);
      case 'replaceAll':
        if (args.length < 2) return str;
        final repl = args[1]?.toString() ?? '';
        final target = args[0];
        if (target is _JsRegExp && target._compiled != null) {
          return str.replaceAll(target._compiled, repl);
        }
        return str.replaceAll(arg0, repl);
      case 'padStart':
        final width =
            (FormioDecimal.tryParse(args.isNotEmpty ? args[0] : 0)
                        ?.toSafeInt() ??
                    0)
                .clamp(0, 1024);
        final pad = args.length > 1 ? (args[1]?.toString() ?? ' ') : ' ';
        return str.padLeft(width, pad.isEmpty ? ' ' : pad[0]);
      case 'padEnd':
        final width =
            (FormioDecimal.tryParse(args.isNotEmpty ? args[0] : 0)
                        ?.toSafeInt() ??
                    0)
                .clamp(0, 1024);
        final pad = args.length > 1 ? (args[1]?.toString() ?? ' ') : ' ';
        return str.padRight(width, pad.isEmpty ? ' ' : pad[0]);
      case 'match':
        if (args.isEmpty) return null;
        final rx = args[0] is _JsRegExp
            ? args[0]! as _JsRegExp
            : _JsRegExp(arg0, '');
        if (rx._compiled == null) return null;
        if (rx.flags.contains('g')) {
          final matches = rx._compiled
              .allMatches(str)
              .map((m) => m.group(0))
              .toList();
          return matches.isEmpty ? null : matches;
        }
        return rx.exec(str);
      case 'repeat':
        final count =
            (FormioDecimal.tryParse(args.isNotEmpty ? args[0] : 0)
                        ?.toSafeInt() ??
                    0)
                .clamp(0, 1024);
        if (str.length * count > FormioJsInterpreter._maxStringLength) {
          throw const _BudgetExceededException();
        }
        return str * count;
      default:
        return null;
    }
  }

  static bool _isTruthy(Object? val) {
    if (val is FormioMomentValue) return val.isValidMoment;
    return JsonLogicEvaluator.isTruthy(val);
  }

  static bool _looseEquals(Object? a, Object? b) {
    if (a == null && b == null) return true;
    if (a is double && a.isNaN) return false;
    if (b is double && b.isNaN) return false;
    final decA = a is bool ? null : FormioDecimal.tryParse(a);
    final decB = b is bool ? null : FormioDecimal.tryParse(b);
    if (decA != null && decB != null) return decA == decB;
    return a?.toString() == b?.toString();
  }

  static bool _strictEquals(Object? a, Object? b) {
    if (a is double && a.isNaN) return false;
    if (b is double && b.isNaN) return false;
    final decA = (a is num || a is FormioDecimal)
        ? FormioDecimal.tryParse(a)
        : null;
    final decB = (b is num || b is FormioDecimal)
        ? FormioDecimal.tryParse(b)
        : null;
    if (decA != null && decB != null) return decA == decB;
    return a == b;
  }

  static bool _compare(Object? a, Object? b, bool Function(int) pred) {
    if ((a is double && a.isNaN) || (b is double && b.isNaN)) return false;
    if (a is FormioJsDateValue && a.dateTime == null) return false;
    if (b is FormioJsDateValue && b.dateTime == null) return false;
    final decA = _coerceDecimal(a);
    final decB = _coerceDecimal(b);
    if (decA != null && decB != null) return pred(decA.compareTo(decB));
    if (a is String && b is String) return pred(a.compareTo(b));
    return false;
  }
}
