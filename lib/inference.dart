/// Statistical inference: p-values, confidence intervals and hypothesis
/// tests (t-tests, chi-square, permutation, two-proportion z-test).
///
/// Builds on the descriptive functions in `statistics.dart`.
library;

import 'dart:math' as math;

import 'statistics.dart';

// ---------------------------------------------------------------------------
// Special functions (private): log-gamma, incomplete beta and gamma
// ---------------------------------------------------------------------------

const _lanczos = [
  0.99999999999980993,
  676.5203681218851,
  -1259.1392167224028,
  771.32342877765313,
  -176.61502916214059,
  12.507343278686905,
  -0.13857109526572012,
  9.9843695780195716e-6,
  1.5056327351493116e-7,
];

/// ln Γ(x) for x > 0 (Lanczos approximation, about 15 significant digits).
double _logGamma(double x) {
  if (x < 0.5) {
    return math.log(math.pi / math.sin(math.pi * x)) - _logGamma(1 - x);
  }
  final z = x - 1;
  var a = _lanczos[0];
  final t = z + 7.5;
  for (var i = 1; i < _lanczos.length; i++) {
    a += _lanczos[i] / (z + i);
  }
  return 0.5 * math.log(2 * math.pi) +
      (z + 0.5) * math.log(t) -
      t +
      math.log(a);
}

const _tiny = 1e-300;
const _eps = 1e-15;
const _maxIterations = 10000;

double _notTiny(double v) => v.abs() < _tiny ? _tiny : v;

/// Continued fraction for the incomplete beta function (modified Lentz).
double _betaContinuedFraction(double a, double b, double x) {
  final qab = a + b, qap = a + 1, qam = a - 1;
  var c = 1.0;
  var d = 1 / _notTiny(1 - qab * x / qap);
  var h = d;
  for (var m = 1; m <= _maxIterations; m++) {
    final m2 = 2 * m;
    var aa = m * (b - m) * x / ((qam + m2) * (a + m2));
    d = 1 / _notTiny(1 + aa * d);
    c = _notTiny(1 + aa / c);
    h *= d * c;
    aa = -(a + m) * (qab + m) * x / ((a + m2) * (qap + m2));
    d = 1 / _notTiny(1 + aa * d);
    c = _notTiny(1 + aa / c);
    final delta = d * c;
    h *= delta;
    if ((delta - 1).abs() < _eps) break;
  }
  return h;
}

/// Regularized incomplete beta I_x(a, b).
double _incompleteBeta(double a, double b, double x) {
  if (x <= 0) return 0;
  if (x >= 1) return 1;
  final front = math.exp(
    _logGamma(a + b) -
        _logGamma(a) -
        _logGamma(b) +
        a * math.log(x) +
        b * math.log(1 - x),
  );
  // The continued fraction converges fast on one side of the mean; use the
  // symmetry I_x(a, b) = 1 − I_(1−x)(b, a) on the other side.
  if (x < (a + 1) / (a + b + 2)) {
    return front * _betaContinuedFraction(a, b, x) / a;
  }
  return 1 - front * _betaContinuedFraction(b, a, 1 - x) / b;
}

/// Upper regularized incomplete gamma Q(a, x) = 1 − P(a, x).
double _upperIncompleteGamma(double a, double x) {
  if (x <= 0) return 1;
  final logFront = -x + a * math.log(x) - _logGamma(a);
  if (x < a + 1) {
    // Series for P(a, x).
    var ap = a;
    var term = 1 / a;
    var sum = term;
    for (var n = 0; n < _maxIterations; n++) {
      ap += 1;
      term *= x / ap;
      sum += term;
      if (term.abs() < sum.abs() * _eps) break;
    }
    return 1 - sum * math.exp(logFront);
  }
  // Continued fraction for Q(a, x) (modified Lentz).
  var b = x + 1 - a;
  var c = 1 / _tiny;
  var d = 1 / b;
  var h = d;
  for (var i = 1; i <= _maxIterations; i++) {
    final an = -i * (i - a);
    b += 2;
    d = 1 / _notTiny(an * d + b);
    c = _notTiny(b + an / c);
    final delta = d * c;
    h *= delta;
    if ((delta - 1).abs() < _eps) break;
  }
  return math.exp(logFront) * h;
}

void _checkDf(num df) {
  if (df.isNaN || df <= 0) {
    throw ArgumentError.value(df, 'degreesOfFreedom', 'must be > 0');
  }
}

// ---------------------------------------------------------------------------
// Distributions: Student's t and chi-square
// ---------------------------------------------------------------------------

/// P(T <= t) for Student's t distribution with [degreesOfFreedom] (which may
/// be fractional, as in Welch's test). Infinite degrees of freedom gives the
/// standard normal.
///
/// Computed from the regularized incomplete beta function:
/// P(|T| > |t|) = I_x(df/2, 1/2) with x = df / (df + t²).
double studentTCdf(num t, num degreesOfFreedom) {
  _checkDf(degreesOfFreedom);
  if (degreesOfFreedom.isInfinite) return normalCdf(t);
  final df = degreesOfFreedom.toDouble();
  final tailBoth = _incompleteBeta(df / 2, 0.5, df / (df + t * t));
  return t >= 0 ? 1 - tailBoth / 2 : tailBoth / 2;
}

/// Two-sided p-value P(|T| >= |t|) for Student's t with [degreesOfFreedom].
///
/// Example: t = 2.0 with 10 degrees of freedom gives about 0.0734.
double studentTTwoSidedPValue(num t, num degreesOfFreedom) {
  _checkDf(degreesOfFreedom);
  if (degreesOfFreedom.isInfinite) return 2 * normalCdf(-t.abs());
  final df = degreesOfFreedom.toDouble();
  return _incompleteBeta(df / 2, 0.5, df / (df + t * t));
}

/// Inverse CDF of Student's t: the value t with P(T <= t) = [p], found by
/// bisection on [studentTCdf].
///
/// `studentTQuantile(0.975, 10)` ≈ 2.228 is the multiplier for a 95%
/// confidence interval from 11 samples.
double studentTQuantile(num p, num degreesOfFreedom) {
  _checkDf(degreesOfFreedom);
  if (!(p > 0 && p < 1)) throw ArgumentError.value(p, 'p', 'must be in (0, 1)');
  var lo = -1.0, hi = 1.0;
  while (studentTCdf(lo, degreesOfFreedom) > p) {
    lo *= 2;
  }
  while (studentTCdf(hi, degreesOfFreedom) < p) {
    hi *= 2;
  }
  for (var i = 0; i < 200 && hi - lo > 1e-12 * math.max(1, hi.abs()); i++) {
    final mid = (lo + hi) / 2;
    if (studentTCdf(mid, degreesOfFreedom) < p) {
      lo = mid;
    } else {
      hi = mid;
    }
  }
  return (lo + hi) / 2;
}

/// P(X <= x) for the chi-square distribution with [degreesOfFreedom]:
/// the regularized lower incomplete gamma P(df/2, x/2).
double chiSquareCdf(num x, num degreesOfFreedom) {
  _checkDf(degreesOfFreedom);
  if (x <= 0) return 0;
  return 1 - _upperIncompleteGamma(degreesOfFreedom / 2, x / 2);
}

/// Upper-tail p-value P(X >= x) for the chi-square distribution.
///
/// Example: x = 3.841 with 1 degree of freedom gives about 0.05.
double chiSquarePValue(num x, num degreesOfFreedom) {
  _checkDf(degreesOfFreedom);
  if (x <= 0) return 1;
  return _upperIncompleteGamma(degreesOfFreedom / 2, x / 2);
}

// ---------------------------------------------------------------------------
// Hypothesis tests
// ---------------------------------------------------------------------------

/// Which differences count as evidence against the null hypothesis.
enum TestAlternative {
  /// Any difference, in either direction.
  twoSided,

  /// Only a positive statistic (first group larger / mean above target).
  greater,

  /// Only a negative statistic (first group smaller / mean below target).
  less,
}

/// Outcome of a hypothesis test.
class HypothesisTestResult {
  const HypothesisTestResult({
    required this.statistic,
    required this.degreesOfFreedom,
    required this.pValue,
  });

  /// The test statistic: t, z or χ² depending on the test.
  final double statistic;

  /// Degrees of freedom of the reference distribution. Fractional for
  /// Welch's test; [double.infinity] for z-tests (the normal distribution).
  final double degreesOfFreedom;

  /// Probability of a statistic at least this extreme if the null
  /// hypothesis ("nothing changed") were true.
  final double pValue;

  /// Whether [pValue] is below the significance level [alpha].
  bool isSignificant([double alpha = 0.05]) => pValue < alpha;

  @override
  String toString() =>
      'HypothesisTestResult(statistic: $statistic, '
      'degreesOfFreedom: $degreesOfFreedom, pValue: $pValue)';
}

double _tPValue(double t, double df, TestAlternative alternative) =>
    switch (alternative) {
      TestAlternative.twoSided => studentTTwoSidedPValue(t, df),
      TestAlternative.greater => studentTCdf(-t, df),
      TestAlternative.less => studentTCdf(t, df),
    };

List<double> _atLeastTwo(Iterable<num> xs, String name) {
  final list = [for (final x in xs) x.toDouble()];
  if (list.length < 2) {
    throw ArgumentError.value(xs, name, 'need at least 2 values');
  }
  return list;
}

/// One-sample t-test of H₀: the population mean equals [hypothesisedMean].
///
/// t = (x̄ − μ₀) / (s / √n) with n − 1 degrees of freedom.
/// Throws [ArgumentError] for fewer than 2 samples or zero spread.
HypothesisTestResult oneSampleTTest(
  Iterable<num> samples,
  num hypothesisedMean, {
  TestAlternative alternative = TestAlternative.twoSided,
}) {
  final xs = _atLeastTwo(samples, 'samples');
  final se = standardDeviation(xs) / math.sqrt(xs.length);
  if (se == 0) throw ArgumentError('samples have zero spread');
  final t = (mean(xs) - hypothesisedMean) / se;
  final df = xs.length - 1.0;
  return HypothesisTestResult(
    statistic: t,
    degreesOfFreedom: df,
    pValue: _tPValue(t, df, alternative),
  );
}

/// Welch's two-sample t-test of H₀: mean(a) = mean(b), without assuming
/// equal variances.
///
/// t = (x̄_a − x̄_b) / √(s_a²/n_a + s_b²/n_b), with Welch–Satterthwaite
/// (usually fractional) degrees of freedom. [TestAlternative.greater] tests
/// mean(a) > mean(b).
HypothesisTestResult welchTTest(
  Iterable<num> a,
  Iterable<num> b, {
  TestAlternative alternative = TestAlternative.twoSided,
}) {
  final xa = _atLeastTwo(a, 'a'), xb = _atLeastTwo(b, 'b');
  final va = variance(xa) / xa.length, vb = variance(xb) / xb.length;
  if (va + vb == 0) throw ArgumentError('both groups have zero spread');
  final t = (mean(xa) - mean(xb)) / math.sqrt(va + vb);
  final df =
      (va + vb) *
      (va + vb) /
      (va * va / (xa.length - 1) + vb * vb / (xb.length - 1));
  return HypothesisTestResult(
    statistic: t,
    degreesOfFreedom: df,
    pValue: _tPValue(t, df, alternative),
  );
}

/// Two-sided confidence interval for the population mean, using the
/// t multiplier `studentTQuantile((1 + confidence) / 2, n − 1)`.
///
/// Returns the sample mean, the margin of error (t × s/√n) and the bounds.
({double mean, double marginOfError, double lower, double upper})
meanConfidenceInterval(Iterable<num> samples, [double confidence = 0.95]) {
  if (!(confidence > 0 && confidence < 1)) {
    throw ArgumentError.value(confidence, 'confidence', 'must be in (0, 1)');
  }
  final xs = _atLeastTwo(samples, 'samples');
  final m = mean(xs);
  final tCrit = studentTQuantile((1 + confidence) / 2, xs.length - 1);
  final margin = tCrit * standardDeviation(xs) / math.sqrt(xs.length);
  return (mean: m, marginOfError: margin, lower: m - margin, upper: m + margin);
}

/// Chi-square goodness-of-fit test: do [observed] counts match [expected]?
///
/// [expected] may be counts or relative weights (for a fair die,
/// `[1, 1, 1, 1, 1, 1]`); it is rescaled to the observed total.
/// χ² = Σ (O − E)² / E with k − 1 degrees of freedom. The usual rule of
/// thumb is that every expected count should be at least 5.
HypothesisTestResult chiSquareGoodnessOfFit(
  List<num> observed,
  List<num> expected,
) {
  if (observed.length != expected.length || observed.length < 2) {
    throw ArgumentError('Need two equal-length lists with >= 2 categories');
  }
  if (observed.any((o) => o < 0)) {
    throw ArgumentError.value(observed, 'observed', 'counts must be >= 0');
  }
  if (expected.any((e) => e <= 0)) {
    throw ArgumentError.value(expected, 'expected', 'values must be > 0');
  }
  final total = observed.fold<double>(0, (s, o) => s + o);
  if (total == 0) throw ArgumentError('observed counts are all zero');
  final weight = expected.fold<double>(0, (s, e) => s + e);
  var chi2 = 0.0;
  for (var i = 0; i < observed.length; i++) {
    final e = expected[i] / weight * total;
    chi2 += (observed[i] - e) * (observed[i] - e) / e;
  }
  final df = observed.length - 1.0;
  return HypothesisTestResult(
    statistic: chi2,
    degreesOfFreedom: df,
    pValue: chiSquarePValue(chi2, df),
  );
}

/// Chi-square test of independence for a contingency [table] of counts
/// (rows = one category, columns = another).
///
/// Expected count of each cell = row total × column total / grand total;
/// χ² = Σ (O − E)² / E with (rows − 1)(columns − 1) degrees of freedom.
/// No continuity correction is applied.
HypothesisTestResult chiSquareIndependence(List<List<num>> table) {
  if (table.length < 2 || table.first.length < 2) {
    throw ArgumentError('Need at least a 2 x 2 table');
  }
  final cols = table.first.length;
  if (table.any((row) => row.length != cols)) {
    throw ArgumentError('All rows must have the same length');
  }
  if (table.any((row) => row.any((v) => v < 0))) {
    throw ArgumentError('Counts must be >= 0');
  }
  final rowTotals = [
    for (final row in table) row.fold<double>(0, (s, v) => s + v),
  ];
  final colTotals = [
    for (var j = 0; j < cols; j++)
      table.fold<double>(0, (s, row) => s + row[j]),
  ];
  if (rowTotals.any((t) => t == 0) || colTotals.any((t) => t == 0)) {
    throw ArgumentError('Every row and column needs a non-zero total');
  }
  final grand = rowTotals.fold<double>(0, (s, v) => s + v);
  var chi2 = 0.0;
  for (var i = 0; i < table.length; i++) {
    for (var j = 0; j < cols; j++) {
      final e = rowTotals[i] * colTotals[j] / grand;
      chi2 += (table[i][j] - e) * (table[i][j] - e) / e;
    }
  }
  final df = (table.length - 1.0) * (cols - 1);
  return HypothesisTestResult(
    statistic: chi2,
    degreesOfFreedom: df,
    pValue: chiSquarePValue(chi2, df),
  );
}

/// Two-sided permutation ("shuffle the labels") test for a difference in
/// means between [a] and [b].
///
/// Pools both groups, reshuffles them [iterations] times, and counts how
/// often a random split gives a difference at least as large (in absolute
/// value) as the real one. The p-value is (count + 1) / (iterations + 1),
/// which never reports an impossible 0. Pass a seeded [random] for
/// reproducible results.
({double observedDifference, double pValue, int iterations}) permutationTest(
  Iterable<num> a,
  Iterable<num> b, {
  int iterations = 10000,
  math.Random? random,
}) {
  if (iterations < 1) {
    throw ArgumentError.value(iterations, 'iterations', 'must be >= 1');
  }
  final xa = [for (final x in a) x.toDouble()];
  final xb = [for (final x in b) x.toDouble()];
  if (xa.isEmpty || xb.isEmpty) {
    throw ArgumentError('Both groups need at least one value');
  }
  final rng = random ?? math.Random();
  final observed = mean(xa) - mean(xb);
  final pooled = [...xa, ...xb];
  final total = pooled.fold(0.0, (s, x) => s + x);
  final tolerance = 1e-9 * math.max(1, observed.abs());
  var extreme = 0;
  for (var i = 0; i < iterations; i++) {
    pooled.shuffle(rng);
    var sumA = 0.0;
    for (var k = 0; k < xa.length; k++) {
      sumA += pooled[k];
    }
    final diff = sumA / xa.length - (total - sumA) / xb.length;
    if (diff.abs() >= observed.abs() - tolerance) extreme++;
  }
  return (
    observedDifference: observed,
    pValue: (extreme + 1) / (iterations + 1),
    iterations: iterations,
  );
}

/// Two-proportion z-test, e.g. conversion rates in an A/B test.
///
/// z = (p̂_A − p̂_B) / √(p̂(1 − p̂)(1/n_A + 1/n_B)), where p̂ is the pooled
/// rate. Positive z means A converts better. [TestAlternative.greater]
/// tests rate A > rate B. The result has infinite degrees of freedom
/// (the normal distribution).
HypothesisTestResult twoProportionZTest({
  required int successesA,
  required int trialsA,
  required int successesB,
  required int trialsB,
  TestAlternative alternative = TestAlternative.twoSided,
}) {
  if (trialsA <= 0 || trialsB <= 0) {
    throw ArgumentError('trials must be > 0');
  }
  if (successesA < 0 ||
      successesB < 0 ||
      successesA > trialsA ||
      successesB > trialsB) {
    throw ArgumentError('successes must be between 0 and trials');
  }
  final pA = successesA / trialsA, pB = successesB / trialsB;
  final pooled = (successesA + successesB) / (trialsA + trialsB);
  final se = math.sqrt(pooled * (1 - pooled) * (1 / trialsA + 1 / trialsB));
  if (se == 0) throw ArgumentError('pooled rate is 0 or 1: no variation');
  final z = (pA - pB) / se;
  final p = switch (alternative) {
    TestAlternative.twoSided => 2 * normalCdf(-z.abs()),
    TestAlternative.greater => normalCdf(-z),
    TestAlternative.less => normalCdf(z),
  };
  return HypothesisTestResult(
    statistic: z,
    degreesOfFreedom: double.infinity,
    pValue: p,
  );
}
