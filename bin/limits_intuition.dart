// Limits for programmers, from scratch.
//
// Run with: dart run bin/limits_intuition.dart
// Longer write-up: doc/limits.md
//
// THE ONE-LINE VERSION
// A limit is the value a loop's output settles towards as you keep shrinking
// the step. lim_{x→a} f(x) = L means: "feed f inputs ever closer to a (but
// never a itself) and the outputs home in on L". It's what you read off the
// last few lines of a converging loop, and it exists even when f(a) is NaN.
//
// SECTIONS
//   1. Watching a loop converge: x² as x → 3.
//   2. Holes: f(a) is 0/0 = NaN, but the limit is fine.
//   3. One-sided limits, and when a limit doesn't exist.
//   4. Limits at infinity: settling, growing without bound, asymptotes.
//   5. ε–δ: the definition as a test you can run.
//   6. The derivative is a limit of Δy/Δx.
//   7. e = lim (1 + 1/n)^n: compound interest.
//   8. Infinite series: the limit of the partial sums.
//   9. Big-O and the dominant term.
//  10. Floating-point pitfalls: shrinking h too far.
//  11. The library: limit and limitAtInfinity.
//  12. Exercise answers.
import 'dart:math' as math;

import 'package:dart_eng_math/dart_eng_math.dart';

void section(String title) => print('\n=== $title ===');

String fixed(num x, [int digits = 6]) => x.toStringAsFixed(digits);

/// Shows a value, or the error message if computing it throws.
String attempt(double Function() compute) {
  try {
    return '${compute()}';
  } on StateError catch (e) {
    return 'StateError: ${e.message}';
  }
}

void main() {
  // ---------------------------------------------------------------------
  // 1. WATCHING A LOOP CONVERGE
  //
  // Pick a target input a = 3. Step towards it from both sides with a gap h
  // that shrinks by 10 each time. The outputs f(3 ± h) home in on 9. That
  // settled value is the limit:  lim_{x→3} x² = 9.
  // Here f(3) is also 9, so the limit is boring. Section 2 is the
  // interesting case.
  // ---------------------------------------------------------------------
  section('1. Watching a loop converge: x² as x → 3');
  double square(double x) => x * x;
  for (final h in [1.0, 0.1, 0.01, 0.001, 0.0001]) {
    print(
      'h = ${h.toString().padRight(6)}  f(3 − h) = '
      '${fixed(square(3 - h)).padLeft(9)}  f(3 + h) = '
      '${fixed(square(3 + h)).padLeft(9)}',
    );
  }

  // ---------------------------------------------------------------------
  // 2. HOLES: 0/0 IS NOT THE END OF THE STORY
  //
  // g(x) = (x² − 1)/(x − 1) at x = 1 is 0/0. Dart gives NaN. But for every
  // other x, x² − 1 = (x − 1)(x + 1), so g(x) = x + 1. The graph is the line
  // y = x + 1 with one missing point: a hole at (1, 2). The limit "fills the
  // hole" with 2. Same story for sin(x)/x at 0: NaN there, 1 nearby.
  // ---------------------------------------------------------------------
  section('2. Holes: 0/0 at the point, a clean limit nearby');
  double g(double x) => (x * x - 1) / (x - 1);
  double sinc(double x) => math.sin(x) / x;
  print('g(1) = (1² − 1)/(1 − 1) = ${g(1)}    sin(0)/0 = ${sinc(0)}');
  for (final h in [0.1, 0.01, 0.001, 0.0001]) {
    print(
      'h = ${h.toString().padRight(6)}  g(1 − h) = ${fixed(g(1 - h))}  '
      'g(1 + h) = ${fixed(g(1 + h))}  sin(h)/h = ${fixed(sinc(h), 10)}',
    );
  }
  double filled(double x) => x == 0 ? 1.0 : math.sin(x) / x;
  print('filled sinc: x == 0 ? 1.0 : sin(x)/x  ->  at 0: ${filled(0)}');

  // ---------------------------------------------------------------------
  // 3. ONE-SIDED LIMITS, AND WHEN A LIMIT DOESN'T EXIST
  //
  // x → 0⁺ means "approach 0 from the right" (positive side, x = +h).
  // x → 0⁻ means "approach 0 from the left"  (negative side, x = −h).
  // A two-sided limit exists only when both sides settle on the SAME value.
  //   1/x:     right side → +∞, left side → −∞. No limit.
  //   sign(x): right side 1, left side −1. A jump. No limit.
  //   sin(1/x): keeps swinging between −1 and 1. Never settles. No limit.
  // ---------------------------------------------------------------------
  section('3. One-sided limits: 1/x, a jump, and sin(1/x)');
  double step(double x) => x > 0 ? 1.0 : (x < 0 ? -1.0 : 0.0);
  for (final h in [0.1, 0.01, 0.001, 0.0001]) {
    print(
      'h = ${h.toString().padRight(6)}  1/(+h) = ${(1 / h).toStringAsFixed(0).padLeft(5)}'
      '  1/(−h) = ${(1 / -h).toStringAsFixed(0).padLeft(6)}'
      '  sign(+h) = ${step(h)}  sign(−h) = ${step(-h)}',
    );
  }
  for (final h in [0.1, 0.01, 0.001, 0.0001, 0.00001]) {
    print(
      'x = ${h.toString().padRight(7)}  sin(1/x) = ${fixed(math.sin(1 / h), 4)}',
    );
  }
  final xs = [for (var k = 1000; k < 1006; k++) 1 / ((k + 0.5) * math.pi)];
  print(
    'x = ${xs.first.toStringAsExponential(4)} … '
    '${xs.last.toStringAsExponential(4)}: sin(1/x) = '
    '${[for (final x in xs) fixed(math.sin(1 / x), 0)].join(', ')}',
  );

  // ---------------------------------------------------------------------
  // 4. LIMITS AT INFINITY
  //
  // x → ∞ means "let x grow larger than any number you name".
  //   1/x → 0: settles. The line y = 0 is a horizontal asymptote.
  //   (3x² + 1)/(x² + 5) → 3: the x² terms dominate; the asymptote is y = 3.
  //   x² → ∞: no settling; "→ ∞" is shorthand for "grows without bound".
  // ---------------------------------------------------------------------
  section('4. Limits at infinity');
  double ratio(double x) => (3 * x * x + 1) / (x * x + 5);
  for (final x in [10.0, 100.0, 1000.0, 1e6]) {
    print(
      'x = ${x.toStringAsExponential(0).padRight(5)}  1/x = '
      '${fixed(1 / x).padLeft(8)}  (3x² + 1)/(x² + 5) = '
      '${fixed(ratio(x), 8)}  x² = ${(x * x).toStringAsExponential(0)}',
    );
  }

  // ---------------------------------------------------------------------
  // 5. ε–δ: THE DEFINITION AS A TEST
  //
  // "lim_{x→a} f(x) = L" is a promise you can test, like an SLA:
  //   You name a tolerance ε (epsilon, "error") for the OUTPUT.
  //   I must reply with a window δ (delta, "distance") for the INPUT, so that
  //   every x with 0 < |x − a| < δ gives |f(x) − L| < ε.
  // If I can always reply, whatever ε you pick, the limit is L.
  // Here the test samples many x inside the window, and halves δ until the
  // test passes (or gives up).
  // ---------------------------------------------------------------------
  section('5. ε–δ as a test: for every ε, find a δ');
  bool withinTolerance(
    double Function(double) f,
    double a,
    double limitValue,
    double epsilon,
    double delta,
  ) {
    for (var i = 1; i <= 1000; i++) {
      final offset = delta * i / 1000;
      for (final x in [a - offset, a + offset]) {
        if (!((f(x) - limitValue).abs() < epsilon)) return false;
      }
    }
    return true;
  }

  double? findDelta(
    double Function(double) f,
    double a,
    double limitValue,
    double epsilon,
  ) {
    var delta = 1.0;
    for (var tries = 0; tries < 40; tries++) {
      if (withinTolerance(f, a, limitValue, epsilon, delta)) return delta;
      delta /= 2;
    }
    return null;
  }

  for (final eps in [0.1, 0.01, 0.001, 1e-6]) {
    print(
      'ε = ${eps.toString().padRight(8)}  δ for g(x) → 2 at 1: '
      '${findDelta(g, 1, 2, eps).toString().padRight(22)}'
      '  δ for sin(x)/x → 1 at 0: ${findDelta(sinc, 0, 1, eps)}',
    );
  }
  print(
    'sign(x) → 0 at 0 with ε = 0.5: δ = ${findDelta(step, 0, 0, 0.5)}   '
    '(no window works: the jump fails the test)',
  );

  // ---------------------------------------------------------------------
  // 6. THE DERIVATIVE IS A LIMIT
  //
  // Slope between x and x + h is Δy/Δx = (f(x + h) − f(x))/h. At h = 0 it is
  // 0/0, a hole like section 2. For f(x) = x² at x = 3 the algebra gives
  // ((3 + h)² − 9)/h = 6 + h, which settles to 6 as h → 0.
  // ---------------------------------------------------------------------
  section('6. The derivative: lim of Δy/Δx as h → 0');
  for (final h in [1.0, 0.1, 0.01, 0.001]) {
    final slope = (square(3 + h) - square(3)) / h;
    print('h = ${h.toString().padRight(5)}  Δy/Δx = ${fixed(slope)}');
  }
  print(
    'at h = 0 itself: (f(3 + 0) − f(3))/0 = ${(square(3) - square(3)) / 0}',
  );

  // ---------------------------------------------------------------------
  // 7. e = lim (1 + 1/n)^n
  //
  // Bank pays 100% a year, split into n compounding periods: £1 becomes
  // (1 + 1/n)^n. More periods help, but less and less. The amount settles at
  // e = 2.71828…: the limit as n → ∞.
  // ---------------------------------------------------------------------
  section('7. Compound interest: (1 + 1/n)^n → e');
  final periods = {
    'yearly': 1,
    'monthly': 12,
    'daily': 365,
    'hourly': 8760,
    'every second': 31536000,
  };
  periods.forEach((name, n) {
    final amount = math.pow(1 + 1 / n, n);
    print(
      '${name.padRight(13)} n = ${n.toString().padRight(9)} £${fixed(amount)}',
    );
  });
  print('e = math.e      £${fixed(math.e)}');

  // ---------------------------------------------------------------------
  // 8. INFINITE SERIES = LIMIT OF PARTIAL SUMS
  //
  // "1/2 + 1/4 + 1/8 + … = 1" means: the running total after n terms
  // (the partial sum S_n) has limit 1 as n → ∞. Not every series settles:
  // 1 + 1/2 + 1/3 + … creeps upwards forever (it diverges).
  // ---------------------------------------------------------------------
  section('8. Series: partial sums S_n and their limit');
  var halves = 0.0, harmonic = 0.0;
  var next = 1;
  for (var n = 1; n <= 1000000; n++) {
    halves += math.pow(0.5, n);
    harmonic += 1 / n;
    if (n == next) {
      print(
        'n = ${n.toString().padRight(7)}  S_n of 1/2ⁿ = ${fixed(halves, 10)}'
        '  S_n of 1/n = ${fixed(harmonic, 4)}',
      );
      next *= 10;
    }
  }
  final geometric = sumSeries((n) => math.pow(0.5, n).toDouble(), start: 1);
  final slow = sumSeries((n) => 1 / n, start: 1, maxTerms: 2000);
  print(
    'sumSeries 1/2ⁿ: sum = ${geometric.sum}, converged = '
    '${geometric.converged}   sumSeries 1/n: converged = ${slow.converged}',
  );

  // ---------------------------------------------------------------------
  // 9. BIG-O AND THE DOMINANT TERM
  //
  // Cost n² + 100n vs n². For small n the 100n part is most of the work, but
  // the ratio (n² + 100n)/n² = 1 + 100/n → 1 as n → ∞: n² dominates, so
  // the algorithm is O(n²). And (n log₂ n)/n² → 0: n log n is eventually
  // much cheaper, however the constants look.
  // ---------------------------------------------------------------------
  section('9. Big-O: the ratio of costs as n → ∞');
  for (final n in [10, 100, 1000, 10000, 1000000]) {
    final full = n * n + 100 * n;
    print(
      'n = ${n.toString().padRight(7)}  (n² + 100n)/n² = '
      '${fixed(full / (n * n), 4).padLeft(7)}  share of 100n = '
      '${fixed(100 * 100 * n / full, 2).padLeft(5)}%  (n log₂ n)/n² = '
      '${fixed(n * math.log(n) / math.ln2 / (n * n), 6)}',
    );
  }

  // ---------------------------------------------------------------------
  // 10. FLOATING-POINT PITFALLS
  //
  // (1 − cos x)/x² → 0.5 as x → 0. Numerically, cos x rounds to a double
  // very close to 1, and 1 − cos x cancels almost every digit
  // (catastrophic cancellation). Past x ≈ 1e-8, cos x == 1 exactly and the
  // answer collapses to 0. Same with (1 + 1/n)^n for huge n: 1 + 1e-16 == 1.
  // ---------------------------------------------------------------------
  section('10. Floating point: shrink too far and the answer breaks');
  double versine(double x) => (1 - math.cos(x)) / (x * x);
  for (final x in [1e-1, 1e-3, 1e-5, 1e-7, 1e-8, 1e-9]) {
    print('x = ${x.toString().padRight(7)}  (1 − cos x)/x² = ${versine(x)}');
  }
  for (final n in [1e8, 1e15, 1e16]) {
    print(
      'n = ${n.toStringAsExponential(0).padRight(5)}  (1 + 1/n)^n = '
      '${math.pow(1 + 1 / n, n)}   1 + 1/n == 1? ${1 + 1 / n == 1}',
    );
  }

  // ---------------------------------------------------------------------
  // 11. THE LIBRARY
  //
  // limit(f, a) never evaluates f(a). It samples f(a ± h) for
  // h = 0.1, 0.05, 0.025, … and extrapolates the trend to h = 0
  // (Richardson extrapolation), so it never needs a dangerously small h.
  // It throws StateError when the two sides disagree.
  // ---------------------------------------------------------------------
  section('11. The library: limit and limitAtInfinity');
  print('limit(sin(x)/x, 0)            = ${limit(sinc, 0)}');
  print('limit((x² − 1)/(x − 1), 1)    = ${limit(g, 1)}');
  print('limit((1 − cos x)/x², 0)      = ${limit(versine, 0)}');
  print(
    'limit(1/x, 0, right)          = '
    '${limit((x) => 1 / x, 0, side: LimitSide.right)}',
  );
  print(
    'limit(1/x, 0, left)           = '
    '${limit((x) => 1 / x, 0, side: LimitSide.left)}',
  );
  print(
    'limit(1/x, 0)                 = ${attempt(() => limit((x) => 1 / x, 0))}',
  );
  print('limit(sign(x), 0)             = ${attempt(() => limit(step, 0))}');
  print(
    'limitAtInfinity((1 + 1/n)^n)  = '
    '${limitAtInfinity((n) => math.pow(1 + 1 / n, n).toDouble())}',
  );
  print('limitAtInfinity((3x² + 1)/(x² + 5)) = ${limitAtInfinity(ratio)}');

  // ---------------------------------------------------------------------
  // 12. EXERCISE ANSWERS (doc/limits.md, "Exercises")
  // ---------------------------------------------------------------------
  section('12. Exercise answers');

  // Ex 1: a hole in a growth-rate helper at x = 0.
  double growth(double x) => (math.exp(2 * x) - 1) / x;
  print(
    'Ex 1: growth(0) = ${growth(0)}   growth(±0.001) = '
    '${fixed(growth(-0.001))}, ${fixed(growth(0.001))}   '
    'limit = ${fixed(limit(growth, 0))}',
  );

  // Ex 2: a tiered price per GB (in cents) that drops at 100 GB.
  double pricePerGb(double gb) => gb < 100 ? 10 : 8;
  print(
    'Ex 2: left = ${limit(pricePerGb, 100, side: LimitSide.left)}   '
    'right = ${limit(pricePerGb, 100, side: LimitSide.right)}',
  );
  print('      two-sided: ${attempt(() => limit(pricePerGb, 100))}');

  // Ex 3: throughput with a fixed per-batch overhead.
  double throughput(double n) => 500 * n / (n + 20);
  print(
    'Ex 3: throughput(20) = ${throughput(20)}   throughput(1000) = '
    '${fixed(throughput(1000), 2)}   limit as n → ∞ = '
    '${fixed(limitAtInfinity(throughput), 4)}',
  );

  // Ex 4: 50·n·log₂ n against n²: ratio limit and crossover.
  double costRatio(double n) => 50 * n * math.log(n) / math.ln2 / (n * n);
  var crossover = 2;
  while (crossover * crossover <=
      50 * crossover * math.log(crossover) / math.ln2) {
    crossover++;
  }
  print(
    'Ex 4: ratio at n = 1e6: ${fixed(costRatio(1e6))}   '
    'n² first exceeds 50·n·log₂ n at n = $crossover',
  );

  // Ex 5: Amdahl's law with a 5% serial part.
  double speedup(double p) => 1 / (0.05 + 0.95 / p);
  print(
    'Ex 5: speed-up on 8 cores = ${fixed(speedup(8), 2)}   on 64 = '
    '${fixed(speedup(64), 2)}   limit as p → ∞ = '
    '${fixed(limitAtInfinity(speedup), 4)}',
  );

  // Ex 6: polling delays that halve each time, and expected attempts.
  final waits = sumSeries((k) => 200 * math.pow(0.5, k).toDouble());
  final attempts = sumSeries(
    (k) => k * 0.8 * math.pow(0.2, k - 1).toDouble(),
    start: 1,
  );
  print(
    'Ex 6: total wait = ${fixed(waits.sum, 4)} ms (converged = '
    '${waits.converged})   expected attempts = ${fixed(attempts.sum, 4)}',
  );

  // Ex 7: ε–δ for a linear calibration 3x + 1 near x = 2.
  double calibrate(double x) => 3 * x + 1;
  print(
    'Ex 7: exact δ = ε/3 = ${fixed(0.003 / 3)}   '
    'findDelta(3x + 1 → 7 at 2, ε = 0.003) = '
    '${findDelta(calibrate, 2, 7, 0.003)}',
  );

  // Ex 8: (√(1 + x) − 1)/x → 0.5, direct vs rewritten.
  double direct(double x) => (math.sqrt(1 + x) - 1) / x;
  double rewritten(double x) => 1 / (math.sqrt(1 + x) + 1);
  for (final x in [1e-6, 1e-12, 1e-17]) {
    print(
      'Ex 8: x = ${x.toString().padRight(8)}  direct = '
      '${direct(x).toString().padRight(19)}  rewritten = ${rewritten(x)}',
    );
  }
}
