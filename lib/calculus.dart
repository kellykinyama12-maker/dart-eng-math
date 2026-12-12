import 'dart:math' as math;

import 'functions.dart' show Complex, polynomial;
import 'numerical_calculus.dart' show RealFunction, centralDifference;

// ---------------------------------------------------------------------------
// Exact calculus on polynomials
// ---------------------------------------------------------------------------

/// Kind of stationary point (where f'(x) = 0).
enum StationaryKind { minimum, maximum, inflection }

typedef StationaryPoint = ({double x, double value, StationaryKind kind});

/// A real polynomial with exact derivative, antiderivative and definite
/// integral. Coefficients are listed highest power first, like the rest of
/// the library: `Polynomial([3, 0, -2])` is 3x² − 2.
class Polynomial {
  /// Normalised coefficients (no leading zeros; the zero polynomial is [0]).
  final List<double> coefficients;

  Polynomial(List<num> coefficients) : coefficients = _normalise(coefficients);

  static List<double> _normalise(List<num> c) {
    final first = c.indexWhere((x) => x != 0);
    if (first == -1) return const [0.0];
    return List.unmodifiable([for (final x in c.sublist(first)) x.toDouble()]);
  }

  /// Degree (0 for constants, including the zero polynomial).
  int get degree => coefficients.length - 1;

  bool get isZero => coefficients.length == 1 && coefficients.first == 0;

  /// p(x) by Horner's rule: n multiplications, no powers.
  double call(num x) => coefficients.fold(0.0, (acc, c) => acc * x + c);

  /// p'(x): d/dx aₖxᵏ = k·aₖxᵏ⁻¹.
  Polynomial derivative() {
    if (degree == 0) return Polynomial(const [0]);
    return Polynomial([
      for (var i = 0; i < degree; i++) coefficients[i] * (degree - i),
    ]);
  }

  /// Antiderivative ∫p dx with constant term [constant]:
  /// ∫aₖxᵏ dx = aₖ/(k+1)·xᵏ⁺¹.
  Polynomial integral([num constant = 0]) => Polynomial([
    for (var i = 0; i <= degree; i++) coefficients[i] / (degree - i + 1),
    constant,
  ]);

  /// Exact ∫ₐᵇ p(x) dx = P(b) − P(a) (fundamental theorem of calculus).
  double definiteIntegral(num a, num b) {
    final antiderivative = integral();
    return antiderivative(b) - antiderivative(a);
  }

  /// All complex roots (see [polynomial]). Empty for non-zero constants.
  List<Complex> roots() {
    if (isZero) throw StateError('Every x is a root of the zero polynomial');
    return degree == 0 ? const [] : polynomial(0, coefficients);
  }

  /// Distinct real roots, ascending.
  List<double> realRoots() {
    final reals = [
      for (final r in roots())
        if (r.isReal) r.real.toDouble(),
    ]..sort();
    final distinct = <double>[];
    for (final r in reals) {
      if (distinct.isEmpty ||
          (r - distinct.last).abs() > 1e-9 * math.max(1, r.abs())) {
        distinct.add(r);
      }
    }
    return distinct;
  }

  /// Points where p'(x) = 0, classified by the second-derivative test (or
  /// by the sign change of p' when p'' = 0 there).
  List<StationaryPoint> stationaryPoints() {
    final d1 = derivative();
    if (d1.isZero) return const [];
    final d2 = d1.derivative();
    return [
      for (final x in d1.realRoots())
        (x: x, value: this(x), kind: _classify(d1, d2, x)),
    ];
  }

  static StationaryKind _classify(Polynomial d1, Polynomial d2, double x) {
    final curvature = d2(x);
    final scale =
        1e-9 * math.max(1.0, d2.coefficients.fold<double>(0.0, _maxAbs));
    if (curvature > scale) return StationaryKind.minimum;
    if (curvature < -scale) return StationaryKind.maximum;
    final delta = 1e-4 * math.max(1, x.abs());
    final before = d1(x - delta), after = d1(x + delta);
    if (before < 0 && after > 0) return StationaryKind.minimum;
    if (before > 0 && after < 0) return StationaryKind.maximum;
    return StationaryKind.inflection;
  }

  static double _maxAbs(double m, double c) => math.max(m, c.abs());

  /// Points where the curvature changes sign (p'' crosses zero).
  List<double> inflectionPoints() {
    final d2 = derivative().derivative();
    if (d2.isZero) return const [];
    return [
      for (final x in d2.realRoots())
        if (_changesSign(d2, x)) x,
    ];
  }

  static bool _changesSign(Polynomial p, double x) {
    final delta = 1e-4 * math.max(1, x.abs());
    return p(x - delta).sign * p(x + delta).sign < 0;
  }

  Polynomial operator +(Polynomial other) => _combine(other, 1);
  Polynomial operator -(Polynomial other) => _combine(other, -1);

  Polynomial _combine(Polynomial other, int sign) {
    final n = math.max(coefficients.length, other.coefficients.length);
    double at(List<double> c, int i) {
      final j = i - (n - c.length);
      return j < 0 ? 0 : c[j];
    }

    return Polynomial([
      for (var i = 0; i < n; i++)
        at(coefficients, i) + sign * at(other.coefficients, i),
    ]);
  }

  Polynomial operator *(Polynomial other) {
    final result = List<double>.filled(degree + other.degree + 1, 0);
    for (var i = 0; i < coefficients.length; i++) {
      for (var j = 0; j < other.coefficients.length; j++) {
        result[i + j] += coefficients[i] * other.coefficients[j];
      }
    }
    return Polynomial(result);
  }

  @override
  bool operator ==(Object other) =>
      other is Polynomial &&
      other.coefficients.length == coefficients.length &&
      Iterable.generate(coefficients.length)
          .every((i) => other.coefficients[i] == coefficients[i]);

  @override
  int get hashCode => Object.hashAll(coefficients);

  /// Readable and parseable by `Expr.parse`, e.g. `3x^2 - 2`.
  @override
  String toString() {
    if (isZero) return '0';
    String number(double v) => v == v.roundToDouble() && v.abs() < 1e15
        ? v.toInt().toString()
        : v.toString();
    final parts = <String>[];
    for (var i = 0; i <= degree; i++) {
      final c = coefficients[i];
      if (c == 0) continue;
      final power = degree - i;
      final magnitude = c.abs();
      final coefficient = magnitude == 1 && power > 0 ? '' : number(magnitude);
      final term = switch (power) {
        0 => coefficient,
        1 => '${coefficient}x',
        _ => '${coefficient}x^$power',
      };
      parts.add(
        parts.isEmpty
            ? (c < 0 ? '-$term' : term)
            : '${c < 0 ? '-' : '+'} $term',
      );
    }
    return parts.join(' ');
  }
}

// ---------------------------------------------------------------------------
// Limits
// ---------------------------------------------------------------------------

enum LimitSide { left, right, both }

/// Numerical limit of f(x) as x → [a], without evaluating f(a) itself.
///
/// Works for removable singularities and indeterminate forms such as
/// sin(x)/x, (x²−1)/(x−1) or (1+x)^(1/x). Smooth cases are extrapolated to
/// h = 0 (Richardson/Neville) for near full precision; non-smooth or
/// divergent ones fall back to direct evaluation close to a and are only
/// accurate to a few digits. Returns ±[double.infinity] for divergence.
///
/// Throws [StateError] if the one-sided limits differ or nothing converges.
double limit(RealFunction f, num a, {LimitSide side = LimitSide.both}) {
  final x = a.toDouble();
  if (side == LimitSide.left) return _oneSidedLimit(f, x, -1);
  if (side == LimitSide.right) return _oneSidedLimit(f, x, 1);
  final left = _oneSidedLimit(f, x, -1);
  final right = _oneSidedLimit(f, x, 1);
  if (left.isInfinite || right.isInfinite) {
    if (left == right) return left;
    throw StateError('Limit at $a does not exist: left $left, right $right');
  }
  final scale = math.max(1.0, math.max(left.abs(), right.abs()));
  if ((left - right).abs() > 1e-6 * scale) {
    throw StateError('Limit at $a does not exist: left $left, right $right');
  }
  return (left + right) / 2;
}

/// Limit of f(x) as x → +∞ (or −∞ when [negative]), via x = ±1/t, t → 0⁺.
double limitAtInfinity(RealFunction f, {bool negative = false}) =>
    _oneSidedLimit((t) => f((negative ? -1 : 1) / t), 0, 1);

double _oneSidedLimit(RealFunction f, double a, double direction) {
  final scale = math.max(1.0, a.abs());

  // 1. Smooth case: evaluate at h = 0.1, 0.05, ... and extrapolate to h = 0.
  final hs = [for (var k = 0; k < 7; k++) 0.1 * scale / (1 << k)];
  final ys = [for (final h in hs) f(a + direction * h)];
  if (ys.every((y) => y.isFinite)) {
    final estimate = _extrapolateToZero(hs, ys);
    final check = _extrapolateToZero(hs.sublist(0, 6), ys.sublist(0, 6));
    if ((estimate - check).abs() <= 1e-7 * math.max(1, estimate.abs())) {
      return estimate;
    }
  }

  // 2. Divergent or non-smooth: approach directly with h = 1e-3 ... 1e-12.
  final values = [
    for (var k = 3; k <= 12; k++)
      f(a + direction * scale * math.pow(10, -k).toDouble()),
  ];
  final last = values.last;
  if (last.isInfinite) return last;
  if (last.isNaN) throw StateError('f is undefined near $a');
  final n = values.length;
  final growing = [
    for (var k = n - 4; k < n; k++) values[k].abs() > 5 * values[k - 1].abs(),
  ].every((g) => g);
  if (growing && last.abs() > 1e6) return last.sign * double.infinity;
  final d1 = (values[n - 1] - values[n - 2]).abs();
  final d2 = (values[n - 2] - values[n - 3]).abs();
  if (d1 <= d2 && d1 <= 1e-4 * math.max(1, last.abs())) return last;
  throw StateError('Limit at $a does not exist or did not converge');
}

/// Neville's algorithm: value at h = 0 of the polynomial through (hs, ys).
double _extrapolateToZero(List<double> hs, List<double> ys) {
  final p = List.of(ys);
  for (var m = 1; m < hs.length; m++) {
    for (var i = 0; i < hs.length - m; i++) {
      p[i] = (-hs[i + m] * p[i] + hs[i] * p[i + 1]) / (hs[i] - hs[i + m]);
    }
  }
  return p[0];
}

// ---------------------------------------------------------------------------
// Integration
// ---------------------------------------------------------------------------

enum RiemannRule { left, right, midpoint }

/// Riemann sum with [n] equal strips: the definition of the integral.
/// Left/right have error O(1/n); midpoint O(1/n²).
double riemannSum(
  RealFunction f,
  double a,
  double b,
  int n, {
  RiemannRule rule = RiemannRule.midpoint,
}) {
  if (n < 1) throw ArgumentError.value(n, 'n', 'must be >= 1');
  final dx = (b - a) / n;
  final offset = switch (rule) {
    RiemannRule.left => 0.0,
    RiemannRule.right => 1.0,
    RiemannRule.midpoint => 0.5,
  };
  var sum = 0.0;
  for (var i = 0; i < n; i++) {
    sum += f(a + (i + offset) * dx);
  }
  return sum * dx;
}

/// ∫ₐᵇ f by adaptive Simpson: splits only where the estimate is poor, so
/// effort concentrates on the hard parts (spikes, steep regions).
double adaptiveSimpson(
  RealFunction f,
  double a,
  double b, {
  double tolerance = 1e-10,
  int maxDepth = 50,
}) {
  final fa = f(a), fb = f(b), fm = f((a + b) / 2);
  final whole = (b - a) / 6 * (fa + 4 * fm + fb);
  return _adaptiveSimpson(f, a, b, fa, fb, fm, whole, tolerance, maxDepth);
}

double _adaptiveSimpson(
  RealFunction f,
  double a,
  double b,
  double fa,
  double fb,
  double fm,
  double whole,
  double tolerance,
  int depth,
) {
  final m = (a + b) / 2;
  final flm = f((a + m) / 2), frm = f((m + b) / 2);
  final left = (m - a) / 6 * (fa + 4 * flm + fm);
  final right = (b - m) / 6 * (fm + 4 * frm + fb);
  final delta = left + right - whole;
  if (depth <= 0 || delta.abs() <= 15 * tolerance) {
    return left + right + delta / 15; // Richardson correction
  }
  return _adaptiveSimpson(
        f,
        a,
        m,
        fa,
        fm,
        flm,
        left,
        tolerance / 2,
        depth - 1,
      ) +
      _adaptiveSimpson(f, m, b, fm, fb, frm, right, tolerance / 2, depth - 1);
}

const _gaussNodes = [
  0.0,
  -0.5384693101056831,
  0.5384693101056831,
  -0.9061798459386640,
  0.9061798459386640,
];
const _gaussWeights = [
  0.5688888888888889,
  0.4786286704993665,
  0.4786286704993665,
  0.2369268850561891,
  0.2369268850561891,
];

/// ∫ₐᵇ f by 5-point Gauss–Legendre quadrature on each of [panels] panels.
/// Exact for polynomials up to degree 9 per panel, and never evaluates f at
/// the endpoints (useful when f is undefined there).
double gaussLegendre(RealFunction f, double a, double b, {int panels = 1}) {
  if (panels < 1) throw ArgumentError.value(panels, 'panels', 'must be >= 1');
  final width = (b - a) / panels;
  var sum = 0.0;
  for (var p = 0; p < panels; p++) {
    final mid = a + (p + 0.5) * width;
    for (var i = 0; i < 5; i++) {
      sum += _gaussWeights[i] * f(mid + _gaussNodes[i] * width / 2);
    }
  }
  return sum * width / 2;
}

/// ∫ₐᵇ f where either bound may be ±[double.infinity].
///
/// An infinite range is covered by doubling intervals [0, 1], [1, 3],
/// [3, 7], … from the finite end, each integrated with [gaussLegendre]
/// ([segmentPanels] panels), until a segment adds less than 1e-16 of the
/// running total. That follows slow tails such as 1/x² or e^(−t/200)
/// accurately, unlike squeezing ∞ into a finite interval. The integral must
/// converge: for a tail like 1/x the loop stops only when the interval
/// overflows, returning a large, meaningless number.
/// A finite range uses [panels] Gauss–Legendre panels.
double improperIntegral(
  RealFunction f,
  num a,
  num b, {
  int panels = 200,
  int segmentPanels = 16,
}) {
  final lo = a.toDouble(), hi = b.toDouble();
  if (lo > hi) {
    return -improperIntegral(
      f,
      hi,
      lo,
      panels: panels,
      segmentPanels: segmentPanels,
    );
  }
  if (lo == hi) return 0;
  if (lo == double.negativeInfinity && hi == double.infinity) {
    return _tail((x) => f(-x), segmentPanels) + _tail(f, segmentPanels);
  }
  if (hi == double.infinity) return _tail((x) => f(lo + x), segmentPanels);
  if (lo == double.negativeInfinity) {
    return _tail((x) => f(hi - x), segmentPanels);
  }
  return gaussLegendre(f, lo, hi, panels: panels);
}

/// ∫₀^∞ g over doubling segments.
double _tail(RealFunction g, int panels) {
  var sum = 0.0, start = 0.0, width = 1.0;
  var negligible = 0;
  while ((start + width).isFinite) {
    final part = gaussLegendre(g, start, start + width, panels: panels);
    sum += part;
    if (sum != 0 && part.abs() <= 1e-16 * sum.abs()) {
      if (++negligible >= 3) break;
    } else {
      negligible = 0;
    }
    start += width;
    width *= 2;
  }
  return sum;
}

/// Length of the curve y = f(x) from a to b: ∫ √(1 + f'(x)²) dx.
double arcLength(RealFunction f, double a, double b, {int panels = 100}) =>
    gaussLegendre(
      (x) {
        final slope = centralDifference(f, x);
        return math.sqrt(1 + slope * slope);
      },
      a,
      b,
      panels: panels,
    );

/// ∫ₓ₀ˣ¹ ∫_{yLow(x)}^{yHigh(x)} f(x, y) dy dx by nested Gauss–Legendre.
/// The inner bounds may depend on x, so non-rectangular regions work:
/// e.g. the unit disc uses yLow = −√(1−x²), yHigh = √(1−x²).
double doubleIntegral(
  double Function(double x, double y) f,
  double x0,
  double x1,
  double Function(double x) yLow,
  double Function(double x) yHigh, {
  int panels = 20,
}) => gaussLegendre(
  (x) => gaussLegendre((y) => f(x, y), yLow(x), yHigh(x), panels: panels),
  x0,
  x1,
  panels: panels,
);

// ---------------------------------------------------------------------------
// Optimisation
// ---------------------------------------------------------------------------

/// Local minima, maxima and stationary inflections of f strictly inside
/// (a, b): scans f' for sign changes on [samples] intervals, then refines
/// each with bisection. Endpoints are not included — compare f(a) and f(b)
/// yourself for global extremes on a closed interval.
List<StationaryPoint> findExtrema(
  RealFunction f,
  double a,
  double b, {
  int samples = 1000,
}) {
  double slope(double x) => centralDifference(f, x);
  final result = <StationaryPoint>[];
  final step = (b - a) / samples;
  var x0 = a, s0 = slope(a);
  for (var i = 1; i <= samples; i++) {
    final x1 = a + i * step, s1 = slope(x1);
    if (s0 == 0 || s0.sign * s1.sign < 0) {
      var lo = x0, hi = x1;
      for (var k = 0; k < 60 && s0 != 0; k++) {
        final mid = (lo + hi) / 2;
        if (slope(lo).sign * slope(mid).sign <= 0) {
          hi = mid;
        } else {
          lo = mid;
        }
      }
      final x = s0 == 0 ? x0 : (lo + hi) / 2;
      if (x > a && x < b) {
        final delta = 1e-4 * math.max(step, 1e-6);
        final before = slope(x - delta), after = slope(x + delta);
        final kind = before < 0 && after > 0
            ? StationaryKind.minimum
            : before > 0 && after < 0
            ? StationaryKind.maximum
            : StationaryKind.inflection;
        if (result.isEmpty || (x - result.last.x).abs() > step / 2) {
          result.add((x: x, value: f(x), kind: kind));
        }
      }
    }
    x0 = x1;
    s0 = s1;
  }
  return result;
}

/// Minimum of a unimodal f on [a, b] by golden-section search: shrinks the
/// bracket by 0.618 per step using one new evaluation and no derivatives.
/// Good for tuning a single parameter of a noisy-free cost function.
({double x, double value}) goldenSectionSearch(
  RealFunction f,
  double a,
  double b, {
  double tolerance = 1e-10,
}) {
  const invPhi = 0.6180339887498949;
  var lo = a, hi = b;
  var c = hi - invPhi * (hi - lo), d = lo + invPhi * (hi - lo);
  var fc = f(c), fd = f(d);
  while ((hi - lo).abs() > tolerance * math.max(1, lo.abs() + hi.abs())) {
    if (fc < fd) {
      hi = d;
      d = c;
      fd = fc;
      c = hi - invPhi * (hi - lo);
      fc = f(c);
    } else {
      lo = c;
      c = d;
      fc = fd;
      d = lo + invPhi * (hi - lo);
      fd = f(d);
    }
  }
  final x = (lo + hi) / 2;
  return (x: x, value: f(x));
}
