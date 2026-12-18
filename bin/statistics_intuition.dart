// Statistics symbols for programmers.
//
// Run with: dart run bin/statistics_intuition.dart
// Longer write-up: doc/statistics-from-scratch.md
//
// THE ONE-LINE VERSION
// Statistics is loops over a list of numbers. x̄ is the average of the list,
// σ is the typical distance from that average, P(A | B) is "filter the rows
// where B is true, then count the A's", and the bell curve is what you get
// when you add up lots of small random things.
//
// SECTIONS
//   1. The mean: x̄ (your sample) and μ (everything).
//   2. Variance: average squared distance from the mean.
//   3. Why n − 1: dividing by n underestimates (simulation).
//   4. Standard deviation σ: square root to get back to milliseconds.
//   5. Expected value E[X]: a probability-weighted average.
//   6. P(A), P(A and B), P(A | B): counting and filtering rows.
//   7. Bayes' theorem from counting: alert fatigue and flaky tests.
//   8. Independence: when P(A and B) = P(A)·P(B).
//   9. The normal curve formula, one piece at a time.
//  10. z-scores and the 68–95–99.7 rule (simulation).
//  11. Percentiles vs the mean for skewed latency.
//  12. The central limit theorem: averages of dice become a bell.
//  13. Exercise answers.
import 'dart:math' as math;

import 'package:dart_eng_math/dart_eng_math.dart';

void section(String title) => print('\n=== $title ===');

String fixed(num x, [int digits = 4]) => x.toStringAsFixed(digits);

/// A standard normal random number (mean 0, sd 1) via the Box–Muller method.
double gaussian(math.Random random) {
  final u1 = 1 - random.nextDouble(); // in (0, 1], so log(u1) is finite
  final u2 = random.nextDouble();
  return math.sqrt(-2 * math.log(u1)) * math.cos(2 * math.pi * u2);
}

int rollDie(math.Random random) => random.nextInt(6) + 1;

typedef CiRun = ({String os, bool failed});

/// Fraction of [rows] for which [test] is true: a probability by counting.
double fraction(List<CiRun> rows, bool Function(CiRun) test) =>
    rows.where(test).length / rows.length;

void main() {
  // ---------------------------------------------------------------------
  // 1. THE MEAN
  //
  // x̄ ("x bar") = sum of the values in YOUR list / how many there are.
  // The bar is just a mark meaning "averaged". n is the list's length and
  // Σ (capital sigma, Greek S for "sum") is a for loop with +=.
  // μ ("mu", Greek m for "mean") is the mean of EVERYTHING (all requests
  // ever, the population). You rarely know μ; x̄ is your estimate of it.
  // ---------------------------------------------------------------------
  section('1. The mean: x̄ = Σx / n');
  final latencies = [12.0, 15.0, 11.0, 14.0, 13.0, 16.0, 12.0, 11.0];
  var sum = 0.0;
  for (final x in latencies) {
    sum += x;
  }
  print('latencies (ms) = $latencies');
  print(
    'n = ${latencies.length}   Σx = $sum   x̄ = Σx / n = '
    '${sum / latencies.length}   mean(xs) = ${mean(latencies)}',
  );

  // ---------------------------------------------------------------------
  // 2. VARIANCE
  //
  // Deviation = x − x̄: how far each value is from the mean. Deviations
  // always sum to 0 (the positives and negatives cancel), so their plain
  // average is useless. Squaring makes every deviation positive and
  // punishes big misses more. Variance = average squared deviation.
  // ---------------------------------------------------------------------
  section('2. Variance: average of (x − x̄)²');
  final xBar = mean(latencies);
  final deviations = [for (final x in latencies) x - xBar];
  final squares = [for (final d in deviations) d * d];
  print('deviations x − x̄   = $deviations');
  print('sum of deviations  = ${deviations.reduce((a, b) => a + b)}');
  print('squared deviations = $squares');
  final sumSquares = squares.reduce((a, b) => a + b);
  print(
    'Σ(x − x̄)² = $sumSquares   / n = ${fixed(sumSquares / 8)}   '
    '/ (n − 1) = ${fixed(sumSquares / 7)}',
  );
  print(
    'variance(xs, sample: false) = ${fixed(variance(latencies, sample: false))}'
    '   variance(xs) = ${fixed(variance(latencies))}',
  );

  // ---------------------------------------------------------------------
  // 3. WHY n − 1 (BESSEL'S CORRECTION)
  //
  // A fair die has true mean μ = 3.5 and true variance σ² = 35/12 ≈ 2.9167.
  // Take many small samples (5 rolls), compute the variance of each by
  // dividing by n and by n − 1, and average the results. Dividing by n
  // comes out too small on average, by a factor (n − 1)/n.
  // Reason: x̄ sits in the middle of YOUR sample, so distances measured
  // from x̄ are smaller than distances from the true μ.
  // ---------------------------------------------------------------------
  section('3. Why n − 1: dividing by n underestimates');
  final random = math.Random(42);
  const trueVariance = 35 / 12;
  for (final n in [2, 5, 30]) {
    const trials = 100000;
    var byN = 0.0, byNMinus1 = 0.0;
    for (var t = 0; t < trials; t++) {
      final sample = [for (var i = 0; i < n; i++) rollDie(random)];
      byN += variance(sample, sample: false);
      byNMinus1 += variance(sample);
    }
    print(
      'n = ${n.toString().padLeft(2)}: avg of Σ/n = ${fixed(byN / trials)}'
      '   avg of Σ/(n−1) = ${fixed(byNMinus1 / trials)}'
      '   true σ² = ${fixed(trueVariance)}'
      '   (n−1)/n·σ² = ${fixed((n - 1) / n * trueVariance)}',
    );
  }
  final rolls = [for (var i = 0; i < 5; i++) rollDie(random)];
  double sumSq(num centre) =>
      rolls.fold(0.0, (s, x) => s + (x - centre) * (x - centre));
  print(
    'one sample $rolls: x̄ = ${mean(rolls)}   '
    'Σ(x − x̄)² = ${fixed(sumSq(mean(rolls)), 2)}   '
    'Σ(x − μ)² = ${fixed(sumSq(3.5), 2)}',
  );

  // ---------------------------------------------------------------------
  // 4. STANDARD DEVIATION
  //
  // Variance is in squared units (ms²), which nobody can picture. The
  // square root undoes the squaring: σ ("sigma", small Greek s for
  // "standard") or s is back in ms, a "typical distance from the mean".
  // ---------------------------------------------------------------------
  section('4. Standard deviation: σ = √variance');
  final s2 = variance(latencies);
  print(
    'variance s² = ${fixed(s2)} ms²   s = √s² = ${fixed(math.sqrt(s2))} ms'
    '   standardDeviation(xs) = ${fixed(standardDeviation(latencies))} ms',
  );
  final stream = RunningStats()..addAll(latencies);
  print(
    'RunningStats (one pass, O(1) memory): count = ${stream.count}  '
    'mean = ${stream.mean}  sd = ${fixed(stream.standardDeviation)}',
  );

  // ---------------------------------------------------------------------
  // 5. EXPECTED VALUE
  //
  // X is a "random variable": a number you'll only know after the roll.
  // E[X] = Σ value · probability = the long-run average. It is the μ of
  // the random process. Var(X) = E[(X − μ)²]: the same formula as section
  // 2, but weighted by probabilities instead of counts.
  // ---------------------------------------------------------------------
  section('5. Expected value: E[X] = Σ x·P(X = x)');
  var expected = 0.0, varX = 0.0;
  for (var face = 1; face <= 6; face++) {
    expected += face * (1 / 6);
  }
  for (var face = 1; face <= 6; face++) {
    varX += (face - expected) * (face - expected) * (1 / 6);
  }
  print(
    'fair die: E[X] = ${fixed(expected)}   '
    'Var(X) = E[(X − μ)²] = ${fixed(varX)}',
  );
  for (final count in [10, 1000, 100000]) {
    final rs = RunningStats();
    for (var i = 0; i < count; i++) {
      rs.add(rollDie(random));
    }
    print(
      'average of ${count.toString().padLeft(6)} rolls = ${fixed(rs.mean)}'
      '   variance = ${fixed(rs.variance)}',
    );
  }
  const loaded = {1: 0.1, 2: 0.1, 3: 0.1, 4: 0.1, 5: 0.1, 6: 0.5};
  final loadedMean = loaded.entries.fold(0.0, (s, e) => s + e.key * e.value);
  print('loaded die (six half the time): E[X] = ${fixed(loadedMean)}');
  var poissonMean = 0.0;
  for (var k = 0; k <= 50; k++) {
    poissonMean += k * poissonProbability(k, 4);
  }
  print(
    'errors per minute ~ Poisson(λ = 4): Σ k·P(K = k) = ${fixed(poissonMean)}',
  );

  // ---------------------------------------------------------------------
  // 6. PROBABILITY AS COUNTING ROWS
  //
  // P(A) = rows where A is true / all rows.
  // P(A and B) = rows where both are true / all rows.
  // P(A | B), "probability of A given B" = FILTER to the rows where B is
  // true, then count A among them. The | is a WHERE clause.
  // ---------------------------------------------------------------------
  section('6. P(A), P(A and B), P(A | B) by counting rows');
  final runs = <CiRun>[
    for (var i = 0; i < 120; i++) (os: 'linux', failed: i < 6),
    for (var i = 0; i < 80; i++) (os: 'windows', failed: i < 12),
  ];
  bool isWindows(CiRun r) => r.os == 'windows';
  bool isFailed(CiRun r) => r.failed;
  bool both(CiRun r) => isWindows(r) && isFailed(r);

  final windowsRuns = runs.where(isWindows).toList(); // the "| windows" filter
  final failedRuns = runs.where(isFailed).toList(); // the "| fail" filter
  final pFail = fraction(runs, isFailed);
  final pWindows = fraction(runs, isWindows);
  final pBoth = fraction(runs, both);
  print(
    '${runs.length} CI runs: ${windowsRuns.length} on windows, '
    '${failedRuns.length} failed, ${runs.where(both).length} both',
  );
  print('P(fail)               = ${fixed(pFail)}');
  print('P(windows)            = ${fixed(pWindows)}');
  print('P(windows and fail)   = ${fixed(pBoth)}');
  print(
    'P(fail | windows)     = ${fixed(fraction(windowsRuns, isFailed))}'
    '   (12 of the 80 windows rows)',
  );
  print(
    'P(windows | fail)     = ${fixed(fraction(failedRuns, isWindows))}'
    '   (12 of the 18 failed rows)',
  );
  print('P(windows and fail) / P(windows) = ${fixed(pBoth / pWindows)}');

  // ---------------------------------------------------------------------
  // 7. BAYES' THEOREM FROM COUNTING
  //
  // Imagine 100,000 minutes. A real incident happens in 0.1% of them. The
  // detector fires in 99% of incident minutes and, wrongly, in 1% of quiet
  // minutes. Count the alerts and ask what fraction are real.
  // P(real | alert) = P(alert | real)·P(real) / P(alert).
  // ---------------------------------------------------------------------
  section('7. Bayes from counting: how many alerts are real?');
  const minutes = 100000;
  const incidentMinutes = minutes * 0.001;
  const quietMinutes = minutes - incidentMinutes;
  const trueAlerts = incidentMinutes * 0.99;
  const falseAlerts = quietMinutes * 0.01;
  print(
    'incident minutes = ${incidentMinutes.round()}   '
    'quiet minutes = ${quietMinutes.round()}',
  );
  print(
    'true alerts = ${trueAlerts.round()}   false alerts = '
    '${falseAlerts.round()}   total alerts = '
    '${(trueAlerts + falseAlerts).round()}',
  );
  print(
    'P(real | alert) = ${trueAlerts.round()} / '
    '${(trueAlerts + falseAlerts).round()} = '
    '${fixed(trueAlerts / (trueAlerts + falseAlerts))}',
  );
  print(
    'bayesPosterior(prior: 0.001, tpr: 0.99, fpr: 0.01) = '
    '${fixed(bayesPosterior(prior: 0.001, truePositiveRate: 0.99, falsePositiveRate: 0.01))}',
  );
  print('flaky test: red build, what is the chance of a real bug?');
  for (final prior in [0.02, 0.2]) {
    for (final flaky in [0.05, 0.005]) {
      final posterior = bayesPosterior(
        prior: prior,
        truePositiveRate: 0.95,
        falsePositiveRate: flaky,
      );
      print(
        '  P(bug) = ${prior.toString().padRight(4)}  '
        'P(red | no bug) = ${flaky.toString().padRight(5)}  ->  '
        'P(bug | red) = ${fixed(posterior)}',
      );
    }
  }

  // ---------------------------------------------------------------------
  // 8. INDEPENDENCE
  //
  // A and B are independent if knowing B tells you nothing about A:
  // P(A | B) = P(A). Then P(A and B) = P(A)·P(B), and you may multiply.
  // Two separate dice are independent. OS and CI failures (section 6) are
  // not: windows runs fail more often.
  // ---------------------------------------------------------------------
  section('8. Independence: P(A and B) = P(A)·P(B)?');
  const pairs = 360000;
  var firstSix = 0, secondSix = 0, bothSix = 0;
  for (var i = 0; i < pairs; i++) {
    final a = rollDie(random) == 6, b = rollDie(random) == 6;
    if (a) firstSix++;
    if (b) secondSix++;
    if (a && b) bothSix++;
  }
  print(
    'two dice: P(6 and 6) = ${fixed(bothSix / pairs)}   '
    'P(6)·P(6) = ${fixed(firstSix / pairs * secondSix / pairs)}   '
    '1/36 = ${fixed(1 / 36)}',
  );
  print(
    'CI runs:  P(windows and fail) = ${fixed(pBoth)}   '
    'P(windows)·P(fail) = ${fixed(pWindows * pFail)}   '
    'P(fail | windows) = ${fixed(fraction(windowsRuns, isFailed))} '
    '≠ P(fail) = ${fixed(pFail)}',
  );

  // ---------------------------------------------------------------------
  // 9. THE NORMAL CURVE FORMULA, PIECE BY PIECE
  //
  //   f(x) = 1/(σ√(2π)) · e^(−(x − μ)² / (2σ²))
  // e^(−x²): biggest (1) at x = 0, shrinks very fast both ways -> a bell.
  // (x − μ): moves the peak from 0 to μ.
  // / σ:      stretches the bell to be σ wide.
  // 1/(σ√(2π)): rescales so the total area is exactly 1 (100%).
  // ---------------------------------------------------------------------
  section('9. Decoding 1/(σ√(2π)) · e^(−(x − μ)²/(2σ²))');
  for (final x in [0.0, 0.5, 1.0, 2.0, 3.0]) {
    print(
      'x = $x   x² = ${(x * x).toString().padRight(4)}   '
      'e^(−x²) = ${fixed(math.exp(-x * x))}   '
      'e^(−x²/2) = ${fixed(math.exp(-x * x / 2))}',
    );
  }
  double area(double Function(double) f) {
    const lo = -50.0, hi = 150.0, steps = 200000;
    const dx = (hi - lo) / steps;
    var total = 0.0;
    for (var i = 0; i < steps; i++) {
      total += f(lo + (i + 0.5) * dx) * dx;
    }
    return total;
  }

  print(
    'area under e^(−x²/2) = ${fixed(area((x) => math.exp(-x * x / 2)), 6)}'
    '   √(2π) = ${fixed(math.sqrt(2 * math.pi), 6)}',
  );
  const mu = 50.0, sigma = 4.0;
  double bell(double x) {
    final z = (x - mu) / sigma;
    return math.exp(-z * z / 2);
  }

  double myPdf(double x) => bell(x) / (sigma * math.sqrt(2 * math.pi));
  print(
    'μ = $mu, σ = $sigma: peak of the bell at x = ${bell(mu)} (x = μ)   '
    'area without the constant = ${fixed(area(bell), 6)}   '
    'σ√(2π) = ${fixed(sigma * math.sqrt(2 * math.pi), 6)}',
  );
  print('area of 1/(σ√(2π))·bell = ${fixed(area(myPdf), 6)}');
  print(
    'at x = 53: by hand = ${fixed(myPdf(53), 6)}   '
    'normalPdf(53, mean: 50, sd: 4) = '
    '${fixed(normalPdf(53, mean: mu, sd: sigma), 6)}',
  );

  // ---------------------------------------------------------------------
  // 10. z-SCORES AND 68–95–99.7
  //
  // z = (x − μ) / σ: "how many standard deviations from the mean". It
  // turns any normal curve into the standard one (μ = 0, σ = 1).
  // ---------------------------------------------------------------------
  section('10. z-scores and the 68–95–99.7 rule');
  print(
    'response of 62 ms when μ = 50, σ = 4: z = '
    '${zScore(62, mu, sigma)}  (3 standard deviations above)',
  );
  const draws = 200000;
  final normals = [
    for (var i = 0; i < draws; i++) mu + sigma * gaussian(random),
  ];
  print(
    'simulated $draws values: x̄ = ${fixed(mean(normals))}   '
    's = ${fixed(standardDeviation(normals))}',
  );
  for (final k in [1, 2, 3]) {
    final inside = normals.where((x) => zScore(x, mu, sigma).abs() < k).length;
    final theory = normalCdf(k) - normalCdf(-k);
    print(
      'within ±$kσ: simulated ${fixed(100 * inside / draws, 2)}%   '
      'normalCdf($k) − normalCdf(−$k) = ${fixed(100 * theory, 2)}%',
    );
  }

  // ---------------------------------------------------------------------
  // 11. PERCENTILES VS THE MEAN
  //
  // Latency is skewed: most requests are fast, a few are very slow. The
  // slow tail drags the mean up, so the mean describes almost no real
  // request. pXX = the value XX% of requests are faster than.
  // ---------------------------------------------------------------------
  section('11. Percentiles vs the mean for skewed latency');
  final latency = [
    for (var i = 0; i < 10000; i++) 20 * math.exp(0.8 * gaussian(random)),
  ];
  final avg = mean(latency);
  print(
    'mean = ${fixed(avg, 1)} ms   p50 (median) = '
    '${fixed(percentile(latency, 50), 1)} ms   '
    'p95 = ${fixed(percentile(latency, 95), 1)} ms   '
    'p99 = ${fixed(percentile(latency, 99), 1)} ms',
  );
  final belowMean = latency.where((x) => x < avg).length / latency.length;
  final sd = standardDeviation(latency);
  print(
    'requests faster than the mean: ${fixed(100 * belowMean, 1)}%   '
    'sd = ${fixed(sd, 1)} ms',
  );
  print(
    'mean − 2·sd = ${fixed(avg - 2 * sd, 1)} ms: a negative latency, so the '
    'bell-curve rules do not fit this data',
  );
  final pageLoads = 1 - math.pow(0.99, 100);
  print(
    'a page making 100 requests hits at least one slower than p99 with '
    'probability 1 − 0.99¹⁰⁰ = ${fixed(pageLoads)}',
  );

  // ---------------------------------------------------------------------
  // 12. THE CENTRAL LIMIT THEOREM
  //
  // One die is flat: every face equally likely. Average 2 dice and the
  // middle gets more likely (more ways to make 3.5 than 1). Average 30
  // and the result is a bell centred on μ = 3.5 with spread σ/√n.
  // This is why the normal curve turns up everywhere: many small effects
  // added together. Each bar is centred on the value shown.
  // ---------------------------------------------------------------------
  section('12. Central limit theorem: averages of n dice');
  final dieSd = math.sqrt(35 / 12);
  for (final n in [1, 2, 4, 30]) {
    const samples = 50000;
    final averages = [
      for (var s = 0; s < samples; s++)
        mean([for (var i = 0; i < n; i++) rollDie(random)]),
    ];
    // Averages of n dice are multiples of 1/n: for n ≤ 4 each bar is one exact value.
    final width = math.max(1 / n, 0.25);
    final centres = [for (var c = 1.0; c <= 6; c += width) c];
    final bins = List.filled(centres.length, 0);
    for (final a in averages) {
      bins[((a - 1) / width + 0.5).floor()]++;
    }
    print(
      '\nn = $n: mean of averages = ${fixed(mean(averages), 3)}   '
      'sd = ${fixed(standardDeviation(averages), 3)}   '
      'σ/√n = ${fixed(dieSd / math.sqrt(n), 3)}',
    );
    for (var b = 0; b < centres.length; b++) {
      final bar = '#' * (bins[b] / samples / width * 40).round();
      print('  ${fixed(centres[b], 2)} | $bar');
    }
  }

  // ---------------------------------------------------------------------
  // 13. EXERCISE ANSWERS
  // ---------------------------------------------------------------------
  section('13. Exercise answers');
  final buildTimes = [42, 38, 45, 40, 300];
  print(
    'Ex 1: build times $buildTimes s   mean = ${fixed(mean(buildTimes), 1)}'
    '   median = ${fixed(median(buildTimes), 1)}',
  );
  final payloads = [4, 8, 6, 5, 7];
  print(
    'Ex 2: payloads $payloads KB   x̄ = ${fixed(mean(payloads), 1)}   '
    's² = ${fixed(variance(payloads))}   s = ${fixed(standardDeviation(payloads))}'
    '   σ² (÷n) = ${fixed(variance(payloads, sample: false))}',
  );
  const pSuccess = 0.9;
  var attempts = 0.0;
  for (var k = 1; k <= 3; k++) {
    // k attempts happen when the first k − 1 fail and then we stop: either
    // attempt k succeeds, or k = 3 is the last one allowed.
    final pReachK = math.pow(1 - pSuccess, k - 1);
    final pStopAtK = k < 3 ? pReachK * pSuccess : pReachK;
    attempts += k * pStopAtK;
  }
  print('Ex 3: E[attempts] with up to 3 tries = ${fixed(attempts)}');
  final deploys = [
    for (var i = 0; i < 50; i++) (friday: true, rolledBack: i < 10),
    for (var i = 0; i < 150; i++) (friday: false, rolledBack: i < 15),
  ];
  double share(
    Iterable<({bool friday, bool rolledBack})> rows,
    bool Function(({bool friday, bool rolledBack})) test,
  ) => rows.where(test).length / rows.length;
  final fridays = deploys.where((d) => d.friday);
  final rollbacks = deploys.where((d) => d.rolledBack);
  print(
    'Ex 4: P(rollback) = ${fixed(share(deploys, (d) => d.rolledBack))}   '
    'P(rollback | friday) = ${fixed(share(fridays, (d) => d.rolledBack))}   '
    'P(friday | rollback) = ${fixed(share(rollbacks, (d) => d.friday))}',
  );
  print(
    '      P(friday and rollback) = '
    '${fixed(share(deploys, (d) => d.friday && d.rolledBack))}   '
    'P(friday)·P(rollback) = '
    '${fixed(share(deploys, (d) => d.friday) * share(deploys, (d) => d.rolledBack))}',
  );
  final fraud = bayesPosterior(
    prior: 0.005,
    truePositiveRate: 0.98,
    falsePositiveRate: 0.02,
  );
  print(
    'Ex 5: per 100000 payments: flagged fraud = ${(100000 * 0.005 * 0.98).round()}'
    '   flagged legit = ${(100000 * 0.995 * 0.02).round()}   '
    'P(fraud | flagged) = ${fixed(fraud)}',
  );
  final z6 = zScore(245, 200, 15);
  final tail = 1 - normalCdf(z6);
  print(
    'Ex 6: z = $z6   P(Z > 3) = ${fixed(tail, 5)}   '
    'expected false alarms in 10000 checks = ${fixed(10000 * tail, 1)}',
  );
  const runSd = 12.0;
  final runsNeeded = math.pow(runSd / 1.5, 2);
  print(
    'Ex 7: standard error with 16 runs = ${fixed(runSd / math.sqrt(16), 1)} ms'
    '   runs for 1.5 ms = (12 / 1.5)² = ${runsNeeded.round()}',
  );
}
