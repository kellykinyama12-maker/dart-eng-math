// Maths notation decoder for programmers.
//
// Run with: dart run bin/notation_intuition.dart
// Longer write-up: doc/maths-notation.md
//
// THE ONE-LINE VERSION
// Maths notation is a very old, very terse programming language. Almost
// every symbol is an abbreviation of a word (Σ = Greek S for "Sum",
// ∀ = upside-down A for "All", ∃ = backwards E for "Exists"), and almost
// every formula is a loop, an if, a function or a variable in disguise.
//
// SECTIONS
//   1. Σ and ∏: sum and product are for loops.
//   2. Subscripts and superscripts: array indexes vs powers.
//   3. Small operators on numbers: n!, |x|, ⌊x⌋, ⌈x⌉, mod, ±.
//   4. Sets: ∈, ∉, ⊆, |S|, set-builder {x | condition} as a comprehension.
//   5. Logic: ∀ and ∃ are every/any; ⇒ and ⇔ as truth tables.
//   6. Functions: f: A → B, composition f∘g, inverse f⁻¹, prime f′.
//   7. The equals family: =, :=, ≡, ≈, ∝, and ∞.
//   8. Greek letters at work: μ, σ, λ, Δ, α, ε.
//   9. log, ln, log₂ and e.
//  10. Decoding a whole formula: the standard deviation.
//  11. Exercise answers.
import 'dart:math' as math;

import 'package:dart_eng_math/dart_eng_math.dart';

void section(String title) => print('\n=== $title ===');

String fixed(num x, [int digits = 4]) => x.toStringAsFixed(digits);

void main() {
  // ---------------------------------------------------------------------
  // 1. Σ AND ∏ ARE FOR LOOPS
  //
  // Σ is the Greek capital S, for "Sum". ∏ is the Greek capital P, for
  // "Product". The bits around them are the loop header:
  //
  //        5
  //        Σ   i²     ==   for (var i = 1; i <= 5; i++) sum += i * i;
  //       i=1
  //
  // Bottom: loop variable and start. Top: the last value (inclusive!).
  // Right: the loop body. An empty sum is 0 and an empty product is 1,
  // because those are the starting values of the accumulator.
  // ---------------------------------------------------------------------
  section('1. Σ and ∏ are for loops');
  var sum = 0;
  for (var i = 1; i <= 5; i++) {
    sum += i * i;
  }
  print('Σ_{i=1}^{5} i²  = 1 + 4 + 9 + 16 + 25 = $sum');
  var product = 1;
  for (var i = 1; i <= 5; i++) {
    product *= i;
  }
  print('∏_{i=1}^{5} i   = 1 · 2 · 3 · 4 · 5 = $product');
  var emptySum = 0, emptyProduct = 1;
  for (var i = 1; i <= 0; i++) {
    emptySum += i;
    emptyProduct *= i;
  }
  print(
    'empty range (i from 1 to 0): sum = $emptySum, product = $emptyProduct',
  );
  final prices = [3, 10, 7];
  print(
    'Σ_{x ∈ prices} x  = ${prices.fold(0, (a, b) => a + b)}   '
    '(loop over a collection, not a range)',
  );
  var nested = 0;
  for (var i = 1; i <= 3; i++) {
    for (var j = 1; j <= 4; j++) {
      nested += i * j;
    }
  }
  print('Σ_{i=1}^{3} Σ_{j=1}^{4} i·j = $nested   (two nested loops)');

  // ---------------------------------------------------------------------
  // 2. SUBSCRIPTS AND SUPERSCRIPTS
  //
  // Subscript (written low): almost always an INDEX. a_i is a[i], A_ij is
  // A[i][j]. Maths usually counts from 1, so a_1 is a[0].
  // Superscript (written high): usually a POWER, x² = x·x, x⁻¹ = 1/x.
  // But a superscript in brackets is an index or a count instead:
  // f⁽²⁾ is the 2nd derivative, x⁽ⁱ⁾ is training example i in ML papers.
  // And f⁻¹ on a FUNCTION means "inverse function", not 1/f.
  // ---------------------------------------------------------------------
  section('2. Subscripts are indexes, superscripts are (usually) powers');
  final a = [4, 8, 15, 16, 23, 42];
  final n = a.length;
  print('a = $a,  n = $n');
  print(
    'a_1 = a[0] = ${a[0]},  a_3 = a[2] = ${a[2]},  a_n = a[n − 1] = ${a[n - 1]}',
  );
  final m = [
    [1, 2, 3],
    [4, 5, 6],
  ];
  print('A = $m:  A_23 (row 2, column 3) = A[1][2] = ${m[1][2]}');
  const x = 4.0;
  print(
    'x = $x:  x² = ${x * x},  x⁻¹ = 1/x = ${1 / x},  '
    'x^(1/2) = √x = ${math.sqrt(x)}',
  );
  print(
    'sin²(0.5) means (sin 0.5)² = ${fixed(math.pow(math.sin(0.5), 2))}, '
    'not sin(sin 0.5) = ${fixed(math.sin(math.sin(0.5)))}',
  );
  final dx = Expr.parse('x^3');
  print(
    "f(x) = $dx:  f′ = ${dx.derivative('x')},  "
    "f″ = f⁽²⁾ = ${dx.derivative('x', 2)},  f⁽³⁾ = ${dx.derivative('x', 3)}",
  );

  // ---------------------------------------------------------------------
  // 3. SMALL OPERATORS ON NUMBERS
  //
  // n!      factorial: 1·2·…·n, with 0! = 1 (an empty product).
  // |x|     absolute value: distance from 0. On a 2D/complex number it is
  //         the length (modulus); on a set it is the size.
  // ⌊x⌋ ⌈x⌉ floor and ceiling: round down / round up. The shapes are the
  //         bottom and top halves of square brackets.
  // a mod n remainder after dividing by n, always in 0..n−1.
  // ±       "plus or minus": two answers.
  // ---------------------------------------------------------------------
  section('3. n!, |x|, ⌊x⌋, ⌈x⌉, mod, ±');
  final facts = [for (var k = 0; k <= 6; k++) '$k! = ${factorial(k)}'];
  print(facts.join(',  '));
  print(
    'C(5, 2) = 5!/(2!·3!) = ${factorial(5) ~/ (factorial(2) * factorial(3))}'
    '   library nCr(5, 2) = ${nCr(5, 2)}',
  );
  print(
    '|−7| = ${(-7).abs()},  |3 + 4i| = ${const Complex(3, 4).modulus},  '
    '|{a, b, c}| = ${{'a', 'b', 'c'}.length}',
  );
  for (final v in [2.7, -2.7]) {
    print(
      'x = ${v.toString().padLeft(4)}:  ⌊x⌋ = ${v.floor()},  ⌈x⌉ = ${v.ceil()}',
    );
  }
  print('−7 ~/ 2 = ${-7 ~/ 2} (truncates)  but ⌊−7/2⌋ = ${(-7 / 2).floor()}');
  print(
    '17 mod 5 = ${17 % 5},  −7 mod 3 = ${-7 % 3} (Dart %),  '
    '(−7).remainder(3) = ${(-7).remainder(3)} (like % in C, Java, JS)',
  );
  final (r1, r2) = quadratic(0, 1, -5, 6);
  print('x² − 5x + 6 = 0  →  x = (5 ± 1)/2  →  $r1 and $r2');

  // ---------------------------------------------------------------------
  // 4. SETS
  //
  // ∈ is a stylised Greek epsilon (ε), the first letter of the Greek
  // "esti" ("is"), read "is an element of". ∉ is "is not in". ⊆ is "is a
  // subset of" (every element of the left is also in the right).
  // { x ∈ S | condition }  =  [for (final x in s) if (condition) x]
  // The bar | (or a colon :) reads "such that".
  // ---------------------------------------------------------------------
  section('4. Sets: ∈, ∉, ⊆, |S| and set-builder notation');
  final s = {2, 3, 5, 7};
  print('S = $s');
  print(
    '3 ∈ S: ${s.contains(3)},  4 ∉ S: ${!s.contains(4)},  |S| = ${s.length}',
  );
  print(
    '{3, 5} ⊆ S: ${s.containsAll({3, 5})},  '
    '{3, 4} ⊆ S: ${s.containsAll({3, 4})}',
  );
  final primes = {
    for (var k = 0; k < 30; k++)
      if (isPrime(k)) k,
  };
  print('{ x ∈ ℕ | x < 30 and x is prime } = $primes');
  final squares = {for (var k = 1; k <= 5; k++) k * k};
  print('{ x² | x ∈ {1, …, 5} } = $squares');
  final evens = {2, 4, 6, 8};
  print(
    'S ∪ E = ${s.union(evens)},  S ∩ E = ${s.intersection(evens)},  '
    'S \\ E = ${s.difference(evens)}',
  );

  // ---------------------------------------------------------------------
  // 5. LOGIC
  //
  // ∀ is an upside-down A: "for All". ∃ is a backwards E: "there Exists".
  //   ∀x ∈ S: P(x)   ==  s.every(P)
  //   ∃x ∈ S: P(x)   ==  s.any(P)
  // On an empty set, every() is true and any() is false.
  // ⇒ "implies": p ⇒ q is false only when p is true and q is false.
  //   In code: !p || q.
  // ⇔ "if and only if" (iff): both sides are equal. In code: p == q.
  // ---------------------------------------------------------------------
  section('5. ∀ and ∃ are every/any; ⇒ and ⇔');
  print('∀x ∈ S: x > 1     → ${s.every((v) => v > 1)}');
  print('∀x ∈ S: x is odd  → ${s.every((v) => v.isOdd)}');
  print('∃x ∈ S: x is even → ${s.any((v) => v.isEven)}');
  final none = <int>{};
  print(
    'on the empty set: ∀ → ${none.every((v) => v > 1000)},  '
    '∃ → ${none.any((v) => v > 1000)}',
  );
  print('p ⇒ q  (in code: !p || q)');
  print(
    formatTruthTable(['p', 'q'], (v) => !v['p']! || v['q']!, output: 'p⇒q'),
  );
  print('p ⇔ q  (in code: p == q)');
  print(formatTruthTable(['p', 'q'], (v) => v['p']! == v['q']!, output: 'p⇔q'));
  bool implies(bool p, bool q) => !p || q;
  final contrapositive = areEquivalent(
    ['p', 'q'],
    (v) => implies(v['p']!, v['q']!),
    (v) => implies(!v['q']!, !v['p']!),
  );
  final converse = findCounterexample(
    ['p', 'q'],
    (v) => implies(v['p']!, v['q']!),
    (v) => implies(v['q']!, v['p']!),
  );
  print('(p ⇒ q) ≡ (¬q ⇒ ¬p): $contrapositive');
  print('(p ⇒ q) ≡ (q ⇒ p): false, counterexample $converse');

  // ---------------------------------------------------------------------
  // 6. FUNCTIONS
  //
  // f: A → B is a type signature: f takes an A and returns a B.
  //   f: ℝ → ℝ, f(x) = 2x + 1   ==  double f(double x) => 2 * x + 1;
  // (g ∘ f)(x) = g(f(x)): "g after f". The ring ∘ reads "after", and the
  // RIGHT function runs first.
  // f⁻¹ undoes f: f⁻¹(f(x)) = x. It is not 1/f.
  // f′ (prime) is the derivative: the slope of f.
  // ---------------------------------------------------------------------
  section('6. f: A → B, g ∘ f, f⁻¹ and f′');
  double f(double x) => 2 * x + 1;
  double g(double x) => x * x;
  double fInverse(double y) => (y - 1) / 2;
  print('f(x) = 2x + 1, g(x) = x²');
  print('(g ∘ f)(3) = g(f(3)) = g(7) = ${g(f(3))}');
  print('(f ∘ g)(3) = f(g(3)) = f(9) = ${f(g(3))}   (order matters)');
  print(
    'f⁻¹(y) = (y − 1)/2:  f(3) = ${f(3)},  f⁻¹(7) = ${fInverse(7)},  '
    'library linear(7, 2, 1) = ${linear(7, 2, 1)}',
  );
  print('but 1/f(3) = ${fixed(1 / f(3))}, which is something else');
  print(
    "f′(x) = ${Expr.parse('2*x + 1').derivative('x')}   "
    '(f grows by 2 for each 1 step in x)',
  );

  // ---------------------------------------------------------------------
  // 7. THE EQUALS FAMILY, AND ∞
  //
  // =   "is equal" (a claim, like assert(a == b)), or "solve for this".
  // :=  "is defined as": assignment / declaration, final x = ...;
  // ≡   "is identical to": true for EVERY input (an identity), or
  //     a ≡ b (mod n): a and b leave the same remainder.
  // ≈   "approximately equal": (a − b).abs() < tolerance.
  // ∝   "is proportional to": a = k·b for some fixed k you don't care about.
  // ∞   "grows without bound": a loop that never ends, or double.infinity.
  // ---------------------------------------------------------------------
  section('7. =, :=, ≡, ≈, ∝ and ∞');
  print('0.1 + 0.2 == 0.3 → ${0.1 + 0.2 == 0.3}   (so = on doubles is risky)');
  print(
    '0.1 + 0.2 ≈ 0.3  → ${(0.1 + 0.2 - 0.3).abs() < 1e-9}   (|a − b| < 1e-9)',
  );
  final identityHolds = [for (var k = -3; k <= 3; k++) k]
      .every((v) => (v + 1) * (v + 1) == v * v + 2 * v + 1);
  print('(x + 1)² ≡ x² + 2x + 1 for x in −3..3: $identityHolds');
  print('17 ≡ 2 (mod 5): ${17 % 5 == 2 % 5}');
  for (final r in [1.0, 2.0, 4.0]) {
    print(
      'r = $r: area πr² = ${fixed(math.pi * r * r).padLeft(7)}, '
      'area / r² = ${fixed(math.pi)}   (area ∝ r²)',
    );
  }
  print('Σ_{k=1}^{∞} 1/2^k never ends; stop after n terms and watch:');
  var geometric = 0.0;
  for (var k = 1; k <= 20; k++) {
    geometric += 1 / math.pow(2, k);
    if ([1, 2, 5, 10, 20].contains(k)) {
      print('  n = ${k.toString().padRight(2)}  sum = ${fixed(geometric, 6)}');
    }
  }
  print(
    '1 / 0.0 = ${1 / 0.0},  double.infinity > 1e308: ${double.infinity > 1e308}',
  );

  // ---------------------------------------------------------------------
  // 8. GREEK LETTERS AT WORK
  //
  // Greek letters are just variable names with conventional meanings:
  //   μ (mu, Greek m)    mean           σ (sigma, Greek s) standard deviation
  //   λ (lambda)         rate           Δ (capital delta, Greek D) difference
  //   α (alpha)          step size      ε (epsilon, Greek e) tiny error/tolerance
  // ---------------------------------------------------------------------
  section('8. Greek letters are variable names with conventions');
  final latencies = [120, 135, 110, 150, 135];
  print('latencies (ms) = $latencies');
  print(
    'μ = mean = ${mean(latencies)},  '
    'σ = standardDeviation(sample: false) = '
    '${fixed(standardDeviation(latencies, sample: false))}',
  );
  print(
    'λ = 3 requests/s:  P(0 requests in a second) = e^(−λ) = '
    '${fixed(poissonProbability(0, 3))}',
  );
  print(
    'Δ latency between first and last = '
    '${latencies.last} − ${latencies.first} = '
    '${latencies.last - latencies.first} ms',
  );
  // Gradient descent on (x − 3)²: x := x − α·f′(x), stop when |Δx| < ε.
  const alpha = 0.25, epsilon = 1e-6;
  var guess = 0.0, steps = 0;
  while (true) {
    final step = alpha * 2 * (guess - 3);
    guess -= step;
    steps++;
    if (step.abs() < epsilon) break;
  }
  print(
    'minimise (x − 3)² with α = $alpha, ε = $epsilon: '
    'x = ${fixed(guess, 6)} after $steps steps',
  );

  // ---------------------------------------------------------------------
  // 9. log, ln, log₂ AND e
  //
  // log_b(x) answers "b to the what is x?". It undoes b^y.
  //   log₂     base 2: bits, halvings, binary search depth.
  //   ln       "logarithmus naturalis": base e = 2.71828…; math.log in Dart.
  //   log      base 10 in engineering, base e in maths papers, base 2 in
  //            CS (inside big-O the base doesn't matter).
  // e is the number (1 + 1/n)^n approaches: 100% growth, compounded
  // continuously.
  // ---------------------------------------------------------------------
  section('9. log, ln, log₂ and e');
  double log2(num v) => math.log(v) / math.ln2;
  double log10(num v) => math.log(v) / math.ln10;
  print('log₂ 1024 = ${log2(1024)}   because 2^10 = 1024');
  print('log₁₀ 1000 = ${fixed(log10(1000), 1)}   because 10^3 = 1000');
  print('ln e = math.log(math.e) = ${math.log(math.e)}');
  print(
    'bits for 1000 ids: ⌈log₂ 1000⌉ = ${log2(1000).ceil()}, '
    'library bitsNeeded(1000) = ${bitsNeeded(1000)}',
  );
  print(
    'binary search over 1,000,000 items: ⌈log₂ 10⁶⌉ = '
    '${log2(1000000).ceil()} comparisons',
  );
  for (final k in [1, 10, 1000, 1000000]) {
    print(
      'n = ${k.toString().padRight(7)}  (1 + 1/n)^n = '
      '${fixed(math.pow(1 + 1 / k, k), 6)}',
    );
  }
  print('e = math.e = ${fixed(math.e, 6)}');

  // ---------------------------------------------------------------------
  // 10. DECODING A WHOLE FORMULA
  //
  //   σ = √( (1/n) Σ_{i=1}^{n} (x_i − μ)² )
  //
  // Read it inside out, like nested function calls:
  //   x_i − μ          each value minus the mean      (subscript = index)
  //   (…)²             squared                         (superscript = power)
  //   Σ_{i=1}^{n}      add them all up                 (for loop)
  //   (1/n)            divide by how many               (an average)
  //   √                square root                     (math.sqrt)
  // ---------------------------------------------------------------------
  section('10. Decoding σ = √((1/n) Σ (x_i − μ)²)');
  final xs = latencies;
  final mu = mean(xs);
  final deviations = [for (var i = 0; i < xs.length; i++) xs[i] - mu];
  final squared = [for (final d in deviations) d * d];
  var total = 0.0;
  for (var i = 0; i < squared.length; i++) {
    total += squared[i];
  }
  final average = total / xs.length;
  final sigma = math.sqrt(average);
  print('μ                 = $mu');
  print('x_i − μ           = $deviations');
  print('(x_i − μ)²        = $squared');
  print('Σ (x_i − μ)²      = $total');
  print('(1/n) Σ …         = $average');
  print('σ = √(…)          = ${fixed(sigma)}');
  print(
    'library standardDeviation(xs, sample: false) = '
    '${fixed(standardDeviation(xs, sample: false))}',
  );

  // ---------------------------------------------------------------------
  // 11. EXERCISE ANSWERS
  // ---------------------------------------------------------------------
  section('11. Exercise answers');
  var backoff = 0;
  for (var i = 1; i <= 4; i++) {
    backoff += 2 * i + 1;
  }
  print('Ex 1: Σ_{i=1}^{4} (2i + 1) = 3 + 5 + 7 + 9 = $backoff s');

  const results = 437, perPage = 20, item = 250;
  print(
    'Ex 2: pages = ⌈$results/$perPage⌉ = ${(results / perPage).ceil()},  '
    'item $item: page ⌊$item/$perPage⌋ + 1 = ${(item / perPage).floor() + 1}, '
    'slot $item mod $perPage = ${item % perPage}',
  );

  final availability = [0.999, 0.995, 0.99];
  var chain = 1.0;
  for (final a in availability) {
    chain *= a;
  }
  print(
    'Ex 3: ∏ a_i = ${availability.join(' · ')} = ${fixed(chain, 6)}  '
    '(downtime ≈ ${fixed((1 - chain) * 365 * 24, 1)} h/year)',
  );

  final shard3 = {
    for (var id = 1; id <= 50; id++)
      if (id % 7 == 3) id,
  };
  print('Ex 4: { x ∈ 1..50 | x mod 7 = 3 } = $shard3,  |S| = ${shard3.length}');

  final codes = [200, 201, 503, 200, 429];
  print(
    'Ex 5: ∀c: c < 500 → ${codes.every((c) => c < 500)} '
    '(witness ${codes.firstWhere((c) => c >= 500)}),  '
    '∃c: c = 429 → ${codes.any((c) => c == 429)},  '
    '∀c: c ≥ 500 ⇒ c = 503 → ${codes.every((c) => c < 500 || c == 503)}',
  );

  double vat(double x) => x * 1.2;
  double discount(double x) => x - 5;
  double vatInverse(double y) => y / 1.2;
  print(
    'Ex 6: (vat ∘ discount)(50) = ${fixed(vat(discount(50)), 2)},  '
    '(discount ∘ vat)(50) = ${fixed(discount(vat(50)), 2)},  '
    'vat⁻¹(54) = ${fixed(vatInverse(54), 2)}',
  );

  print(
    'Ex 7: ⌈log₂ 5000⌉ = ${log2(5000).ceil()},  '
    'bitsNeeded(5000) = ${bitsNeeded(5000)},  '
    'log₂ 5000 = ${fixed(log2(5000))}',
  );

  final ping = [40, 55, 70, 35];
  final pingMean = mean(ping);
  var absTotal = 0.0;
  for (final v in ping) {
    absTotal += (v - pingMean).abs();
  }
  print(
    'Ex 8: μ = $pingMean,  |x_i − μ| = '
    '${[for (final v in ping) (v - pingMean).abs()]},  '
    '(1/n) Σ |x_i − μ| = ${absTotal / ping.length},  '
    'σ = ${fixed(standardDeviation(ping, sample: false))}',
  );
}

int factorial(int n) {
  var result = 1;
  for (var k = 2; k <= n; k++) {
    result *= k;
  }
  return result;
}
