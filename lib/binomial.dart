import 'dart:math' as math;

import 'functions.dart';
import 'number_theory.dart' show gcd;

// ---------------------------------------------------------------------------
// Coefficients
// ---------------------------------------------------------------------------

const int _maxInt = 9223372036854775807;

/// nCk = n! / (k! (n - k)!), exact.
///
/// Throws [ArgumentError] if the result does not fit in a 64-bit int
/// (roughly n > 66 when k ≈ n/2); use [nCrBig] for those.
int nCr(int n, int k) {
  if (n < 0) throw ArgumentError.value(n, 'n', 'must be non-negative');
  if (k < 0 || k > n) return 0;
  k = math.min(k, n - k);
  var result = 1;
  for (var i = 1; i <= k; i++) {
    // result·(n−k+i)/i is an integer. Cancel the common factor first so the
    // intermediate never exceeds the next coefficient.
    final g = gcd(result, i);
    final factor = (n - k + i) ~/ (i ~/ g);
    final reduced = result ~/ g;
    if (reduced > _maxInt ~/ factor) {
      throw ArgumentError('nCr($n, $k) overflows int; use nCrBig');
    }
    result = reduced * factor;
  }
  return result;
}

/// nCk as an exact [BigInt], for any size.
BigInt nCrBig(int n, int k) {
  if (n < 0) throw ArgumentError.value(n, 'n', 'must be non-negative');
  if (k < 0 || k > n) return BigInt.zero;
  k = math.min(k, n - k);
  var result = BigInt.one;
  for (var i = 1; i <= k; i++) {
    result = result * BigInt.from(n - k + i) ~/ BigInt.from(i);
  }
  return result;
}

/// Row n of Pascal's triangle: [nC0, nC1, ..., nCn].
List<int> pascalRow(int n) => [for (var k = 0; k <= n; k++) nCr(n, k)];

/// Pascal's triangle rows 0..n.
List<List<int>> pascalTriangle(int n) => [
  for (var i = 0; i <= n; i++) pascalRow(i),
];

/// Generalised binomial coefficient (r choose k) for any real r:
/// r(r-1)...(r-k+1) / k!
double generalizedNCr(num r, int k) {
  if (k < 0) throw ArgumentError.value(k, 'k', 'must be non-negative');
  var result = 1.0;
  for (var i = 0; i < k; i++) {
    result = result * (r - i) / (i + 1);
  }
  return result;
}

/// Coefficients of (ax + b)^n ordered from x^n down to the constant term,
/// ready to pass to [polynomial].
///
/// Coefficient of x^(n-k) is nCk · a^(n-k) · b^k.
List<num> binomialExpansionCoefficients(num a, num b, int n) {
  if (n < 0) throw ArgumentError.value(n, 'n', 'must be non-negative');
  return [
    for (var k = 0; k <= n; k++)
      nCr(n, k) * math.pow(a, n - k) * math.pow(b, k),
  ];
}

/// Coefficient of x^power in (ax + b)^n.
num coefficientOf(num a, num b, int n, int power) {
  if (power < 0 || power > n) return 0;
  return nCr(n, power) * math.pow(a, power) * math.pow(b, n - power);
}

/// The (k+1)-th term T(k+1) = nCk · x^(n-k) · y^k of (x + y)^n, evaluated.
num generalTerm(num x, num y, int n, int k) =>
    nCr(n, k) * math.pow(x, n - k) * math.pow(y, k);

/// Middle term(s) of (x + y)^n: one when n is even, two when n is odd.
List<num> middleTerms(num x, num y, int n) => n.isEven
    ? [generalTerm(x, y, n, n ~/ 2)]
    : [generalTerm(x, y, n, n ~/ 2), generalTerm(x, y, n, n ~/ 2 + 1)];

/// Human-readable expansion of (ax + b)^n, e.g. "8x^3 + 12x^2 + 6x + 1".
String binomialExpansionString(num a, num b, int n, {String variable = 'x'}) {
  final coeffs = binomialExpansionCoefficients(a, b, n);
  final parts = <String>[];
  for (var i = 0; i < coeffs.length; i++) {
    final c = coeffs[i];
    if (c == 0) continue;
    final power = n - i;
    final sign = c < 0 ? '-' : '+';
    final magnitude = c.abs();
    final term = switch (power) {
      0 => '$magnitude',
      1 => '${magnitude == 1 ? '' : magnitude}$variable',
      _ => '${magnitude == 1 ? '' : magnitude}$variable^$power',
    };
    parts.add(parts.isEmpty ? (c < 0 ? '-$term' : term) : '$sign $term');
  }
  return parts.isEmpty ? '0' : parts.join(' ');
}

/// Solves (ax + b)^n = y by expanding to polynomial coefficients and using
/// the general [polynomial] solver. Should agree with [binomial].
List<Complex> solveBinomialByExpansion(num y, num a, num b, int n) =>
    polynomial(y, binomialExpansionCoefficients(a, b, n));

// ---------------------------------------------------------------------------
// Applications
// ---------------------------------------------------------------------------

/// Binomial series for (1 + x)^r, valid for |x| < 1 (any real r).
/// Sums the first [terms] terms: Σ (r choose k) x^k.
/// Used for small-quantity approximations, e.g. (1 + x)^r ≈ 1 + r·x.
double binomialSeries(num x, num r, {int terms = 10}) {
  if (x.abs() >= 1 && !(r is int && r >= 0)) {
    throw ArgumentError.value(x, 'x', 'series only converges for |x| < 1');
  }
  var sum = 0.0;
  for (var k = 0; k < terms; k++) {
    sum += generalizedNCr(r, k) * math.pow(x, k);
  }
  return sum;
}

/// First-order engineering approximation (1 + x)^r ≈ 1 + r·x for |x| << 1.
double binomialApproximation(num x, num r) => 1 + r * x.toDouble();

/// Relative error of the first-order approximation versus the exact value.
double binomialApproximationError(num x, num r) {
  final exact = math.pow(1 + x, r).toDouble();
  return (binomialApproximation(x, r) - exact).abs() / exact.abs();
}

void _checkProbability(num p) {
  if (p < 0 || p > 1) throw ArgumentError.value(p, 'p', 'must be in [0, 1]');
}

/// ln(nCk), computed without overflow for large n (e.g. n = 1,000,000).
double logNCr(int n, int k) {
  if (k < 0 || k > n) return double.negativeInfinity;
  k = math.min(k, n - k);
  var result = 0.0;
  for (var i = 1; i <= k; i++) {
    result += math.log((n - k + i) / i);
  }
  return result;
}

/// P(X = k) for X ~ Binomial(n, p): nCk · p^k · (1-p)^(n-k).
/// Evaluated in log space so large n (thousands of users, requests, tests)
/// neither overflows nCk nor underflows p^k.
double binomialProbability(int n, int k, num p) {
  _checkProbability(p);
  if (k < 0 || k > n) return 0;
  if (p == 0) return k == 0 ? 1.0 : 0.0;
  if (p == 1) return k == n ? 1.0 : 0.0;
  return math.exp(logNCr(n, k) + k * math.log(p) + (n - k) * math.log(1 - p));
}

/// P(X <= k) for X ~ Binomial(n, p).
double binomialCdf(int n, int k, num p) {
  var sum = 0.0;
  for (var i = 0; i <= math.min(k, n); i++) {
    sum += binomialProbability(n, i, p);
  }
  return sum;
}

/// P(X >= k) for X ~ Binomial(n, p), e.g. "at least k components fail".
double binomialAtLeast(int n, int k, num p) =>
    k <= 0 ? 1.0 : 1 - binomialCdf(n, k - 1, p);

/// Mean n·p of Binomial(n, p).
double binomialMean(int n, num p) {
  _checkProbability(p);
  return n * p.toDouble();
}

/// Variance n·p·(1-p) of Binomial(n, p).
double binomialVariance(int n, num p) {
  _checkProbability(p);
  return n * p * (1 - p).toDouble();
}

/// Reliability of a k-out-of-n system: works if at least k of n identical,
/// independent components (each with reliability r) work.
double kOutOfNReliability(int k, int n, num r) => binomialAtLeast(n, k, r);

/// Number of distinct paths moving only right/down on a [rows] x [cols] grid.
int latticePaths(int rows, int cols) => nCr(rows + cols, rows);
