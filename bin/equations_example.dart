// Tour of the equation solvers with software scenarios.
// Run with: dart run bin/equations_example.dart
// Explanations: doc/equations.md, doc/complex-numbers.md
import 'dart:math' as math;

import 'package:dart_eng_math/dart_eng_math.dart';

void section(String title) => print('\n=== $title ===');

num? largestReal(Iterable<Complex> roots) {
  final real = roots.where((r) => r.isReal).map((r) => r.real);
  return real.isEmpty ? null : real.reduce(math.max);
}

void main() {
  section('Linear: when does the disk fill up?');
  // 620 GB used, growing 7.5 GB/day, 1000 GB capacity: 620 + 7.5·t = 1000.
  final days = linear(1000, 7.5, 620);
  print('Disk full in ${days.toStringAsFixed(1)} days');

  section('Quadratic: ease-in animation');
  // Position = ½·a·t² + v₀·t with a = 2000 px/s², v₀ = 100 px/s.
  // When does the element reach 300 px?
  final (t1, t2) = quadratic(300, 1000, 100, 0);
  final t = math.max(t1.real, t2.real);
  print('Reaches 300 px after ${(t * 1000).toStringAsFixed(1)} ms');

  section('Quadratic: will an autoscaler oscillate?');
  // A feedback loop with gains Kp, Kd behaves like s² + Kd·s + Kp = 0.
  // Complex roots => replica count overshoots and oscillates.
  for (final (kp, kd) in [(4, 1), (4, 4), (4, 5)]) {
    final (s1, s2) = quadratic(0, 1, kd, kp);
    final behaviour = !s1.isReal
        ? 'oscillates (complex roots)'
        : s1 == s2
        ? 'critically damped (repeated root): fastest without overshoot'
        : 'overdamped: slow but no overshoot';
    print('Kp=$kp, Kd=$kd -> roots $s1, $s2 -> $behaviour');
  }

  section('Quadratic: precision with a tiny root next to a huge one');
  final (small, large) = quadratic(0, 1, 1e8, 1);
  print('x² + 1e8·x + 1 = 0 -> $small and $large');
  print('(the textbook formula loses about half the digits of the small root)');

  section('Binomial: (ax + b)^n = y');
  // Daily active users must triple in 24 months: (1 + r)^24 = 3.
  final r = largestReal(binomial(3, 1, 1, 24))!;
  print(
    'Monthly growth to triple in 2 years: ${(r * 100).toStringAsFixed(2)}%',
  );
  print('4-point FFT twiddle factors (x⁴ = 1): ${binomial(1, 1, 0, 4)}');

  section('Polynomial: capacity under a cubic cost model');
  // cost(n) = 0.001n³ + 0.5n² + 20n ms. Largest n within a 1 s budget?
  final n = largestReal(polynomial(1000, [0.001, 0.5, 20, 0]))!;
  print('Largest input within 1 s: n ≈ ${n.floor()}');

  section('Polynomial: no closed form exists (degree 5)');
  print('x⁵ − x − 1 = 0 -> ${polynomial(0, [1, 0, 0, 0, -1, -1])}');

  section('Polynomial: repeated roots come back exact');
  print('(2x − 1)(x − 2)² = 0 -> ${polynomial(4, [2, -9, 12, 0])}');
  print('(x − 3)⁴ = 0         -> ${polynomial(0, [1, -12, 54, -108, 81])}');

  section('Complex numbers: 2D rotation for a sprite');
  const sprite = Complex(3, 4);
  final turned = (sprite * Complex.polar(1, math.pi / 2)).cleaned();
  print(
    '(3, 4) rotated 90° -> (${turned.real.toStringAsFixed(2)}, '
    '${turned.imaginary.toStringAsFixed(2)})',
  );
  print(
    '|z| = ${sprite.modulus}, angle = '
    '${(sprite.argument * 180 / math.pi).toStringAsFixed(2)}°',
  );
}
