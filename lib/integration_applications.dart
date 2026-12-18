import 'dart:math' as math;

import 'calculus.dart' show gaussLegendre;
import 'numerical_calculus.dart' show RealFunction;
import 'root_finding.dart' show bisection;

// Applications of the definite integral: averages, areas between curves,
// volumes, centroids and second moments. Each one is "chop into thin
// strips, weight each strip, add up", built on [gaussLegendre].

double _integral(RealFunction f, double a, double b, int panels) =>
    gaussLegendre(f, a, b, panels: panels);

void _checkInterval(double a, double b) {
  if (!(b > a)) {
    throw ArgumentError('Need a < b, got a = $a, b = $b');
  }
}

/// Mean value of f over [a, b]: the height of the rectangle with the same
/// area, (1/(b − a))·∫ₐᵇ f(x) dx.
///
/// The time-weighted average of a quantity such as CPU load over a window.
/// Throws [ArgumentError] unless a < b.
double meanValue(RealFunction f, double a, double b, {int panels = 100}) {
  _checkInterval(a, b);
  return _integral(f, a, b, panels) / (b - a);
}

/// Root-mean-square of f over [a, b]: √((1/(b − a))·∫ₐᵇ f(x)² dx).
///
/// Read right to left: square, take the mean, then the square root. It is
/// the "effective size" of a signal that swings positive and negative; for
/// a sine of amplitude A over whole periods it is A/√2.
/// Throws [ArgumentError] unless a < b.
double rmsValue(RealFunction f, double a, double b, {int panels = 100}) {
  _checkInterval(a, b);
  return math.sqrt(meanValue((x) => f(x) * f(x), a, b, panels: panels));
}

/// Points in [a, b] where the curves f and g cross (f(x) = g(x)), ascending.
///
/// Scans f − g on [samples] equal steps for sign changes and refines each
/// with [bisection]. Crossings closer together than one step, or touches
/// that do not change sign, can be missed; raise [samples] if in doubt.
List<double> curveCrossings(
  RealFunction f,
  RealFunction g,
  double a,
  double b, {
  int samples = 1000,
}) {
  _checkInterval(a, b);
  if (samples < 1) {
    throw ArgumentError.value(samples, 'samples', 'must be >= 1');
  }
  double d(double x) => f(x) - g(x);
  final step = (b - a) / samples;
  final result = <double>[];
  void add(double x) {
    if (result.isEmpty || (x - result.last).abs() > step / 4) result.add(x);
  }

  var x0 = a, d0 = d(a);
  if (d0 == 0) add(a);
  for (var i = 1; i <= samples; i++) {
    final x1 = i == samples ? b : a + i * step;
    final d1 = d(x1);
    if (d1 == 0) {
      add(x1);
    } else if (d0 != 0 && d0.sign != d1.sign) {
      add(bisection(d, x0, x1).root);
    }
    x0 = x1;
    d0 = d1;
  }
  return result;
}

/// Area between the curves f and g on [a, b]: ∫ₐᵇ |f(x) − g(x)| dx.
///
/// The interval is split at every crossing found by [curveCrossings], so
/// positive and negative stretches add up instead of cancelling, and each
/// piece is smooth for the integrator. Always ≥ 0; [a] and [b] may be given
/// in either order.
double areaBetween(
  RealFunction f,
  RealFunction g,
  double a,
  double b, {
  int samples = 1000,
  int panels = 50,
}) {
  if (a == b) return 0;
  if (a > b) return areaBetween(f, g, b, a, samples: samples, panels: panels);
  final cuts = [
    a,
    for (final x in curveCrossings(f, g, a, b, samples: samples))
      if (x > a && x < b) x,
    b,
  ];
  var total = 0.0;
  for (var i = 1; i < cuts.length; i++) {
    total += _integral((x) => f(x) - g(x), cuts[i - 1], cuts[i], panels).abs();
  }
  return total;
}

/// Volume of the solid made by spinning y = f(x), a ≤ x ≤ b, around the
/// x-axis (disc method): π·∫ₐᵇ f(x)² dx.
///
/// Each thin slice is a coin of radius |f(x)| and thickness dx.
/// Throws [ArgumentError] unless a < b.
double volumeOfRevolution(
  RealFunction f,
  double a,
  double b, {
  int panels = 100,
}) {
  _checkInterval(a, b);
  return math.pi * _integral((x) => f(x) * f(x), a, b, panels);
}

/// Centroid (x̄, ȳ) of the region between y = f(x) ≥ 0 and the x-axis for
/// a ≤ x ≤ b: the area-weighted average position of its points.
///
///   A = ∫f dx,  x̄ = (1/A)∫x·f(x) dx,  ȳ = (1/A)∫½f(x)² dx
///
/// (each vertical strip has its own centre at height f(x)/2). Throws
/// [ArgumentError] unless a < b, and [StateError] if the area is zero.
({double x, double y}) centroidOfRegion(
  RealFunction f,
  double a,
  double b, {
  int panels = 100,
}) {
  _checkInterval(a, b);
  final area = _integral(f, a, b, panels);
  if (area == 0) throw StateError('Region has zero area');
  return (
    x: _integral((x) => x * f(x), a, b, panels) / area,
    y: _integral((x) => f(x) * f(x) / 2, a, b, panels) / area,
  );
}

double _signedPolygonArea(List<(double, double)> vertices) {
  var twice = 0.0;
  for (var i = 0; i < vertices.length; i++) {
    final (x0, y0) = vertices[i];
    final (x1, y1) = vertices[(i + 1) % vertices.length];
    twice += x0 * y1 - x1 * y0;
  }
  return twice / 2;
}

void _checkPolygon(List<(double, double)> vertices) {
  if (vertices.length < 3) {
    throw ArgumentError('A polygon needs at least 3 vertices');
  }
}

/// Area of a simple (non-self-intersecting) polygon by the shoelace
/// formula: ½·|Σ (xᵢ·yᵢ₊₁ − xᵢ₊₁·yᵢ)|, wrapping round to the first vertex.
///
/// Vertices may be listed clockwise or anticlockwise; do not repeat the
/// first vertex at the end. Throws [ArgumentError] for fewer than 3.
double polygonArea(List<(double, double)> vertices) {
  _checkPolygon(vertices);
  return _signedPolygonArea(vertices).abs();
}

/// Centroid (x̄, ȳ) of a simple polygon (the shoelace formula weighted by
/// position). For a non-convex shape it can lie outside the polygon.
///
/// Throws [ArgumentError] for fewer than 3 vertices and [StateError] if the
/// area is zero (all points on a line).
({double x, double y}) polygonCentroid(List<(double, double)> vertices) {
  _checkPolygon(vertices);
  final area = _signedPolygonArea(vertices);
  if (area == 0) throw StateError('Polygon has zero area');
  var cx = 0.0, cy = 0.0;
  for (var i = 0; i < vertices.length; i++) {
    final (x0, y0) = vertices[i];
    final (x1, y1) = vertices[(i + 1) % vertices.length];
    final cross = x0 * y1 - x1 * y0;
    cx += (x0 + x1) * cross;
    cy += (y0 + y1) * cross;
  }
  return (x: cx / (6 * area), y: cy / (6 * area));
}

/// Second moment of area of a solid [width] × [height] rectangle about the
/// horizontal axis through its centroid: width·height³/12.
///
/// Measures stiffness against bending: doubling the height makes a beam
/// eight times stiffer, doubling the width only twice.
double secondMomentOfRectangle(double width, double height) =>
    width * height * height * height / 12;

/// Parallel axis theorem: second moment about an axis a [distance] away
/// from (and parallel to) a centroidal axis, I = I_c + A·d², where
/// [centroidal] is I_c and [area] is A.
///
/// Works the same way for mass moments of inertia (use mass for [area]).
double parallelAxis(double centroidal, double area, double distance) =>
    centroidal + area * distance * distance;

final _sinPowerCache = <int, double>{0: math.pi / 2, 1: 1};

/// Iₙ = ∫₀^{π/2} sinⁿ(x) dx by the reduction formula Iₙ = ((n − 1)/n)·Iₙ₋₂,
/// a memoised recursion starting from I₀ = π/2 and I₁ = 1.
///
/// The same values hold for cosⁿ over the same range. Throws
/// [ArgumentError] for negative [n].
double sinPowerIntegral(int n) {
  if (n < 0) throw ArgumentError.value(n, 'n', 'must be >= 0');
  return _sinPowerCache[n] ??= (n - 1) / n * sinPowerIntegral(n - 2);
}
