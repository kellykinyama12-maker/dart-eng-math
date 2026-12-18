// Statistical inference for programmers: from "what does this data say?"
// to "is this difference real or just noise?".
//
// Run with: dart run bin/inference_intuition.dart
// Longer write-up: doc/statistical-inference.md
//
// THE ONE-LINE VERSION
// Every inference question is "how surprising is what I saw, if nothing
// interesting were going on?". Simulate (or calculate) the boring world many
// times, see where your real result lands, and report how often the boring
// world does something at least as extreme. That fraction is the p-value.
//
// SECTIONS
//   1. Correlation r: one number for "do these move together?".
//   2. The pitfall: same r, very different data (plot first!).
//   3. Least squares: the line with the smallest squared vertical misses.
//   4. The sampling distribution of the mean and the σ/√n rule.
//   5. Confidence intervals: the net we throw, and what 95% means.
//   6. p-values: an A/B test on conversion, by formula and by simulation.
//   7. Student's t: why small samples need wider margins.
//   8. Welch's t-test: did the deploy make latency worse?
//   9. Errors, power and p-hacking: flaky CI alerting.
//  10. Chi-square: error codes by region, and a loaded die.
//  11. Permutation test: shuffle the labels.
//  12. Exercise answers.
import 'dart:math' as math;

import 'package:dart_eng_math/dart_eng_math.dart';

void section(String title) => print('\n=== $title ===');

String fixed(num x, [int digits = 4]) => x.toStringAsFixed(digits);

/// A normally distributed random number (Box–Muller transform).
double gaussian(math.Random rng, double mu, double sigma) {
  final u1 = 1 - rng.nextDouble(), u2 = rng.nextDouble();
  return mu + sigma * math.sqrt(-2 * math.log(u1)) * math.cos(2 * math.pi * u2);
}

double sumOf(Iterable<num> xs) => xs.fold(0.0, (s, x) => s + x);

void main() {
  // ---------------------------------------------------------------------
  // 1. CORRELATION r
  //
  //   r = Σ(x − x̄)(y − ȳ) / √(Σ(x − x̄)² · Σ(y − ȳ)²)
  // Each point votes: + if x and y are on the same side of their means,
  // − if on opposite sides. The bottom line rescales so r is in [−1, 1]
  // and doesn't care about units. Then a confounder: CPU and error count
  // both rise with traffic (two weeks of hourly data), so they correlate without causing each other.
  // Remove the traffic effect (look at residuals) and the link vanishes.
  // ---------------------------------------------------------------------
  section('1. Correlation r');
  final kb = [12, 25, 31, 40, 48, 55, 63, 72, 80, 95];
  final ms = [48, 61, 60, 75, 79, 90, 94, 108, 110, 131];
  print('payload KB  = $kb');
  print('response ms = $ms');
  print('r(KB, ms)              = ${fixed(pearsonCorrelation(kb, ms))}');
  print(
    'r(KB, seconds)         = '
    '${fixed(pearsonCorrelation(kb, [for (final m in ms) m / 1000]))}'
    '   (units do not matter)',
  );
  print(
    'r(KB, −ms)             = '
    '${fixed(pearsonCorrelation(kb, [for (final m in ms) -m]))}'
    '   (flip one axis, flip the sign)',
  );

  final traffic = math.Random(11);
  final users = <double>[], cpu = <double>[], errors = <double>[];
  for (var hour = 0; hour < 336; hour++) {
    final u =
        2000 + 1500 * math.sin(hour * math.pi / 12) + gaussian(traffic, 0, 200);
    users.add(u);
    cpu.add(10 + u / 100 + gaussian(traffic, 0, 3));
    errors.add(u / 250 + gaussian(traffic, 0, 1.5));
  }
  List<double> residuals(List<double> x, List<double> y) {
    final fit = linearRegression(x, y);
    return [
      for (var i = 0; i < x.length; i++)
        y[i] - (fit.intercept + fit.slope * x[i]),
    ];
  }

  print(
    '336 hours: r(CPU %, errors) = ${fixed(pearsonCorrelation(cpu, errors))}'
    '   r(users, CPU %) = ${fixed(pearsonCorrelation(users, cpu))}'
    '   r(users, errors) = ${fixed(pearsonCorrelation(users, errors))}',
  );
  print(
    'after removing the traffic effect: r(CPU residual, error residual) = '
    '${fixed(pearsonCorrelation(residuals(users, cpu), residuals(users, errors)))}',
  );

  // ---------------------------------------------------------------------
  // 2. SAME r, DIFFERENT STORIES
  //
  // r only measures how well a STRAIGHT line fits. Four made-up datasets:
  //   A: a noisy straight line          (r is a fair summary)
  //   B: a perfect U-shaped curve        (strong link, r = 0)
  //   C: no link at all plus one outlier (r looks strong)
  //   D: a perfect line plus one typo    (r looks weak)
  // ---------------------------------------------------------------------
  section('2. Same r, different stories');
  final xs10 = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10];
  final datasets = <String, (List<num>, List<num>)>{
    'A noisy line   ': (
      xs10,
      [3.1, 3.9, 6.2, 5.8, 8.1, 7.0, 9.6, 8.4, 11.0, 10.2],
    ),
    'B U-shape      ': (xs10, [for (final x in xs10) (x - 5.5) * (x - 5.5)]),
    'C one outlier  ': (
      [1, 2, 3, 4, 5, 6, 7, 8, 9, 30],
      [5.0, 7.0, 6.0, 4.0, 6.5, 5.5, 4.5, 6.0, 5.0, 24.0],
    ),
    'D one typo     ': (xs10, [2, 4, 6, 8, 10, 12, 14, 16, 18, 1.8]),
  };
  for (final MapEntry(key: name, value: (x, y)) in datasets.entries) {
    final fit = linearRegression(x, y);
    print(
      '$name r = ${fixed(pearsonCorrelation(x, y), 3).padLeft(6)}   '
      'fitted slope = ${fixed(fit.slope, 3).padLeft(6)}',
    );
  }

  // ---------------------------------------------------------------------
  // 3. LEAST SQUARES
  //
  // A line ŷ = a + b·x misses each point by a vertical distance y − ŷ.
  // Least squares picks the a and b that make Σ(y − ŷ)² as small as
  // possible. At the bottom of that bowl, nudging either knob only makes it
  // worse, and solving "nudging doesn't help" gives
  //   b = Σ(x − x̄)(y − ȳ) / Σ(x − x̄)²,   a = ȳ − b·x̄.
  // R² = 1 − (squared misses of the line) / (squared misses of a flat line
  // at ȳ): the fraction of the wobble in y the line explains.
  // Squaring has a cost: one huge value drags the answer. The single number
  // minimising squared misses is the mean; for absolute misses it's the
  // median.
  // ---------------------------------------------------------------------
  section('3. Least squares: minimise the squared vertical misses');
  final fit = linearRegression(kb, ms);
  double sse(double a, double b) {
    var total = 0.0;
    for (var i = 0; i < kb.length; i++) {
      final miss = ms[i] - (a + b * kb[i]);
      total += miss * miss;
    }
    return total;
  }

  print(
    'best line: ms ≈ ${fixed(fit.intercept, 2)} + ${fixed(fit.slope, 4)}·KB',
  );
  for (final (da, db, label) in [
    (0.0, 0.0, 'best line          '),
    (0.0, 0.1, 'slope + 0.1        '),
    (0.0, -0.1, 'slope − 0.1        '),
    (5.0, 0.0, 'intercept + 5      '),
    (-5.0, 0.0, 'intercept − 5      '),
  ]) {
    print(
      '$label sum of squared misses = '
      '${fixed(sse(fit.intercept + da, fit.slope + db), 1)}',
    );
  }
  final my = mean(ms);
  final sst = sumOf([for (final y in ms) (y - my) * (y - my)]);
  print(
    'flat line at ȳ = ${fixed(my, 1)}: squared misses = ${fixed(sst, 1)}   '
    'R² = 1 − ${fixed(sse(fit.intercept, fit.slope), 1)}/${fixed(sst, 1)} = '
    '${fixed(1 - sse(fit.intercept, fit.slope) / sst)}   '
    'r² = ${fixed(fit.r2)}',
  );
  final spiky = [20, 22, 23, 25, 160];
  double bestBy(double Function(double) cost) {
    var best = 0.0, bestCost = double.infinity;
    for (var c = 0.0; c <= 200; c += 0.5) {
      final v = cost(c);
      if (v < bestCost) {
        bestCost = v;
        best = c;
      }
    }
    return best;
  }

  print(
    'latencies $spiky: best c for Σ(x − c)² = '
    '${bestBy((c) => sumOf([for (final x in spiky) (x - c) * (x - c)]))}'
    ' (mean ${mean(spiky)})   best c for Σ|x − c| = '
    '${bestBy((c) => sumOf([for (final x in spiky) (x - c).abs()]))}'
    ' (median ${median(spiky)})',
  );

  // ---------------------------------------------------------------------
  // 4. THE SAMPLING DISTRIBUTION OF THE MEAN
  //
  // Population: latencies = 20 ms + an exponential wait with mean 30 ms,
  // so μ = 50 ms and σ = 30 ms (and very lopsided). Take 5000 samples of
  // size n, average each one, and look at the spread of those averages.
  // It matches σ/√n: variances of independent values add, so a sum of n
  // values has variance nσ²; dividing by n to get the mean leaves σ²/n.
  // ---------------------------------------------------------------------
  section('4. Sampling distribution of the mean: σ/√n');
  final pop = math.Random(4);
  double latency() => 20 - 30 * math.log(1 - pop.nextDouble());
  for (final n in [4, 16, 64]) {
    final means = [
      for (var s = 0; s < 5000; s++)
        mean([for (var i = 0; i < n; i++) latency()]),
    ];
    print(
      'n = ${n.toString().padLeft(2)}: mean of the 5000 means = '
      '${fixed(mean(means), 2)}   sd of the means = '
      '${fixed(standardDeviation(means), 2)}   σ/√n = '
      '${fixed(30 / math.sqrt(n), 2)}',
    );
  }

  // ---------------------------------------------------------------------
  // 5. CONFIDENCE INTERVALS: THE NET
  //
  // Population: Normal(μ = 200 ms, σ = 25 ms). We pretend not to know μ.
  // Each sample of n = 10 throws a net: x̄ ± t·s/√n. Over many samples,
  // about 95% of the nets catch the true μ. Any single net either caught it
  // or didn't; the 95% is a property of the net-throwing method.
  // Using the normal 1.96 instead of the t multiplier (2.262 for 9
  // degrees of freedom) makes the nets too small.
  // ---------------------------------------------------------------------
  section('5. Confidence intervals: how often does the net catch μ?');
  final ciRng = math.Random(5);
  const trueMu = 200.0;
  var caughtT = 0, caughtZ = 0;
  const trials = 10000;
  for (var k = 0; k < trials; k++) {
    final sample = [for (var i = 0; i < 10; i++) gaussian(ciRng, trueMu, 25)];
    final ci = meanConfidenceInterval(sample);
    if (ci.lower <= trueMu && trueMu <= ci.upper) caughtT++;
    final zMargin = 1.96 * standardDeviation(sample) / math.sqrt(10);
    if ((ci.mean - trueMu).abs() <= zMargin) caughtZ++;
    if (k < 5) {
      print(
        'sample ${k + 1}: x̄ = ${fixed(ci.mean, 1)}   95% CI = '
        '[${fixed(ci.lower, 1)}, ${fixed(ci.upper, 1)}]   '
        '${ci.lower <= trueMu && trueMu <= ci.upper ? 'caught μ' : 'missed μ'}',
      );
    }
  }
  print(
    'over $trials samples: t-based nets caught μ '
    '${fixed(100 * caughtT / trials, 1)}% of the time; '
    '1.96-based nets ${fixed(100 * caughtZ / trials, 1)}%',
  );

  // ---------------------------------------------------------------------
  // 6. p-VALUES: AN A/B TEST
  //
  // New checkout (A): 248 of 4000 visitors bought. Old checkout (B): 200 of
  // 4000. Null hypothesis H₀: "both have the same true rate; the gap is
  // luck". If H₀ were true, the best guess for that shared rate is the
  // pooled 448/8000 = 5.6%. Simulate that boring world many times and count
  // how often luck alone gives a gap at least as big as ours.
  // ---------------------------------------------------------------------
  section('6. p-value: A/B test on conversion');
  const sA = 248, nA = 4000, sB = 200, nB = 4000;
  final gap = sA / nA - sB / nB;
  final ab = twoProportionZTest(
    successesA: sA,
    trialsA: nA,
    successesB: sB,
    trialsB: nB,
  );
  print(
    'A: ${fixed(100 * sA / nA, 2)}%   B: ${fixed(100 * sB / nB, 2)}%   '
    'gap = ${fixed(100 * gap, 2)} percentage points',
  );
  print(
    'z = ${fixed(ab.statistic, 3)}   two-sided p (formula) = ${fixed(ab.pValue)}',
  );
  final abRng = math.Random(6);
  const pooledRate = (sA + sB) / (nA + nB);
  int buyers(int visitors) {
    var count = 0;
    for (var i = 0; i < visitors; i++) {
      if (abRng.nextDouble() < pooledRate) count++;
    }
    return count;
  }

  const worlds = 4000;
  var asExtreme = 0;
  for (var w = 0; w < worlds; w++) {
    final fakeGap = buyers(nA) / nA - buyers(nB) / nB;
    if (fakeGap.abs() >= gap.abs() - 1e-12) asExtreme++;
  }
  print(
    'simulated $worlds "nothing changed" worlds: $asExtreme had a gap '
    '≥ ${fixed(100 * gap, 2)} points either way → p ≈ '
    '${fixed(asExtreme / worlds)}',
  );

  // ---------------------------------------------------------------------
  // 7. STUDENT'S t
  //
  // t = (x̄ − μ₀) / (s/√n). It looks like a z-score, but s is itself a
  // noisy estimate from the same small sample. Sometimes s comes out too
  // small, which inflates t. Student's t distribution has fatter tails to
  // allow for that, so the 95% cut-off is bigger than 1.96 for small n.
  // Degrees of freedom df = n − 1.
  // Example: an endpoint with a mean-latency target of 120 ms.
  // ---------------------------------------------------------------------
  section("7. Student's t: wider margins for small samples");
  for (final df in [1, 2, 4, 9, 29, 99]) {
    print(
      'df = ${df.toString().padLeft(2)}: 95% two-sided cut-off t = '
      '${fixed(studentTQuantile(0.975, df), 3)}',
    );
  }
  print(
    'df =  ∞: 95% two-sided cut-off     = '
    '${fixed(studentTQuantile(0.975, double.infinity), 3)} (the normal 1.96)',
  );
  final endpoint = [128, 115, 131, 140, 122, 119, 135, 127, 133, 118, 126, 138];
  final one = oneSampleTTest(
    endpoint,
    120,
    alternative: TestAlternative.greater,
  );
  print(
    'endpoint ms = $endpoint\n'
    'x̄ = ${fixed(mean(endpoint), 2)}   s = ${fixed(standardDeviation(endpoint), 2)}'
    '   s/√n = ${fixed(standardDeviation(endpoint) / math.sqrt(endpoint.length), 3)}'
    '   t = ${fixed(one.statistic, 3)}   df = ${one.degreesOfFreedom.toInt()}'
    '   one-sided p (mean > 120) = ${fixed(one.pValue, 5)}',
  );

  // ---------------------------------------------------------------------
  // 8. WELCH'S TWO-SAMPLE t-TEST
  //
  // Did the deploy make latency worse? Compare two independent samples.
  //   t = (x̄_after − x̄_before) / √(s²_after/n_after + s²_before/n_before)
  // Welch doesn't assume the two spreads are equal; the price is a
  // fractional df from the Welch–Satterthwaite formula.
  // ---------------------------------------------------------------------
  section("8. Welch's t-test: did the deploy make latency worse?");
  final before = [212, 198, 205, 220, 201, 215, 208, 199, 210, 204, 217, 206];
  final after = [221, 209, 240, 215, 252, 212, 233, 204, 236, 211, 228, 219];
  print('before ms = $before');
  print('after ms  = $after');
  final welchWorse = welchTTest(
    after,
    before,
    alternative: TestAlternative.greater,
  );
  final welchAny = welchTTest(after, before);
  print(
    'x̄ before = ${fixed(mean(before), 2)} (s = ${fixed(standardDeviation(before), 2)})'
    '   x̄ after = ${fixed(mean(after), 2)} (s = ${fixed(standardDeviation(after), 2)})',
  );
  print(
    't = ${fixed(welchWorse.statistic, 3)}   Welch df = '
    '${fixed(welchWorse.degreesOfFreedom, 2)}   one-sided p (after worse) = '
    '${fixed(welchWorse.pValue, 5)}   two-sided p = ${fixed(welchAny.pValue, 5)}',
  );

  // ---------------------------------------------------------------------
  // 9. ERRORS, POWER AND p-HACKING
  //
  // Type I error: alarm, but nothing changed (false positive). Rate = α.
  // Type II error: something changed, no alarm (false negative). Rate = β.
  // Power = 1 − β: the chance of catching a real change.
  // A dashboard that runs 20 independent checks at α = 0.05 on a build
  // where nothing changed raises at least one false alarm with probability
  // 1 − 0.95²⁰. Bonferroni: test each at α/20 instead.
  // ---------------------------------------------------------------------
  section('9. Type I/II errors, power and multiple comparisons');
  final errRng = math.Random(9);
  List<double> group(int n, double mu) => [
    for (var i = 0; i < n; i++) gaussian(errRng, mu, 25),
  ];
  var falseAlarms = 0;
  const reps = 2000;
  for (var r = 0; r < reps; r++) {
    if (welchTTest(group(20, 200), group(20, 200)).pValue < 0.05) falseAlarms++;
  }
  print(
    'no real change, one check at α = 0.05: false alarm rate = '
    '${fixed(100 * falseAlarms / reps, 1)}%',
  );
  var dashboardsAlarmed = 0, dashboardsBonferroni = 0;
  const dashboards = 1000;
  for (var d = 0; d < dashboards; d++) {
    var minP = 1.0;
    for (var m = 0; m < 20; m++) {
      minP = math.min(minP, welchTTest(group(20, 200), group(20, 200)).pValue);
    }
    if (minP < 0.05) dashboardsAlarmed++;
    if (minP < 0.05 / 20) dashboardsBonferroni++;
  }
  print(
    '20 checks per build, nothing changed: builds with ≥ 1 alarm = '
    '${fixed(100 * dashboardsAlarmed / dashboards, 1)}%   '
    'formula 1 − 0.95^20 = ${fixed(100 * (1 - math.pow(0.95, 20)), 1)}%   '
    'with Bonferroni (α/20) = '
    '${fixed(100 * dashboardsBonferroni / dashboards, 1)}%',
  );
  for (final n in [10, 30, 100]) {
    var caught = 0;
    for (var r = 0; r < reps; r++) {
      if (welchTTest(group(n, 210), group(n, 200)).pValue < 0.05) caught++;
    }
    print(
      'real slowdown of 10 ms (σ = 25 ms), n = ${n.toString().padLeft(3)} '
      'per group: power = ${fixed(100 * caught / reps, 1)}%',
    );
  }

  // ---------------------------------------------------------------------
  // 10. CHI-SQUARE
  //
  //   χ² = Σ (O − E)² / E
  // O = observed count in a cell, E = expected count if H₀ holds. Squaring
  // makes every gap positive; dividing by E puts gaps on a fair scale (a
  // gap of 10 matters more when you expected 20 than when you expected
  // 2000). Table: expected cell = row total × column total / grand total.
  // ---------------------------------------------------------------------
  section('10. Chi-square: error codes by region, and dice');
  final regions = ['EU  ', 'US  ', 'APAC'];
  final table = [
    [120, 45, 30, 25],
    [150, 60, 35, 35],
    [60, 70, 25, 25],
  ];
  final rowTotals = [for (final row in table) sumOf(row)];
  final colTotals = [
    for (var j = 0; j < 4; j++) sumOf([for (final row in table) row[j]]),
  ];
  final grand = sumOf(rowTotals);
  print('region   500   502   503   504   (observed counts)');
  for (var i = 0; i < 3; i++) {
    print(
      '${regions[i]}  ${[for (final v in table[i]) v.toString().padLeft(5)].join(' ')}',
    );
  }
  print('expected if region and code were unrelated:');
  for (var i = 0; i < 3; i++) {
    print(
      '${regions[i]}  ${[for (var j = 0; j < 4; j++) fixed(rowTotals[i] * colTotals[j] / grand, 1).padLeft(5)].join(' ')}',
    );
  }
  final indep = chiSquareIndependence(table);
  print(
    'χ² = ${fixed(indep.statistic, 2)}   df = (3 − 1)(4 − 1) = '
    '${indep.degreesOfFreedom.toInt()}   p = ${fixed(indep.pValue, 6)}',
  );
  final dice = math.Random(10);
  final fairCounts = List.filled(6, 0), loadedCounts = List.filled(6, 0);
  for (var roll = 0; roll < 600; roll++) {
    fairCounts[dice.nextInt(6)]++;
    // Loaded: a six comes up 1/4 of the time instead of 1/6.
    loadedCounts[dice.nextDouble() < 0.25 ? 5 : dice.nextInt(5)]++;
  }
  final even = [1, 1, 1, 1, 1, 1];
  final fairTest = chiSquareGoodnessOfFit(fairCounts, even);
  final loadedTest = chiSquareGoodnessOfFit(loadedCounts, even);
  print(
    'fair die,   600 rolls: $fairCounts   χ² = '
    '${fixed(fairTest.statistic, 2)}   p = ${fixed(fairTest.pValue)}',
  );
  print(
    'loaded die, 600 rolls: $loadedCounts   χ² = '
    '${fixed(loadedTest.statistic, 2)}   p = ${fixed(loadedTest.pValue, 6)}',
  );
  print(
    '5% cut-offs: df = 1 → ${fixed(3.841, 3)} (p = '
    '${fixed(chiSquarePValue(3.841, 1))})   df = 5 → 11.070 (p = '
    '${fixed(chiSquarePValue(11.070, 5))})',
  );

  // ---------------------------------------------------------------------
  // 11. PERMUTATION TEST: SHUFFLE THE LABELS
  //
  // If the deploy changed nothing, the "before"/"after" labels are
  // arbitrary. So shuffle them: pool all 24 numbers, deal 12 to each pile at
  // random, and recompute the difference. Repeat 10,000 times. The p-value
  // is how often a random dealing beats the real one. No formulas, no
  // normality assumption, and it works for ANY statistic: median, p95,
  // ratio…
  // ---------------------------------------------------------------------
  section('11. Permutation test: shuffle the labels');
  final perm = permutationTest(
    after,
    before,
    iterations: 10000,
    random: math.Random(11),
  );
  print(
    'difference in means = ${fixed(perm.observedDifference, 2)} ms   '
    'permutation p (two-sided, ${perm.iterations} shuffles) = '
    '${fixed(perm.pValue)}   Welch two-sided p = ${fixed(welchAny.pValue)}',
  );
  final shuffleRng = math.Random(12);
  final pooled = [...after, ...before];
  final realMedianGap = median(after) - median(before);
  var medianExtreme = 0;
  for (var k = 0; k < 10000; k++) {
    pooled.shuffle(shuffleRng);
    final gapK = median(pooled.sublist(0, 12)) - median(pooled.sublist(12));
    if (gapK.abs() >= realMedianGap.abs()) medianExtreme++;
  }
  print(
    'difference in medians = ${fixed(realMedianGap, 2)} ms   '
    'permutation p = ${fixed((medianExtreme + 1) / 10001)}',
  );

  // ---------------------------------------------------------------------
  // 12. EXERCISE ANSWERS
  // ---------------------------------------------------------------------
  section('12. Exercise answers');
  final deploys = [1, 2, 3, 4, 5, 6], incidents = [3, 5, 4, 7, 8, 9];
  final ex1 = linearRegression(deploys, incidents);
  print(
    'Ex 1: slope = ${fixed(ex1.slope)}   intercept = ${fixed(ex1.intercept)}'
    '   r = ${fixed(pearsonCorrelation(deploys, incidents))}'
    '   R² = ${fixed(ex1.r2)}',
  );
  print(
    'Ex 2: SE = 40/√100 = ${fixed(40 / math.sqrt(100), 1)} ms   '
    'n for 1 ms = (40/1)² = ${math.pow(40 / 1, 2).toInt()}',
  );
  final builds = [7.2, 6.8, 7.9, 7.4, 6.5, 8.1, 7.0, 7.3];
  final ex3 = meanConfidenceInterval(builds);
  print(
    'Ex 3: x̄ = ${fixed(ex3.mean, 4)}   s = ${fixed(standardDeviation(builds))}'
    '   t(0.975, 7) = ${fixed(studentTQuantile(0.975, 7), 3)}'
    '   margin = ${fixed(ex3.marginOfError)}'
    '   95% CI = [${fixed(ex3.lower, 3)}, ${fixed(ex3.upper, 3)}]',
  );
  final ex4 = twoProportionZTest(
    successesA: 150,
    trialsA: 2000,
    successesB: 120,
    trialsB: 2000,
  );
  print(
    'Ex 4: z = ${fixed(ex4.statistic, 3)}   two-sided p = '
    '${fixed(ex4.pValue)}   significant at 0.05: ${ex4.isSignificant()}',
  );
  print(
    'Ex 5: P(≥ 1 false alarm) = 1 − 0.99^50 = '
    '${fixed(1 - math.pow(0.99, 50))}   Bonferroni threshold = 0.01/50 = '
    '${0.01 / 50}',
  );
  final ex6 = chiSquareGoodnessOfFit([25, 17, 15, 23, 24, 16], even);
  print(
    'Ex 6: χ² = ${fixed(ex6.statistic, 2)}   df = '
    '${ex6.degreesOfFreedom.toInt()}   p = ${fixed(ex6.pValue)}',
  );
  final ex7 = welchTTest([310, 295, 330, 305, 320], [280, 300, 270, 290, 285]);
  print(
    'Ex 7: t = ${fixed(ex7.statistic, 3)}   df = '
    '${fixed(ex7.degreesOfFreedom, 2)}   two-sided p = ${fixed(ex7.pValue)}',
  );
  print(
    'Ex 8: p = (37 + 1)/(9999 + 1) = ${(37 + 1) / (9999 + 1)}   '
    'smallest p with 999 shuffles = 1/1000 = ${1 / 1000}',
  );
}
