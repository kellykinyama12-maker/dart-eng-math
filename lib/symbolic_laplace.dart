part of 'symbolic.dart';

// Table-driven Laplace transform. Every supported f(t) has a rational
// transform F(s), represented exactly as numerator/denominator polynomials.

RationalFunction _rational(List<num> numerator, List<num> denominator) =>
    RationalFunction(Polynomial(numerator), Polynomial(denominator));

RationalFunction _laplace(Expr e, String t) {
  final others = e.variables.difference({t});
  if (others.isNotEmpty) {
    throw ArgumentError(
      'Laplace transform needs numeric coefficients; free variables: $others',
    );
  }
  final result = _transform(e.simplify(), t);
  if (result == null) {
    throw UnsupportedError(
      'No Laplace table rule for $e (supported: polynomials, e^(at), '
      'sin(at+b), cos(at+b), sums, constant multiples, e^(at)·f(t), tⁿ·f(t))',
    );
  }
  return result;
}

List<Expr> _factors(Expr e) =>
    e is _Mul ? [..._factors(e.left), ..._factors(e.right)] : [e];

Expr _product(List<Expr> factors) =>
    factors.isEmpty ? const _Const(1) : factors.reduce((a, b) => _Mul(a, b));

({double slope, double intercept})? _linearParts(Expr u, String t) {
  final p = _toPolynomial(u, t);
  if (p == null || p.degree > 1) return null;
  return p.degree == 0
      ? (slope: 0, intercept: p.coefficients[0])
      : (slope: p.coefficients[0], intercept: p.coefficients[1]);
}

double _factorialOf(int n) {
  var f = 1.0;
  for (var i = 2; i <= n; i++) {
    f *= i;
  }
  return f;
}

RationalFunction? _transform(Expr e, String t) {
  if (!_hasVar(e, t)) return _rational([e.evaluate()], const [1, 0]);

  // Σ cₖtᵏ → Σ cₖ·k!/s^(k+1)
  final poly = _toPolynomial(e, t);
  if (poly != null) {
    final n = poly.degree;
    return _rational(
      [for (var i = 0; i <= n; i++) poly.coefficients[n - i] * _factorialOf(i)],
      [1, ...List.filled(n + 1, 0)],
    );
  }

  switch (e) {
    case _Add(:final left, :final right):
      final l = _transform(left, t), r = _transform(right, t);
      return l == null || r == null ? null : l + r;
    case _Sub(:final left, :final right):
      final l = _transform(left, t), r = _transform(right, t);
      return l == null || r == null ? null : l - r;
    case _Neg(:final operand):
      return _transform(operand, t)?.scale(-1);
    case _Div(:final left, :final right) when !_hasVar(right, t):
      return _transform(left, t)?.scale(1 / right.evaluate());
    case _Mul():
      final factors = _factors(e);
      final constant = factors
          .where((f) => !_hasVar(f, t))
          .fold(1.0, (p, f) => p * f.evaluate());
      final varying = factors.where((f) => _hasVar(f, t)).toList();
      if (constant != 1) {
        return _transform(_product(varying), t)?.scale(constant);
      }
      for (var i = 0; i < varying.length; i++) {
        final factor = varying[i];
        final rest = _product([...varying]..removeAt(i));
        // Shift theorem: L{e^(at+b)·f(t)} = e^b·F(s − a)
        if (factor case _Fn(name: 'exp', :final argument)) {
          final linear = _linearParts(argument, t);
          final inner = linear == null ? null : _transform(rest, t);
          if (inner != null) {
            return inner.shift(linear!.slope).scale(math.exp(linear.intercept));
          }
        }
        // L{tᵏ·f(t)} = (−1)ᵏ·F⁽ᵏ⁾(s), summed over a polynomial factor
        final tPolynomial = _toPolynomial(factor, t);
        if (tPolynomial != null && tPolynomial.degree >= 1) {
          final inner = _transform(rest, t);
          if (inner == null) continue;
          var result = _rational(const [0], const [1]);
          var derivative = inner;
          for (var k = 0; k <= tPolynomial.degree; k++) {
            final c = tPolynomial.coefficients[tPolynomial.degree - k];
            if (c != 0) result = result + derivative.scale(k.isEven ? c : -c);
            derivative = derivative.derivative();
          }
          return result;
        }
      }
      return null;
    case _Fn(:final name, :final argument):
      final linear = _linearParts(argument, t);
      if (linear == null) return null;
      final (a, b) = (linear.slope, linear.intercept);
      return switch (name) {
        // e^(at+b) → e^b/(s − a)
        'exp' => _rational([math.exp(b)], [1, -a]),
        // sin(at+b) = sin b·cos at + cos b·sin at
        'sin' => _rational([math.sin(b), a * math.cos(b)], [1, 0, a * a]),
        'cos' => _rational([math.cos(b), -a * math.sin(b)], [1, 0, a * a]),
        _ => null,
      };
    case _Pow(:final left, :final right) when !_hasVar(left, t):
      // c^u = e^(u·ln c)
      final c = left.evaluate();
      if (c <= 0) return null;
      return _transform(_Fn('exp', _Mul(right, _Const(math.log(c)))), t);
    default:
      return null;
  }
}
