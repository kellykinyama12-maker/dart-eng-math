import 'dart:math' as math;

import 'calculus.dart' show Polynomial, improperIntegral;
import 'functions.dart' show Complex;
import 'symbolic.dart' show Expr;

/// A ratio of polynomials N(s)/D(s) — the form every Laplace transform in
/// the table takes, and the "transfer function" of a linear system.
///
/// The denominator is normalised to be monic, and common factors of s are
/// cancelled.
class RationalFunction {
  final Polynomial numerator;
  final Polynomial denominator;

  const RationalFunction._(this.numerator, this.denominator);

  factory RationalFunction(Polynomial numerator, Polynomial denominator) {
    if (denominator.isZero) throw ArgumentError('Denominator must be non-zero');
    var n = numerator.coefficients.toList();
    var d = denominator.coefficients.toList();
    if (numerator.isZero) {
      n = [0];
      d = [1];
    }
    while (n.length > 1 && d.length > 1 && n.last == 0 && d.last == 0) {
      n.removeLast();
      d.removeLast();
    }
    final lead = d.first;
    return RationalFunction._(
      Polynomial([for (final c in n) c / lead]),
      Polynomial([for (final c in d) c / lead]),
    );
  }

  /// From coefficient lists, highest power of s first.
  factory RationalFunction.fromCoefficients(
    List<num> numerator,
    List<num> denominator,
  ) => RationalFunction(Polynomial(numerator), Polynomial(denominator));

  double call(num s) => numerator(s) / denominator(s);

  RationalFunction operator +(RationalFunction other) {
    if (numerator.isZero) return other;
    if (other.numerator.isZero) return this;
    if (denominator == other.denominator) {
      return RationalFunction(numerator + other.numerator, denominator);
    }
    return RationalFunction(
      numerator * other.denominator + other.numerator * denominator,
      denominator * other.denominator,
    );
  }

  RationalFunction operator -(RationalFunction other) => this + other.scale(-1);

  RationalFunction operator -() => scale(-1);

  RationalFunction operator *(RationalFunction other) => RationalFunction(
    numerator * other.numerator,
    denominator * other.denominator,
  );

  RationalFunction scale(num factor) =>
      RationalFunction(numerator * Polynomial([factor]), denominator);

  /// F(s − a): the transform of e^(at)·f(t).
  RationalFunction shift(num a) =>
      RationalFunction(_compose(numerator, a), _compose(denominator, a));

  static Polynomial _compose(Polynomial p, num a) {
    var result = Polynomial(const [0]);
    for (final c in p.coefficients) {
      result = result * Polynomial([1, -a]) + Polynomial([c]);
    }
    return result;
  }

  /// dF/ds: the transform of −t·f(t).
  RationalFunction derivative() => RationalFunction(
    numerator.derivative() * denominator - numerator * denominator.derivative(),
    denominator * denominator,
  );

  /// Roots of the denominator. Their real parts are decay rates, their
  /// imaginary parts oscillation frequencies.
  List<Complex> poles() =>
      denominator.degree == 0 ? const [] : denominator.roots();

  List<Complex> zeros() =>
      numerator.isZero || numerator.degree == 0 ? const [] : numerator.roots();

  /// Strictly proper: degree of N < degree of D (no impulses in f(t)).
  bool get isProper =>
      numerator.isZero || numerator.degree < denominator.degree;

  /// Every pole in the open left half-plane: responses decay to zero.
  bool get isStable => poles().every((p) => p.real < 0);

  /// f(0⁺) = lim s→∞ s·F(s) (initial value theorem).
  double initialValue() {
    if (numerator.isZero) return 0;
    final gap = denominator.degree - numerator.degree;
    if (gap > 1) return 0;
    if (gap == 1) return numerator.coefficients.first;
    throw StateError('f(t) contains an impulse at t = 0: F(s) is not proper');
  }

  /// lim t→∞ f(t) = lim s→0 s·F(s) (final value theorem). Throws
  /// [StateError] if f(t) does not settle (a pole of s·F(s) has Re ≥ 0).
  double finalValue() {
    final sF = RationalFunction(
      numerator * Polynomial(const [1, 0]),
      denominator,
    );
    for (final p in sF.poles()) {
      if (p.real >= -1e-12) {
        throw StateError('No final value: f(t) does not settle (pole at $p)');
      }
    }
    return sF(0);
  }

  /// f(t) = L⁻¹{F}(t) as a symbolic expression, by partial fractions.
  ///
  /// Each pole p of multiplicity m contributes
  /// Σₖ Aₖ·tᵏ⁻¹/(k−1)!·e^(pt), with the coefficients Aₖ read off the power
  /// series of (s − p)ᵐF(s) around p. Conjugate complex poles are combined
  /// into real e^(σt)·(a·cos ωt + b·sin ωt) terms.
  Expr inverseLaplace({String variable = 't'}) {
    if (numerator.isZero) return Expr.number(0);
    if (!isProper) {
      throw ArgumentError(
        'Needs deg N < deg D; the polynomial part would be impulses δ(t)',
      );
    }
    final n = [for (final c in numerator.coefficients) Complex(c)];
    final d = [for (final c in denominator.coefficients) Complex(c)];
    final t = Expr.variable(variable);
    Expr result = Expr.number(0);

    for (final (pole, multiplicity) in _groupRoots(poles())) {
      final im = pole.imaginary.toDouble();
      final isReal = im.abs() <= 1e-9 * math.max(1.0, pole.modulus);
      if (!isReal && im < 0) continue; // handled with its conjugate
      final p = isReal ? Complex(pole.real) : pole;
      var q = d;
      for (var i = 0; i < multiplicity; i++) {
        q = _deflate(q, p);
      }
      final coefficients = _seriesDivide(
        _taylorAt(n, p, multiplicity),
        _taylorAt(q, p, multiplicity),
        multiplicity,
      );
      final decay = Expr.function(
        'exp',
        Expr.number(_snap(p.real.toDouble())) * t,
      );
      for (var k = 1; k <= multiplicity; k++) {
        final a = coefficients[multiplicity - k];
        final factorial = _factorial(k - 1);
        final tPower = k == 1 ? Expr.number(1) : t.pow(k - 1);
        if (isReal) {
          final c = _snap(a.real / factorial);
          if (c != 0) result = result + Expr.number(c) * tPower * decay;
        } else {
          final cosine = _snap(2 * a.real / factorial);
          final sine = _snap(-2 * a.imaginary / factorial);
          if (cosine == 0 && sine == 0) continue;
          final omega = Expr.number(_snap(im)) * t;
          final oscillation =
              Expr.number(cosine) * Expr.function('cos', omega) +
              Expr.number(sine) * Expr.function('sin', omega);
          result = result + tPower * decay * oscillation;
        }
      }
    }
    return result.simplify();
  }

  @override
  bool operator ==(Object other) =>
      other is RationalFunction &&
      other.numerator == numerator &&
      other.denominator == denominator;

  @override
  int get hashCode => Object.hash(numerator, denominator);

  @override
  String toString() {
    String inS(Polynomial p) => p.toString().replaceAll('x', 's');
    return '(${inS(numerator)})/(${inS(denominator)})';
  }
}

double _snap(num value) {
  final x = value.toDouble();
  if (x.abs() < 1e-11) return 0;
  final r = x.roundToDouble();
  return (x - r).abs() <= 1e-8 * math.max(1, x.abs()) ? r : x;
}

double _factorial(int n) {
  var f = 1.0;
  for (var i = 2; i <= n; i++) {
    f *= i;
  }
  return f;
}

List<(Complex, int)> _groupRoots(List<Complex> roots) {
  final groups = <(Complex, int)>[];
  for (final r in roots) {
    final i = groups.indexWhere(
      (g) => (g.$1 - r).modulus <= 1e-6 * math.max(1.0, r.modulus),
    );
    if (i == -1) {
      groups.add((r, 1));
    } else {
      groups[i] = (groups[i].$1, groups[i].$2 + 1);
    }
  }
  return groups;
}

/// p(s) / (s − z), dropping the remainder (synthetic division).
List<Complex> _deflate(List<Complex> p, Complex z) {
  final out = <Complex>[];
  var acc = const Complex(0);
  for (var i = 0; i < p.length - 1; i++) {
    acc = acc * z + p[i];
    out.add(acc);
  }
  return out;
}

/// Coefficients of p(z + h) in ascending powers of h, by repeated synthetic
/// division (the k-th remainder is the k-th Taylor coefficient).
List<Complex> _taylorAt(List<Complex> p, Complex z, int terms) {
  final out = <Complex>[];
  var q = p;
  for (var k = 0; k < terms; k++) {
    if (q.isEmpty) {
      out.add(const Complex(0));
      continue;
    }
    var acc = const Complex(0);
    final next = <Complex>[];
    for (var i = 0; i < q.length; i++) {
      acc = acc * z + q[i];
      if (i < q.length - 1) next.add(acc);
    }
    out.add(acc);
    q = next;
  }
  return out;
}

/// Ascending power series a/b, first [terms] coefficients.
List<Complex> _seriesDivide(List<Complex> a, List<Complex> b, int terms) {
  final c = <Complex>[];
  for (var n = 0; n < terms; n++) {
    var sum = n < a.length ? a[n] : const Complex(0);
    for (var k = 1; k <= n && k < b.length; k++) {
      sum = sum - b[k] * c[n - k];
    }
    c.add(sum / b[0]);
  }
  return c;
}

/// Solves the linear ODE aₙy⁽ⁿ⁾ + … + a₁y' + a₀y = f(t) by Laplace
/// transform, returning y(t) symbolically.
///
/// [coefficients] are aₙ … a₀ (highest derivative first);
/// [initialConditions] are y(0), y'(0), …, y⁽ⁿ⁻¹⁾(0). [forcing] is the
/// Laplace transform of f(t) (e.g. `Expr.parse('1').laplace()` for a unit
/// step); omit it for the unforced system.
Expr solveLinearOde(
  List<num> coefficients,
  List<num> initialConditions, {
  RationalFunction? forcing,
  String variable = 't',
}) {
  final order = coefficients.length - 1;
  if (order < 1) throw ArgumentError('Need at least a first-order equation');
  if (coefficients.first == 0) {
    throw ArgumentError('Leading coefficient must be non-zero');
  }
  if (initialConditions.length != order) {
    throw ArgumentError('Need $order initial conditions');
  }
  // L{y⁽ᵏ⁾} = sᵏY − Σⱼ s^(k−1−j)·y⁽ʲ⁾(0); collect the initial-condition terms.
  final initial = List<double>.filled(order, 0);
  for (var k = 1; k <= order; k++) {
    final a = coefficients[order - k].toDouble();
    for (var j = 0; j < k; j++) {
      final power = k - 1 - j;
      initial[order - 1 - power] += a * initialConditions[j];
    }
  }
  final characteristic = Polynomial(coefficients);
  final fN = forcing?.numerator ?? Polynomial(const [0]);
  final fD = forcing?.denominator ?? Polynomial(const [1]);
  final y = RationalFunction(
    fN + Polynomial(initial) * fD,
    fD * characteristic,
  );
  return y.inverseLaplace(variable: variable);
}

/// F(s) = ∫₀^∞ f(t)·e^(−st) dt, numerically.
///
/// Where e^(−st) has underflowed to 0 the integrand is taken as 0, so
/// growing inputs such as eᵗ don't produce ∞·0 = NaN.
double laplaceTransformNumeric(double Function(double t) f, num s) =>
    improperIntegral(
      (t) {
        final kernel = math.exp(-s * t);
        if (kernel == 0) return 0;
        final value = f(t) * kernel;
        return value.isNaN ? 0 : value;
      },
      0,
      double.infinity,
    );

/// f(t) from F(s) evaluated only at real s (Gaver–Stehfest algorithm).
///
/// Works well for smooth, non-oscillating f (about 4–6 digits with the
/// default 14 terms); oscillating responses need the exact
/// [RationalFunction.inverseLaplace] instead. [terms] must be even.
double inverseLaplaceNumeric(
  double Function(double s) F,
  num t, {
  int terms = 14,
}) {
  if (t <= 0) throw ArgumentError.value(t, 't', 'must be > 0');
  if (terms.isOdd || terms < 2) {
    throw ArgumentError.value(terms, 'terms', 'must be even and >= 2');
  }
  final half = terms ~/ 2;
  final ln2t = math.ln2 / t;
  var sum = 0.0;
  for (var k = 1; k <= terms; k++) {
    var v = 0.0;
    for (var j = (k + 1) ~/ 2; j <= math.min(k, half); j++) {
      v +=
          math.pow(j, half) *
          _factorial(2 * j) /
          (_factorial(half - j) *
              _factorial(j) *
              _factorial(j - 1) *
              _factorial(k - j) *
              _factorial(2 * j - k));
    }
    if ((k + half).isOdd) v = -v;
    sum += v * F(k * ln2t);
  }
  return sum * ln2t;
}
