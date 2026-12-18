import 'dart:math' as math;

import 'calculus.dart' show Polynomial;
import 'laplace.dart' show RationalFunction;

part 'symbolic_integration.dart';
part 'symbolic_laplace.dart';

const _functions = {
  'sin',
  'cos',
  'tan',
  'exp',
  'ln',
  'sqrt',
  'sinh',
  'cosh',
  'tanh',
  'asinh',
  'acosh',
  'atanh',
  'abs',
};

/// Alternative spellings accepted by the parser, mapped to canonical names.
const _aliases = {
  'log': 'ln',
  'arsinh': 'asinh',
  'arcsinh': 'asinh',
  'arcosh': 'acosh',
  'arccosh': 'acosh',
  'artanh': 'atanh',
  'arctanh': 'atanh',
};

/// A symbolic mathematical expression: an immutable abstract syntax tree
/// that can be parsed, printed, evaluated, differentiated and simplified.
///
/// ```dart
/// final f = Expr.parse('x^2*sin(x)');
/// f.derivative('x');           // 2*x*sin(x) + x^2*cos(x)
/// f.evaluate({'x': 1});        // 0.841...
/// f.taylor('x', 0, 5);         // polynomial approximation
/// ```
sealed class Expr {
  const Expr();

  /// Parses an expression such as `3x^2 - 2*sin(x) + e^(-x)`.
  ///
  /// Supports `+ - * / ^` (also `**`), parentheses, unary minus, implicit
  /// multiplication (`2x`, `3(x+1)`), the functions sin, cos, tan, exp,
  /// ln (alias log), sqrt, abs, the hyperbolic functions sinh, cosh, tanh
  /// and their inverses asinh, acosh, atanh (aliases arsinh/arcsinh,
  /// arcosh/arccosh, artanh/arctanh), and the constants `pi` and `e`.
  /// Throws [FormatException] on invalid input.
  factory Expr.parse(String source) => _Parser(source).parse();

  factory Expr.number(num value) => _Const(value.toDouble());

  factory Expr.variable(String name) => _Var(name);

  /// A function application such as `Expr.function('sin', x)`.
  /// Accepts the same names and aliases as [Expr.parse].
  factory Expr.function(String name, Object argument) {
    final canonical = _aliases[name] ?? name;
    if (!_functions.contains(canonical)) {
      throw ArgumentError.value(name, 'name', 'unknown function');
    }
    return _Fn(canonical, _lift(argument));
  }

  static Expr _lift(Object value) => switch (value) {
    Expr e => e,
    num n => _Const(n.toDouble()),
    _ => throw ArgumentError.value(value, 'value', 'must be num or Expr'),
  };

  Expr operator +(Object other) => _Add(this, _lift(other));
  Expr operator -(Object other) => _Sub(this, _lift(other));
  Expr operator *(Object other) => _Mul(this, _lift(other));
  Expr operator /(Object other) => _Div(this, _lift(other));
  Expr operator -() => _Neg(this);
  Expr pow(Object exponent) => _Pow(this, _lift(exponent));

  /// Numeric value with the given variable bindings.
  /// Throws [ArgumentError] if a variable has no value.
  double evaluate([Map<String, num> variables = const {}]);

  /// Free variables, e.g. `{x, y}` for `x*y + 1`.
  Set<String> get variables;

  /// Replaces every occurrence of variable [name] with [value]
  /// (a num or an [Expr]).
  Expr substitute(String name, Object value);

  /// The [order]-th derivative with respect to [variable], simplified.
  Expr derivative(String variable, [int order = 1]) {
    if (order < 0) throw ArgumentError.value(order, 'order', 'must be >= 0');
    var result = this;
    for (var i = 0; i < order; i++) {
      result = result._derive(variable).simplify();
    }
    return result;
  }

  /// Partial derivatives with respect to [variables] (default: all, sorted).
  Map<String, Expr> gradient([List<String>? variables]) {
    final names = variables ?? (this.variables.toList()..sort());
    return {for (final v in names) v: derivative(v)};
  }

  /// Taylor polynomial of degree [order] around [variable] = [at]:
  /// Σ f⁽ᵏ⁾(a)/k! · (x − a)ᵏ.
  Expr taylor(String variable, num at, int order) {
    Expr sum = const _Const(0);
    var term = this;
    var factorial = 1.0;
    for (var k = 0; k <= order; k++) {
      if (k > 0) factorial *= k;
      final coefficient = term.substitute(variable, at).simplify();
      sum =
          sum +
          coefficient / factorial * (_Var(variable) - at).pow(k.toDouble());
      term = term.derivative(variable);
    }
    return sum.simplify();
  }

  /// Rewrites the tree with algebraic identities (constant folding, x + 0,
  /// x·1, x·x → x², like terms, …) until nothing changes.
  Expr simplify() {
    var current = this;
    for (var pass = 0; pass < 50; pass++) {
      final next = current._simplifyOnce();
      if (next == current) return next;
      current = next;
    }
    return current;
  }

  /// Compiles to a closure taking values in the order of [variables].
  /// Faster than [evaluate] when called many times (no map lookups).
  double Function(List<num> values) compile(List<String> variables) {
    final index = {for (var i = 0; i < variables.length; i++) variables[i]: i};
    final f = _compile(index);
    return (values) {
      if (values.length != variables.length) {
        throw ArgumentError('Expected ${variables.length} values');
      }
      return f(values);
    };
  }

  /// Compiles to a one-variable function, e.g. for plotting or integration.
  double Function(num x) toFunction(String variable) {
    final f = compile([variable]);
    return (x) => f([x]);
  }

  /// Indefinite integral ∫ this d[variable] (without the + C).
  ///
  /// Rule-based: linearity, power rule, standard functions of a linear
  /// argument, the log rule ∫u'/u, substitution ∫f(g)·g', integration by
  /// parts for polynomial × exp/sin/cos/sinh/cosh/aˣ/ln, and power
  /// reduction for sin², cos², sinh² and cosh². Every result is checked by
  /// differentiating it.
  /// Throws [UnsupportedError] when no rule applies — many integrals, such
  /// as ∫e^(−x²) dx, have no elementary antiderivative at all.
  Expr antiderivative(String variable) => _antiderivative(this, variable);

  /// ∫ₐᵇ this d[variable] = F(b) − F(a), using [antiderivative].
  /// [others] supplies values for any other variables. Only valid when the
  /// integrand is continuous on [a, b].
  double definiteIntegral(
    String variable,
    num a,
    num b, [
    Map<String, num> others = const {},
  ]) {
    final f = antiderivative(variable);
    return f.evaluate({...others, variable: b}) -
        f.evaluate({...others, variable: a});
  }

  /// Laplace transform L{f}(s) = ∫₀^∞ f(t)·e^(−st) dt from a table of
  /// rules (polynomials, e^(at), sin, cos, shifting by e^(at),
  /// multiplication by tⁿ). Throws [UnsupportedError] outside the table.
  RationalFunction laplace({String variable = 't'}) => _laplace(this, variable);

  Expr _derive(String variable);
  Expr _simplifyOnce();
  double Function(List<num>) _compile(Map<String, int> index);
  int get _precedence;
}

// ---------------------------------------------------------------------------
// Nodes
// ---------------------------------------------------------------------------

final class _Const extends Expr {
  final double value;
  const _Const(this.value);

  bool get isZero => value == 0;
  bool get isOne => value == 1;

  @override
  double evaluate([Map<String, num> variables = const {}]) => value;
  @override
  Set<String> get variables => const {};
  @override
  Expr substitute(String name, Object value) => this;
  @override
  Expr _derive(String variable) => const _Const(0);
  @override
  Expr _simplifyOnce() => this;
  @override
  double Function(List<num>) _compile(Map<String, int> index) =>
      (_) => value;
  @override
  int get _precedence => value < 0 ? 3 : 5;
  @override
  bool operator ==(Object other) => other is _Const && other.value == value;
  @override
  int get hashCode => value.hashCode;
  @override
  String toString() {
    if (value == value.roundToDouble() && value.abs() < 1e15) {
      return value.toInt().toString();
    }
    return value.toString();
  }
}

final class _Var extends Expr {
  final String name;
  const _Var(this.name);

  @override
  double evaluate([Map<String, num> variables = const {}]) =>
      (variables[name] ??
              (throw ArgumentError('No value for variable "$name"')))
          .toDouble();
  @override
  Set<String> get variables => {name};
  @override
  Expr substitute(String name, Object value) =>
      name == this.name ? Expr._lift(value) : this;
  @override
  Expr _derive(String variable) => _Const(variable == name ? 1 : 0);
  @override
  Expr _simplifyOnce() => this;
  @override
  double Function(List<num>) _compile(Map<String, int> index) {
    final i =
        index[name] ?? (throw ArgumentError('Variable "$name" not listed'));
    return (values) => values[i].toDouble();
  }

  @override
  int get _precedence => 5;
  @override
  bool operator ==(Object other) => other is _Var && other.name == name;
  @override
  int get hashCode => name.hashCode;
  @override
  String toString() => name;
}

abstract final class _Binary extends Expr {
  final Expr left;
  final Expr right;
  const _Binary(this.left, this.right);

  Expr _rebuild(Expr l, Expr r);

  @override
  Set<String> get variables => {...left.variables, ...right.variables};
  @override
  Expr substitute(String name, Object value) =>
      _rebuild(left.substitute(name, value), right.substitute(name, value));
  @override
  bool operator ==(Object other) =>
      other.runtimeType == runtimeType &&
      other is _Binary &&
      other.left == left &&
      other.right == right;
  @override
  int get hashCode => Object.hash(runtimeType, left, right);
}

String _wrap(Expr e, bool parenthesise) => parenthesise ? '($e)' : '$e';

/// Splits `c*rest` into (c, rest) for collecting like terms.
(double, Expr) _coefficient(Expr e) => switch (e) {
  _Mul(left: _Const(:final value), :final right) => (value, right),
  _Neg(:final operand) => (-1, operand),
  _ => (1, e),
};

Expr _scaled(double c, Expr rest) => c == 0
    ? const _Const(0)
    : c == 1
    ? rest
    : _Mul(_Const(c), rest);

/// Splits `base^n` into (base, n); anything else is (e, 1).
(Expr, Expr) _powerParts(Expr e) =>
    e is _Pow ? (e.left, e.right) : (e, const _Const(1));

final class _Add extends _Binary {
  const _Add(super.left, super.right);
  @override
  Expr _rebuild(Expr l, Expr r) => _Add(l, r);
  @override
  double evaluate([Map<String, num> variables = const {}]) =>
      left.evaluate(variables) + right.evaluate(variables);
  @override
  Expr _derive(String v) => _Add(left._derive(v), right._derive(v));
  @override
  double Function(List<num>) _compile(Map<String, int> index) {
    final l = left._compile(index), r = right._compile(index);
    return (x) => l(x) + r(x);
  }

  @override
  Expr _simplifyOnce() {
    final l = left._simplifyOnce(), r = right._simplifyOnce();
    if (l is _Const && r is _Const) return _Const(l.value + r.value);
    if (l is _Const && l.isZero) return r;
    if (r is _Const && r.isZero) return l;
    if (r is _Neg) return _Sub(l, r.operand);
    if (l is _Neg) return _Sub(r, l.operand);
    if (r is _Const && r.value < 0) return _Sub(l, _Const(-r.value));
    if (r case _Mul(left: _Const(:final value), right: final rest)
        when value < 0) {
      return _Sub(l, _Mul(_Const(-value), rest));
    }
    if (r is _Const) {
      if (l case _Add(left: final inner, right: _Const(:final value))) {
        return _Add(inner, _Const(value + r.value));
      }
    }
    final (c1, rest1) = _coefficient(l);
    final (c2, rest2) = _coefficient(r);
    if (rest1 == rest2) return _scaled(c1 + c2, rest1);
    return _Add(l, r);
  }

  @override
  int get _precedence => 1;
  @override
  String toString() => '$left + $right';
}

final class _Sub extends _Binary {
  const _Sub(super.left, super.right);
  @override
  Expr _rebuild(Expr l, Expr r) => _Sub(l, r);
  @override
  double evaluate([Map<String, num> variables = const {}]) =>
      left.evaluate(variables) - right.evaluate(variables);
  @override
  Expr _derive(String v) => _Sub(left._derive(v), right._derive(v));
  @override
  double Function(List<num>) _compile(Map<String, int> index) {
    final l = left._compile(index), r = right._compile(index);
    return (x) => l(x) - r(x);
  }

  @override
  Expr _simplifyOnce() {
    final l = left._simplifyOnce(), r = right._simplifyOnce();
    if (l is _Const && r is _Const) return _Const(l.value - r.value);
    if (r is _Const && r.isZero) return l;
    if (l is _Const && l.isZero) return _Neg(r);
    if (l == r) return const _Const(0);
    // a − (a − c) → c
    if (r case _Sub(left: final inner, right: final rest) when inner == l) {
      return rest;
    }
    if (r is _Neg) return _Add(l, r.operand);
    if (r is _Const && r.value < 0) return _Add(l, _Const(-r.value));
    final (c1, rest1) = _coefficient(l);
    final (c2, rest2) = _coefficient(r);
    if (rest1 == rest2) return _scaled(c1 - c2, rest1);
    return _Sub(l, r);
  }

  @override
  int get _precedence => 1;
  @override
  String toString() => '$left - ${_wrap(right, right._precedence <= 1)}';
}

final class _Mul extends _Binary {
  const _Mul(super.left, super.right);
  @override
  Expr _rebuild(Expr l, Expr r) => _Mul(l, r);
  @override
  double evaluate([Map<String, num> variables = const {}]) =>
      left.evaluate(variables) * right.evaluate(variables);
  @override
  Expr _derive(String v) =>
      _Add(_Mul(left._derive(v), right), _Mul(left, right._derive(v)));
  @override
  double Function(List<num>) _compile(Map<String, int> index) {
    final l = left._compile(index), r = right._compile(index);
    return (x) => l(x) * r(x);
  }

  @override
  Expr _simplifyOnce() {
    final l = left._simplifyOnce(), r = right._simplifyOnce();
    if (l is _Const && r is _Const) return _Const(l.value * r.value);
    if ((l is _Const && l.isZero) || (r is _Const && r.isZero)) {
      return const _Const(0);
    }
    if (l is _Const && l.isOne) return r;
    if (r is _Const && r.isOne) return l;
    if (l is _Const && l.value == -1) return _Neg(r);
    if (r is _Const && r.value == -1) return _Neg(l);
    if (r is _Const) return _Mul(r, l);
    if (l is _Const) {
      if (r case _Mul(left: _Const(:final value), right: final rest)) {
        return _Mul(_Const(l.value * value), rest);
      }
    }
    if (l is _Neg) return _Neg(_Mul(l.operand, r));
    if (r is _Neg) return _Neg(_Mul(l, r.operand));
    // Hoist numeric factors to the front: y·(c·x) → c·(y·x), (c·x)·y → c·(x·y)
    if (l is! _Const) {
      if (r case _Mul(left: _Const(:final value), right: final rest)) {
        return _Mul(_Const(value), _Mul(l, rest));
      }
      if (r is! _Const) {
        if (l case _Mul(left: _Const(:final value), right: final rest)) {
          return _Mul(_Const(value), _Mul(rest, r));
        }
      }
    }
    if (r case _Div(left: _Const(:final value), right: final denominator)) {
      // a·(c/b) = (c·a)/b, so constants can meet and fold: 2x·(0.5/u) → x/u
      return _Div(_Mul(_Const(value), l), denominator);
    }
    final (b1, n1) = _powerParts(l);
    final (b2, n2) = _powerParts(r);
    if (b1 == b2 && b1 is! _Const) return _Pow(b1, _Add(n1, n2));
    return _Mul(l, r);
  }

  @override
  int get _precedence => 2;
  @override
  String toString() =>
      '${_wrap(left, left._precedence < 2)}*${_wrap(right, right._precedence < 2)}';
}

final class _Div extends _Binary {
  const _Div(super.left, super.right);
  @override
  Expr _rebuild(Expr l, Expr r) => _Div(l, r);
  @override
  double evaluate([Map<String, num> variables = const {}]) =>
      left.evaluate(variables) / right.evaluate(variables);
  @override
  Expr _derive(String v) => _Div(
    _Sub(_Mul(left._derive(v), right), _Mul(left, right._derive(v))),
    _Pow(right, const _Const(2)),
  );
  @override
  double Function(List<num>) _compile(Map<String, int> index) {
    final l = left._compile(index), r = right._compile(index);
    return (x) => l(x) / r(x);
  }

  @override
  Expr _simplifyOnce() {
    final l = left._simplifyOnce(), r = right._simplifyOnce();
    if (l is _Const && r is _Const && !r.isZero) {
      return _Const(l.value / r.value);
    }
    if (l is _Const && l.isZero && !(r is _Const && r.isZero)) {
      return const _Const(0);
    }
    if (r is _Const && r.isOne) return l;
    if (l == r) return const _Const(1);
    if (r is _Const && r.value != 0) {
      // x/−c → −(x/c); x/0.5 → 2x; (a/c₁)/c₂ → a/(c₁c₂); (k·a)/c → (k/c)·a
      if (r.value < 0) return _Neg(_Div(l, _Const(-r.value)));
      final inverse = 1 / r.value;
      if (r.value < 1 && inverse == inverse.roundToDouble()) {
        return _Mul(_Const(inverse), l);
      }
      if (l case _Div(left: final inner, right: _Const(:final value))) {
        return _Div(inner, _Const(value * r.value));
      }
      if (l case _Mul(left: _Const(:final value), right: final rest)) {
        return _scaled(value / r.value, rest);
      }
    }
    if (l is _Neg) return _Neg(_Div(l.operand, r));
    final (c1, rest1) = _coefficient(l);
    final (c2, rest2) = _coefficient(r);
    if (c2 != 1 && c2 != 0 && rest2 is! _Const) {
      // (c1·a)/(c2·b) = (c1/c2)·(a/b), e.g. 2x/(2√u) → x/√u, 6/(2x) → 3/x
      if (l is _Const) return _Div(_Const(l.value / c2), rest2);
      return _scaled(c1 / c2, _Div(rest1, rest2));
    }
    if (c1 != 1 && rest1 is! _Const && rest2 is! _Const) {
      return _scaled(c1, _Div(rest1, rest2));
    }
    final (b1, n1) = _powerParts(l);
    final (b2, n2) = _powerParts(r);
    if (b1 == b2 && b1 is! _Const) return _Pow(b1, _Sub(n1, n2));
    return _Div(l, r);
  }

  @override
  int get _precedence => 2;
  @override
  String toString() =>
      '${_wrap(left, left._precedence < 2)}/${_wrap(right, right._precedence <= 2)}';
}

final class _Pow extends _Binary {
  const _Pow(super.left, super.right);
  @override
  Expr _rebuild(Expr l, Expr r) => _Pow(l, r);
  @override
  double evaluate([Map<String, num> variables = const {}]) =>
      math.pow(left.evaluate(variables), right.evaluate(variables)).toDouble();
  @override
  Expr _derive(String v) {
    final base = left, exponent = right;
    if (!exponent.variables.contains(v)) {
      // Power rule: d(u^n) = n·u^(n−1)·u'
      return _Mul(
        _Mul(exponent, _Pow(base, _Sub(exponent, const _Const(1)))),
        base._derive(v),
      );
    }
    if (!base.variables.contains(v)) {
      // Exponential rule: d(a^u) = a^u·ln(a)·u'
      return _Mul(_Mul(this, _Fn('ln', base)), exponent._derive(v));
    }
    // General: d(u^w) = u^w·(w'·ln u + w·u'/u)
    return _Mul(
      this,
      _Add(
        _Mul(exponent._derive(v), _Fn('ln', base)),
        _Div(_Mul(exponent, base._derive(v)), base),
      ),
    );
  }

  @override
  double Function(List<num>) _compile(Map<String, int> index) {
    final l = left._compile(index), r = right._compile(index);
    return (x) => math.pow(l(x), r(x)).toDouble();
  }

  @override
  Expr _simplifyOnce() {
    final l = left._simplifyOnce(), r = right._simplifyOnce();
    if (l is _Const && r is _Const) {
      final folded = math.pow(l.value, r.value).toDouble();
      if (folded.isFinite) return _Const(folded);
    }
    if (r is _Const && r.isZero) return const _Const(1);
    if (r is _Const && r.isOne) return l;
    if (l is _Const && l.isOne) return const _Const(1);
    if (l is _Const && l.isZero && r is _Const && r.value > 0) {
      return const _Const(0);
    }
    // (u^m)^n = u^(m·n) only for integers, where it holds for every u.
    if (r is _Const && r.value == r.value.roundToDouble()) {
      if (l case _Pow(left: final base, right: _Const(:final value))
          when value == value.roundToDouble()) {
        return _Pow(base, _Const(value * r.value));
      }
    }
    return _Pow(l, r);
  }

  @override
  int get _precedence => 4;
  @override
  String toString() =>
      '${_wrap(left, left._precedence < 5)}^${_wrap(right, right._precedence < 3)}';
}

final class _Neg extends Expr {
  final Expr operand;
  const _Neg(this.operand);

  @override
  double evaluate([Map<String, num> variables = const {}]) =>
      -operand.evaluate(variables);
  @override
  Set<String> get variables => operand.variables;
  @override
  Expr substitute(String name, Object value) =>
      _Neg(operand.substitute(name, value));
  @override
  Expr _derive(String v) => _Neg(operand._derive(v));
  @override
  double Function(List<num>) _compile(Map<String, int> index) {
    final f = operand._compile(index);
    return (x) => -f(x);
  }

  @override
  Expr _simplifyOnce() {
    final a = operand._simplifyOnce();
    if (a is _Const) return _Const(a.isZero ? 0 : -a.value);
    if (a is _Neg) return a.operand;
    if (a case _Mul(left: _Const(:final value), right: final rest)) {
      return _Mul(_Const(-value), rest);
    }
    if (a is _Sub) return _Sub(a.right, a.left);
    return _Neg(a);
  }

  @override
  int get _precedence => 3;
  @override
  bool operator ==(Object other) => other is _Neg && other.operand == operand;
  @override
  int get hashCode => Object.hash(_Neg, operand);
  @override
  // -(a*b) and -(a/b) print as -a*b and -a/b: they parse back to the same
  // value, since (-a)*b = -(a*b).
  String toString() => '-${_wrap(operand, operand._precedence < 2)}';
}

final class _Fn extends Expr {
  final String name;
  final Expr argument;
  const _Fn(this.name, this.argument);

  static double apply(String name, double x) => switch (name) {
    'sin' => math.sin(x),
    'cos' => math.cos(x),
    'tan' => math.tan(x),
    'exp' => math.exp(x),
    'ln' => math.log(x),
    'sqrt' => math.sqrt(x),
    'sinh' => (math.exp(x) - math.exp(-x)) / 2,
    'cosh' => (math.exp(x) + math.exp(-x)) / 2,
    'tanh' => _tanh(x),
    // Inverse hyperbolics via their log forms; asinh uses symmetry so that
    // large negative x doesn't cancel catastrophically.
    'asinh' => (x < 0 ? -1 : 1) * math.log(x.abs() + math.sqrt(x * x + 1)),
    'acosh' => math.log(x + math.sqrt(x * x - 1)),
    'atanh' => 0.5 * math.log((1 + x) / (1 - x)),
    'abs' => x.abs(),
    _ => throw StateError('Unknown function $name'),
  };

  static double _tanh(double x) {
    if (x > 20) return 1;
    if (x < -20) return -1;
    final e2 = math.exp(2 * x);
    return (e2 - 1) / (e2 + 1);
  }

  @override
  double evaluate([Map<String, num> variables = const {}]) =>
      apply(name, argument.evaluate(variables));
  @override
  Set<String> get variables => argument.variables;
  @override
  Expr substitute(String n, Object value) =>
      _Fn(name, argument.substitute(n, value));

  @override
  Expr _derive(String v) {
    final u = argument;
    final Expr outer = switch (name) {
      'sin' => _Fn('cos', u),
      'cos' => _Neg(_Fn('sin', u)),
      'tan' => _Div(const _Const(1), _Pow(_Fn('cos', u), const _Const(2))),
      'exp' => this,
      'ln' => _Div(const _Const(1), u),
      'sqrt' => _Div(const _Const(1), _Mul(const _Const(2), this)),
      'sinh' => _Fn('cosh', u),
      'cosh' => _Fn('sinh', u), // no minus sign, unlike cos
      'tanh' => _Sub(const _Const(1), _Pow(this, const _Const(2))),
      'asinh' => _Div(
        const _Const(1),
        _Fn('sqrt', _Add(_Pow(u, const _Const(2)), const _Const(1))),
      ),
      'acosh' => _Div(
        const _Const(1),
        _Fn('sqrt', _Sub(_Pow(u, const _Const(2)), const _Const(1))),
      ),
      'atanh' => _Div(
        const _Const(1),
        _Sub(const _Const(1), _Pow(u, const _Const(2))),
      ),
      'abs' => _Div(u, this),
      _ => throw StateError('Unknown function $name'),
    };
    // Chain rule: d f(u) = f'(u)·u'
    return _Mul(u._derive(v), outer);
  }

  @override
  double Function(List<num>) _compile(Map<String, int> index) {
    final f = argument._compile(index);
    final n = name;
    return (x) => apply(n, f(x));
  }

  @override
  Expr _simplifyOnce() {
    final a = argument._simplifyOnce();
    if (a is _Const) {
      // Fold only exact results such as sin(0) = 0 or exp(0) = 1, so that
      // sin(1) stays symbolic instead of becoming 0.8414709848078965.
      final folded = apply(name, a.value);
      if (folded.isFinite && folded == folded.roundToDouble()) {
        return _Const(folded);
      }
    }
    if (name == 'ln' && a is _Fn && a.name == 'exp') return a.argument;
    if (name == 'exp' && a is _Fn && a.name == 'ln') return a.argument;
    // cosh is even and sinh, tanh are odd: cosh(−u) = cosh u, sinh(−u) = −sinh u.
    if (a is _Neg) {
      if (name == 'cosh') return _Fn(name, a.operand);
      if (name == 'sinh' || name == 'tanh') return _Neg(_Fn(name, a.operand));
    }
    // Each inverse undoes its function for every real input.
    if (a is _Fn &&
        ((name == 'sinh' && a.name == 'asinh') ||
            (name == 'asinh' && a.name == 'sinh') ||
            (name == 'atanh' && a.name == 'tanh'))) {
      return a.argument;
    }
    return _Fn(name, a);
  }

  @override
  int get _precedence => 5;
  @override
  bool operator ==(Object other) =>
      other is _Fn && other.name == name && other.argument == argument;
  @override
  int get hashCode => Object.hash(name, argument);
  @override
  String toString() => '$name($argument)';
}

// ---------------------------------------------------------------------------
// Parser (recursive descent)
//
//   expr    := term (('+' | '-') term)*
//   term    := unary (('*' | '/') unary | <implicit> unary)*
//   unary   := '-' unary | '+' unary | power
//   power   := primary (('^' | '**') unary)?        right-associative
//   primary := number | name | function '(' expr ')' | '(' expr ')'
// ---------------------------------------------------------------------------

enum _TokenType { number, name, op, end }

class _Token {
  final _TokenType type;
  final String text;
  final int position;
  const _Token(this.type, this.text, this.position);
}

class _Parser {
  final String source;
  final List<_Token> _tokens;
  int _pos = 0;

  _Parser(this.source) : _tokens = _tokenize(source);

  static List<_Token> _tokenize(String s) {
    final tokens = <_Token>[];
    var i = 0;
    bool isDigit(int c) => c >= 0x30 && c <= 0x39;
    bool isLetter(int c) =>
        (c >= 0x41 && c <= 0x5A) || (c >= 0x61 && c <= 0x7A) || c == 0x5F;
    while (i < s.length) {
      final c = s.codeUnitAt(i);
      if (c == 0x20 || c == 0x09 || c == 0x0A || c == 0x0D) {
        i++;
      } else if (isDigit(c) || c == 0x2E) {
        final start = i;
        while (i < s.length &&
            (isDigit(s.codeUnitAt(i)) || s.codeUnitAt(i) == 0x2E)) {
          i++;
        }
        final text = s.substring(start, i);
        if (double.tryParse(text) == null) {
          throw FormatException('Invalid number "$text"', s, start);
        }
        tokens.add(_Token(_TokenType.number, text, start));
      } else if (isLetter(c)) {
        final start = i;
        while (i < s.length &&
            (isLetter(s.codeUnitAt(i)) || isDigit(s.codeUnitAt(i)))) {
          i++;
        }
        tokens.add(_Token(_TokenType.name, s.substring(start, i), start));
      } else if (s.startsWith('**', i)) {
        tokens.add(_Token(_TokenType.op, '^', i));
        i += 2;
      } else if ('+-*/^()'.contains(s[i])) {
        tokens.add(_Token(_TokenType.op, s[i], i));
        i++;
      } else {
        throw FormatException('Unexpected character "${s[i]}"', s, i);
      }
    }
    tokens.add(_Token(_TokenType.end, '', s.length));
    return tokens;
  }

  _Token get _peek => _tokens[_pos];

  bool _isOp(String op) => _peek.type == _TokenType.op && _peek.text == op;

  Never _fail(String message) =>
      throw FormatException(message, source, _peek.position);

  void _expect(String op) {
    if (!_isOp(op)) _fail('Expected "$op"');
    _pos++;
  }

  Expr parse() {
    if (_peek.type == _TokenType.end) _fail('Empty expression');
    final e = _expr();
    if (_peek.type != _TokenType.end) _fail('Unexpected "${_peek.text}"');
    return e;
  }

  Expr _expr() {
    var e = _term();
    while (_isOp('+') || _isOp('-')) {
      final op = _tokens[_pos++].text;
      final r = _term();
      e = op == '+' ? _Add(e, r) : _Sub(e, r);
    }
    return e;
  }

  bool get _startsOperand =>
      _peek.type == _TokenType.number ||
      _peek.type == _TokenType.name ||
      _isOp('(');

  Expr _term() {
    var e = _unary();
    while (true) {
      if (_isOp('*') || _isOp('/')) {
        final op = _tokens[_pos++].text;
        final r = _unary();
        e = op == '*' ? _Mul(e, r) : _Div(e, r);
      } else if (_startsOperand) {
        e = _Mul(e, _unary()); // implicit multiplication: 2x, 3(x + 1)
      } else {
        return e;
      }
    }
  }

  Expr _unary() {
    if (_isOp('-')) {
      _pos++;
      return _Neg(_unary());
    }
    if (_isOp('+')) {
      _pos++;
      return _unary();
    }
    return _power();
  }

  Expr _power() {
    final base = _primary();
    if (_isOp('^')) {
      _pos++;
      return _Pow(base, _unary());
    }
    return base;
  }

  Expr _primary() {
    final t = _peek;
    switch (t.type) {
      case _TokenType.number:
        _pos++;
        return _Const(double.parse(t.text));
      case _TokenType.name:
        _pos++;
        if (_isOp('(')) {
          final name = _aliases[t.text] ?? t.text;
          if (!_functions.contains(name)) {
            throw FormatException(
              'Unknown function "${t.text}" (write a*(b) for multiplication)',
              source,
              t.position,
            );
          }
          _pos++;
          final argument = _expr();
          _expect(')');
          return _Fn(name, argument);
        }
        if (_functions.contains(t.text) || _aliases.containsKey(t.text)) {
          throw FormatException(
            'Function "${t.text}" needs parentheses',
            source,
            t.position,
          );
        }
        return switch (t.text) {
          'pi' => const _Const(math.pi),
          'e' => const _Const(math.e),
          _ => _Var(t.text),
        };
      case _TokenType.op when t.text == '(':
        _pos++;
        final e = _expr();
        _expect(')');
        return e;
      default:
        _fail(
          t.type == _TokenType.end
              ? 'Unexpected end of expression'
              : 'Unexpected "${t.text}"',
        );
    }
  }
}
