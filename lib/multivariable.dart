/// Multivariable calculus helpers: partial derivatives, Hessians,
/// classification of stationary points, total differentials and triple
/// integrals.
///
/// For the gradient of a black-box function use `gradient` from
/// `numerical_calculus.dart`; for an exact Hessian of code built from
/// `GradNode`s use `hessianAt` from `autodiff.dart`.
library;

import 'dart:math' as math;

import 'calculus.dart' show gaussLegendre;
import 'linear_algebra.dart' show Matrix;
import 'numerical_calculus.dart' show machineEpsilon;

/// A scalar function of several inputs, e.g. latency of (replicas, rate).
typedef MultivariateFunction = double Function(List<double> x);

/// ∂f/∂xᵢ at [point]: freeze every input except number [index], nudge that
/// one by ±h and divide the change by 2h (central difference, error O(h²)).
///
/// The default step h = ε^(1/3)·max(1, |xᵢ|) balances truncation error
/// against rounding error; the step actually representable in floating
/// point is used in the division.
///
/// ```dart
/// partialDerivative((p) => p[0] * p[0] * p[1], [3, 2], 0); // 2xy = 12
/// ```
double partialDerivative(
  MultivariateFunction f,
  List<double> point,
  int index, {
  double? h,
}) {
  RangeError.checkValidIndex(index, point, 'index');
  final xi = point[index];
  h ??= math.pow(machineEpsilon, 1 / 3).toDouble() * math.max(1.0, xi.abs());
  final plus = List.of(point)..[index] = xi + h;
  final minus = List.of(point)..[index] = xi - h;
  return (f(plus) - f(minus)) / (plus[index] - minus[index]);
}

/// Hessian matrix H[i][j] = ∂²f/∂xᵢ∂xⱼ at [point] by second central
/// differences, using only values of [f].
///
/// Diagonal entries use (f(x+hᵢ) − 2f(x) + f(x−hᵢ))/hᵢ²; mixed entries use
/// the four corners (f(++) − f(+−) − f(−+) + f(−−))/(4hᵢhⱼ). Each mixed entry
/// is computed once and mirrored, so the result is exactly symmetric.
/// Steps are hᵢ = ε^(1/4)·max(1, |xᵢ|); expect about 7 correct digits.
List<List<double>> numericalHessian(
  MultivariateFunction f,
  List<double> point,
) {
  final n = point.length;
  final steps = [
    for (final x in point)
      math.pow(machineEpsilon, 1 / 4).toDouble() * math.max(1.0, x.abs()),
  ];
  double at(Map<int, double> shifts) {
    final p = List.of(point);
    shifts.forEach((i, s) => p[i] += s);
    return f(p);
  }

  final centre = f(point);
  final h = List.generate(n, (_) => List<double>.filled(n, 0));
  for (var i = 0; i < n; i++) {
    final hi = steps[i];
    h[i][i] = (at({i: hi}) - 2 * centre + at({i: -hi})) / (hi * hi);
    for (var j = i + 1; j < n; j++) {
      final hj = steps[j];
      final mixed =
          (at({i: hi, j: hj}) -
              at({i: hi, j: -hj}) -
              at({i: -hi, j: hj}) +
              at({i: -hi, j: -hj})) /
          (4 * hi * hj);
      h[i][j] = mixed;
      h[j][i] = mixed;
    }
  }
  return h;
}

/// What kind of flat spot a stationary point (∇f = 0) is.
enum StationaryPointKind {
  /// Curves upwards in every direction: a valley floor.
  minimum,

  /// Curves downwards in every direction: a hilltop.
  maximum,

  /// Up in some directions, down in others: a mountain pass or Pringle.
  saddle,

  /// The second-derivative test cannot decide (the Hessian is singular),
  /// e.g. x⁴ + y⁴ at the origin, which is flat to second order.
  inconclusive,
}

/// Classifies a symmetric Hessian [hessian] at a stationary point.
///
/// Uses Sylvester's criterion on the leading principal minors D₁, D₂, …, Dₙ:
/// all positive → [StationaryPointKind.minimum]; signs alternating −, +, −, …
/// → [StationaryPointKind.maximum]; otherwise, if det H ≠ 0 the matrix has
/// eigenvalues of both signs → [StationaryPointKind.saddle]. When det H ≈ 0
/// the point is a saddle only if some pair of directions visibly curves
/// opposite ways (a negative 2×2 principal minor); otherwise the result is
/// [StationaryPointKind.inconclusive].
///
/// In 2D this is the familiar test with D = f_xx·f_yy − f_xy².
/// Values within [tolerance]·scaleᵏ of zero (scale = max(1, largest |Hᵢⱼ|),
/// k = minor size) count as zero, so tiny numerical noise reads as "flat".
StationaryPointKind classifyHessian(
  List<List<double>> hessian, {
  double tolerance = 1e-6,
}) {
  final n = hessian.length;
  if (n == 0 || hessian.any((row) => row.length != n)) {
    throw ArgumentError.value(hessian, 'hessian', 'must be square, non-empty');
  }
  var scale = 1.0;
  for (final row in hessian) {
    for (final v in row) {
      scale = math.max(scale, v.abs());
    }
  }
  double eps(int k) => tolerance * math.pow(scale, k);
  double leadingMinor(int k) =>
      Matrix.fromRows([for (var i = 0; i < k; i++) hessian[i].sublist(0, k)])
          .determinant();

  final minors = [for (var k = 1; k <= n; k++) leadingMinor(k)];
  var positive = true, negative = true;
  for (var k = 1; k <= n; k++) {
    final d = minors[k - 1];
    if (!(d > eps(k))) positive = false;
    if (!((k.isOdd ? -d : d) > eps(k))) negative = false;
  }
  if (positive) return StationaryPointKind.minimum;
  if (negative) return StationaryPointKind.maximum;
  if (minors.last.abs() > eps(n)) return StationaryPointKind.saddle;
  for (var i = 0; i < n; i++) {
    for (var j = i + 1; j < n; j++) {
      final d2 = hessian[i][i] * hessian[j][j] - hessian[i][j] * hessian[j][i];
      if (d2 < -eps(2)) return StationaryPointKind.saddle;
    }
  }
  return StationaryPointKind.inconclusive;
}

/// Classifies the stationary point [point] of [f] (where ∇f = 0) as a
/// minimum, maximum, saddle or inconclusive, from its [numericalHessian].
///
/// The function does not check that the gradient is zero; find the point
/// first (e.g. with `gradientDescent` or by solving ∇f = 0). See
/// [classifyHessian] for the test and the meaning of [tolerance].
///
/// ```dart
/// classifyStationaryPoint((p) => p[0] * p[0] - p[1] * p[1], [0, 0]);
/// // StationaryPointKind.saddle
/// ```
StationaryPointKind classifyStationaryPoint(
  MultivariateFunction f,
  List<double> point, {
  double tolerance = 1e-6,
}) => classifyHessian(numericalHessian(f, point), tolerance: tolerance);

/// ∭ f(x, y, z) dz dy dx over the box [x0, x1] × [y0, y1] × [z0, z1] by
/// nested 5-point Gauss–Legendre quadrature with [panels] panels per axis
/// (125·panels³ evaluations of [f]).
///
/// Exact for polynomials up to degree 9 in each variable. With f = 1 the
/// result is the box's volume; with f = density it is the mass.
double tripleIntegral(
  double Function(double x, double y, double z) f,
  double x0,
  double x1,
  double y0,
  double y1,
  double z0,
  double z1, {
  int panels = 8,
}) => gaussLegendre(
  (x) => gaussLegendre(
    (y) => gaussLegendre((z) => f(x, y, z), z0, z1, panels: panels),
    y0,
    y1,
    panels: panels,
  ),
  x0,
  x1,
  panels: panels,
);

/// The total differential df = Σ ∂f/∂xᵢ · Δxᵢ: the linear estimate of how
/// much f changes when the inputs at [point] move by [deltas].
///
/// Each input's contribution is its sensitivity times its nudge; adding
/// them up is accurate when the nudges are small. Use it for error
/// propagation: pass the measurement uncertainties as [deltas] (with signs
/// chosen to make every term positive for a worst case).
double totalDifferential(
  MultivariateFunction f,
  List<double> point,
  List<double> deltas,
) {
  if (deltas.length != point.length) {
    throw ArgumentError.value(deltas, 'deltas', 'must match point length');
  }
  var sum = 0.0;
  for (var i = 0; i < point.length; i++) {
    if (deltas[i] != 0) sum += partialDerivative(f, point, i) * deltas[i];
  }
  return sum;
}
