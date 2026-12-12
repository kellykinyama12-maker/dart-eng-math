// Calculus for software developers: symbolic differentiation, automatic
// differentiation (backprop), limits, integrals and optimisation.
// Run with: dart run bin/calculus_example.dart
// Explanations: doc/calculus.md
import 'dart:math' as math;

import 'package:dart_eng_math/dart_eng_math.dart';

void section(String title) => print('\n=== $title ===');

void main() {
  section('Symbolic differentiation: rules applied to a syntax tree');
  for (final s in ['x^2*sin(x)', '1/(1 + exp(-x))', 'sqrt(x^2 + 1)', 'x^x']) {
    print('d/dx $s = ${Expr.parse(s).derivative('x')}');
  }
  final loss = Expr.parse('(w*x + b - y)^2');
  print('∇ of squared error (w*x + b - y)^2:');
  loss.gradient(['w', 'b']).forEach((v, d) => print('  ∂/∂$v = $d'));

  section('Taylor series: how libraries approximate sin(x)');
  final taylor = Expr.parse('sin(x)').taylor('x', 0, 7);
  print('sin(x) ≈ $taylor');
  for (final x in [0.1, 0.5, 1.0, 3.0]) {
    final error = (taylor.evaluate({'x': x}) - math.sin(x)).abs();
    print('  x = $x: error ${error.toStringAsExponential(1)}');
  }
  print('Accurate near 0, poor far away: real libm reduces x into a small');
  print('range first (argument reduction), then uses a short polynomial.');

  section('Automatic differentiation: forward mode (dual numbers)');
  // Same code, run on Dual instead of double, yields the exact derivative.
  Dual smoothstep(Dual t) => t * t * (Dual(3) - t * 2);
  print(
    'smoothstep(t) = 3t² − 2t³, slope at t=0.5: '
    '${derivativeAt(smoothstep, 0.5)} (exact: 1.5)',
  );

  section('Automatic differentiation: reverse mode = backpropagation');
  // Logistic regression: predict P(click) from two features.
  const data = [
    ([0.5, 1.0], 0.0),
    ([1.5, 2.0], 0.0),
    ([3.0, 0.5], 1.0),
    ([4.0, 1.5], 1.0),
    ([2.0, 3.5], 0.0),
    ([3.5, 3.0], 1.0),
  ];
  var params = [0.0, 0.0, 0.0]; // w1, w2, bias
  GradNode crossEntropy(List<GradNode> p) =>
      GradNode.sum([
        for (final (features, label) in data)
          () {
            final prob = (p[0] * features[0] + p[1] * features[1] + p[2])
                .sigmoid();
            return label == 1 ? -prob.log() : -(-prob + 1).log();
          }(),
      ]) /
      data.length;
  for (var epoch = 0; epoch <= 2000; epoch++) {
    final step = gradientAt(crossEntropy, params);
    if (epoch % 500 == 0) {
      print('  epoch $epoch: loss ${step.value.toStringAsFixed(4)}');
    }
    params = [for (var i = 0; i < 3; i++) params[i] - 0.5 * step.gradient[i]];
  }
  print('  weights: ${params.map((w) => w.toStringAsFixed(2)).toList()}');
  print('  one backward pass gives all 3 partial derivatives at once');

  section('Limits: what happens at the edge?');
  print('sin(x)/x as x → 0:          ${limit((x) => math.sin(x) / x, 0)}');
  print(
    '(1 + 1/n)^n as n → ∞:       '
    '${limitAtInfinity((n) => math.pow(1 + 1 / n, n).toDouble())}',
  );
  print(
    'Amortised cost of doubling: total copies / n as n → ∞ = '
    '${limitAtInfinity((n) => (2 * n - 1) / n)}',
  );
  print(
    'Speedup with 95% parallel code as cores → ∞ (Amdahl): '
    '${limitAtInfinity((p) => 1 / (0.05 + 0.95 / p)).toStringAsFixed(4)}×',
  );

  section('Integrals: totals from rates');
  // Request rate over a day: base + daily wave (req/s, t in hours).
  double rate(double t) => 200 + 150 * math.sin(math.pi * (t - 6) / 12);
  final perDay = adaptiveSimpson(rate, 0, 24) * 3600;
  print('Requests per day ≈ ${(perDay / 1e6).toStringAsFixed(2)} million');
  final p = Polynomial([0.002, -0.05, 1, 10]); // memory MB over minutes
  print(
    'Memory curve $p MB: avg over 30 min = '
    '${(p.definiteIntegral(0, 30) / 30).toStringAsFixed(2)} MB (exact)',
  );
  print(
    'Expected wait with exponential timeouts, mean 200 ms: '
    '${(improperIntegral((t) => t * 5 * math.exp(-5 * t), 0, double.infinity) * 1000).toStringAsFixed(1)} ms',
  );

  section('Optimisation: where is the derivative zero?');
  // Cache size vs latency: miss penalty falls, lookup cost rises.
  double latencyMs(double sizeMb) =>
      50 * math.exp(-sizeMb / 200) + 0.02 * sizeMb + 1;
  final best = goldenSectionSearch(latencyMs, 1, 2000);
  print(
    'Best cache size ≈ ${best.x.toStringAsFixed(0)} MB '
    '(${best.value.toStringAsFixed(2)} ms)',
  );
  final cost = Polynomial([1, -9, 24, 0]); // x³ − 9x² + 24x
  for (final s in cost.stationaryPoints()) {
    print('  $cost has a ${s.kind.name} at x = ${s.x}');
  }
  print('  inflection at x = ${cost.inflectionPoints()}');
}
