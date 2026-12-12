// Integration techniques, power series and Laplace transforms with software
// scenarios. Run with: dart run bin/series_laplace_example.dart
// Explanations: doc/calculus.md, doc/series.md, doc/laplace.md
import 'dart:math' as math;

import 'package:dart_eng_math/dart_eng_math.dart';

void section(String title) => print('\n=== $title ===');

void main() {
  section('Symbolic integration: totals in closed form');
  // Traffic ramps up after a deploy: rate r(t) = 500·t·e^(−t/2) req/s.
  final rate = Expr.parse('500*t*exp(-t/2)');
  final total = rate.antiderivative('t');
  print('∫ $rate dt = $total');
  print(
    'Requests in the first 10 s: '
    '${rate.definiteIntegral('t', 0, 10).toStringAsFixed(0)}',
  );
  for (final s in ['x*sin(x)', 'x*exp(x^2)', 'x/(x^2 + 1)', 'x*ln(x)']) {
    print('∫ $s dx = ${Expr.parse(s).antiderivative('x')}');
  }
  try {
    Expr.parse('exp(-x^2)').antiderivative('x');
  } on UnsupportedError {
    print(
      '∫ exp(-x^2) dx has no elementary form; numerically over ℝ: '
      '${improperIntegral((x) => math.exp(-x * x), double.negativeInfinity, double.infinity)}',
    );
  }

  section('Maclaurin series: cheap approximations');
  final expSeries = PowerSeries.exp(6);
  print('e^x ≈ $expSeries');
  for (final x in [0.1, 0.5, 1.0, 2.0]) {
    final error = (expSeries(x) - math.exp(x)).abs() / math.exp(x);
    print('  x = $x: relative error ${error.toStringAsExponential(1)}');
  }
  print(
    'Sigmoid near 0 (activation approximation): '
    '${maclaurinSeries(Expr.parse('1/(1 + exp(-x))'), 'x', 6)}',
  );
  print(
    'exp(sin x) by composing series: '
    '${PowerSeries.exp(7).compose(PowerSeries.sin(7))}',
  );

  section('Generating functions: counting with series');
  PowerSeries denomination(int d) =>
      PowerSeries.rational([1], [1, ...List.filled(d - 1, 0), -1], 101);
  final change =
      denomination(1) *
      denomination(5) *
      denomination(10) *
      denomination(25) *
      denomination(50);
  print(
    'Ways to make 100¢ from 1, 5, 10, 25, 50¢ coins: '
    '${change.coefficients[100].toInt()}',
  );
  print(
    'Fibonacci from x/(1 − x − x²): '
    '${PowerSeries.rational([0, 1], [1, -1, -1], 12).coefficients.map((c) => c.toInt()).toList()}',
  );

  section('Summing series: convergence acceleration');
  final ln2 = sumSeries((n) => (n.isEven ? 1 : -1) / (n + 1));
  print(
    '1 − 1/2 + 1/3 − … = ${ln2.sum} after ${ln2.terms} terms '
    '(ln 2 = ${math.ln2}); plain summation needs ~10¹² terms',
  );
  print(
    'Harmonic series 1 + 1/2 + 1/3 + … converges? '
    '${sumSeries((n) => 1 / (n + 1), maxTerms: 2000).converged}',
  );

  section('Fourier series: a square clock signal');
  final clock = fourierSeries((t) => t < 0.5 ? 1 : -1, 1, 9);
  print(
    'Harmonic amplitudes: '
    '${clock.amplitudes.map((a) => a.toStringAsFixed(3)).toList()}',
  );
  print('Only odd harmonics, falling as 1/n: why sharp edges need bandwidth.');

  section('Laplace: solving an animation spring in closed form');
  // m·x'' + c·x' + k·x = 0 (like Flutter SpringSimulation / CSS springs).
  // m = 1, c = 4, k = 13; starts 1 unit from rest position, at rest.
  final spring = solveLinearOde([1, 4, 13], [1, 0]);
  print('x(t) = $spring');
  print(
    'Poles: ${RationalFunction.fromCoefficients([1], [1, 4, 13]).poles()} '
    '→ decays as e^(−2t), oscillates at 3 rad/s',
  );

  section('Laplace: will an autoscaler settle on its target?');
  // Replica error e(t) under a PI controller behaves like
  // E(s) = s / (s² + Kp·s + Ki) for a unit step change in load.
  for (final (kp, ki) in [(3, 2), (0.5, 4), (0, 4)]) {
    final error = RationalFunction.fromCoefficients([1, 0], [1, kp, ki]);
    final verdict = error.isStable
        ? 'stable, final error ${error.finalValue()}'
        : 'never settles (oscillates forever)';
    print('Kp = $kp, Ki = $ki → poles ${error.poles()} → $verdict');
  }

  section('Laplace transform table round trip');
  for (final s in ['t*exp(-t)', 'exp(-t)*sin(2t)', '1 - exp(-3t)']) {
    final f = Expr.parse(s);
    final transform = f.laplace();
    print('L{$s} = $transform  →  L⁻¹ = ${transform.inverseLaplace()}');
  }
}
