// Builds the intuition behind power series step by step.
// Run with: dart run bin/power_series_intuition.dart
// Explanations: doc/series.md#where-power-series-come-from-the-intuition
import 'dart:math' as math;

import 'package:dart_eng_math/dart_eng_math.dart';

void section(String title) => print('\n=== $title ===');

String fixed(num x, [int digits = 7]) => x.toStringAsFixed(digits);

void main() {
  section('1. Dead reckoning is a power series');
  // A car at 10 m, moving at 4 m/s, accelerating at 2 m/s² (and the true
  // motion has a little jerk: s(t) = 10 + 4t + t² + 0.1t³).
  double truth(double t) => 10 + 4 * t + t * t + 0.1 * t * t * t;
  print('t      position only   + speed   + acceleration   true');
  for (final t in [0.1, 0.5, 1.0, 3.0]) {
    print(
      '${t.toString().padRight(6)} '
      '${fixed(10, 2).padRight(15)} '
      '${fixed(10 + 4 * t, 2).padRight(9)} '
      '${fixed(10 + 4 * t + t * t, 2).padRight(16)} '
      '${fixed(truth(t), 2)}',
    );
  }
  print('Each extra term corrects the guess; all are great for small t.');

  section('2. The matching game for e^x');
  final f = Expr.parse('exp(x)');
  var derivative = f;
  var factorial = 1.0;
  print('n   f⁽ⁿ⁾(x)   f⁽ⁿ⁾(0)   ÷ n!   = coefficient cₙ');
  for (var n = 0; n < 6; n++) {
    if (n > 0) factorial *= n;
    final atZero = derivative.evaluate({'x': 0});
    print(
      '$n   ${derivative.toString().padRight(8)}  $atZero       '
      '${factorial.toInt().toString().padRight(4)}   ${fixed(atZero / factorial, 6)}',
    );
    derivative = derivative.derivative('x');
  }
  print('maclaurinSeries does exactly this: ${maclaurinSeries(f, 'x', 6)}');

  section('3. The matching game for sin x: derivatives go round a cycle');
  derivative = Expr.parse('sin(x)');
  for (var n = 0; n < 8; n++) {
    print(
      'd$n: ${derivative.toString().padRight(9)} at 0 → '
      '${derivative.evaluate({'x': 0}).round()}',
    );
    derivative = derivative.derivative('x');
  }
  print('So sin x = ${PowerSeries.sin(8)}');

  section('4. Watching partial sums close in');
  print('e^1 = ${math.e}');
  final expSums = PowerSeries.exp(10).partialSums(1);
  for (var k = 0; k < expSums.length; k++) {
    print(
      '  ${k + 1} terms: ${fixed(expSums[k])}   '
      'error ${(expSums[k] - math.e).abs().toStringAsExponential(1)}',
    );
  }
  print('sin(1) = ${math.sin(1)}');
  final sinSums = PowerSeries.sin(8).partialSums(1);
  for (final k in [1, 3, 5, 7]) {
    print('  up to x^$k: ${fixed(sinSums[k])}');
  }

  section('5. Far from 0 you need more terms');
  for (final x in [0.5, 2.0, 6.0]) {
    final sums = PowerSeries.sin(30).partialSums(x);
    final needed = sums.indexWhere((s) => (s - math.sin(x)).abs() < 1e-6) + 1;
    print('sin($x): $needed terms for 6 correct digits');
  }
  print('That is why libraries first shrink x (sin(x + 2π) = sin x).');

  section('6. 1/(1 − x) = 1 + x + x² + … and its wall at x = 1');
  final geometric = PowerSeries.geometric(30);
  for (final x in [0.5, 0.9, 1.5, 2.0]) {
    final sums = geometric.partialSums(x);
    print(
      'x = $x: true ${fixed(1 / (1 - x), 3).padRight(8)} '
      'sum of 5 terms ${fixed(sums[4], 3).padRight(9)} '
      'of 30 terms ${fixed(sums[29], 3)}',
    );
  }
  print('Inside |x| < 1 the sums settle; outside they run away.');
  print('Estimated radius of convergence: ${geometric.radiusOfConvergence}');

  section('7. Error estimate for free: the first dropped term');
  const x = 0.1;
  final approx = x - x * x * x / 6; // sin x up to x³
  print('sin(0.1) ≈ x − x³/6 = $approx');
  print(
    'actual error ${(approx - math.sin(x)).abs().toStringAsExponential(2)}, '
    'next term x⁵/120 = ${(math.pow(x, 5) / 120).toStringAsExponential(2)}',
  );
}
