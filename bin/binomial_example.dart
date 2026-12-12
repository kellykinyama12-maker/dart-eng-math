// Tour of binomial coefficients and their applications, with software
// scenarios. Run with: dart run bin/binomial_example.dart
// Explanations: doc/binomial-theorem.md, doc/binomial-applications.md
import 'dart:math' as math;

import 'package:dart_eng_math/dart_eng_math.dart';

void section(String title) => print('\n=== $title ===');

String pct(num p, [int digits = 2]) => '${(p * 100).toStringAsFixed(digits)}%';

void main() {
  section('Counting with nCr');
  print('Code-review pairs in a team of 12: ${nCr(12, 2)}');
  print('Ways to pick 3 canary hosts from 40: ${nCr(40, 3)}');
  print("Pascal's triangle (feature flags on, by count):");
  for (final row in pascalTriangle(5)) {
    print('  $row');
  }

  section('Big coefficients');
  print('nCrBig(100, 50) = ${nCrBig(100, 50)}');
  try {
    nCr(100, 50);
  } on ArgumentError catch (e) {
    print('nCr(100, 50) refuses to overflow: ${e.message}');
  }

  section('Expansion coefficients');
  print('(2x − 3)^4 = ${binomialExpansionString(2, -3, 4)}');
  print('coefficients: ${binomialExpansionCoefficients(2, -3, 4)}');
  print('Bernstein weights for a cubic Bézier (row 3): ${pascalRow(3)}');

  section('Approximation: when does "percentages add up" break?');
  // Monthly infra cost changes by x per month for 12 months.
  for (final x in [0.005, 0.03, 0.10]) {
    final exact = math.pow(1 + x, 12);
    final estimate = binomialApproximation(x, 12);
    print(
      '${pct(x, 1).padLeft(5)}/month: exact ×${exact.toStringAsFixed(3)}, '
      'estimate ×${estimate.toStringAsFixed(3)}, '
      'error ${pct(binomialApproximationError(x, 12), 1)}',
    );
  }
  print('Rule: fine while r·x is small; at r·x ≈ 1 compounding dominates.');

  section('Probability: deployment risk');
  // 30 deploys a month, each fails 2% of the time.
  print(
    'P(no failed deploy this month) = ${pct(binomialProbability(30, 0, 0.02))}',
  );
  print(
    'P(2 or more failures)          = ${pct(binomialAtLeast(30, 2, 0.02))}',
  );
  print('Expected failures per month    = ${binomialMean(30, 0.02)}');

  section('Reliability: replicas behind a load balancer');
  // Each replica is healthy 98% of the time; need at least k healthy.
  for (final (k, n) in [(1, 1), (1, 2), (2, 3), (2, 4)]) {
    print('need $k of $n healthy: ${pct(kOutOfNReliability(k, n, 0.98), 4)}');
  }

  section('Solving (ax + b)^n = y two ways');
  print('direct:       ${binomial(16, 2, -3, 4)}');
  print('by expansion: ${solveBinomialByExpansion(16, 2, -3, 4)}');

  section('Grid paths (unique paths DP)');
  print('Routes across a 5×5 block grid: ${latticePaths(5, 5)}');
}
