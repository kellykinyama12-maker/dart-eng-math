import 'dart:math' as math;

/// Gap between 1.0 and the next representable double (2^-52).
const double machineEpsilon = 2.220446049250313e-16;

typedef RealFunction = double Function(double x);

// ---------------------------------------------------------------------------
// Differentiation
// ---------------------------------------------------------------------------

/// f'(x) ≈ (f(x+h) − f(x)) / h. Error O(h).
/// Default h = √ε·max(1,|x|) balances truncation against rounding error.
double forwardDifference(RealFunction f, double x, {double? h}) {
  h ??= math.sqrt(machineEpsilon) * math.max(1, x.abs());
  final xh = x + h;
  return (f(xh) - f(x)) / (xh - x); // divide by the step actually taken
}

/// f'(x) ≈ (f(x+h) − f(x−h)) / 2h. Error O(h²).
/// Default h = ε^(1/3)·max(1,|x|).
double centralDifference(RealFunction f, double x, {double? h}) {
  h ??= math.pow(machineEpsilon, 1 / 3) * math.max(1, x.abs());
  return (f(x + h) - f(x - h)) / (2 * h);
}

/// f''(x) ≈ (f(x+h) − 2f(x) + f(x−h)) / h².
double secondDerivative(RealFunction f, double x, {double? h}) {
  h ??= math.pow(machineEpsilon, 1 / 4) * math.max(1, x.abs());
  return (f(x + h) - 2 * f(x) + f(x - h)) / (h * h);
}

/// ∇f at [x] by central differences, one coordinate at a time.
List<double> gradient(double Function(List<double> x) f, List<double> x) {
  return List.generate(x.length, (i) {
    final h = math.pow(machineEpsilon, 1 / 3) * math.max(1, x[i].abs());
    final plus = List.of(x)..[i] += h;
    final minus = List.of(x)..[i] -= h;
    return (f(plus) - f(minus)) / (2 * h);
  });
}

/// Minimises f by gradient descent: x ← x − learningRate·∇f(x).
/// Stops when the step is smaller than [tolerance].
({List<double> x, double value, int iterations}) gradientDescent(
  double Function(List<double> x) f,
  List<double> start, {
  double learningRate = 0.1,
  double tolerance = 1e-10,
  int maxIterations = 10000,
  List<double> Function(List<double> x)? grad,
}) {
  var x = List.of(start);
  for (var i = 1; i <= maxIterations; i++) {
    final g = grad?.call(x) ?? gradient(f, x);
    var stepSize = 0.0;
    for (var j = 0; j < x.length; j++) {
      final step = learningRate * g[j];
      x[j] -= step;
      stepSize = math.max(stepSize, step.abs());
    }
    if (stepSize < tolerance) return (x: x, value: f(x), iterations: i);
  }
  return (x: x, value: f(x), iterations: maxIterations);
}

// ---------------------------------------------------------------------------
// Integration
// ---------------------------------------------------------------------------

/// ∫ₐᵇ f by the trapezoidal rule with [n] panels. Error O(h²).
double trapezoidal(RealFunction f, double a, double b, {int n = 1000}) {
  if (n < 1) throw ArgumentError.value(n, 'n', 'must be >= 1');
  final h = (b - a) / n;
  var sum = (f(a) + f(b)) / 2;
  for (var i = 1; i < n; i++) {
    sum += f(a + i * h);
  }
  return sum * h;
}

/// Trapezoidal integral of evenly spaced samples (e.g. a metric scraped
/// every [dx] seconds).
double trapezoidalSamples(List<num> samples, num dx) {
  if (samples.length < 2) return 0;
  var sum = (samples.first + samples.last) / 2;
  for (var i = 1; i < samples.length - 1; i++) {
    sum += samples[i];
  }
  return sum * dx;
}

/// ∫ₐᵇ f by Simpson's rule with [n] (even) panels. Error O(h⁴).
double simpson(RealFunction f, double a, double b, {int n = 1000}) {
  if (n < 2 || n.isOdd) {
    throw ArgumentError.value(n, 'n', 'must be even and >= 2');
  }
  final h = (b - a) / n;
  var sum = f(a) + f(b);
  for (var i = 1; i < n; i++) {
    sum += (i.isOdd ? 4 : 2) * f(a + i * h);
  }
  return sum * h / 3;
}

/// ∫ over a box by Monte Carlo sampling. Error O(1/√samples) regardless of
/// dimension, which is why it wins in high dimensions.
/// Pass a seeded [random] for reproducible results.
double monteCarloIntegrate(
  double Function(List<double> x) f,
  List<(double, double)> bounds, {
  int samples = 100000,
  math.Random? random,
}) {
  random ??= math.Random();
  final volume = bounds.fold(1.0, (v, b) => v * (b.$2 - b.$1));
  var sum = 0.0;
  for (var s = 0; s < samples; s++) {
    final point = [
      for (final (lo, hi) in bounds) lo + random.nextDouble() * (hi - lo),
    ];
    sum += f(point);
  }
  return volume * sum / samples;
}

// ---------------------------------------------------------------------------
// Ordinary differential equations: dy/dt = f(t, y)
// ---------------------------------------------------------------------------

typedef OdeFunction = double Function(double t, double y);

/// One explicit Euler step. Error O(h) per unit time.
double eulerStep(OdeFunction f, double t, double y, double h) =>
    y + h * f(t, y);

/// One classic Runge–Kutta (RK4) step. Error O(h⁴) per unit time.
double rk4Step(OdeFunction f, double t, double y, double h) {
  final k1 = f(t, y);
  final k2 = f(t + h / 2, y + h * k1 / 2);
  final k3 = f(t + h / 2, y + h * k2 / 2);
  final k4 = f(t + h, y + h * k3);
  return y + h / 6 * (k1 + 2 * k2 + 2 * k3 + k4);
}

/// Integrates from (t0, y0) for [steps] steps of size [h] using [step]
/// (e.g. [eulerStep] or [rk4Step]). Returns every (t, y) including the start.
List<(double, double)> solveOde(
  OdeFunction f,
  double t0,
  double y0,
  double h,
  int steps, {
  double Function(OdeFunction, double, double, double) step = rk4Step,
}) {
  final out = [(t0, y0)];
  var t = t0, y = y0;
  for (var i = 0; i < steps; i++) {
    y = step(f, t, y, h);
    t = t0 + (i + 1) * h; // avoid accumulating t += h rounding error
    out.add((t, y));
  }
  return out;
}

/// Semi-implicit (symplectic) Euler for second-order motion x'' = a(x, v):
/// update velocity first, then position with the *new* velocity.
/// Same cost as Euler but keeps oscillators stable — the default in game
/// physics engines.
List<({double t, double x, double v})> semiImplicitEuler(
  double Function(double x, double v) acceleration,
  double x0,
  double v0,
  double dt,
  int steps,
) {
  final out = [(t: 0.0, x: x0, v: v0)];
  var x = x0, v = v0;
  for (var i = 1; i <= steps; i++) {
    v += acceleration(x, v) * dt;
    x += v * dt;
    out.add((t: i * dt, x: x, v: v));
  }
  return out;
}
