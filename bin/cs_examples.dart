// Real-world examples for software engineers and computer scientists.
// Run with: dart run bin/cs_examples.dart
// Explanations: doc/cs-examples.md
import 'dart:math' as math;

import 'package:dart_eng_math/binomial.dart';
import 'package:dart_eng_math/functions.dart';

String pct(num p, [int digits = 2]) => '${(p * 100).toStringAsFixed(digits)}%';

/// Largest real root, or null if every root is complex.
num? largestRealRoot(Iterable<Complex> roots) {
  final real = roots.where((r) => r.isReal).map((r) => r.real);
  return real.isEmpty ? null : real.reduce(math.max);
}

void main() {
  section('1. Algorithm crossover: when does O(n²) beat O(n)?');
  // Insertion sort ~ 2n² steps; a fancier O(n) method ~ 100n + 500 steps.
  // Crossover where 2n² = 100n + 500  =>  2n² - 100n - 500 = 0.
  final (n1, n2) = quadratic(0, 2, -100, -500);
  final crossover = math.max(n1.real, n2.real);
  print('2n² = 100n + 500 at n ≈ ${crossover.toStringAsFixed(1)}');
  print(
    '=> for arrays smaller than ~${crossover.floor()} the "slow" O(n²) '
    'algorithm wins. This is why Timsort/introsort use insertion sort for '
    'small slices.',
  );

  section('2. Reverse-engineering n from a quadratic count');
  // Full mesh of n services has n(n-1)/2 connections; nested loop
  // `for i < n, for j > i` runs n(n-1)/2 times.
  final (m, _) = quadratic(4950, 0.5, -0.5, 0);
  print('A full-mesh network has 4950 links -> n = ${m.real} services');
  print('Pairwise comparisons for 10,000 records: ${nCr(10000, 2)}');

  section('3. Capacity planning for an O(n³) algorithm');
  // Budget: 10⁹ simple operations per second. Largest n with n³ = 10⁹?
  final maxN = largestRealRoot(polynomial(1e9, [1, 0, 0, 0]))!;
  print(
    'n³ = 1e9 -> n ≈ ${maxN.round()} (e.g. naive matrix multiply '
    'of ${maxN.round()}×${maxN.round()} matrices in ~1 s)',
  );

  section('4. Game dev: ray–sphere collision');
  // Ray p(t) = o + t·d hits sphere |p - c| = r when
  // (d·d)t² + 2 d·(o - c) t + |o - c|² - r² = 0.
  rayHitsSphere(origin: (0, 0), direction: (1, 0), center: (5, 1), radius: 2);
  rayHitsSphere(origin: (0, 0), direction: (1, 0), center: (5, 3), radius: 2);

  section('5. Graphics: rotating a point with complex multiplication');
  // Multiplying by e^{iθ} rotates by θ, no rotation matrix needed.
  const sprite = Complex(3, 4);
  final rotated = sprite * Complex.polar(1, math.pi / 2);
  print(
    'Point (3, 4) rotated 90° -> '
    '(${rotated.real.toStringAsFixed(2)}, ${rotated.imaginary.toStringAsFixed(2)})',
  );

  section('6. Front-end: CSS cubic-bezier "ease" timing function');
  // ease = cubic-bezier(0.25, 0.1, 0.25, 1). Progress at 50% of duration?
  final progress = cubicBezierEase(0.5, x1: 0.25, y1: 0.1, x2: 0.25, y2: 1);
  print(
    'At 50% of the animation time, "ease" has moved '
    '${pct(progress)} of the distance',
  );

  section('7. Signal processing: FFT twiddle factors = roots of unity');
  // An 8-point FFT uses the 8 solutions of x⁸ = 1.
  for (final w in binomial(1, 1, 0, 8)) {
    print(
      '  ${w.real.toStringAsFixed(4).padLeft(7)} '
      '${w.imaginary < 0 ? '-' : '+'} ${w.imaginary.abs().toStringAsFixed(4)}i',
    );
  }

  section('8. Growth: monthly rate needed to double users in a year');
  // (1 + r)¹² = 2.
  final r = largestRealRoot(binomial(2, 1, 1, 12))!;
  print('(1 + r)^12 = 2 -> r = ${pct(r)} per month');

  section('9. Performance regressions compound');
  // Each release is 2% slower. After 10 releases?
  print(
    'Exact 1.02^10 = ${math.pow(1.02, 10).toStringAsFixed(4)}, '
    'quick estimate 1 + 10·0.02 = ${binomialApproximation(0.02, 10)}',
  );

  section('10. Microservice availability (series chain)');
  // A request touches 5 services, each 99.9% available. All must be up.
  final chain = kOutOfNReliability(5, 5, 0.999);
  print(
    '5 services at 99.9% -> ${pct(chain, 3)} '
    '(estimate 1 - 5·0.001 = ${pct(binomialApproximation(-0.001, 5), 3)})',
  );
  print('Downtime per year: ${((1 - chain) * 365 * 24).toStringAsFixed(1)} h');

  section('11. Distributed consensus: Raft / Paxos quorums');
  // A cluster works while a majority of nodes are up. Each node: 99% uptime.
  for (final nodes in [1, 3, 5, 7]) {
    final quorum = nodes ~/ 2 + 1;
    print(
      '$nodes node(s), quorum $quorum: '
      '${pct(kOutOfNReliability(quorum, nodes, 0.99), 6)} available',
    );
  }

  section('12. Storage: RAID 5 vs RAID 6');
  // 8 disks, each with a 2% chance of failing before the array is rebuilt.
  print('RAID 5 (survives 1 failure):  ${pct(binomialCdf(8, 1, 0.02), 4)}');
  print('RAID 6 (survives 2 failures): ${pct(binomialCdf(8, 2, 0.02), 4)}');

  section('13. CI pipelines: flaky tests');
  // 200 tests, each flaky 0.5% of the time.
  final green = binomialProbability(200, 0, 0.005);
  final greenWithRetry = binomialProbability(200, 0, 0.005 * 0.005);
  print('P(all 200 pass)                 = ${pct(green)}');
  print('P(all pass, 1 retry per test)   = ${pct(greenWithRetry)}');
  print('Expected flaky failures per run = ${binomialMean(200, 0.005)}');

  section('14. Networking: packet loss and forward error correction');
  // 1% packet loss.
  print(
    'P(at least 1 of 10 packets lost)        = '
    '${pct(binomialAtLeast(10, 1, 0.01))}',
  );
  print(
    'FEC: send 12, need any 10 -> delivered  = '
    '${pct(kOutOfNReliability(10, 12, 0.99), 4)}',
  );

  section('15. A/B testing: is the lift real or luck?');
  // Baseline conversion 5%. New variant: 65 conversions out of 1000 visitors.
  final pValue = binomialAtLeast(1000, 65, 0.05);
  print(
    'Expected ${binomialMean(1000, 0.05)} ± '
    '${math.sqrt(binomialVariance(1000, 0.05)).toStringAsFixed(1)} '
    'conversions by chance',
  );
  print(
    'P(≥ 65 by luck alone) = ${pct(pValue)} '
    '-> ${pValue < 0.05 ? 'significant' : 'not significant'} at 5%',
  );

  section('16. Testing: feature-flag combinations');
  // 10 boolean flags.
  final allConfigs = pascalRow(10).reduce((a, b) => a + b);
  print('All configurations: $allConfigs (= sum of Pascal row 10 = 2^10)');
  print(
    'Pairwise testing: ${nCr(10, 2)} flag pairs × 4 states = '
    '${nCr(10, 2) * 4} cases to cover',
  );
  print('Configs with exactly 3 flags on: ${nCr(10, 3)}');

  section('17. Hashing: expected collisions (birthday problem)');
  // Every pair of keys collides with probability 1/buckets.
  const keys = 100000, buckets = 4294967296; // 32-bit hash
  final pairs = nCr(keys, 2);
  print(
    '$keys keys in a 32-bit hash: $pairs pairs / 2^32 buckets '
    '≈ ${(pairs / buckets).toStringAsFixed(2)} expected collisions',
  );

  section('18. Dynamic programming: grid unique paths (LeetCode 62)');
  // Robot on a 3×7 grid of cells moves right/down: 2 downs + 6 rights.
  print('3×7 grid: ${latticePaths(2, 6)} paths (DP not needed: C(8, 2))');
}

void section(String title) => print('\n=== $title ===');

void rayHitsSphere({
  required (num, num) origin,
  required (num, num) direction,
  required (num, num) center,
  required num radius,
}) {
  final (ox, oy) = origin;
  final (dx, dy) = direction;
  final (cx, cy) = center;
  final (lx, ly) = (ox - cx, oy - cy);
  final a = dx * dx + dy * dy;
  final b = 2 * (dx * lx + dy * ly);
  final c = lx * lx + ly * ly - radius * radius;
  final (t1, t2) = quadratic(0, a, b, c);
  final label = 'Sphere at $center, r=$radius:';
  if (!t1.isReal) {
    print('$label MISS (complex roots $t1, $t2)');
  } else {
    final tNear = math.min(t1.real, t2.real);
    print(
      '$label HIT at t = ${tNear.toStringAsFixed(3)} '
      '(exits at ${math.max(t1.real, t2.real).toStringAsFixed(3)})',
    );
  }
}

/// Evaluates a CSS cubic-bezier(x1, y1, x2, y2) timing function at time [x].
///
/// Each axis is a cubic Bernstein polynomial (binomial coefficients 1,3,3,1):
///   B(t) = 3(1-t)²t·p1 + 3(1-t)t²·p2 + t³
///        = (1 + 3p1 - 3p2)t³ + (3p2 - 6p1)t² + 3p1·t
/// Solve x(t) = x for t in [0, 1], then return y(t).
double cubicBezierEase(
  num x, {
  required num x1,
  required num y1,
  required num x2,
  required num y2,
}) {
  List<num> coeffs(num p1, num p2) => [
    1 + 3 * p1 - 3 * p2,
    3 * p2 - 6 * p1,
    3 * p1,
    0,
  ];

  final t = polynomial(
    x,
    coeffs(x1, x2),
  ).where((r) => r.isReal && r.real >= -1e-9 && r.real <= 1 + 1e-9).first.real;
  final [a, b, c, _] = coeffs(y1, y2);
  return (a * t * t * t + b * t * t + c * t).toDouble();
}
