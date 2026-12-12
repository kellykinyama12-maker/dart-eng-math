import 'dart:math' as math;

// ---------------------------------------------------------------------------
// Descriptive statistics
// ---------------------------------------------------------------------------

List<double> _toList(Iterable<num> xs) {
  final list = [for (final x in xs) x.toDouble()];
  if (list.isEmpty) throw ArgumentError('Need at least one value');
  return list;
}

double mean(Iterable<num> xs) {
  final list = _toList(xs);
  return list.fold(0.0, (s, x) => s + x) / list.length;
}

/// Variance. [sample] = true divides by n − 1 (unbiased estimate from a
/// sample); false divides by n (the whole population).
double variance(Iterable<num> xs, {bool sample = true}) {
  final stats = RunningStats()..addAll(xs);
  return sample ? stats.variance : stats.populationVariance;
}

double standardDeviation(Iterable<num> xs, {bool sample = true}) =>
    math.sqrt(variance(xs, sample: sample));

/// p-th percentile (0–100) with linear interpolation between closest ranks
/// (the same method as NumPy's default and Excel's PERCENTILE.INC).
double percentile(Iterable<num> xs, num p) {
  if (p < 0 || p > 100) throw ArgumentError.value(p, 'p', 'must be 0..100');
  final sorted = _toList(xs)..sort();
  final rank = p / 100 * (sorted.length - 1);
  final lower = rank.floor();
  final upper = rank.ceil();
  return sorted[lower] + (sorted[upper] - sorted[lower]) * (rank - lower);
}

double median(Iterable<num> xs) => percentile(xs, 50);

/// Streaming mean / variance / min / max in O(1) memory using Welford's
/// algorithm, which stays accurate where Σx² − n·mean² cancels badly.
class RunningStats {
  int count = 0;
  double mean = 0;
  double min = double.infinity;
  double max = double.negativeInfinity;
  double _m2 = 0;

  void add(num value) {
    final x = value.toDouble();
    count++;
    final delta = x - mean;
    mean += delta / count;
    _m2 += delta * (x - mean);
    min = math.min(min, x);
    max = math.max(max, x);
  }

  void addAll(Iterable<num> values) => values.forEach(add);

  /// Sample variance (n − 1).
  double get variance => count > 1 ? _m2 / (count - 1) : 0;

  double get populationVariance => count > 0 ? _m2 / count : 0;

  double get standardDeviation => math.sqrt(variance);
}

/// z = (x − mean) / sd: how many standard deviations from normal.
double zScore(num x, num mean, num sd) => (x - mean) / sd;

/// Pearson correlation coefficient r in [-1, 1].
double pearsonCorrelation(List<num> xs, List<num> ys) {
  if (xs.length != ys.length || xs.length < 2) {
    throw ArgumentError('Need two equal-length lists with >= 2 values');
  }
  final mx = mean(xs), my = mean(ys);
  var sxy = 0.0, sxx = 0.0, syy = 0.0;
  for (var i = 0; i < xs.length; i++) {
    final dx = xs[i] - mx, dy = ys[i] - my;
    sxy += dx * dy;
    sxx += dx * dx;
    syy += dy * dy;
  }
  return sxy / math.sqrt(sxx * syy);
}

/// Least-squares line y = intercept + slope·x, with R² (fraction of the
/// variance explained).
({double slope, double intercept, double r2}) linearRegression(
  List<num> xs,
  List<num> ys,
) {
  if (xs.length != ys.length || xs.length < 2) {
    throw ArgumentError('Need two equal-length lists with >= 2 values');
  }
  final mx = mean(xs), my = mean(ys);
  var sxy = 0.0, sxx = 0.0;
  for (var i = 0; i < xs.length; i++) {
    sxy += (xs[i] - mx) * (ys[i] - my);
    sxx += (xs[i] - mx) * (xs[i] - mx);
  }
  final slope = sxy / sxx;
  final r = pearsonCorrelation(xs, ys);
  return (slope: slope, intercept: my - slope * mx, r2: r * r);
}

/// Empirical complexity exponent k in time ≈ c·n^k, from a log–log fit of
/// benchmark timings.
double complexityExponent(List<num> sizes, List<num> times) => linearRegression(
  [for (final n in sizes) math.log(n)],
  [for (final t in times) math.log(t)],
).slope;

// ---------------------------------------------------------------------------
// Probability distributions
// ---------------------------------------------------------------------------

double _logFactorial(int n) {
  var s = 0.0;
  for (var i = 2; i <= n; i++) {
    s += math.log(i);
  }
  return s;
}

/// P(K = k) for K ~ Poisson(λ): events in an interval at average rate λ.
double poissonProbability(int k, num lambda) {
  if (lambda <= 0) throw ArgumentError.value(lambda, 'lambda', 'must be > 0');
  if (k < 0) return 0;
  return math.exp(k * math.log(lambda) - lambda - _logFactorial(k));
}

/// P(K <= k) for K ~ Poisson(λ).
double poissonCdf(int k, num lambda) {
  var sum = 0.0;
  for (var i = 0; i <= k; i++) {
    sum += poissonProbability(i, lambda);
  }
  return math.min(sum, 1.0);
}

/// P(T <= t) for exponentially distributed waiting time with [rate].
double exponentialCdf(num t, num rate) => t < 0 ? 0 : 1 - math.exp(-rate * t);

/// Normal (Gaussian) probability density.
double normalPdf(num x, {num mean = 0, num sd = 1}) {
  final z = (x - mean) / sd;
  return math.exp(-z * z / 2) / (sd * math.sqrt(2 * math.pi));
}

/// Normal cumulative probability P(X <= x). Accurate to about 1e-7.
double normalCdf(num x, {num mean = 0, num sd = 1}) =>
    0.5 * (1 + erf((x - mean) / (sd * math.sqrt2)));

/// Error function, Abramowitz & Stegun formula 7.1.26 (|error| < 1.5e-7).
double erf(num x) {
  final sign = x < 0 ? -1.0 : 1.0;
  final ax = x.abs();
  final t = 1 / (1 + 0.3275911 * ax);
  final poly =
      t *
      (0.254829592 +
          t *
              (-0.284496736 +
                  t * (1.421413741 + t * (-1.453152027 + t * 1.061405429))));
  return sign * (1 - poly * math.exp(-ax * ax));
}

/// Bayes' theorem for a binary test / alert:
/// P(real | alert) = P(alert | real)·P(real) / P(alert).
double bayesPosterior({
  required double prior,
  required double truePositiveRate,
  required double falsePositiveRate,
}) {
  final pAlert = truePositiveRate * prior + falsePositiveRate * (1 - prior);
  return truePositiveRate * prior / pAlert;
}

/// Shannon entropy in bits of a probability distribution.
double entropyBits(List<num> probabilities) {
  var h = 0.0;
  for (final p in probabilities) {
    if (p > 0) h -= p * math.log(p) / math.ln2;
  }
  return h;
}

// ---------------------------------------------------------------------------
// Queueing
// ---------------------------------------------------------------------------

/// Steady-state metrics of an M/M/1 queue (Poisson arrivals, exponential
/// service times, one server). Rates are per unit time.
///
/// Throws if arrivalRate >= serviceRate: the queue grows without bound.
({
  double utilization,
  double avgInSystem,
  double avgInQueue,
  double avgTimeInSystem,
  double avgWaitInQueue,
})
mm1Queue({required double arrivalRate, required double serviceRate}) {
  if (arrivalRate >= serviceRate) {
    throw ArgumentError('Unstable: arrivalRate must be < serviceRate');
  }
  final rho = arrivalRate / serviceRate;
  final l = rho / (1 - rho);
  final w = 1 / (serviceRate - arrivalRate);
  return (
    utilization: rho,
    avgInSystem: l,
    avgInQueue: rho * l,
    avgTimeInSystem: w,
    avgWaitInQueue: rho * w,
  );
}

/// Little's law L = λ·W: average number in the system equals arrival rate
/// times average time spent in the system. Holds for any stable system.
double littlesLaw({
  required double arrivalRate,
  required double timeInSystem,
}) => arrivalRate * timeInSystem;
