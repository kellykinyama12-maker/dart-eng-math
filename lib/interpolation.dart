import 'binomial.dart' show nCr;

/// Linear interpolation: a at t = 0, b at t = 1.
double lerp(num a, num b, num t) => (a + (b - a) * t).toDouble();

/// Where [value] sits between a and b, as t in [0, 1] (unclamped).
double inverseLerp(num a, num b, num value) {
  if (a == b) throw ArgumentError('a and b must differ');
  return (value - a) / (b - a);
}

/// Maps [value] from [inMin, inMax] to [outMin, outMax], e.g. a slider
/// position to a volume, or a metric to a colour scale.
double remap(num value, num inMin, num inMax, num outMin, num outMax) =>
    lerp(outMin, outMax, inverseLerp(inMin, inMax, value));

/// Bernstein basis polynomial C(n,k)·t^k·(1−t)^(n−k): the weight of control
/// point k in a degree-n Bézier curve.
double bernstein(int n, int k, num t) {
  var power = 1.0, complement = 1.0;
  for (var i = 0; i < k; i++) {
    power *= t;
  }
  for (var i = 0; i < n - k; i++) {
    complement *= 1 - t;
  }
  return nCr(n, k) * power * complement;
}

/// Point on a 1D Bézier curve by de Casteljau's algorithm (repeated lerps;
/// numerically stable for any degree).
double bezier(List<num> controlPoints, num t) {
  if (controlPoints.isEmpty) throw ArgumentError('Need control points');
  final p = [for (final c in controlPoints) c.toDouble()];
  for (var level = p.length - 1; level > 0; level--) {
    for (var i = 0; i < level; i++) {
      p[i] = lerp(p[i], p[i + 1], t);
    }
  }
  return p.first;
}

/// Point on a 2D Bézier curve (SVG paths, font outlines, UI animations).
(double, double) bezier2D(List<(num, num)> controlPoints, num t) => (
  bezier([for (final p in controlPoints) p.$1], t),
  bezier([for (final p in controlPoints) p.$2], t),
);

/// CSS `cubic-bezier(x1, y1, x2, y2)` timing function: animation progress
/// at elapsed-time fraction [x] in [0, 1].
///
/// Finds t with x(t) = x by Newton's method, falling back to bisection,
/// which is how browsers evaluate it.
double cubicBezierEasing(
  num x, {
  required num x1,
  required num y1,
  required num x2,
  required num y2,
}) {
  if (x1 < 0 || x1 > 1 || x2 < 0 || x2 > 1) {
    throw ArgumentError('x1 and x2 must be in [0, 1]');
  }
  if (x <= 0) return 0;
  if (x >= 1) return 1;
  double curve(double t, num p1, num p2) =>
      3 * (1 - t) * (1 - t) * t * p1 + 3 * (1 - t) * t * t * p2 + t * t * t;
  double slope(double t, num p1, num p2) =>
      3 * (1 - t) * (1 - t) * p1 +
      6 * (1 - t) * t * (p2 - p1) +
      3 * t * t * (1 - p2);

  var t = x.toDouble();
  for (var i = 0; i < 8; i++) {
    final error = curve(t, x1, x2) - x;
    if (error.abs() < 1e-12) return curve(t, y1, y2);
    final d = slope(t, x1, x2);
    if (d.abs() < 1e-9) break;
    t -= error / d;
  }
  var lo = 0.0, hi = 1.0;
  t = x.toDouble();
  for (var i = 0; i < 100; i++) {
    final value = curve(t, x1, x2);
    if ((value - x).abs() < 1e-12) break;
    if (value < x) {
      lo = t;
    } else {
      hi = t;
    }
    t = (lo + hi) / 2;
  }
  return curve(t, y1, y2);
}

/// Value at [x] of the unique polynomial through all points (Lagrange form).
/// Good for a few points; with many, it oscillates wildly near the ends
/// (Runge's phenomenon) — use [naturalCubicSpline] instead.
double lagrange(List<num> xs, List<num> ys, num x) {
  if (xs.length != ys.length || xs.isEmpty) {
    throw ArgumentError('Need equal-length, non-empty xs and ys');
  }
  var sum = 0.0;
  for (var i = 0; i < xs.length; i++) {
    var term = ys[i].toDouble();
    for (var j = 0; j < xs.length; j++) {
      if (i != j) term *= (x - xs[j]) / (xs[i] - xs[j]);
    }
    sum += term;
  }
  return sum;
}

void _checkIncreasing(List<num> xs, List<num> ys, int minPoints) {
  if (xs.length != ys.length || xs.length < minPoints) {
    throw ArgumentError('Need >= $minPoints points with equal-length xs, ys');
  }
  for (var i = 1; i < xs.length; i++) {
    if (xs[i] <= xs[i - 1]) {
      throw ArgumentError('xs must be strictly increasing');
    }
  }
}

int _segment(List<num> xs, num x) {
  var lo = 0, hi = xs.length - 2;
  while (lo < hi) {
    final mid = (lo + hi + 1) ~/ 2;
    if (xs[mid] <= x) {
      lo = mid;
    } else {
      hi = mid - 1;
    }
  }
  return lo;
}

/// Piecewise-linear lookup in a sorted table, clamped at the ends.
/// O(log n) per lookup. Use for resampling metrics or gamma/colour tables.
double interpolateTable(List<num> xs, List<num> ys, num x) {
  _checkIncreasing(xs, ys, 1);
  if (x <= xs.first) return ys.first.toDouble();
  if (x >= xs.last) return ys.last.toDouble();
  final i = _segment(xs, x);
  return lerp(ys[i], ys[i + 1], inverseLerp(xs[i], xs[i + 1], x));
}

/// Natural cubic spline through the points: smooth (continuous first and
/// second derivatives) with zero curvature at the ends. Returns a function
/// that evaluates it; outside the data range it extends the end segments.
double Function(num x) naturalCubicSpline(List<num> xs, List<num> ys) {
  _checkIncreasing(xs, ys, 2);
  final n = xs.length;
  final h = [for (var i = 0; i < n - 1; i++) (xs[i + 1] - xs[i]).toDouble()];
  // Second derivatives m_i: tridiagonal system solved by the Thomas
  // algorithm in O(n). Natural ends: m_0 = m_{n−1} = 0.
  final m = List<double>.filled(n, 0);
  if (n > 2) {
    final size = n - 2;
    final diag = List<double>.generate(size, (i) => 2 * (h[i] + h[i + 1]));
    final rhs = List<double>.generate(
      size,
      (i) =>
          6 * ((ys[i + 2] - ys[i + 1]) / h[i + 1] - (ys[i + 1] - ys[i]) / h[i]),
    );
    for (var i = 1; i < size; i++) {
      final w = h[i] / diag[i - 1];
      diag[i] -= w * h[i];
      rhs[i] -= w * rhs[i - 1];
    }
    m[size] = rhs[size - 1] / diag[size - 1];
    for (var i = size - 2; i >= 0; i--) {
      m[i + 1] = (rhs[i] - h[i + 1] * m[i + 2]) / diag[i];
    }
  }
  return (num x) {
    final i = x <= xs.first ? 0 : (x >= xs.last ? n - 2 : _segment(xs, x));
    final a = xs[i + 1] - x, b = x - xs[i], hi = h[i];
    return (m[i] * a * a * a / (6 * hi) +
            m[i + 1] * b * b * b / (6 * hi) +
            (ys[i] / hi - m[i] * hi / 6) * a +
            (ys[i + 1] / hi - m[i + 1] * hi / 6) * b)
        .toDouble();
  };
}
