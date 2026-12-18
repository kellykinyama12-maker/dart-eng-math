part of 'symbolic.dart';

// Symbolic integration by pattern matching on the expression tree.
// Every rule returns null when it does not apply; the public entry point
// verifies the final answer by differentiation.

const _probe = [0.37, 0.81, 1.29, 1.93, 2.47];

bool _hasVar(Expr e, String v) => e.variables.contains(v);

double _snap(double x) {
  final r = x.roundToDouble();
  return (x - r).abs() <= 1e-9 * math.max(1, x.abs()) ? r : x;
}

Map<String, double> _environment(Set<String> names, String v, double x) {
  final sorted = names.toList()..sort();
  return {
    for (var i = 0; i < sorted.length; i++)
      sorted[i]: sorted[i] == v ? x : 0.6 + 0.17 * i,
  };
}

Expr _antiderivative(Expr f, String v) {
  final integrand = f.simplify();
  final result = _integrate(integrand, v, 0);
  if (result == null) {
    throw UnsupportedError(
      'No symbolic antiderivative found for $f '
      '(it may not have an elementary one; integrate numerically instead)',
    );
  }
  final antiderivative = result.simplify();
  _verify(antiderivative, integrand, v);
  return antiderivative;
}

void _verify(Expr antiderivative, Expr integrand, String v) {
  final check = antiderivative.derivative(v);
  final names = {...check.variables, ...integrand.variables, v};
  for (final x in _probe) {
    final env = _environment(names, v, x);
    final expected = integrand.evaluate(env), actual = check.evaluate(env);
    if (!expected.isFinite || !actual.isFinite) continue;
    if ((expected - actual).abs() > 1e-6 * math.max(1, expected.abs())) {
      throw StateError(
        'Internal error: d/d$v of $antiderivative does not match $integrand',
      );
    }
  }
}

/// u' if u is linear in v (u' free of v and non-zero), else null.
Expr? _linearSlope(Expr u, String v) {
  if (!_hasVar(u, v)) return null;
  final slope = u.derivative(v);
  if (_hasVar(slope, v)) return null;
  if (slope is _Const && slope.isZero) return null;
  return slope;
}

/// numerator / denominator when that ratio does not depend on v.
Expr? _constantRatio(Expr numerator, Expr denominator, String v) {
  final ratio = _Div(numerator, denominator).simplify();
  if (!_hasVar(ratio, v)) return ratio;
  if (ratio.variables.length != 1) return null;
  double? value;
  for (final x in _probe) {
    final y = ratio.evaluate({v: x});
    if (!y.isFinite) continue;
    if (value == null) {
      value = y;
    } else if ((y - value).abs() > 1e-9 * math.max(1, value.abs())) {
      return null;
    }
  }
  return value == null ? null : _Const(_snap(value));
}

/// The expression as a polynomial in v with numeric coefficients, or null.
Polynomial? _toPolynomial(Expr e, String v) {
  Polynomial? both(
    Expr l,
    Expr r,
    Polynomial Function(Polynomial, Polynomial) op,
  ) {
    final a = _toPolynomial(l, v), b = _toPolynomial(r, v);
    return a == null || b == null ? null : op(a, b);
  }

  switch (e) {
    case _Const(:final value):
      return Polynomial([value]);
    case _Var(:final name):
      return name == v ? Polynomial(const [1, 0]) : null;
    case _Add(:final left, :final right):
      return both(left, right, (a, b) => a + b);
    case _Sub(:final left, :final right):
      return both(left, right, (a, b) => a - b);
    case _Mul(:final left, :final right):
      return both(left, right, (a, b) => a * b);
    case _Neg(:final operand):
      final p = _toPolynomial(operand, v);
      return p == null ? null : Polynomial(const [-1]) * p;
    case _Div(:final left, right: _Const(:final value)) when value != 0:
      final p = _toPolynomial(left, v);
      return p == null ? null : p * Polynomial([1 / value]);
    case _Pow(:final left, right: _Const(:final value))
        when value >= 0 && value <= 64 && value == value.roundToDouble():
      final base = _toPolynomial(left, v);
      if (base == null) return null;
      var result = Polynomial(const [1]);
      for (var i = 0; i < value; i++) {
        result = result * base;
      }
      return result;
    default:
      return null;
  }
}

Expr _fromPolynomial(Polynomial p, String v) {
  Expr sum = const _Const(0);
  for (var i = 0; i <= p.degree; i++) {
    final c = p.coefficients[i];
    if (c == 0) continue;
    final power = p.degree - i;
    final Expr x = power == 0
        ? const _Const(1)
        : power == 1
        ? _Var(v)
        : _Pow(_Var(v), _Const(power.toDouble()));
    sum = _Add(sum, _Mul(_Const(c), x));
  }
  return sum.simplify();
}

Expr? _times(Expr factor, Expr? integral) =>
    integral == null ? null : _Mul(factor, integral);

Expr? _integrate(Expr e, String v, int depth) {
  if (depth > 12) return null;
  if (!_hasVar(e, v)) return _Mul(e, _Var(v));
  final poly = _toPolynomial(e, v);
  if (poly != null) return _fromPolynomial(poly.integral(), v);
  final d = depth + 1;

  switch (e) {
    case _Add(:final left, :final right):
      final l = _integrate(left, v, d), r = _integrate(right, v, d);
      return l == null || r == null ? null : _Add(l, r);
    case _Sub(:final left, :final right):
      final l = _integrate(left, v, d), r = _integrate(right, v, d);
      return l == null || r == null ? null : _Sub(l, r);
    case _Neg(:final operand):
      final i = _integrate(operand, v, d);
      return i == null ? null : _Neg(i);
    case _Mul(:final left, :final right):
      if (!_hasVar(left, v)) return _times(left, _integrate(right, v, d));
      if (!_hasVar(right, v)) return _times(right, _integrate(left, v, d));
      return _bySubstitution(left, right, v, d) ??
          _bySubstitution(right, left, v, d) ??
          _byParts(left, right, v, d) ??
          _byParts(right, left, v, d);
    case _Div(:final left, :final right):
      if (!_hasVar(right, v)) {
        final i = _integrate(left, v, d);
        return i == null ? null : _Div(i, right);
      }
      // Log rule: ∫ k·u'/u = k·ln|u|
      final k = _constantRatio(left, right.derivative(v), v);
      if (k != null) return _Mul(k, _Fn('ln', _Fn('abs', right)));
      return _integrate(
        _Mul(left, _Pow(right, const _Const(-1))).simplify(),
        v,
        d,
      );
    case _Pow(:final left, :final right):
      if (!_hasVar(right, v)) {
        final a = _linearSlope(left, v);
        if (a != null) {
          if (right is _Const && right.value == -1) {
            return _Div(_Fn('ln', _Fn('abs', left)), a);
          }
          final next = _Add(right, const _Const(1));
          return _Div(_Pow(left, next), _Mul(next, a));
        }
        if (left case _Fn(name: 'sqrt', :final argument)) {
          return _integrate(
            _Pow(argument, _Mul(right, const _Const(0.5))),
            v,
            d,
          );
        }
        // Power reduction: sin²u = (1 − cos 2u)/2, cos²u = (1 + cos 2u)/2
        if (right is _Const &&
            right.value == 2 &&
            left is _Fn &&
            (left.name == 'sin' || left.name == 'cos') &&
            _linearSlope(left.argument, v) != null) {
          final sign = left.name == 'sin' ? -1.0 : 1.0;
          final cos2u = _Fn('cos', _Mul(const _Const(2), left.argument));
          return _integrate(
            _Div(
              _Add(const _Const(1), _Mul(_Const(sign), cos2u)),
              const _Const(2),
            ),
            v,
            d,
          );
        }
        // sinh²u = (cosh 2u − 1)/2, cosh²u = (cosh 2u + 1)/2
        if (right is _Const &&
            right.value == 2 &&
            left is _Fn &&
            (left.name == 'sinh' || left.name == 'cosh') &&
            _linearSlope(left.argument, v) != null) {
          final sign = left.name == 'sinh' ? -1.0 : 1.0;
          final cosh2u = _Fn('cosh', _Mul(const _Const(2), left.argument));
          return _integrate(
            _Div(_Add(cosh2u, _Const(sign)), const _Const(2)),
            v,
            d,
          );
        }
        return null;
      }
      if (!_hasVar(left, v)) {
        // ∫ a^u = a^u / (ln a · u')
        final a = _linearSlope(right, v);
        if (a != null) return _Div(e, _Mul(_Fn('ln', left), a));
      }
      return null;
    case _Fn(:final name, :final argument):
      final a = _linearSlope(argument, v);
      if (a == null) return null;
      final antiderivative = _fnAntiderivative(name, argument);
      return antiderivative == null ? null : _Div(antiderivative, a);
    default:
      return null;
  }
}

/// ∫ f(u) du for the built-in functions.
Expr? _fnAntiderivative(String name, Expr u) => switch (name) {
  'sin' => _Neg(_Fn('cos', u)),
  'cos' => _Fn('sin', u),
  'tan' => _Neg(_Fn('ln', _Fn('abs', _Fn('cos', u)))),
  'exp' => _Fn('exp', u),
  'ln' => _Sub(_Mul(u, _Fn('ln', u)), u),
  'sqrt' => _Mul(const _Const(2 / 3), _Pow(u, const _Const(1.5))),
  'sinh' => _Fn('cosh', u),
  'cosh' => _Fn('sinh', u),
  'tanh' => _Fn('ln', _Add(_Fn('exp', u), _Fn('exp', _Neg(u)))),
  // By parts: ∫f⁻¹(u) du = u·f⁻¹(u) − ∫u·(f⁻¹)′(u) du
  'asinh' => _Sub(
    _Mul(u, _Fn('asinh', u)),
    _Fn('sqrt', _Add(_Pow(u, const _Const(2)), const _Const(1))),
  ),
  'acosh' => _Sub(
    _Mul(u, _Fn('acosh', u)),
    _Fn('sqrt', _Sub(_Pow(u, const _Const(2)), const _Const(1))),
  ),
  'atanh' => _Add(
    _Mul(u, _Fn('atanh', u)),
    _Div(
      _Fn('ln', _Fn('abs', _Sub(const _Const(1), _Pow(u, const _Const(2))))),
      const _Const(2),
    ),
  ),
  'abs' => _Div(_Mul(u, _Fn('abs', u)), const _Const(2)),
  _ => null,
};

const _placeholder = _Var(r'$u');

/// Substitution: ∫ outer(g)·other dx where other = k·g'(x) becomes
/// k·∫ outer(u) du with u = g.
Expr? _bySubstitution(Expr outer, Expr other, String v, int depth) {
  final candidates = <(Expr, Expr)>[
    if (outer is _Fn) (outer.argument, _Fn(outer.name, _placeholder)),
    if (outer is _Pow && !_hasVar(outer.right, v))
      (outer.left, _Pow(_placeholder, outer.right)),
    if (outer is _Pow && !_hasVar(outer.left, v))
      (outer.right, _Pow(outer.left, _placeholder)),
    (outer, _placeholder), // ∫ g·g' = g²/2
  ];
  for (final (inner, inU) in candidates) {
    final k = _constantRatio(other, inner.derivative(v), v);
    if (k == null) continue;
    final integral = _integrate(inU, _placeholder.name, depth + 1);
    if (integral == null) continue;
    return _Mul(k, integral.substitute(_placeholder.name, inner));
  }
  return null;
}

/// Integration by parts with a polynomial factor P:
/// tabular ∫P·g = P·G₁ − P'·G₂ + P''·G₃ − … for g = exp, sin, cos, sinh, cosh, aˣ;
/// and ∫P·ln(u) = P₁·ln u − ∫P₁·u'/u for linear u.
Expr? _byParts(Expr polynomialPart, Expr other, String v, int depth) {
  final p = _toPolynomial(polynomialPart, v);
  if (p == null) return null;

  if (other case _Fn(name: 'ln', argument: final u)) {
    final inner = _toPolynomial(u, v);
    if (inner == null || inner.degree != 1) return null;
    final a = inner.coefficients[0], b = inner.coefficients[1];
    final p1 = p.integral();
    final (quotient, remainder) = _divideByLinear(p1 * Polynomial([a]), a, b);
    return _Sub(
      _Mul(_fromPolynomial(p1, v), other),
      _Add(
        _fromPolynomial(quotient.integral(), v),
        _Mul(_Const(remainder / a), _Fn('ln', _Fn('abs', u))),
      ),
    );
  }

  final repeatable = switch (other) {
    _Fn(:final name) => const {
      'exp',
      'sin',
      'cos',
      'sinh',
      'cosh',
    }.contains(name),
    _Pow(:final left) => !_hasVar(left, v),
    _ => false,
  };
  if (!repeatable) return null;
  Expr sum = const _Const(0);
  var g = other, derivative = p, sign = 1.0;
  for (var k = 0; k <= p.degree; k++) {
    final integral = _integrate(g, v, depth + 1);
    if (integral == null) return null;
    sum = _Add(
      sum,
      _Mul(_Const(sign), _Mul(_fromPolynomial(derivative, v), integral)),
    );
    derivative = derivative.derivative();
    sign = -sign;
    g = integral.simplify();
  }
  return sum;
}

/// n(x) = (a·x + b)·q(x) + r.
(Polynomial, double) _divideByLinear(Polynomial n, double a, double b) {
  final root = -b / a;
  final c = n.coefficients;
  final quotient = <double>[];
  var acc = 0.0;
  for (var i = 0; i < c.length; i++) {
    acc = acc * root + c[i];
    if (i < c.length - 1) quotient.add(acc / a);
  }
  return (Polynomial(quotient.isEmpty ? const [0] : quotient), acc);
}
