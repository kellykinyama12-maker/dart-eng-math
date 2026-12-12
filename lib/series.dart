import 'dart:math' as math;

import 'binomial.dart' show generalizedNCr;
import 'calculus.dart' show Polynomial, gaussLegendre;
import 'symbolic.dart' show Expr;

double _factorial(int n) {
  var f = 1.0;
  for (var i = 2; i <= n; i++) {
    f *= i;
  }
  return f;
}

/// A truncated power series c₀ + c₁x + c₂x² + … + cₙ₋₁xⁿ⁻¹ + O(xⁿ).
///
/// Arithmetic is exact on the kept coefficients: results are truncated to
/// the shorter operand, so every coefficient returned is correct. This is
/// how computer algebra systems expand functions, and how generating
/// functions count things.
class PowerSeries {
  /// c₀, c₁, … in ascending powers of x.
  final List<double> coefficients;

  PowerSeries(List<num> coefficients)
    : coefficients = List.unmodifiable([
        for (final c in coefficients) c.toDouble(),
      ]) {
    if (coefficients.isEmpty) throw ArgumentError('Need at least one term');
  }

  /// Number of kept terms; the series is exact up to x^(length − 1).
  int get length => coefficients.length;

  factory PowerSeries.constant(num c, int terms) =>
      PowerSeries([c, ...List.filled(terms - 1, 0)]);

  /// The series for x itself.
  factory PowerSeries.x(int terms) =>
      PowerSeries([for (var n = 0; n < terms; n++) n == 1 ? 1 : 0]);

  // Maclaurin series of standard functions.

  /// eˣ = Σ xⁿ/n!
  factory PowerSeries.exp(int terms) =>
      PowerSeries([for (var n = 0; n < terms; n++) 1 / _factorial(n)]);

  /// sin x = x − x³/3! + x⁵/5! − …
  factory PowerSeries.sin(int terms) => PowerSeries([
    for (var n = 0; n < terms; n++)
      n.isEven ? 0 : (n % 4 == 1 ? 1 : -1) / _factorial(n),
  ]);

  /// cos x = 1 − x²/2! + x⁴/4! − …
  factory PowerSeries.cos(int terms) => PowerSeries([
    for (var n = 0; n < terms; n++)
      n.isOdd ? 0 : (n % 4 == 0 ? 1 : -1) / _factorial(n),
  ]);

  /// sinh x = x + x³/3! + …
  factory PowerSeries.sinh(int terms) => PowerSeries([
    for (var n = 0; n < terms; n++) n.isEven ? 0 : 1 / _factorial(n),
  ]);

  /// cosh x = 1 + x²/2! + …
  factory PowerSeries.cosh(int terms) => PowerSeries([
    for (var n = 0; n < terms; n++) n.isOdd ? 0 : 1 / _factorial(n),
  ]);

  /// ln(1 + x) = x − x²/2 + x³/3 − …   (|x| < 1)
  factory PowerSeries.ln1p(int terms) => PowerSeries([
    for (var n = 0; n < terms; n++) n == 0 ? 0 : (n.isOdd ? 1 : -1) / n,
  ]);

  /// atan x = x − x³/3 + x⁵/5 − …   (|x| ≤ 1)
  factory PowerSeries.atan(int terms) => PowerSeries([
    for (var n = 0; n < terms; n++) n.isEven ? 0 : (n % 4 == 1 ? 1 : -1) / n,
  ]);

  /// 1/(1 − x) = 1 + x + x² + …   (|x| < 1)
  factory PowerSeries.geometric(int terms) =>
      PowerSeries(List.filled(terms, 1));

  /// (1 + x)^r = Σ (r choose n)·xⁿ for any real r   (|x| < 1)
  factory PowerSeries.binomial(num r, int terms) =>
      PowerSeries([for (var n = 0; n < terms; n++) generalizedNCr(r, n)]);

  /// Expansion of a rational generating function N(x)/D(x), with both
  /// coefficient lists in **ascending** powers (D(0) must be non-zero).
  /// E.g. Fibonacci: `PowerSeries.rational([0, 1], [1, -1, -1], 20)`.
  factory PowerSeries.rational(
    List<num> numerator,
    List<num> denominator,
    int terms,
  ) {
    List<num> pad(List<num> c) => [
      for (var i = 0; i < terms; i++) i < c.length ? c[i] : 0,
    ];
    return PowerSeries(pad(numerator)) / PowerSeries(pad(denominator));
  }

  /// Value at [x] by Horner's rule.
  double call(num x) {
    var sum = 0.0;
    for (var i = coefficients.length - 1; i >= 0; i--) {
      sum = sum * x + coefficients[i];
    }
    return sum;
  }

  /// S₀, S₁, … where Sₖ = c₀ + … + cₖxᵏ: watch the series converge.
  List<double> partialSums(num x) {
    final sums = <double>[];
    var sum = 0.0, power = 1.0;
    for (final c in coefficients) {
      sum += c * power;
      power *= x;
      sums.add(sum);
    }
    return sums;
  }

  int _common(PowerSeries other) => math.min(length, other.length);

  PowerSeries operator +(PowerSeries other) => PowerSeries([
    for (var i = 0; i < _common(other); i++)
      coefficients[i] + other.coefficients[i],
  ]);

  PowerSeries operator -(PowerSeries other) => PowerSeries([
    for (var i = 0; i < _common(other); i++)
      coefficients[i] - other.coefficients[i],
  ]);

  PowerSeries operator -() => scale(-1);

  PowerSeries scale(num k) =>
      PowerSeries([for (final c in coefficients) c * k]);

  /// Cauchy product: (Σaᵢxⁱ)(Σbⱼxʲ) has cₙ = Σ aₖbₙ₋ₖ.
  PowerSeries operator *(PowerSeries other) {
    final n = _common(other);
    return PowerSeries([
      for (var i = 0; i < n; i++)
        [
          for (var k = 0; k <= i; k++)
            coefficients[k] * other.coefficients[i - k],
        ].fold(0.0, (s, x) => s + x),
    ]);
  }

  /// Series division; needs other.c₀ ≠ 0.
  PowerSeries operator /(PowerSeries other) {
    final b = other.coefficients;
    if (b[0] == 0) throw ArgumentError('Divisor must have a non-zero c₀');
    final n = _common(other);
    final c = <double>[];
    for (var i = 0; i < n; i++) {
      var sum = coefficients[i];
      for (var k = 1; k <= i; k++) {
        sum -= b[k] * c[i - k];
      }
      c.add(sum / b[0]);
    }
    return PowerSeries(c);
  }

  PowerSeries reciprocal() => PowerSeries.constant(1, length) / this;

  /// f(g(x)) for a series g with g(0) = 0 (so the composition is exact
  /// up to the kept order), e.g. `PowerSeries.exp(n).compose(PowerSeries.sin(n))`.
  PowerSeries compose(PowerSeries inner) {
    if (inner.coefficients[0] != 0) {
      throw ArgumentError('Inner series must have c₀ = 0');
    }
    final n = _common(inner);
    var result = PowerSeries.constant(coefficients[n - 1], n);
    for (var k = n - 2; k >= 0; k--) {
      result = result * inner + PowerSeries.constant(coefficients[k], n);
    }
    return result;
  }

  /// d/dx, term by term. One term shorter.
  PowerSeries derivative() => length == 1
      ? PowerSeries(const [0])
      : PowerSeries([for (var n = 1; n < length; n++) n * coefficients[n]]);

  /// ∫ dx term by term, with c₀ = [constant]. One term longer.
  PowerSeries integral([num constant = 0]) => PowerSeries([
    constant,
    for (var n = 0; n < length; n++) coefficients[n] / (n + 1),
  ]);

  /// e^(f(x)) via the recurrence n·gₙ = Σ k·fₖ·gₙ₋ₖ (from g' = f'·g).
  PowerSeries expOf() {
    final f = coefficients;
    final g = [math.exp(f[0])];
    for (var n = 1; n < length; n++) {
      var sum = 0.0;
      for (var k = 1; k <= n; k++) {
        sum += k * f[k] * g[n - k];
      }
      g.add(sum / n);
    }
    return PowerSeries(g);
  }

  /// ln(f(x)) for f(0) > 0.
  PowerSeries logOf() {
    final f = coefficients;
    if (f[0] <= 0) throw ArgumentError('ln needs c₀ > 0');
    final h = [math.log(f[0])];
    for (var n = 1; n < length; n++) {
      var sum = 0.0;
      for (var k = 1; k < n; k++) {
        sum += k * h[k] * f[n - k];
      }
      h.add((f[n] - sum / n) / f[0]);
    }
    return PowerSeries(h);
  }

  /// f(x)^r for f(0) > 0 and any real r (J. C. P. Miller's recurrence).
  PowerSeries pow(num r) {
    final f = coefficients;
    if (f[0] <= 0) throw ArgumentError('pow needs c₀ > 0');
    final p = [math.pow(f[0], r).toDouble()];
    for (var n = 1; n < length; n++) {
      var sum = 0.0;
      for (var k = 1; k <= n; k++) {
        sum += ((r + 1) * k - n) * f[k] * p[n - k];
      }
      p.add(sum / (n * f[0]));
    }
    return PowerSeries(p);
  }

  /// Rough radius of convergence from the ratio of the last two non-zero
  /// coefficients: |cₘ/cₙ|^(1/(n−m)). Infinite for polynomials. For entire
  /// functions (eˣ, sin x) the estimate keeps growing with more terms.
  double get radiusOfConvergence {
    final nonZero = [
      for (var i = 1; i < length; i++)
        if (coefficients[i].abs() > 1e-300) i,
    ];
    if (nonZero.length < 2) return double.infinity;
    final n = nonZero.last, m = nonZero[nonZero.length - 2];
    return math
        .pow((coefficients[m] / coefficients[n]).abs(), 1 / (n - m))
        .toDouble();
  }

  /// Same coefficients as a [Polynomial] (highest power first).
  Polynomial toPolynomial() => Polynomial(coefficients.reversed.toList());

  /// Readable form in powers of ([variable] − [at]).
  String format({String variable = 'x', num at = 0}) {
    String number(double v) {
      if (v == v.roundToDouble() && v.abs() < 1e15) return '${v.toInt()}';
      final s = v.toStringAsPrecision(6);
      return s.contains('e') ? s : s.replaceFirst(RegExp(r'\.?0+$'), '');
    }

    final base = at == 0
        ? variable
        : '($variable ${at < 0 ? '+' : '-'} ${number(at.abs().toDouble())})';
    final parts = <String>[];
    for (var n = 0; n < length; n++) {
      final c = coefficients[n];
      if (c == 0) continue;
      final magnitude = c.abs();
      final power = n == 0 ? '' : (n == 1 ? base : '$base^$n');
      final coefficient = magnitude == 1 && n > 0 ? '' : number(magnitude);
      final term = n == 0 ? coefficient : '$coefficient$power';
      parts.add(
        parts.isEmpty
            ? (c < 0 ? '-$term' : term)
            : '${c < 0 ? '-' : '+'} $term',
      );
    }
    final order = length == 1 ? base : '$base^$length';
    return '${parts.isEmpty ? '0' : parts.join(' ')} + O($order)';
  }

  @override
  String toString() => format();
}

/// Taylor series of [f] around [variable] = [at] with [terms] terms:
/// cₖ = f⁽ᵏ⁾(a)/k!, computed by symbolic differentiation.
PowerSeries taylorSeries(Expr f, String variable, num at, int terms) {
  final out = <double>[];
  var term = f;
  for (var k = 0; k < terms; k++) {
    out.add(term.evaluate({variable: at}) / _factorial(k));
    if (k < terms - 1) term = term.derivative(variable);
  }
  return PowerSeries(out);
}

/// Maclaurin series: the Taylor series around 0.
PowerSeries maclaurinSeries(Expr f, String variable, int terms) =>
    taylorSeries(f, variable, 0, terms);

/// Σ term(n) for n = start, start+1, … with Wynn's ε-algorithm
/// accelerating the partial sums. Alternating and geometric-like series
/// converge in a handful of terms; slowly (logarithmically) convergent
/// series such as Σ1/n² are not accelerated, and divergent ones return
/// `converged: false`.
({double sum, int terms, bool converged}) sumSeries(
  double Function(int n) term, {
  int start = 0,
  double tolerance = 1e-12,
  int maxTerms = 10000,
}) {
  final sums = <double>[];
  var partial = 0.0;
  double? previous;
  var stable = 0;
  for (var i = 0; i < maxTerms; i++) {
    partial += term(start + i);
    sums.add(partial);
    final window = sums.length > 24 ? sums.sublist(sums.length - 24) : sums;
    var estimate = window.length >= 3 ? _wynn(window) : partial;
    if (!estimate.isFinite) estimate = partial;
    if (previous != null &&
        (estimate - previous).abs() <=
            tolerance * math.max(1, estimate.abs())) {
      if (++stable >= 3) {
        return (sum: estimate, terms: i + 1, converged: true);
      }
    } else {
      stable = 0;
    }
    previous = estimate;
  }
  return (sum: previous ?? partial, terms: maxTerms, converged: false);
}

/// Wynn's ε-algorithm: the last entry of the highest even column.
double _wynn(List<double> s) {
  var previous = List<double>.filled(s.length + 1, 0);
  var current = List<double>.of(s);
  var best = s.last;
  for (var k = 1; current.length > 1; k++) {
    final next = <double>[];
    for (var i = 0; i < current.length - 1; i++) {
      final diff = current[i + 1] - current[i];
      if (diff == 0) return best;
      next.add(previous[i + 1] + 1 / diff);
    }
    previous = current;
    current = next;
    if (k.isEven) best = current.last;
  }
  return best;
}

/// f(t) ≈ a₀/2 + Σ aₙcos(nωt) + bₙsin(nωt) with ω = 2π/period.
class FourierSeries {
  final double period;
  final double a0;

  /// aₙ and bₙ for harmonics n = 1, 2, … (index n − 1).
  final List<double> a, b;

  const FourierSeries(this.period, this.a0, this.a, this.b);

  int get harmonics => a.length;

  double call(num t) {
    final w = 2 * math.pi / period;
    var sum = a0 / 2;
    for (var n = 1; n <= harmonics; n++) {
      sum += a[n - 1] * math.cos(n * w * t) + b[n - 1] * math.sin(n * w * t);
    }
    return sum;
  }

  /// Strength of each harmonic, √(aₙ² + bₙ²).
  List<double> get amplitudes => [
    for (var n = 0; n < harmonics; n++) math.sqrt(a[n] * a[n] + b[n] * b[n]),
  ];
}

/// Fourier coefficients of a periodic function over one period starting at
/// [start]: aₙ = (2/T)∫f·cos(nωt), bₙ = (2/T)∫f·sin(nωt). Uses
/// Gauss–Legendre panels; put discontinuities on panel boundaries (start,
/// start + T/2, …) for best accuracy.
FourierSeries fourierSeries(
  double Function(double t) f,
  double period,
  int harmonics, {
  double start = 0,
  int? panels,
}) {
  final p = panels ?? math.max(64, 16 * harmonics);
  final w = 2 * math.pi / period;
  double coefficient(double Function(double t) weight) =>
      2 /
      period *
      gaussLegendre((t) => f(t) * weight(t), start, start + period, panels: p);
  return FourierSeries(
    period,
    coefficient((_) => 1),
    [
      for (var n = 1; n <= harmonics; n++)
        coefficient((t) => math.cos(n * w * t)),
    ],
    [
      for (var n = 1; n <= harmonics; n++)
        coefficient((t) => math.sin(n * w * t)),
    ],
  );
}
