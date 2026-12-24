import '../core/formio_decimal.dart';

/// Pure-Dart, zero-FFI JSONLogic evaluator used for Form.io conditional
/// visibility, calculated fields, and declarative validation rules.
///
/// Uses [FormioDecimal] for exact base-10 arithmetic so monetary calculations
/// never suffer from binary floating-point drift.
class JsonLogicEvaluator {
  /// Creates a stateless JSONLogic evaluator.
  const JsonLogicEvaluator();

  /// Evaluates a JSONLogic [rule] against [data] and returns the resulting value.
  Object? evaluate(Object? rule, Object? data) {
    if (rule == null || rule is num || rule is bool || rule is String) {
      return rule;
    }
    if (rule is List) {
      return rule.map((item) => evaluate(item, data)).toList(growable: false);
    }
    if (rule is! Map) {
      return rule;
    }
    if (rule.isEmpty) {
      return rule;
    }

    final firstEntry = rule.entries.first;
    final op = firstEntry.key.toString();
    final rawArgs = firstEntry.value;

    return switch (op) {
      'var' => _resolveVar(rawArgs, data),
      'missing' => _resolveMissing(_asArgList(rawArgs, data), data),
      'missing_some' => _resolveMissingSome(_asArgList(rawArgs, data), data),
      'if' || '?:' => _evalIf(rawArgs, data),
      'and' => _evalAnd(rawArgs, data),
      'or' => _evalOr(rawArgs, data),
      '!' => !isTruthy(evaluate(_firstArg(rawArgs), data)),
      '!!' => isTruthy(evaluate(_firstArg(rawArgs), data)),
      '==' => _looseEquals(
        _evalBinaryLeft(rawArgs, data),
        _evalBinaryRight(rawArgs, data),
      ),
      '===' => _strictEquals(
        _evalBinaryLeft(rawArgs, data),
        _evalBinaryRight(rawArgs, data),
      ),
      '!=' => !_looseEquals(
        _evalBinaryLeft(rawArgs, data),
        _evalBinaryRight(rawArgs, data),
      ),
      '!==' => !_strictEquals(
        _evalBinaryLeft(rawArgs, data),
        _evalBinaryRight(rawArgs, data),
      ),
      '>' => _compareChain(_asArgList(rawArgs, data), (c) => c > 0),
      '>=' => _compareChain(_asArgList(rawArgs, data), (c) => c >= 0),
      '<' => _compareChain(_asArgList(rawArgs, data), (c) => c < 0),
      '<=' => _compareChain(_asArgList(rawArgs, data), (c) => c <= 0),
      '+' => _addArgs(_asArgList(rawArgs, data)),
      '-' => _subtractArgs(_asArgList(rawArgs, data)),
      '*' => _multiplyArgs(_asArgList(rawArgs, data)),
      '/' => _divideArgs(_asArgList(rawArgs, data)),
      '%' => _moduloArgs(_asArgList(rawArgs, data)),
      'min' => _minMaxArgs(_asArgList(rawArgs, data), pickMax: false),
      'max' => _minMaxArgs(_asArgList(rawArgs, data), pickMax: true),
      'cat' => _asArgList(rawArgs, data).map((e) => e?.toString() ?? '').join(),
      'in' => _evalIn(_asArgList(rawArgs, data)),
      'merge' => _evalMerge(_asArgList(rawArgs, data)),
      'map' => _evalHigherOrder(rawArgs, data, mode: _HigherOrderMode.map),
      'filter' => _evalHigherOrder(
        rawArgs,
        data,
        mode: _HigherOrderMode.filter,
      ),
      'reduce' => _evalReduce(rawArgs, data),
      '_round' || 'round' => _evalRound(_asArgList(rawArgs, data)),
      'all' => _evalHigherOrder(rawArgs, data, mode: _HigherOrderMode.all),
      'some' => _evalHigherOrder(rawArgs, data, mode: _HigherOrderMode.some),
      'none' => _evalHigherOrder(rawArgs, data, mode: _HigherOrderMode.none),
      _ => rule,
    };
  }

  /// Determines JSONLogic truthiness of [value] (empty arrays, `0`, `""`,
  /// `false`, and `null` are falsy).
  static bool isTruthy(Object? value) {
    if (value == null) return false;
    if (value is bool) return value;
    if (value is FormioDecimal) return !value.isZero;
    if (value is num) return value != 0 && !value.isNaN;
    if (value is String) return value.isNotEmpty;
    if (value is List) return value.isNotEmpty;
    return true;
  }

  Object? _firstArg(Object? rawArgs) =>
      rawArgs is List ? (rawArgs.isEmpty ? null : rawArgs.first) : rawArgs;

  Object? _evalBinaryLeft(Object? rawArgs, Object? data) =>
      rawArgs is List && rawArgs.isNotEmpty
      ? evaluate(rawArgs[0], data)
      : evaluate(rawArgs, data);

  Object? _evalBinaryRight(Object? rawArgs, Object? data) =>
      rawArgs is List && rawArgs.length > 1 ? evaluate(rawArgs[1], data) : null;

  List<Object?> _asArgList(Object? rawArgs, Object? data) {
    if (rawArgs is List) {
      return rawArgs
          .map((item) => evaluate(item, data))
          .toList(growable: false);
    }
    return <Object?>[evaluate(rawArgs, data)];
  }

  Object? _resolveVar(Object? rawArgs, Object? data) {
    Object? pathSpec;
    Object? fallback;
    if (rawArgs is List) {
      pathSpec = rawArgs.isNotEmpty ? evaluate(rawArgs[0], data) : null;
      fallback = rawArgs.length > 1 ? evaluate(rawArgs[1], data) : null;
    } else {
      pathSpec = evaluate(rawArgs, data);
    }
    if (pathSpec == null || pathSpec.toString().isEmpty) {
      return data;
    }
    return lookupPath(data, pathSpec.toString(), fallback: fallback);
  }

  /// Resolves a dot-separated [path] inside nested [Map] and [List] containers.
  static Object? lookupPath(Object? root, String path, {Object? fallback}) {
    if (root == null) return fallback;
    Object? current = root;
    final segments = path.split('.');
    for (final segment in segments) {
      if (current is Map<Object?, Object?>) {
        if (current.containsKey(segment)) {
          current = current[segment];
        } else {
          return fallback;
        }
      } else if (current is List<Object?>) {
        final index = int.tryParse(segment);
        if (index != null && index >= 0 && index < current.length) {
          current = current[index];
        } else {
          return fallback;
        }
      } else {
        return fallback;
      }
    }
    return current ?? fallback;
  }

  List<String> _resolveMissing(List<Object?> args, Object? data) {
    final keys = args.length == 1 && args.first is List
        ? (args.first! as List<Object?>)
        : args;
    final missing = <String>[];
    for (final key in keys) {
      final path = key?.toString() ?? '';
      if (path.isEmpty) continue;
      final val = lookupPath(data, path);
      if (val == null || (val is String && val.isEmpty)) {
        missing.add(path);
      }
    }
    return missing;
  }

  List<String> _resolveMissingSome(List<Object?> args, Object? data) {
    if (args.length < 2) return const <String>[];
    final minRequired =
        FormioDecimal.tryParse(args[0])
            ?.toMinorUnits(decimalDigits: 0)
            .toInt() ??
        0;
    final candidates = args[1] is List
        ? (args[1]! as List<Object?>)
        : const <Object?>[];
    final missing = _resolveMissing(candidates, data);
    final presentCount = candidates.length - missing.length;
    return presentCount >= minRequired ? const <String>[] : missing;
  }

  Object? _evalIf(Object? rawArgs, Object? data) {
    if (rawArgs is! List || rawArgs.isEmpty) return null;
    var index = 0;
    while (index < rawArgs.length - 1) {
      final condition = evaluate(rawArgs[index], data);
      if (isTruthy(condition)) {
        return evaluate(rawArgs[index + 1], data);
      }
      index += 2;
    }
    if (index < rawArgs.length) {
      return evaluate(rawArgs[index], data);
    }
    return null;
  }

  Object? _evalAnd(Object? rawArgs, Object? data) {
    if (rawArgs is! List || rawArgs.isEmpty) return false;
    Object? last;
    for (final item in rawArgs) {
      last = evaluate(item, data);
      if (!isTruthy(last)) return last;
    }
    return last;
  }

  Object? _evalOr(Object? rawArgs, Object? data) {
    if (rawArgs is! List || rawArgs.isEmpty) return false;
    Object? last;
    for (final item in rawArgs) {
      last = evaluate(item, data);
      if (isTruthy(last)) return last;
    }
    return last;
  }

  bool _looseEquals(Object? a, Object? b) {
    if (a == null && b == null) return true;
    final decA = a is bool ? null : FormioDecimal.tryParse(a);
    final decB = b is bool ? null : FormioDecimal.tryParse(b);
    if (decA != null && decB != null) {
      return decA == decB;
    }
    if (a is bool && b is String) {
      return a.toString() == b.trim().toLowerCase();
    }
    if (b is bool && a is String) {
      return b.toString() == a.trim().toLowerCase();
    }
    return a?.toString() == b?.toString();
  }

  bool _strictEquals(Object? a, Object? b) {
    final decA = (a is num || a is FormioDecimal)
        ? FormioDecimal.tryParse(a)
        : null;
    final decB = (b is num || b is FormioDecimal)
        ? FormioDecimal.tryParse(b)
        : null;
    if (decA != null && decB != null) {
      return decA == decB;
    }
    return a == b;
  }

  bool _compareChain(List<Object?> args, bool Function(int) predicate) {
    if (args.length < 2) return false;
    for (var i = 0; i < args.length - 1; i++) {
      final cmp = _compareValues(args[i], args[i + 1]);
      if (cmp == null || !predicate(cmp)) {
        return false;
      }
    }
    return true;
  }

  int? _compareValues(Object? a, Object? b) {
    final decA = FormioDecimal.tryParse(a);
    final decB = FormioDecimal.tryParse(b);
    if (decA != null && decB != null) {
      return decA.compareTo(decB);
    }
    if (a is String && b is String) {
      return a.compareTo(b);
    }
    return null;
  }

  Object _addArgs(List<Object?> args) {
    var sum = FormioDecimal.zero;
    for (final arg in args) {
      sum += FormioDecimal.tryParse(arg) ?? FormioDecimal.zero;
    }
    return _unwrapDecimal(sum);
  }

  Object? _subtractArgs(List<Object?> args) {
    if (args.isEmpty) return 0;
    final first = FormioDecimal.tryParse(args[0]) ?? FormioDecimal.zero;
    if (args.length == 1) {
      return _unwrapDecimal(-first);
    }
    final second = FormioDecimal.tryParse(args[1]) ?? FormioDecimal.zero;
    return _unwrapDecimal(first - second);
  }

  Object _multiplyArgs(List<Object?> args) {
    if (args.isEmpty) return 0;
    var product = FormioDecimal.one;
    for (final arg in args) {
      final dec = FormioDecimal.tryParse(arg);
      if (dec == null) return 0;
      product *= dec;
    }
    return _unwrapDecimal(product);
  }

  Object? _divideArgs(List<Object?> args) {
    if (args.length < 2) return null;
    final left = FormioDecimal.tryParse(args[0]);
    final right = FormioDecimal.tryParse(args[1]);
    if (left == null || right == null || right.isZero) return null;
    return _unwrapDecimal(left.divide(right));
  }

  Object? _moduloArgs(List<Object?> args) {
    if (args.length < 2) return null;
    final left = int.tryParse(args[0]?.toString() ?? '');
    final right = int.tryParse(args[1]?.toString() ?? '');
    if (left == null || right == null || right == 0) return null;
    return left % right;
  }

  Object? _minMaxArgs(List<Object?> args, {required bool pickMax}) {
    FormioDecimal? best;
    for (final arg in args) {
      final dec = FormioDecimal.tryParse(arg);
      if (dec == null) continue;
      if (best == null || (pickMax ? dec > best : dec < best)) {
        best = dec;
      }
    }
    return best == null ? null : _unwrapDecimal(best);
  }

  bool _evalIn(List<Object?> args) {
    if (args.length < 2) return false;
    final needle = args[0];
    final haystack = args[1];
    if (haystack is String) {
      return needle != null && haystack.contains(needle.toString());
    }
    if (haystack is List) {
      return haystack.any((item) => _looseEquals(item, needle));
    }
    return false;
  }

  List<Object?> _evalMerge(List<Object?> args) {
    final merged = <Object?>[];
    for (final arg in args) {
      if (arg is List) {
        merged.addAll(arg);
      } else {
        merged.add(arg);
      }
    }
    return merged;
  }

  Object? _evalHigherOrder(
    Object? rawArgs,
    Object? data, {
    required _HigherOrderMode mode,
  }) {
    if (rawArgs is! List || rawArgs.length < 2) {
      return switch (mode) {
        _HigherOrderMode.map || _HigherOrderMode.filter => const <Object?>[],
        _HigherOrderMode.all || _HigherOrderMode.some => false,
        _HigherOrderMode.none => true,
      };
    }
    final collection = evaluate(rawArgs[0], data);
    final logic = rawArgs[1];
    if (collection is! List) {
      return switch (mode) {
        _HigherOrderMode.map || _HigherOrderMode.filter => const <Object?>[],
        _HigherOrderMode.all || _HigherOrderMode.some => false,
        _HigherOrderMode.none => true,
      };
    }
    if (collection.isEmpty && mode == _HigherOrderMode.all) {
      return false;
    }

    final mapped = <Object?>[];
    for (final element in collection) {
      final result = evaluate(logic, element);
      switch (mode) {
        case _HigherOrderMode.map:
          mapped.add(result);
        case _HigherOrderMode.filter:
          if (isTruthy(result)) mapped.add(element);
        case _HigherOrderMode.all:
          if (!isTruthy(result)) return false;
        case _HigherOrderMode.some:
          if (isTruthy(result)) return true;
        case _HigherOrderMode.none:
          if (isTruthy(result)) return false;
      }
    }
    return switch (mode) {
      _HigherOrderMode.map || _HigherOrderMode.filter => mapped,
      _HigherOrderMode.all || _HigherOrderMode.none => true,
      _HigherOrderMode.some => false,
    };
  }

  Object? _evalReduce(Object? rawArgs, Object? data) {
    if (rawArgs is! List || rawArgs.length < 2) return null;
    final collection = evaluate(rawArgs[0], data);
    final reducerLogic = rawArgs[1];
    var accumulator = rawArgs.length > 2 ? evaluate(rawArgs[2], data) : 0;
    if (collection is! List || collection.isEmpty) {
      return accumulator;
    }
    for (final current in collection) {
      final scope = <String, Object?>{
        if (data is Map)
          for (final entry in data.entries) entry.key.toString(): entry.value,
        'current': current,
        'accumulator': accumulator,
      };
      accumulator = evaluate(reducerLogic, scope);
    }
    return accumulator;
  }

  Object? _evalRound(List<Object?> args) {
    if (args.isEmpty) return 0;
    final dec = FormioDecimal.tryParse(args[0]);
    if (dec == null) return 0;
    final precision = args.length > 1
        ? (FormioDecimal.tryParse(args[1])?.toSafeInt() ?? 0).clamp(0, 12)
        : 0;
    return _unwrapDecimal(dec.round(decimalDigits: precision));
  }

  static Object _unwrapDecimal(FormioDecimal decimal) => decimal.toJsonValue();
}

enum _HigherOrderMode { map, filter, all, some, none }
