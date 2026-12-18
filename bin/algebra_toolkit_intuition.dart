// An algebra toolkit for programmers: inequalities, polynomial division,
// partial fractions, number bases and the shapes of functions.
//
// Run with: dart run bin/algebra_toolkit_intuition.dart
// Longer write-up: doc/algebra-toolkit.md
//
// THE ONE-LINE VERSION
// Five small tools you keep reaching for: inequalities are range checks,
// polynomial division is long division on a coefficient list, partial
// fractions split one hard fraction into easy ones, number bases are place
// value with a different multiplier, and graph transformations are CSS
// transforms for plots.
//
// SECTIONS
//   1. Inequalities: the rules, and why multiplying by a negative flips them.
//   2. |x − a| < b: "within tolerance b of a" (SLO bands, epsilon checks).
//   3. Quadratic and quotient inequalities by sign charts.
//   4. Polynomial long division, synthetic division, remainder and factor
//      theorems.
//   5. Partial fractions: cover-up, repeated and quadratic factors.
//   6. Number bases: place value, conversion, grouping bits.
//   7. Fractions in binary, and why 0.1 isn't exact.
//   8. Bit tricks.
//   9. Graph transformations: shift and stretch the plot.
//  10. Even, odd and inverse functions.
//  11. Continuity, jumps and asymptotes.
//  12. A curve-sketching checklist, run on x³ − 3x.
//  13. Answers to the exercises.
import 'dart:math' as math;

import 'package:dart_eng_math/dart_eng_math.dart';

void section(String title) => print('\n=== $title ===');

String fixed(num x, [int digits = 4]) {
  final s = x.toStringAsFixed(digits);
  return double.parse(s) == 0 ? s.replaceFirst('-', '') : s;
}

String showInterval(SignInterval i) {
  String end(double x) => x.isInfinite ? (x < 0 ? '−∞' : '∞') : fixed(x, 2);
  final sign = switch (i.sign) {
    1 => '+',
    -1 => '−',
    _ => '0',
  };
  return '(${end(i.from)}, ${end(i.to)}): $sign';
}

void main() {
  // ---------------------------------------------------------------------
  // 1. INEQUALITIES: THE RULES
  //
  // You may add or subtract the same number on both sides, and multiply or
  // divide by a POSITIVE number. Multiplying by a negative number mirrors
  // the number line around 0, so the order reverses: < becomes >.
  // ---------------------------------------------------------------------
  section('1. Inequalities: multiplying by a negative flips the sign');
  for (final (a, b) in [(3, 5), (-1, 4), (-6, -2)]) {
    print(
      '$a < $b   add 10: ${a + 10} < ${b + 10}   times 2: ${a * 2} < ${b * 2}'
      '   times −2: ${a * -2} > ${b * -2}',
    );
  }
  print('−2x + 7 > 1  →  −2x > −6  →  x < 3   (divided by −2, so > became <)');
  final passes = [
    for (final x in [1, 2, 2.9, 3, 4, 10])
      '$x: ${-2 * x + 7 > 1 ? 'yes' : 'no'}',
  ];
  print('test −2x + 7 > 1 at  ${passes.join('   ')}');

  // ---------------------------------------------------------------------
  // 2. ABSOLUTE VALUE AS A TOLERANCE
  //
  // |x − a| is the distance between x and a. So |x − a| < b reads
  // "x is within b of a", which unpacks to a − b < x < a + b.
  // ---------------------------------------------------------------------
  section('2. |x − a| < b means "within b of a"');
  const target = 200.0, tolerance = 15.0;
  print(
    'latency SLO band: |x − $target| < $tolerance  ⇔  '
    '${target - tolerance} < x < ${target + tolerance}',
  );
  for (final x in [183.0, 190.0, 214.0, 216.0]) {
    final inside = (x - target).abs() < tolerance;
    print(
      'x = $x  |x − 200| = ${(x - target).abs()}  '
      '${inside ? 'inside the band' : 'outside: alert'}',
    );
  }
  const sum = 0.1 + 0.2;
  print(
    '0.1 + 0.2 == 0.3: ${sum == 0.3}   '
    '|(0.1 + 0.2) − 0.3| < 1e-9: ${(sum - 0.3).abs() < 1e-9}',
  );

  // ---------------------------------------------------------------------
  // 3. SIGN CHARTS
  //
  // A polynomial (or a ratio of them) can only change sign where it is 0
  // or undefined. Find those critical points, then test ONE value in each
  // gap between them. signChart does exactly this.
  //
  // Profit from x servers: −x² + 12x − 20 = −(x − 2)(x − 10).
  // Batching: 40 ms fixed + 5 ms per request; average (5x + 40)/x ≤ 9.
  // You can't multiply by x (its sign is unknown), so move everything to
  // one side: (40 − 4x)/x ≤ 0.
  // ---------------------------------------------------------------------
  section('3. Sign charts: test one point between critical points');
  final profit = Polynomial([-1, 12, -20]);
  print('profit p(x) = $profit,  critical points ${profit.realRoots()}');
  for (final i in signChart(profit)) {
    print('  ${showInterval(i)}');
  }
  print('so p(x) > 0 for 2 < x < 10 servers');
  final batch = signChart(Polynomial([-4, 40]), Polynomial([1, 0]));
  print('(40 − 4x)/x: critical points 0 (undefined) and 10 (zero)');
  for (final i in batch) {
    print('  ${showInterval(i)}');
  }
  final good = [
    for (var x = 1; x <= 14; x++)
      if ((5 * x + 40) / x <= 9) x,
  ];
  print('brute force over x = 1..14: average ≤ 9 ms for x = $good');

  // ---------------------------------------------------------------------
  // 4. POLYNOMIAL DIVISION
  //
  // Synthetic division by (x − a) is Horner's loop: bring down the first
  // coefficient, then repeatedly multiply by a and add the next one. The
  // running values are the quotient's coefficients; the last value is the
  // remainder, which equals p(a) (remainder theorem). Remainder 0 means
  // (x − a) is a factor (factor theorem).
  // ---------------------------------------------------------------------
  section('4. Polynomial division and the remainder theorem');
  final p = Polynomial([1, -6, 11, -6]);
  print('p(x) = $p');
  for (final a in [4.0, 1.0]) {
    final row = <double>[];
    var acc = 0.0;
    for (final c in p.coefficients) {
      acc = acc * a + c;
      row.add(acc);
    }
    print(
      'synthetic division by (x − ${a.toInt()}): running values $row   '
      'remainder ${row.last}   p(${a.toInt()}) = ${p(a)}',
    );
  }
  final (quotient: q1, remainder: r1) = dividePolynomial(
    p,
    Polynomial([1, -1]),
  );
  print('p(1) = 0, so (x − 1) is a factor: p = (x − 1)($q1), remainder $r1');
  print('roots of $q1: ${q1.realRoots()}, so p = (x − 1)(x − 2)(x − 3)');
  final big = Polynomial([2, 3, 0, -1, 5]);
  final divisor = Polynomial([1, 0, 1]);
  final (:quotient, :remainder) = dividePolynomial(big, divisor);
  print('($big) ÷ ($divisor) = $quotient, remainder $remainder');
  print(
    'check at x = 2: p(2) = ${big(2)}   '
    'q(2)·d(2) + r(2) = ${quotient(2) * divisor(2) + remainder(2)}',
  );

  // ---------------------------------------------------------------------
  // 5. PARTIAL FRACTIONS
  //
  // Split one fraction into a sum of simple ones whose inverse Laplace
  // transforms (or integrals) are in the table. Cover-up: for a linear
  // factor (s − r), hide it and put s = r into what's left.
  // ---------------------------------------------------------------------
  section('5. Partial fractions');
  double f1(double s) => (3 * s + 5) / ((s + 1) * (s + 2));
  double coverA(double s) => (3 * s + 5) / (s + 2); // hide (s + 1)
  double coverB(double s) => (3 * s + 5) / (s + 1); // hide (s + 2)
  final a1 = coverA(-1), b1 = coverB(-2);
  print(
    '(3s + 5)/((s + 1)(s + 2)) = A/(s + 1) + B/(s + 2):  '
    'A = ${fixed(a1, 1)}, B = ${fixed(b1, 1)}',
  );
  for (final s in [0.0, 1.5, 7.0]) {
    print(
      '  s = $s  original ${fixed(f1(s), 6)}   '
      'pieces ${fixed(a1 / (s + 1) + b1 / (s + 2), 6)}',
    );
  }
  final rf = RationalFunction.fromCoefficients([3, 5], [1, 3, 2]);
  print('  inverse Laplace of the pieces: ${rf.inverseLaplace()}');

  // Repeated factor: (s + 3)/((s + 1)²(s + 2)) = A/(s+1) + B/(s+1)² + C/(s+2)
  double f2(double s) => (s + 3) / ((s + 1) * (s + 1) * (s + 2));
  const b2 = (-1 + 3) / (-1 + 2); // cover (s + 1)², put s = −1
  const c2 = (-2 + 3) / ((-2 + 1) * (-2 + 1)); // cover (s + 2), put s = −2
  const a2 = -c2; // large s: s·F(s) → 0, so A + C = 0
  print(
    '(s + 3)/((s + 1)²(s + 2)): A = ${fixed(a2, 1)}, '
    'B = ${fixed(b2, 1)}, C = ${fixed(c2, 1)}',
  );
  for (final s in [0.0, 2.0]) {
    final pieces = a2 / (s + 1) + b2 / ((s + 1) * (s + 1)) + c2 / (s + 2);
    print('  s = $s  original ${fixed(f2(s), 6)}   pieces ${fixed(pieces, 6)}');
  }

  // Quadratic factor: 5/((s + 1)(s² + 4)) = A/(s + 1) + (Bs + C)/(s² + 4)
  double f3(double s) => 5 / ((s + 1) * (s * s + 4));
  const a3 = 5 / (1 + 4); // cover (s + 1), put s = −1
  const b3 = -a3; // s² terms of 5 = A(s² + 4) + (Bs + C)(s + 1)
  const c3 = 5 - 4 * a3; // constant terms
  print(
    '5/((s + 1)(s² + 4)): A = ${fixed(a3, 1)}, B = ${fixed(b3, 1)}, '
    'C = ${fixed(c3, 1)}',
  );
  for (final s in [0.0, 3.0]) {
    final pieces = a3 / (s + 1) + (b3 * s + c3) / (s * s + 4);
    print('  s = $s  original ${fixed(f3(s), 6)}   pieces ${fixed(pieces, 6)}');
  }
  print(
    '  inverse Laplace: '
    '${RationalFunction.fromCoefficients([5], [1, 1, 4, 4]).inverseLaplace()}',
  );

  // ---------------------------------------------------------------------
  // 6. NUMBER BASES
  //
  // Place value: each position is worth base × the one to its right.
  // To convert to a base, divide repeatedly; the remainders are the digits,
  // last first. Binary ↔ hex: group 4 bits (16 = 2⁴); ↔ octal: 3 bits.
  // ---------------------------------------------------------------------
  section('6. Number bases: place value and repeated division');
  print('2026 = 2·1000 + 0·100 + 2·10 + 6·1');
  var n = 2026;
  final steps = <String>[];
  while (n > 0) {
    steps.add('$n ÷ 16 = ${n ~/ 16} r ${n % 16}');
    n ~/= 16;
  }
  print('${steps.join(';  ')}  → read remainders upwards: 7, 14, 10');
  print(
    'toBase(2026, 16) = ${toBase(2026, 16)}   toBase(2026, 8) = '
    '${toBase(2026, 8)}   toBase(2026, 2) = ${toBase(2026, 2)}',
  );
  final bits = toBase(2026, 2).padLeft(12, '0');
  final nibbles = [for (var i = 0; i < 12; i += 4) bits.substring(i, i + 4)];
  final triples = [for (var i = 0; i < 12; i += 3) bits.substring(i, i + 3)];
  print(
    'groups of 4: ${nibbles.join(' ')} → '
    '${nibbles.map((g) => toBase(fromBase(g, 2), 16)).join(' ')}',
  );
  print(
    'groups of 3: ${triples.join(' ')} → '
    '${triples.map((g) => fromBase(g, 2)).join(' ')}',
  );
  print(
    'fromBase(\'7ea\', 16) = ${fromBase('7ea', 16)}   '
    'fromBase(\'zz\', 36) = ${fromBase('zz', 36)}   '
    'toBase(−42, 2) = ${toBase(-42, 2)}',
  );

  // ---------------------------------------------------------------------
  // 7. FRACTIONS IN BINARY
  //
  // After the point, positions are worth 1/2, 1/4, 1/8, … To convert,
  // multiply by the base: the whole part that appears is the next digit.
  // A fraction terminates in base 2 only if its denominator is a power of
  // 2. 1/10 has a factor 5, so it repeats forever and gets rounded.
  // ---------------------------------------------------------------------
  section('7. Fractions in binary: why 0.1 is not exact');
  var frac = 0.625;
  final doubling = <String>[];
  while (frac > 0) {
    frac *= 2;
    doubling.add('×2 = $frac → digit ${frac.floor()}');
    frac -= frac.floor();
  }
  print('0.625: ${doubling.join(';  ')}');
  print('fractionToBase(0.625, 2) = ${fractionToBase(0.625, 2)}');
  print('fractionToBase(0.1, 2, 24) = ${fractionToBase(0.1, 2, 24)}');
  print('fractionToBase(0.1, 16, 12) = ${fractionToBase(0.1, 16, 12)}');
  print('0.1 is stored as ${0.1.toStringAsPrecision(20)}');

  // ---------------------------------------------------------------------
  // 8. BIT TRICKS
  //
  // Binary place value makes some operations one instruction long.
  // ---------------------------------------------------------------------
  section('8. Bit tricks');
  const x = 44; // 101100
  print('x = $x = ${toBase(x, 2)}');
  print('x << 1 = ${x << 1} (×2)   x >> 2 = ${x >> 2} (÷4, rounded down)');
  print('x & (x − 1) = ${toBase(x & (x - 1), 2)} (lowest 1 bit cleared)');
  print('x & −x = ${toBase(x & -x, 2)} (lowest 1 bit alone)');
  bool isPowerOfTwo(int v) => v > 0 && v & (v - 1) == 0;
  print('power of two?  64: ${isPowerOfTwo(64)}   96: ${isPowerOfTwo(96)}');
  print('x % 8 = ${x % 8}   x & 7 = ${x & 7} (same for powers of two)');
  final mode = fromBase('755', 8);
  print(
    'chmod 755 = ${toBase(mode, 2)} → owner rwx, group r-x, others r-x;'
    '  group can write? ${mode & fromBase('020', 8) != 0}',
  );

  // ---------------------------------------------------------------------
  // 9. GRAPH TRANSFORMATIONS
  //
  // Outside changes act on y, as you'd expect: f(x) + c moves up,
  // a·f(x) stretches tall. Inside changes act on x BACKWARDS: f(x − c)
  // moves RIGHT by c, f(2x) squeezes the plot to half its width, because
  // the input has to be smaller to give the same output.
  // ---------------------------------------------------------------------
  section('9. Transformations: where does the lowest point of x² go?');
  double f(double x) => x * x;
  final variants = <String, double Function(double)>{
    'f(x)       ': f,
    'f(x) + 2   ': (x) => f(x) + 2,
    'f(x − 3)   ': (x) => f(x - 3),
    'f(x + 3)   ': (x) => f(x + 3),
    '3·f(x − 1) ': (x) => 3 * f(x - 1),
  };
  for (final MapEntry(key: name, value: g) in variants.entries) {
    var bestX = -10.0;
    for (var t = -10.0; t <= 10; t += 0.5) {
      if (g(t) < g(bestX)) bestX = t;
    }
    print(
      '$name lowest point at x = ${fixed(bestX, 1).padLeft(4)}, '
      'y = ${fixed(g(bestX), 1)}   value at x = 2: ${fixed(g(2), 1)}',
    );
  }
  for (final x in [1.0, 2.0]) {
    print(
      'f(2x) at x = $x: ${fixed(f(2 * x), 1)}  equals f at x = '
      '${fixed(2 * x, 1)}: ${fixed(f(2 * x), 1)}  (half as far out)',
    );
  }

  // ---------------------------------------------------------------------
  // 10. EVEN, ODD AND INVERSE FUNCTIONS
  //
  // Even: f(−x) = f(x), a mirror image across the y-axis (x², cos).
  // Odd: f(−x) = −f(x), half-turn symmetry about the origin (x³, sin).
  // An inverse undoes f. It exists only if no two inputs share an output.
  // ---------------------------------------------------------------------
  section('10. Even, odd and inverse functions');
  final fns = <String, double Function(double)>{
    'x²': (x) => x * x,
    'cos x': math.cos,
    'x³': (x) => x * x * x,
    'sin x': math.sin,
    'x² + x': (x) => x * x + x,
  };
  for (final MapEntry(key: name, value: g) in fns.entries) {
    const t = 0.7;
    final even = (g(-t) - g(t)).abs() < 1e-12;
    final odd = (g(-t) + g(t)).abs() < 1e-12;
    print(
      '${name.padRight(7)} f(0.7) = ${fixed(g(t)).padLeft(7)}   '
      'f(−0.7) = ${fixed(g(-t)).padLeft(7)}   '
      '${even ? 'even' : (odd ? 'odd' : 'neither')}',
    );
  }
  double toF(double c) => c * 9 / 5 + 32;
  double toC(double f) => (f - 32) * 5 / 9;
  print(
    'Celsius → Fahrenheit → Celsius: 37 → ${fixed(toF(37), 1)} → '
    '${fixed(toC(toF(37)), 1)}',
  );
  print(
    'x² sends both 3 and −3 to ${f(3)}: no inverse unless you keep x ≥ 0; '
    'then √9 = ${math.sqrt(9)}',
  );

  // ---------------------------------------------------------------------
  // 11. CONTINUITY, JUMPS AND ASYMPTOTES
  //
  // Continuous: you can draw it without lifting the pen; nearby inputs
  // give nearby outputs. A tiered price jumps. (2x + 1)/(x − 1) blows up
  // near x = 1 (vertical asymptote) and flattens towards 2 for large x
  // (horizontal asymptote: ratio of the leading coefficients).
  // ---------------------------------------------------------------------
  section('11. Continuity, jumps and asymptotes');
  double price(double gb) => gb <= 100 ? 0.10 * gb : 0.08 * gb;
  print(
    'tiered price: 99.99 GB → ${fixed(price(99.99), 3)}   100 GB → '
    '${fixed(price(100), 3)}   100.01 GB → ${fixed(price(100.01), 3)}   (jump)',
  );
  double r(double x) => (2 * x + 1) / (x - 1);
  print(
    'near x = 1: r(0.99) = ${fixed(r(0.99), 1)}   '
    'r(1.01) = ${fixed(r(1.01), 1)}   r(0.9999) = ${fixed(r(0.9999), 1)}',
  );
  print(
    'large x: r(100) = ${fixed(r(100))}   r(10000) = ${fixed(r(10000))}   '
    'r(−10000) = ${fixed(r(-10000))}   → 2',
  );

  // ---------------------------------------------------------------------
  // 12. CURVE-SKETCHING CHECKLIST, ON y = x³ − 3x
  // ---------------------------------------------------------------------
  section('12. Curve-sketching checklist: y = x³ − 3x');
  final cubic = Polynomial([1, 0, -3, 0]);
  print('y-intercept: y(0) = ${cubic(0)}');
  print(
    'x-intercepts (roots): '
    '${cubic.realRoots().map((v) => fixed(v, 3)).join(', ')}',
  );
  print(
    'symmetry: y(−2) = ${cubic(-2)}, y(2) = ${cubic(2)} → odd '
    '(half-turn about the origin)',
  );
  for (final sp in cubic.stationaryPoints()) {
    print(
      'turning point: x = ${fixed(sp.x, 1)}, y = ${fixed(sp.value, 1)} '
      '(${sp.kind.name})',
    );
  }
  print(
    'ends: y(−100) = ${cubic(-100)}, y(100) = ${cubic(100)} '
    '(x³ dominates)',
  );
  print('asymptotes: none (a polynomial has no denominator)');

  // ---------------------------------------------------------------------
  // 13. EXERCISE ANSWERS
  // ---------------------------------------------------------------------
  section('13. Exercise answers');
  print('E1  5 − 3x ≤ 11  →  −3x ≤ 6  →  x ≥ −2');
  final e2 = [
    for (final v in [90, 100, 145, 150])
      if ((v - 120).abs() <= 25) v,
  ];
  print('E2  |latency − 120| ≤ 25 passes for $e2');
  print(
    'E3  x² − 5x + 4: '
    '${signChart(Polynomial([1, -5, 4])).map(showInterval).join('   ')}'
    '  → 1 < x < 4',
  );
  final e4 = Polynomial([1, 2, -5, 7]);
  print(
    'E4  remainder of ($e4) ÷ (x − 2) = '
    '${dividePolynomial(e4, Polynomial([1, -2])).remainder}   p(2) = ${e4(2)}',
  );
  const e5a = (5 * 0 + 3) / (0 + 1), e5b = (5 * -1 + 3) / -1;
  print(
    'E5  (5s + 3)/(s(s + 1)) = ${fixed(e5a, 0)}/s + ${fixed(e5b, 0)}/(s + 1)'
    '   check at s = 2: ${fixed((5 * 2 + 3) / (2 * 3), 6)} vs '
    '${fixed(e5a / 2 + e5b / 3, 6)}',
  );
  print(
    'E6  101101₂ = ${fromBase('101101', 2)} = 0x${toBase(fromBase('101101', 2), 16)}'
    '   300 = ${toBase(300, 2)}₂',
  );
  print(
    'E7  g(x) = f(x − 4) + 1 with f lowest at (0, 0): lowest at (4, 1);'
    '   x³ + x at ±1.5: ${1.5 * 1.5 * 1.5 + 1.5}, '
    '${-1.5 * 1.5 * 1.5 - 1.5} → odd',
  );
  double e8(double y) => (y + 6) / 3;
  print('E8  f(x) = 3x − 6, f⁻¹(y) = (y + 6)/3, f⁻¹(9) = ${e8(9)}');
}
