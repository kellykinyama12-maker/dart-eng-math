import 'numerical_calculus.dart' show RealFunction;

/// Result of an iterative root finder.
class RootResult {
  final double root;
  final int iterations;
  final bool converged;

  const RootResult(this.root, this.iterations, {required this.converged});

  @override
  String toString() =>
      'RootResult(root: $root, iterations: $iterations, converged: $converged)';
}

/// Bisection: binary search for a sign change on [a, b].
///
/// Guaranteed to converge if f is continuous and f(a), f(b) have opposite
/// signs. Gains exactly one bit of accuracy per iteration.
RootResult bisection(
  RealFunction f,
  double a,
  double b, {
  double tolerance = 1e-12,
  int maxIterations = 200,
}) {
  var fa = f(a);
  final fb = f(b);
  if (fa == 0) return RootResult(a, 0, converged: true);
  if (fb == 0) return RootResult(b, 0, converged: true);
  if (fa * fb > 0) {
    throw ArgumentError('f(a) and f(b) must have opposite signs');
  }
  var lo = a, hi = b;
  for (var i = 1; i <= maxIterations; i++) {
    final mid = lo + (hi - lo) / 2; // avoids overflow, like binary search
    final fm = f(mid);
    if (fm == 0 || (hi - lo) / 2 < tolerance) {
      return RootResult(mid, i, converged: true);
    }
    if (fa * fm < 0) {
      hi = mid;
    } else {
      lo = mid;
      fa = fm;
    }
  }
  return RootResult(lo + (hi - lo) / 2, maxIterations, converged: false);
}

/// Newton–Raphson: x ← x − f(x)/f'(x).
///
/// Quadratic convergence near a simple root, but needs a good start and the
/// derivative [df]. Throws [StateError] if the derivative becomes zero.
RootResult newtonRaphson(
  RealFunction f,
  RealFunction df,
  double x0, {
  double tolerance = 1e-12,
  int maxIterations = 100,
}) {
  var x = x0;
  for (var i = 1; i <= maxIterations; i++) {
    final slope = df(x);
    if (slope == 0) throw StateError('Zero derivative at x = $x');
    final next = x - f(x) / slope;
    if ((next - x).abs() <= tolerance * (1 + next.abs())) {
      return RootResult(next, i, converged: true);
    }
    x = next;
  }
  return RootResult(x, maxIterations, converged: false);
}

/// Secant method: Newton's method with the derivative replaced by the slope
/// through the last two points. No derivative needed; order ≈ 1.618.
RootResult secant(
  RealFunction f,
  double x0,
  double x1, {
  double tolerance = 1e-12,
  int maxIterations = 100,
}) {
  var a = x0, b = x1;
  var fa = f(a), fb = f(b);
  for (var i = 1; i <= maxIterations; i++) {
    if (fb == fa) {
      return RootResult(b, i, converged: fb == 0);
    }
    final next = b - fb * (b - a) / (fb - fa);
    if ((next - b).abs() <= tolerance * (1 + next.abs())) {
      return RootResult(next, i, converged: true);
    }
    (a, fa) = (b, fb);
    b = next;
    fb = f(b);
  }
  return RootResult(b, maxIterations, converged: false);
}

/// Fixed-point iteration: x ← g(x) until x stops changing.
///
/// Converges when |g'(x)| < 1 near the fixed point. Steady-state solvers
/// and PageRank are fixed-point iterations.
RootResult fixedPoint(
  RealFunction g,
  double x0, {
  double tolerance = 1e-12,
  int maxIterations = 1000,
}) {
  var x = x0;
  for (var i = 1; i <= maxIterations; i++) {
    final next = g(x);
    if ((next - x).abs() <= tolerance * (1 + next.abs())) {
      return RootResult(next, i, converged: true);
    }
    x = next;
  }
  return RootResult(x, maxIterations, converged: false);
}

/// Largest integer n in [lo, hi] with predicate(n) true, assuming the
/// predicate is monotone (true…true false…false). Returns lo - 1 if none.
///
/// The discrete version of bisection: "largest batch size that meets the
/// latency SLO", "first bad commit" (git bisect), etc.
int lastTrue(int lo, int hi, bool Function(int n) predicate) {
  var result = lo - 1;
  while (lo <= hi) {
    final mid = lo + (hi - lo) ~/ 2;
    if (predicate(mid)) {
      result = mid;
      lo = mid + 1;
    } else {
      hi = mid - 1;
    }
  }
  return result;
}
