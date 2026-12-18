// The binomial theorem and n-choose-k for programmers.
//
// Run with: dart run bin/binomial_intuition.dart
// Longer write-up: doc/binomial-from-scratch.md
//
// THE ONE-LINE VERSION
// "n choose k" counts the ways to pick k things out of n when order doesn't
// matter. Expanding (a + b)^n means choosing a or b from each of n brackets,
// so the number of terms with k b's is exactly n choose k:
//   (a + b)^n = Σ C(n, k) · a^(n−k) · b^k
//
// SECTIONS
//   1. n! counts orderings (and why 0! = 1).
//   2. Permutations nPk: ordered picks, like podium places.
//   3. Combinations C(n, k): ordered picks ÷ k! repeats.
//   4. Brute force: count subsets with bitmasks.
//   5. Pascal's triangle as a DP table: item n is in, or it isn't.
//   6. Expanding (a + b)^n by hand: 2^n choices, grouped.
//   7. The binomial theorem, checked with numbers.
//   8. Consequence: Σ C(n, k) = 2^n.
//   9. Consequence: (1 + x)^n ≈ 1 + nx for small x.
//  10. The binomial distribution: flaky tests and replicas, simulated.
//  11. Overflow: factorials vs the multiplicative nCr.
//  12. Exercise answers.
import 'dart:math' as math;

import 'package:dart_eng_math/dart_eng_math.dart';

void section(String title) => print('\n=== $title ===');

String fixed(num x, [int digits = 4]) => x.toStringAsFixed(digits);

/// n! with plain 64-bit ints: overflows silently past 20!.
int factorial(int n) {
  var result = 1;
  for (var i = 2; i <= n; i++) {
    result *= i;
  }
  return result;
}

/// Every ordering of [items], built recursively.
List<List<String>> orderings(List<String> items) {
  if (items.isEmpty) return [[]];
  return [
    for (var i = 0; i < items.length; i++)
      for (final rest in orderings([...items]..removeAt(i)))
        [items[i], ...rest],
  ];
}

int popCount(int x) {
  var count = 0;
  while (x != 0) {
    count += x & 1;
    x >>= 1;
  }
  return count;
}

void main() {
  // ---------------------------------------------------------------------
  // 1. n! COUNTS ORDERINGS
  //
  // Arrange 3 songs in a playlist: 3 choices for the first slot, then 2,
  // then 1. That's 3 · 2 · 1 = 3! ("3 factorial") = 6 orderings.
  // n! = n · (n−1) · … · 1. Going down a row: n! = n · (n−1)!, so
  // 1! = 1 · 0! forces 0! = 1. There is exactly one way to arrange
  // nothing: the empty playlist.
  // ---------------------------------------------------------------------
  section('1. n! counts orderings');
  final songs = ['A', 'B', 'C'];
  final all = orderings(songs);
  print('orderings of $songs: ${all.map((o) => o.join()).join(' ')}');
  print('count = ${all.length}   3! = ${factorial(3)}');
  print(
    'orderings of []: ${orderings([])}   count = ${orderings([]).length}'
    '   0! = ${factorial(0)}',
  );
  for (var n = 0; n <= 10; n++) {
    print('$n! = ${factorial(n)}');
  }

  // ---------------------------------------------------------------------
  // 2. PERMUTATIONS nPk: ORDERED PICKS
  //
  // 8 runners, 3 podium places (gold, silver, bronze). 8 choices for gold,
  // 7 for silver, 6 for bronze: 8 · 7 · 6 = 336. That's n! with the last
  // (n−k)! factors chopped off: nPk = n! / (n−k)!.
  // ---------------------------------------------------------------------
  section('2. Permutations nPk = n! / (n−k)!: podium places');
  var podiums = 0;
  for (var gold = 0; gold < 8; gold++) {
    for (var silver = 0; silver < 8; silver++) {
      for (var bronze = 0; bronze < 8; bronze++) {
        if (gold != silver && silver != bronze && gold != bronze) podiums++;
      }
    }
  }
  print('brute-force podiums from 8 runners = $podiums');
  print('8 · 7 · 6 = ${8 * 7 * 6}');
  print(
    '8! / 5! = ${factorial(8)} / ${factorial(5)} = '
    '${factorial(8) ~/ factorial(5)}',
  );

  // ---------------------------------------------------------------------
  // 3. COMBINATIONS: DIVIDE OUT THE REPEATS
  //
  // Picking 2 reviewers from {A, B, C, D}: ordered picks give 4 · 3 = 12,
  // but AB and BA are the same pair. Every set of k shows up k! times (its
  // orderings, section 1). So
  //   C(n, k) = nPk / k! = n! / (k! (n−k)!)
  // ---------------------------------------------------------------------
  section('3. Combinations C(n, k) = n! / (k! (n−k)!)');
  final people = ['A', 'B', 'C', 'D'];
  final ordered = [
    for (final x in people)
      for (final y in people)
        if (x != y) '$x$y',
  ];
  print('ordered pairs (${ordered.length}): ${ordered.join(' ')}');
  final sets = {for (final pair in ordered) (pair.split('')..sort()).join()};
  print('as sets (${sets.length}): ${sets.join(' ')}');
  print('12 / 2! = ${12 ~/ factorial(2)}   nCr(4, 2) = ${nCr(4, 2)}');
  print(
    'podium: 336 / 3! = ${336 ~/ factorial(3)}   nCr(8, 3) = '
    '${nCr(8, 3)}',
  );

  // ---------------------------------------------------------------------
  // 4. BRUTE FORCE WITH BITMASKS
  //
  // Each integer 0 .. 2^n − 1 is a subset of n items: bit i set means
  // "item i is in". Count the masks with exactly k bits set.
  // ---------------------------------------------------------------------
  section('4. Brute force: count subsets with bitmasks');
  const n4 = 5;
  final counts = List.filled(n4 + 1, 0);
  for (var mask = 0; mask < (1 << n4); mask++) {
    counts[popCount(mask)]++;
  }
  print('n = $n4: masks 0..${(1 << n4) - 1}');
  for (var k = 0; k <= n4; k++) {
    print(
      'k = $k  masks with $k bits set = ${counts[k]}   nCr($n4, $k) = '
      '${nCr(n4, k)}',
    );
  }
  final pairs = [
    for (var mask = 0; mask < (1 << 4); mask++)
      if (popCount(mask) == 2)
        '${mask.toRadixString(2).padLeft(4, '0')}=${[for (var i = 0; i < 4; i++)
          if (mask & (1 << i) != 0) people[i]].join()}',
  ];
  print('4 people, k = 2: ${pairs.join(' ')}');

  // ---------------------------------------------------------------------
  // 5. PASCAL'S TRIANGLE IS A DP TABLE
  //
  // Look at item n. Either it's in the subset (choose k−1 more from the
  // other n−1) or it isn't (choose all k from the other n−1):
  //   C(n, k) = C(n−1, k−1) + C(n−1, k),  with C(n, 0) = C(n, n) = 1.
  // ---------------------------------------------------------------------
  section("5. Pascal's triangle: C(n,k) = C(n−1,k−1) + C(n−1,k)");
  const rows = 6;
  final table = <List<int>>[
    [1],
  ];
  for (var n = 1; n <= rows; n++) {
    final prev = table[n - 1];
    table.add([
      for (var k = 0; k <= n; k++)
        (k == 0 || k == n) ? 1 : prev[k - 1] + prev[k],
    ]);
  }
  for (var n = 0; n <= rows; n++) {
    final row = table[n].map((v) => v.toString().padLeft(3)).join(' ');
    print('${' ' * (2 * (rows - n))}$row');
  }
  print(
    'matches pascalTriangle($rows): '
    '${table.toString() == pascalTriangle(rows).toString()}',
  );
  print(
    'C(5, 2) = C(4, 1) + C(4, 2) = ${nCr(4, 1)} + ${nCr(4, 2)} = '
    '${nCr(5, 2)}',
  );

  // ---------------------------------------------------------------------
  // 6. EXPANDING (a + b)^n BY HAND
  //
  // (a + b)(a + b)(a + b): each term of the expansion picks a or b from
  // every bracket. That's 2^3 = 8 picks. Group them by how many b's they
  // used: the group with k b's has C(3, k) members.
  // ---------------------------------------------------------------------
  section('6. Expanding (a + b)^n: one pick per bracket');
  for (final n in [2, 3]) {
    final groups = <int, List<String>>{};
    for (var mask = 0; mask < (1 << n); mask++) {
      final word = [
        for (var i = n - 1; i >= 0; i--) mask & (1 << i) != 0 ? 'b' : 'a',
      ].join();
      groups.putIfAbsent(popCount(mask), () => []).add(word);
    }
    print('n = $n: ${1 << n} picks');
    for (var k = 0; k <= n; k++) {
      print(
        '  $k b\'s: ${groups[k]!.join(' ').padRight(12)} '
        'count = ${groups[k]!.length}   C($n, $k) = ${nCr(n, k)}',
      );
    }
  }
  print('library: (x + 1)^2 = ${binomialExpansionString(1, 1, 2)}');
  print('library: (x + 1)^3 = ${binomialExpansionString(1, 1, 3)}');

  // ---------------------------------------------------------------------
  // 7. THE BINOMIAL THEOREM, CHECKED
  //
  //   (a + b)^n = Σ_{k=0}^{n} C(n, k) · a^(n−k) · b^k
  // Σ is a for-loop over k. Try a = 2, b = 3, n = 5: should be 5^5.
  // ---------------------------------------------------------------------
  section('7. The binomial theorem: Σ C(n,k) a^(n−k) b^k');
  const a = 2, b = 3, n7 = 5;
  var total = 0;
  for (var k = 0; k <= n7; k++) {
    final term =
        nCr(n7, k) * math.pow(a, n7 - k).toInt() * math.pow(b, k).toInt();
    total += term;
    print(
      'k = $k: C($n7,$k)·$a^${n7 - k}·$b^$k = ${nCr(n7, k)}·'
      '${math.pow(a, n7 - k)}·${math.pow(b, k)} = $term',
    );
  }
  print('sum = $total   (2 + 3)^5 = ${math.pow(a + b, n7)}');
  print('library: (2x + 3)^4 = ${binomialExpansionString(2, 3, 4)}');

  // ---------------------------------------------------------------------
  // 8. Σ C(n, k) = 2^n
  //
  // Put a = b = 1: (1 + 1)^n = Σ C(n, k). Or: every subset has some size
  // k, so adding up the subsets of each size counts all 2^n subsets.
  // ---------------------------------------------------------------------
  section('8. Row sums: Σ C(n, k) = 2^n');
  for (final n in [0, 1, 2, 3, 4, 5, 10, 20]) {
    final row = pascalRow(n);
    print(
      'n = ${n.toString().padLeft(2)}  sum of row = '
      '${row.reduce((x, y) => x + y)}   2^n = ${1 << n}',
    );
  }

  // ---------------------------------------------------------------------
  // 9. (1 + x)^n ≈ 1 + nx FOR SMALL x
  //
  // In the expansion, term k has x^k. If x = 0.01, x^2 = 0.0001: tiny.
  // So keep k = 0 and k = 1: 1 + C(n,1)·x = 1 + nx.
  // ---------------------------------------------------------------------
  section('9. Small x: (1 + x)^n ≈ 1 + nx');
  for (final (x, n) in [
    (0.01, 5),
    (0.01, 12),
    (0.02, 10),
    (-0.001, 5),
    (0.05, 20),
  ]) {
    final exact = math.pow(1 + x, n);
    print(
      '(1 ${x < 0 ? '−' : '+'} ${x.abs()})^$n: exact = ${fixed(exact, 5)}   1 + nx = '
      '${fixed(binomialApproximation(x, n), 5)}   with x² term = '
      '${fixed(binomialSeries(x, n, terms: 3), 5)}   error of 1 + nx = '
      '${fixed(100 * binomialApproximationError(x, n), 2)}%',
    );
  }

  // ---------------------------------------------------------------------
  // 10. THE BINOMIAL DISTRIBUTION
  //
  // n independent trials, each "succeeds" with probability p.
  // One particular pattern with k successes has probability
  // p^k (1−p)^(n−k). There are C(n, k) such patterns (which k trials).
  //   P(k successes) = C(n, k) p^k (1−p)^(n−k)
  // Flaky test: fails 5% of runs, CI runs it 20 times a day.
  // Replicas: 5 replicas, each up 90% of the time, need 3 up (quorum).
  // ---------------------------------------------------------------------
  section('10. Binomial distribution: flaky test, 20 runs, p = 0.05');
  const runs = 20, pFail = 0.05, trials = 100000;
  final random = math.Random(42);
  final hist = List.filled(runs + 1, 0);
  for (var t = 0; t < trials; t++) {
    var fails = 0;
    for (var r = 0; r < runs; r++) {
      if (random.nextDouble() < pFail) fails++;
    }
    hist[fails]++;
  }
  for (var k = 0; k <= 4; k++) {
    final byHand =
        nCr(runs, k) * math.pow(pFail, k) * math.pow(1 - pFail, runs - k);
    print(
      'k = $k fails: C(20,$k)·0.05^$k·0.95^${runs - k} = '
      '${fixed(byHand)}   binomialProbability = '
      '${fixed(binomialProbability(runs, k, pFail))}   simulated = '
      '${fixed(hist[k] / trials)}',
    );
  }
  final simAtLeast1 = 1 - hist[0] / trials;
  print(
    'P(at least 1 failure) = 1 − 0.95^20 = '
    '${fixed(1 - math.pow(0.95, 20))}   binomialAtLeast = '
    '${fixed(binomialAtLeast(runs, 1, pFail))}   simulated = '
    '${fixed(simAtLeast1)}',
  );
  print('mean failures n·p = ${fixed(binomialMean(runs, pFail), 2)}');

  section('10b. k-of-n replicas: 5 replicas at 90%, need 3 up');
  const pUp = 0.9;
  var quorumOk = 0;
  for (var t = 0; t < trials; t++) {
    var up = 0;
    for (var r = 0; r < 5; r++) {
      if (random.nextDouble() < pUp) up++;
    }
    if (up >= 3) quorumOk++;
  }
  for (var k = 0; k <= 5; k++) {
    print(
      'exactly $k up: C(5,$k)·0.9^$k·0.1^${5 - k} = '
      '${fixed(binomialProbability(5, k, pUp), 5)}',
    );
  }
  print(
    'P(at least 3 up) = ${fixed(kOutOfNReliability(3, 5, pUp), 5)}'
    '   simulated = ${fixed(quorumOk / trials, 5)}',
  );
  print(
    'one replica alone = ${fixed(pUp, 5)}   all 5 needed = '
    '${fixed(math.pow(pUp, 5), 5)}',
  );

  // ---------------------------------------------------------------------
  // 11. OVERFLOW
  //
  // A 64-bit int holds up to about 9.2 × 10^18. 20! fits, 21! doesn't and
  // silently wraps around. So n!/(k!(n−k)!) breaks for n > 20 even when
  // the answer is small. The multiplicative form
  //   C(n, k) = (n−k+1)/1 · (n−k+2)/2 · … · n/k
  // keeps every intermediate a (small) binomial coefficient.
  // ---------------------------------------------------------------------
  section('11. Overflow: factorials vs multiplicative nCr');
  print('20! = ${factorial(20)}');
  print('21! = ${factorial(21)}   (wrapped around!)');
  print(
    'C(25, 3) via factorials = '
    '${factorial(25) ~/ (factorial(3) * factorial(22))}   nCr(25, 3) = '
    '${nCr(25, 3)}',
  );
  var running = 1;
  final steps = <int>[];
  for (var i = 1; i <= 3; i++) {
    running = running * (25 - 3 + i) ~/ i;
    steps.add(running);
  }
  print('multiplicative steps for C(25, 3): $steps');
  print('nCr(66, 33) = ${nCr(66, 33)}');
  try {
    nCr(68, 34);
  } on ArgumentError catch (e) {
    print('nCr(68, 34) -> ${e.message}');
  }
  print('nCrBig(68, 34) = ${nCrBig(68, 34)}');
  print(
    'logNCr(1000000, 500000) = ${fixed(logNCr(1000000, 500000), 1)}'
    '   (C is about 10^${(logNCr(1000000, 500000) / math.ln10).floor()})',
  );

  // ---------------------------------------------------------------------
  // 12. EXERCISE ANSWERS
  //
  // Every numeric answer in the "Exercises" section of the doc page.
  // ---------------------------------------------------------------------
  section('12. Exercise answers');
  print('Ex 1: orderings of 6 deploys = ${factorial(6)}');
  final podium = 10 * 9 * 8;
  print(
    'Ex 2: podium (ordered) = $podium   finalists (unordered) = '
    '${nCr(10, 3)}   ratio = ${podium ~/ nCr(10, 3)}',
  );
  print(
    'Ex 3: flag pairs = ${nCr(12, 2)}   flag triples = ${nCr(12, 3)}'
    '   all on/off configs = ${1 << 12}',
  );
  print(
    'Ex 4: pascalRow(7) = ${pascalRow(7)}   '
    'coefficient of x^3 in (2x - 1)^5 = ${coefficientOf(2, -1, 5, 3)}',
  );
  print(
    'Ex 5: 20 layers at +0.3%: estimate = '
    '${fixed(binomialApproximation(0.003, 20), 5)}   exact = '
    '${fixed(math.pow(1.003, 20), 5)}',
  );
  print(
    'Ex 6: P(flaky test fails at least once in 30 runs) = '
    '${fixed(binomialAtLeast(30, 1, 0.02))}   check 1 - 0.98^30 = '
    '${fixed(1 - math.pow(0.98, 30))}',
  );
  print(
    'Ex 7: P(at least 4 of 7 replicas up) = '
    '${fixed(kOutOfNReliability(4, 7, 0.95), 6)}   '
    'P(all 7 up) = ${fixed(math.pow(0.95, 7), 6)}',
  );
  print(
    'Ex 8: C(30, 15) via factorials = '
    '${factorial(30) ~/ (factorial(15) * factorial(15))}   nCr(30, 15) = '
    '${nCr(30, 15)}   nCrBig(100, 50) = ${nCrBig(100, 50)}',
  );
}
