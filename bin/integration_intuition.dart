// Integration for programmers — an intuition-first walkthrough.
//
// Run with: dart run bin/integration_intuition.dart
// Longer write-up: doc/integration.md
//
// THE ONE-LINE VERSION
// Integration is a running total. If you know a RATE (requests per second,
// bytes per second, dollars per hour), the integral gives you the TOTAL:
//
//     total = Σ rate(t) · dt      as the time step dt shrinks towards 0
//
// You have written this loop many times (`total += rate * dt`). Calculus
// names it, tells you how to make it exact, and gives shortcuts.
//
// SECTIONS
//   1. The running-total loop, and why a smaller dt gets closer to the truth.
//   2. Smarter shapes (trapezoids, parabolas, Gauss points): same budget,
//      far less error.
//   3. Prefix sums ARE the fundamental theorem of calculus.
//   4. Antiderivatives: "undo differentiation", and why some have no formula.
//   5. Averages over time: why a plain mean of samples can lie.
//   6. Probability is area: SLOs and expected values are integrals.
//   7. Infinite horizons: some never-ending totals are finite, some aren't.
//   8. Monte Carlo: integrating by throwing random darts.
//   9. Adaptive integration: divide and conquer to catch a spike.
import 'dart:math' as math;

import 'package:dart_eng_math/dart_eng_math.dart';

void section(String title) => print('\n=== $title ===');

String fixed(num x, [int digits = 4]) => x.toStringAsFixed(digits);

String sci(num x) => x.abs().toStringAsExponential(1);

/// Request rate (req/s) during a traffic wave: r(t) = 100 + 50·sin(πt/30).
double rate(double t) => 100 + 50 * math.sin(math.pi * t / 30);

void main() {
  // The exact answer, so every approximation below can be scored.
  final rateExpr = Expr.parse('100 + 50*sin(pi*t/30)');
  final exact = rateExpr.definiteIntegral('t', 0, 45);

  // ---------------------------------------------------------------------
  // 1. INTEGRATION IS THE RUNNING-TOTAL LOOP
  //
  // How many requests arrived in the first 45 s, if the rate keeps
  // changing? Chop time into steps of dt, assume the rate is constant in
  // each step, and add up rate × dt:
  //
  //     var total = 0.0;
  //     for (var t = 0.0; t < 45; t += dt) total += rate(t) * dt;
  //
  // That is a Riemann sum. Each step is a thin rectangle under the rate
  // curve, so the total is the AREA under the curve. The error comes from
  // pretending the rate is flat within a step; shrink dt and the
  // rectangles hug the curve. The integral ∫ rate dt is simply what this
  // loop tends to as dt → 0.
  // ---------------------------------------------------------------------
  section('1. The running-total loop (a Riemann sum)');
  print('Exact total requests in 45 s: ${fixed(exact, 2)}');
  for (final dt in [5.0, 1.0, 0.1, 0.01]) {
    final steps = (45 / dt).round();
    final total = riemannSum(rate, 0, 45, steps, rule: RiemannRule.left);
    print(
      'dt = ${dt.toString().padRight(5)} ($steps steps): '
      '${fixed(total, 2).padRight(9)} error ${sci(total - exact)}',
    );
  }
  print('10× smaller dt → about 10× smaller error (but 10× more work).');

  // ---------------------------------------------------------------------
  // 2. SMARTER SHAPES: SAME WORK, FAR LESS ERROR
  //
  // Flat rectangles are a crude fit. Better shapes use the same number of
  // rate() calls but follow the curve more closely:
  //
  //   left rectangle  flat at the start of each step         error ~ dt
  //   midpoint        flat at the middle (errors cancel)     error ~ dt²
  //   trapezoid       straight line between the ends         error ~ dt²
  //   Simpson         a parabola through three points        error ~ dt⁴
  //   Gauss–Legendre  cleverly placed points and weights     exact for
  //                                                          polynomials up
  //                                                          to degree 9 with
  //                                                          5 points
  //
  // With a budget of 10 function calls, the difference is many orders of
  // magnitude: choosing the right algorithm beats throwing compute at it.
  // ---------------------------------------------------------------------
  section('2. Smarter shapes, same budget of ~10 evaluations');
  final results = {
    'left rectangles': riemannSum(rate, 0, 45, 10, rule: RiemannRule.left),
    'midpoint': riemannSum(rate, 0, 45, 10),
    'trapezoid': trapezoidal(rate, 0, 45, n: 9),
    'Simpson': simpson(rate, 0, 45, n: 8),
    'Gauss–Legendre': gaussLegendre(rate, 0, 45, panels: 2),
  };
  results.forEach((name, value) {
    print(
      '${name.padRight(16)} ${fixed(value, 6).padRight(13)} '
      'error ${sci(value - exact)}',
    );
  });

  // ---------------------------------------------------------------------
  // 3. PREFIX SUMS ARE THE FUNDAMENTAL THEOREM OF CALCULUS
  //
  // Classic interview trick: to answer "sum of elements i..j" many times,
  // precompute prefix sums P[k] = a[0] + … + a[k−1]; then
  //
  //     sum(i..j) = P[j] − P[i]        O(1) per query
  //
  // Calculus says the same thing for continuous rates. Find F, a "running
  // total function" whose rate of change is the rate (F' = rate), and then
  //
  //     ∫ₐᵇ rate dt = F(b) − F(a)
  //
  // F is the antiderivative, the continuous prefix sum. And going the other
  // way, taking differences of the prefix array gives the original array
  // back, just as differentiating F gives the rate back. Differences and
  // prefix sums are the discrete derivative and integral.
  // ---------------------------------------------------------------------
  section('3. Prefix sums = the fundamental theorem');
  final perSecond = [for (var s = 0; s < 45; s++) rate(s + 0.5)];
  final prefix = [0.0];
  for (final r in perSecond) {
    prefix.add(prefix.last + r);
  }
  print(
    'Discrete:   requests in [10 s, 30 s) = prefix[30] − prefix[10] = '
    '${fixed(prefix[30] - prefix[10], 2)}',
  );
  final antiderivative = rateExpr.antiderivative('t');
  final viaF =
      antiderivative.evaluate({'t': 30}) - antiderivative.evaluate({'t': 10});
  print('Continuous: F(t) = $antiderivative   (π/30 ≈ 0.10472)');
  print('            F(30) − F(10) = ${fixed(viaF, 2)}');
  print(
    'The two differ slightly because the array holds one sample per '
    'second, a step approximation of the smooth rate.',
  );
  print(
    'Differences of prefix sums give back the rates: '
    '${fixed(prefix[11] - prefix[10], 2)} = rate(10.5) = '
    '${fixed(rate(10.5), 2)}',
  );

  // ---------------------------------------------------------------------
  // 4. ANTIDERIVATIVES: UNDOING DIFFERENTIATION
  //
  // Finding F means running differentiation backwards: "which function has
  // this as its rate of change?" Like decompiling, it is much harder than
  // the forward direction. Differentiation always succeeds by mechanical
  // rules; integration needs pattern-matching techniques (substitution, by
  // parts, …), and for some perfectly ordinary functions no formula exists
  // at all. e^(−x²), the bell curve, is the famous one. Then you fall back
  // to the numerical methods from section 2.
  //
  // Whatever technique produced it, an answer is easy to CHECK:
  // differentiate it and compare with the integrand. The library does that
  // check on every result.
  // ---------------------------------------------------------------------
  section('4. Antiderivatives (and the ones that do not exist)');
  for (final s in ['3x^2', 'x*exp(x^2)', 'x*sin(x)', '1/x']) {
    final f = Expr.parse(s);
    final integral = f.antiderivative('x');
    final check = integral.derivative('x');
    final matches = [0.7, 1.3, 2.9].every(
      (x) => (check.evaluate({'x': x}) - f.evaluate({'x': x})).abs() < 1e-9,
    );
    print(
      '∫ ${s.padRight(10)} dx = ${integral.toString().padRight(18)} '
      'differentiates back to the integrand: ${matches ? '✓' : '✗'}',
    );
  }
  try {
    Expr.parse('exp(-x^2)').antiderivative('x');
  } on UnsupportedError {
    print(
      '∫ exp(-x^2) dx: no formula exists → numerically, over 0..1 = '
      '${fixed(adaptiveSimpson((x) => math.exp(-x * x), 0, 1), 10)}',
    );
  }

  // ---------------------------------------------------------------------
  // 5. AVERAGES OVER TIME: WHY THE PLAIN MEAN OF SAMPLES CAN LIE
  //
  // The average of a quantity over a time window is
  //
  //     average = (1 / window) · ∫ value dt         (area ÷ width)
  //
  // A plain mean of the samples only equals this if the samples are evenly
  // spaced. Monitoring data often isn't: agents sample faster during an
  // incident, events arrive in bursts. Below, CPU sits at 20% for a minute
  // except a 5-second spike that happened to be sampled four times. The
  // sample mean says 57.5%; the time-weighted (integral) average says 25%.
  // ---------------------------------------------------------------------
  section('5. Time-weighted average vs plain mean');
  const samples = [
    (0.0, 20.0),
    (30.0, 20.0),
    (31.0, 95.0),
    (32.0, 95.0),
    (33.0, 95.0),
    (34.0, 95.0),
    (35.0, 20.0),
    (60.0, 20.0),
  ];
  final plainMean =
      samples.map((s) => s.$2).reduce((a, b) => a + b) / samples.length;
  var area = 0.0;
  for (var i = 1; i < samples.length; i++) {
    final (t0, v0) = samples[i - 1];
    final (t1, v1) = samples[i];
    area += (v0 + v1) / 2 * (t1 - t0); // trapezoid with uneven widths
  }
  final window = samples.last.$1 - samples.first.$1;
  print('Plain mean of samples:  ${fixed(plainMean, 1)}% CPU');
  print(
    'Time-weighted average:  ${fixed(area / window, 1)}% CPU '
    '(∫ cpu dt / ${window.toInt()} s)',
  );

  // ---------------------------------------------------------------------
  // 6. PROBABILITY IS AREA
  //
  // A probability density p(x) says how likely values are near x; the
  // chance of landing in a range is the AREA under p over that range, and
  // the total area is 1. So:
  //
  //   P(latency < 180 ms)  = ∫ p(x) dx from −∞ to 180      (an SLO check)
  //   expected value E[X]  = ∫ x · p(x) dx                 (a weighted average)
  //
  // Statistics functions like normalCdf are these integrals, precomputed.
  // ---------------------------------------------------------------------
  section('6. Probability is area');
  double latencyPdf(double x) => normalPdf(x, mean: 120, sd: 30);
  final bySum = improperIntegral(latencyPdf, double.negativeInfinity, 180);
  print('Latency ~ Normal(120 ms, 30 ms). P(latency < 180 ms):');
  print('  integrating the density: ${fixed(bySum, 6)}');
  print(
    '  normalCdf:               ${fixed(normalCdf(180, mean: 120, sd: 30), 6)}',
  );
  const failureRate = 1 / 200; // failures per hour
  final mtbf = improperIntegral(
    (t) => t * failureRate * math.exp(-failureRate * t),
    0,
    double.infinity,
  );
  print(
    'Mean time between failures, ∫ t·p(t) dt = ${fixed(mtbf, 2)} h '
    '(= 1/rate = 200 h)',
  );

  // ---------------------------------------------------------------------
  // 7. INFINITE HORIZONS
  //
  // Can a total over forever be finite? If the rate dies off fast enough,
  // yes. Retry traffic after an outage decaying as 1000·e^(−t/60) adds up
  // to exactly 60 000 requests, ever. But a rate falling like 1/t never
  // stops adding up: its total grows like ln(t), slowly but without limit.
  // Whether the tail shrinks fast enough decides if "eventually" is
  // bounded, the same question as whether a queue or a log file stays
  // finite.
  // ---------------------------------------------------------------------
  section('7. Infinite horizons: finite or not?');
  final retries = improperIntegral(
    (t) => 1000 * math.exp(-t / 60),
    0,
    double.infinity,
  );
  print('∫₀^∞ 1000·e^(−t/60) dt = ${fixed(retries, 1)} requests in total');
  final harmonic = Expr.parse('1/t');
  for (final end in [1e2, 1e4, 1e8]) {
    print(
      '∫₁^${end.toStringAsExponential(0)} 1/t dt = '
      '${fixed(harmonic.definiteIntegral('t', 1, end), 2)}',
    );
  }
  print('…keeps growing (like ln t): no finite total.');

  // ---------------------------------------------------------------------
  // 8. MONTE CARLO: INTEGRATING BY THROWING DARTS
  //
  // Throw random points into a 1×1 square; the fraction landing inside the
  // quarter circle x² + y² ≤ 1 estimates its area, π/4. In general:
  //
  //     ∫ f ≈ (volume of region) × (average of f at random points)
  //
  // The error shrinks like 1/√N: 100× more samples for 10× more accuracy.
  // That is slow, but unlike grid methods it does not get worse with more
  // dimensions, which is why ray tracers, risk models and Bayesian
  // inference rely on it. Seeding the random generator makes it
  // reproducible, which tests need.
  // ---------------------------------------------------------------------
  section('8. Monte Carlo: estimate π with random darts');
  for (final n in [100, 10000, 1000000]) {
    final quarter = monteCarloIntegrate(
      (p) => p[0] * p[0] + p[1] * p[1] <= 1 ? 1 : 0,
      [(0, 1), (0, 1)],
      samples: n,
      random: math.Random(42),
    );
    // Standard error of a hit-or-miss estimate: 4·√(p(1 − p)/N), p = π/4.
    const p = math.pi / 4;
    final typical = 4 * math.sqrt(p * (1 - p) / n);
    print(
      '${n.toString().padLeft(7)} darts: π ≈ ${fixed(4 * quarter, 5)}  '
      'error ${sci(4 * quarter - math.pi)}  (typical ±${sci(typical)})',
    );
  }
  print(
    'Any single run is luck; the typical error shrinks 10× per 100× darts.',
  );

  // ---------------------------------------------------------------------
  // 9. ADAPTIVE INTEGRATION: DIVIDE AND CONQUER
  //
  // A latency curve that is flat except for a 0.1-second spike. Evenly
  // spaced points can step right over the spike and miss it. Adaptive
  // Simpson compares an estimate on an interval with the estimates on its
  // two halves; if they disagree, it recurses into each half. Effort piles
  // up exactly where the function is hard, like a quadtree refining only
  // busy regions.
  // ---------------------------------------------------------------------
  section('9. Adaptive integration finds the spike');
  var calls = 0;
  double spiky(double t) {
    calls++;
    final z = (t - 7.3) / 0.05;
    return 1 + 100 * math.exp(-z * z);
  }

  final spikeExact = 10 + 100 * 0.05 * math.sqrt(math.pi);
  calls = 0;
  final even = simpson(spiky, 0, 10, n: 20);
  final evenCalls = calls;
  calls = 0;
  final adaptive = adaptiveSimpson(spiky, 0, 10, tolerance: 1e-8);
  print('Exact area:                      ${fixed(spikeExact, 6)}');
  print(
    'Simpson, $evenCalls evenly spaced calls: ${fixed(even, 6)} '
    '(missed the spike)',
  );
  print('Adaptive Simpson, $calls calls:     ${fixed(adaptive, 6)}');
}
