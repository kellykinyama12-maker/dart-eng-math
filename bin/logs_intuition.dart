// Logarithms, exponentials and progressions for programmers.
//
// Run with: dart run bin/logs_intuition.dart
// Longer write-up: doc/logs-and-exponentials.md
//
// THE ONE-LINE VERSION
// A power answers "what do I get if I multiply by b, n times?" A logarithm
// answers the reverse question: "how many times must I multiply by b to
// reach x?" For base 2 that is "how many halvings until 1" — the depth of a
// binary search, a balanced tree, or the number of bits in an ID.
//
// SECTIONS
//   1. Powers: count the multiplications (and why a⁰ = 1, a⁻¹ = 1/a).
//   2. The logarithm: how many times do I multiply? Halvings and digits.
//   3. Log laws: a product turns into a sum (slide rules, log-probabilities).
//   4. Change of base: every log is ln divided by a constant.
//   5. e and ln: compound interest, and why e is "natural".
//   6. Solving for an unknown exponent: when is the disk full?
//   7. Growth and decay: y = y₀·e^(kt), half-life and doubling time.
//   8. The rule of 72.
//   9. Log scales and straight lines: fitting y = a·bˣ and y = a·xⁿ.
//  10. Inequalities with logs (watch the sign flip).
//  11. Arithmetic progressions: linear backoff and Gauss's pairing trick.
//  12. Geometric progressions: exponential backoff, Zeno, array doubling.
//  13. Exercise answers.
import 'dart:math' as math;

import 'package:dart_eng_math/dart_eng_math.dart';

void section(String title) => print('\n=== $title ===');

String fixed(num x, [int digits = 4]) => x.toStringAsFixed(digits);

double log2(num x) => math.log(x) / math.ln2;

double log10(num x) => math.log(x) / math.ln10;

void main() {
  // ---------------------------------------------------------------------
  // 1. POWERS: COUNT THE MULTIPLICATIONS
  //
  // bⁿ means "start at 1 and multiply by b, n times". From that one rule:
  //   bᵐ·bⁿ = b^(m+n)   (m multiplications then n more)
  //   bᵐ/bⁿ = b^(m−n)   (dividing undoes multiplications)
  //   b⁰ = 1            (zero multiplications: you never left the start)
  //   b⁻ⁿ = 1/bⁿ        (keep dividing past the start)
  //   b^(1/2) = √b      (the number that, used twice, gives b)
  // ---------------------------------------------------------------------
  section('1. Powers: count the multiplications');
  var value = 1;
  final steps = <String>['start 1'];
  for (var n = 1; n <= 5; n++) {
    value *= 2;
    steps.add('×2 -> $value');
  }
  print('2^5: ${steps.join(', ')}');
  print(
    '2^3 · 2^4 = ${math.pow(2, 3)} · ${math.pow(2, 4)} = '
    '${math.pow(2, 3) * math.pow(2, 4)} = 2^7 = ${math.pow(2, 7)}',
  );
  print('walking down by dividing by 2:');
  for (var n = 3; n >= -3; n--) {
    print('  2^${n.toString().padLeft(2)} = ${math.pow(2, n)}');
  }
  final half = math.pow(2, 0.5);
  print('2^0.5 = ${fixed(half, 6)}   2^0.5 · 2^0.5 = ${fixed(half * half, 6)}');
  print(
    '8^(1/3) = ${fixed(math.pow(8, 1 / 3), 6)}   (8^(2/3) = '
    '${fixed(math.pow(8, 2 / 3), 6)})',
  );

  // ---------------------------------------------------------------------
  // 2. THE LOGARITHM: HOW MANY TIMES DO I MULTIPLY?
  //
  // log_b(x) = n  means  bⁿ = x. Read log₂ as "how many halvings take x
  // down to 1" (binary search, tree depth) or "how many bits address x
  // things". Read log₁₀ as "about how many digits".
  // ---------------------------------------------------------------------
  section('2. Logarithm = how many times? (halvings and digits)');
  var remaining = 1000000;
  var halvings = 0;
  while (remaining > 1) {
    remaining = (remaining + 1) ~/ 2; // worst case keeps the bigger half
    halvings++;
  }
  print('halving 1,000,000 down to 1 takes $halvings steps');
  print(
    'log2(1,000,000) = ${fixed(log2(1000000))}   '
    'bitsNeeded(1000000) = ${bitsNeeded(1000000)}',
  );
  for (final n in [2, 256, 1000, 65536, 1000000000]) {
    print(
      '  ${n.toString().padLeft(10)} items: log2 = '
      '${fixed(log2(n), 2).padLeft(5)}, bitsNeeded = '
      '${bitsNeeded(n).toString().padLeft(2)}',
    );
  }
  print(
    'balanced binary tree with 1,000,000 keys: depth ≈ '
    '${log2(1000000).ceil()} levels',
  );
  for (final n in [7, 42, 999, 1000, 12345, 31415926]) {
    print(
      '  ${n.toString().padLeft(8)}: log10 = ${fixed(log10(n), 4)}  '
      'floor + 1 = ${log10(n).floor() + 1}  digits = ${'$n'.length}',
    );
  }

  // ---------------------------------------------------------------------
  // 3. LOG LAWS: PRODUCTS BECOME SUMS
  //
  // If x = bᵐ and y = bⁿ then x·y = b^(m+n), so log(x·y) = log x + log y.
  // A slide rule adds lengths proportional to logs, so it multiplies.
  // Multiplying many small probabilities underflows to 0.0; adding their
  // logs does not. That is why ML code works with log-probabilities.
  // ---------------------------------------------------------------------
  section('3. Log laws: log(x·y) = log x + log y');
  const x = 37.0, y = 52.0;
  print(
    'log10(37) + log10(52) = ${fixed(log10(x))} + ${fixed(log10(y))} = '
    '${fixed(log10(x) + log10(y))}',
  );
  print(
    '10^${fixed(log10(x) + log10(y))} = '
    '${fixed(math.pow(10, log10(x) + log10(y)), 4)}   37 · 52 = ${x * y}',
  );
  print('log2(1024^3) = 3 · log2(1024) = ${fixed(3 * log2(1024), 1)}');
  print('log10(1/1000) = −log10(1000) = ${fixed(log10(1 / 1000), 1)}');
  var product = 1.0;
  var logSum = 0.0;
  for (var i = 0; i < 400; i++) {
    product *= 0.01;
    logSum += math.log(0.01);
  }
  print(
    '400 events of probability 0.01: product = $product   '
    'sum of ln = ${fixed(logSum, 3)}',
  );
  print('as a power of ten: 10^${fixed(logSum / math.ln10, 1)}');

  // ---------------------------------------------------------------------
  // 4. CHANGE OF BASE
  //
  // log_b(x) = ln(x) / ln(b). Every logarithm is the same curve scaled by a
  // constant, which is why Big-O never cares about the base.
  // Dart only has math.log (that is ln), so log2 and log10 are one division.
  // ---------------------------------------------------------------------
  section('4. Change of base: log_b(x) = ln(x) / ln(b)');
  for (final n in [8.0, 1000.0, 1e6]) {
    print(
      'x = ${n.toString().padRight(9)} ln = ${fixed(math.log(n)).padLeft(7)}'
      '  log2 = ${fixed(log2(n)).padLeft(7)}  log10 = '
      '${fixed(log10(n))}  log2/log10 = ${fixed(log2(n) / log10(n))}',
    );
  }
  print('1 / log10(2) = ${fixed(1 / log10(2))}  (the same ratio every time)');

  // ---------------------------------------------------------------------
  // 5. e AND ln
  //
  // 100% yearly interest compounded n times: (1 + 1/n)ⁿ. As n grows it
  // settles to e = 2.71828… . ln is log base e. e is "natural" because
  // the slope of eˣ equals eˣ itself, so k in e^(kt) is directly the
  // growth rate per unit time. PowerSeries.exp gives e from its series.
  // ---------------------------------------------------------------------
  section('5. e from compound interest, and why it is natural');
  for (final n in [1, 2, 12, 365, 8760, 1000000]) {
    print(
      'compound ${n.toString().padLeft(7)} times: (1 + 1/n)^n = '
      '${fixed(math.pow(1 + 1 / n, n), 6)}',
    );
  }
  print(
    'math.e = ${fixed(math.e, 6)}   PowerSeries.exp(15)(1) = '
    '${fixed(PowerSeries.exp(15)(1), 6)}',
  );
  const h = 1e-6;
  for (final base in [2.0, math.e, 10.0]) {
    final slopeAt0 = (math.pow(base, h) - 1) / h;
    print(
      'slope of ${fixed(base, 3)}^x at x = 0: ${fixed(slopeAt0, 4)}   '
      'ln(base) = ${fixed(math.log(base), 4)}',
    );
  }

  // ---------------------------------------------------------------------
  // 6. SOLVING FOR AN UNKNOWN EXPONENT
  //
  // 40 GB of data growing 8% a month, 1000 GB disk. 40·1.08ⁿ = 1000.
  // Divide: 1.08ⁿ = 25. Take logs: n·ln(1.08) = ln(25). Divide again.
  // ---------------------------------------------------------------------
  section('6. Unknown exponent: when is the disk full?');
  const startGb = 40.0, diskGb = 1000.0, monthly = 0.08;
  final months = math.log(diskGb / startGb) / math.log(1 + monthly);
  print(
    '40 · 1.08^n = 1000  ->  n = ln(25) / ln(1.08) = ${fixed(months, 2)}'
    ' months',
  );
  print(
    'check: 40 · 1.08^${months.ceil()} = '
    '${fixed(startGb * math.pow(1 + monthly, months.ceil()), 1)} GB',
  );
  print('doublings from 40 to 1000 GB: log2(25) = ${fixed(log2(25), 2)}');

  // ---------------------------------------------------------------------
  // 7. EXPONENTIAL GROWTH AND DECAY: y = y₀·e^(kt)
  //
  // k > 0 grows, k < 0 decays. Half-life T½ = ln 2 / |k|, doubling time is
  // the same formula. Examples: a cache popularity score, a server cooling
  // towards room temperature, a capacitor discharging, a user base.
  // ---------------------------------------------------------------------
  section('7. Growth and decay: y = y0 · e^(kt)');
  const halfLifeMin = 10.0;
  final kScore = -math.ln2 / halfLifeMin;
  print('cache score, half-life 10 min: k = ${fixed(kScore, 5)} per min');
  for (final t in [0, 10, 20, 30, 60]) {
    print(
      '  t = ${t.toString().padLeft(2)} min: score = '
      '${fixed(100 * math.exp(kScore * t), 2)}',
    );
  }
  // Newton cooling: T(t) = room + (T0 − room)·e^(−kt).
  const room = 22.0, hot = 85.0, kCool = 0.05;
  print('CPU cooling from 85 °C in a 22 °C room, k = 0.05 per s:');
  for (final t in [0, 10, 30, 60]) {
    print(
      '  t = ${t.toString().padLeft(2)} s: '
      '${fixed(room + (hot - room) * math.exp(-kCool * t), 1)} °C',
    );
  }
  print(
    '  time to reach 30 °C: ${fixed(math.log((hot - room) / (30 - room)) / kCool, 1)} s',
  );
  const v0 = 5.0, rc = 0.002; // 5 V, R = 2 kΩ, C = 1 µF
  print(
    'capacitor 5 V, RC = 2 ms: after 1 RC ${fixed(v0 * math.exp(-1), 3)}'
    ' V, after 5 RC ${fixed(v0 * math.exp(-5), 3)} V',
  );
  print(
    '  time to drop below 0.8 V: '
    '${fixed(rc * math.log(v0 / 0.8) * 1000, 3)} ms',
  );
  final kUsers = math.log(1.15); // 15% a week, as a continuous rate
  print(
    'users growing 15%/week: k = ln(1.15) = ${fixed(kUsers)} per week, '
    'doubling time = ${fixed(math.ln2 / kUsers, 2)} weeks',
  );

  // ---------------------------------------------------------------------
  // 8. THE RULE OF 72
  //
  // Doubling time at r% per period: ln 2 / ln(1 + r/100). For small r,
  // ln(1 + r/100) ≈ r/100, so the time ≈ 69.3 / r. Using 72 instead nudges
  // the answer up to compensate for ln(1+x) < x, and 72 divides nicely.
  // ---------------------------------------------------------------------
  section('8. The rule of 72');
  print('  r%   exact   72/r   69.3/r');
  for (final r in [1, 2, 4, 6, 8, 10, 12, 20]) {
    final exact = math.ln2 / math.log(1 + r / 100);
    print(
      '${r.toString().padLeft(4)}  ${fixed(exact, 2).padLeft(6)}  '
      '${fixed(72 / r, 2).padLeft(5)}  ${fixed(69.3 / r, 2).padLeft(6)}',
    );
  }

  // ---------------------------------------------------------------------
  // 9. LOG SCALES AND STRAIGHT LINES
  //
  // Latency histograms use buckets 1, 2, 4, 8, … ms because equal steps
  // on a log axis are equal RATIOS. Taking logs also straightens curves:
  //   y = a·bˣ   ->  ln y = ln a + x·ln b          (exponential)
  //   y = a·xⁿ   ->  ln y = ln a + n·ln x          (power law)
  // so linearRegression on the logged data recovers b or n.
  // complexityExponent does the log–log fit for benchmark timings.
  // ---------------------------------------------------------------------
  section('9. Log scales: fitting curves with a straight line');
  print('latency buckets (ms): ${[for (var i = 0; i <= 10; i++) 1 << i]}');
  final random = math.Random(42);
  final weeks = [for (var w = 0; w <= 8; w++) w];
  final users = [
    for (final w in weeks)
      (500 * math.pow(1.3, w) * (1 + 0.05 * (random.nextDouble() - 0.5)))
          .roundToDouble(),
  ];
  print('weekly users: $users');
  final expFit = linearRegression(weeks, [for (final u in users) math.log(u)]);
  print(
    'fit ln(users) = ${fixed(expFit.intercept)} + ${fixed(expFit.slope)}·week'
    '  ->  a = ${fixed(math.exp(expFit.intercept), 1)}, b = '
    '${fixed(math.exp(expFit.slope), 4)}, r² = ${fixed(expFit.r2, 5)}',
  );
  final sizes = [1000, 2000, 4000, 8000, 16000, 32000];
  final timesMs = [
    for (final n in sizes)
      3e-7 * n * n * (1 + 0.1 * (random.nextDouble() - 0.5)),
  ];
  print('timings (ms): ${[for (final t in timesMs) fixed(t, 2)]}');
  print(
    'log-log slope via complexityExponent = '
    '${fixed(complexityExponent(sizes, timesMs), 3)}   (≈ 2, so O(n²))',
  );
  final nLogN = [for (final n in sizes) 1e-5 * n * log2(n)];
  print(
    'pure n·log2(n) timings give exponent '
    '${fixed(complexityExponent(sizes, nLogN), 3)}  (a bit above 1)',
  );

  // ---------------------------------------------------------------------
  // 10. INEQUALITIES WITH LOGS
  //
  // Taking log of both sides keeps "<" the same direction (log grows).
  // But dividing by ln of a number below 1 divides by a NEGATIVE number,
  // which flips the inequality.
  // ---------------------------------------------------------------------
  section('10. Inequalities with logs');
  final needBits = log2(1e9);
  print(
    '2^n ≥ 1e9  ->  n ≥ log2(1e9) = ${fixed(needBits, 3)}  ->  n = '
    '${needBits.ceil()}',
  );
  final bound = math.log(0.001) / math.log(0.9);
  print(
    '0.9^n < 0.001  ->  n·ln 0.9 < ln 0.001  ->  n > ${fixed(bound, 3)}'
    '  (ln 0.9 < 0, sign flips)  ->  n = ${bound.ceil()}',
  );
  print(
    'check: 0.9^65 = ${fixed(math.pow(0.9, 65), 6)}  0.9^66 = '
    '${fixed(math.pow(0.9, 66), 6)}',
  );

  // ---------------------------------------------------------------------
  // 11. ARITHMETIC PROGRESSIONS: ADD THE SAME AMOUNT EACH TIME
  //
  // Linear backoff: wait a, a+d, a+2d, … . Term k (from 0) is a + k·d.
  // Gauss's trick: write the list forwards and backwards, add column by
  // column: every pair has the same total (first + last), and there are n
  // of them, so twice the sum is n·(first + last).
  // ---------------------------------------------------------------------
  section('11. Arithmetic progressions: linear backoff');
  const a = 200, d = 200, n = 8;
  final waits = [for (var k = 0; k < n; k++) a + k * d];
  print('waits (ms): $waits');
  print(
    'loop sum = ${waits.reduce((p, q) => p + q)}   '
    'n·(first + last)/2 = ${n * (waits.first + waits.last) ~/ 2}',
  );
  print('pairs: ${[for (var k = 0; k < n; k++) waits[k] + waits[n - 1 - k]]}');
  print('1 + 2 + … + 100 = ${100 * 101 ~/ 2}');

  // ---------------------------------------------------------------------
  // 12. GEOMETRIC PROGRESSIONS: MULTIPLY BY THE SAME RATIO EACH TIME
  //
  // Exponential backoff: a, a·r, a·r², … . Sum S = a + ar + … + ar^(n−1).
  // Multiply by r: rS = ar + … + arⁿ. Subtract: rS − S = arⁿ − a, so
  // S = a(rⁿ − 1)/(r − 1). If |r| < 1, rⁿ -> 0 and S∞ = a/(1 − r).
  // Full jitter: sleep a random amount in [0, cap) to spread out clients.
  // ---------------------------------------------------------------------
  section('12. Geometric progressions: exponential backoff');
  const base = 100, ratio = 2, tries = 8, capMs = 10000;
  final backoff = [for (var k = 0; k < tries; k++) base * math.pow(ratio, k)];
  print('backoff (ms): $backoff');
  print(
    'loop sum = ${backoff.reduce((p, q) => p + q)}   a(r^n − 1)/(r − 1) = '
    '${base * (math.pow(ratio, tries) - 1) ~/ (ratio - 1)}',
  );
  final jitterRandom = math.Random(7);
  final jittered = [
    for (final b in backoff)
      (jitterRandom.nextDouble() * math.min(b, capMs)).round(),
  ];
  print('with full jitter (seeded): $jittered');
  final zeno = sumSeries((k) => math.pow(0.5, k + 1).toDouble(), start: 0);
  var partial = 0.0;
  final partials = <String>[];
  for (var k = 1; k <= 6; k++) {
    partial += math.pow(0.5, k);
    partials.add(fixed(partial, 4));
  }
  print('Zeno 1/2 + 1/4 + …: partial sums $partials');
  print(
    '  sumSeries -> ${fixed(zeno.sum, 6)}   a/(1 − r) = '
    '${fixed(0.5 / (1 - 0.5), 6)}',
  );
  var capacity = 1, copies = 0;
  const items = 1000000;
  for (var size = 0; size < items; size++) {
    if (size == capacity) {
      copies += size;
      capacity *= 2;
    }
  }
  print(
    'array doubling to $items items: total copies = $copies  '
    '(${fixed(copies / items, 3)} per item, always < 2)',
  );

  // ---------------------------------------------------------------------
  // 13. EXERCISE ANSWERS
  // ---------------------------------------------------------------------
  section('13. Exercise answers');
  print(
    'E1: 2^5 · 2^3 / 2^4 = ${math.pow(2, 5) * math.pow(2, 3) ~/ math.pow(2, 4)}'
    '   8^(2/3) = ${fixed(math.pow(8, 2 / 3), 1)}   16^(−1/2) = '
    '${math.pow(16, -0.5)}',
  );
  print(
    'E2: log2(5,000,000) = ${fixed(log2(5000000), 3)}   '
    'bitsNeeded(5000000) = ${bitsNeeded(5000000)}',
  );
  final e3 = 40 * math.log(0.05);
  print(
    'E3: 40 · ln(0.05) = ${fixed(e3, 3)}   probability = '
    '${math.exp(e3).toStringAsExponential(3)}',
  );
  final e4k = -math.ln2 / 15;
  print(
    'E4: k = ${fixed(e4k, 5)} per min   after 60 min: '
    '${fixed(math.exp(e4k * 60), 4)}',
  );
  final e5 = math.log(2000 / 150) / math.log(1.12);
  print(
    'E5: n = ln(2000/150)/ln(1.12) = ${fixed(e5, 2)} months   '
    'exact doubling = ${fixed(math.ln2 / math.log(1.12), 2)}   72/12 = '
    '${72 / 12}',
  );
  print(
    'E6: linear total = ${10 * (500 + 5000) ~/ 2} ms   exponential total = '
    '${100 * (math.pow(2, 10) - 1)} ms',
  );
  print(
    'E7: exponent = ${fixed(complexityExponent([1000, 2000, 4000, 8000], [3.0, 12.5, 49.0, 201.0]), 3)}',
  );
  final e8 = math.log(0.001 / 500) / math.log(0.5);
  print(
    'E8: forever total = 500/(1 − 0.5) = ${500 / (1 - 0.5)} ms   '
    'wait < 0.001 ms needs n > ${fixed(e8, 3)} -> n = ${e8.ceil()}',
  );
}
