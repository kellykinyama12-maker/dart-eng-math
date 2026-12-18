// Modular arithmetic and RSA for programmers.
//
// Run with: dart run bin/modular_intuition.dart
// Longer write-up: doc/modular-arithmetic.md
//
// THE ONE-LINE VERSION
// Modular arithmetic is CLOCK ARITHMETIC: count up to n, then wrap back to
// 0. Only the remainder matters, so you can throw away the big part after
// every + − × and still get the right answer. RSA is one clever use of
// that: raising to a power e scrambles a number "around the clock", and a
// second power d (built from the secret primes) winds it exactly back.
//
// SECTIONS
//   1. Clock arithmetic: a % n is the remainder.
//   2. The negative-number gotcha: Dart's % vs remainder() vs C/Java.
//   3. a ≡ b (mod n): "same remainder".
//   4. Reduce early: + − × survive taking remainders (no overflow).
//   5. Divides, gcd and Euclid's algorithm.
//   6. Primes and coprime numbers.
//   7. The modular inverse: the number that undoes ×a.
//   8. Fast modular exponentiation: square-and-multiply.
//   9. Fermat's little theorem and Euler's φ, numerically.
//  10. RSA step by step with tiny primes.
//  11. Why toy RSA is not secure.
//  12. Primality testing: Fermat liars and Miller–Rabin.
//  13. Other uses: hash buckets, Luhn, consistent hashing, LCG random numbers.
//  14. Exercise answers.
import 'package:dart_eng_math/dart_eng_math.dart';

void section(String title) => print('\n=== $title ===');

String fixed(num x, [int digits = 4]) => x.toStringAsFixed(digits);

// FNV-1a, a real 32-bit string hash: every step is "mod 2^32".
int fnv1a(String s) {
  const mod32 = 0x100000000;
  var h = 2166136261;
  for (final unit in s.codeUnits) {
    h = ((h ^ unit) * 16777619) % mod32;
  }
  return h;
}

void main() {
  // ---------------------------------------------------------------------
  // 1. CLOCK ARITHMETIC
  //
  // A clock has 12 positions. 14:00 is "2 o'clock" because 14 = 1·12 + 2.
  // For any a and n > 0 there is exactly one way to write
  //     a = q·n + r   with 0 <= r < n
  // q is the quotient (a ~/ n in Dart), r is the remainder (a % n).
  // "a mod n" just means r.
  // ---------------------------------------------------------------------
  section('1. Clock arithmetic: a % n');
  for (final hour in [9, 12, 14, 23, 38]) {
    print(
      '$hour:00 on a 12-hour clock -> ${hour % 12}   '
      '($hour = ${hour ~/ 12}·12 + ${hour % 12})',
    );
  }
  print('17 % 5 = ${17 % 5}   17 ~/ 5 = ${17 ~/ 5}   (17 = 3·5 + 2)');
  print(
    'counting 0..11 % 4: ${[for (var i = 0; i < 12; i++) i % 4]}   '
    '(wraps, never reaches 4)',
  );

  // ---------------------------------------------------------------------
  // 2. NEGATIVE NUMBERS
  //
  // Mathematicians want 0 <= r < n always. Dart's % does that (like
  // Python). C, C++, Java, C#, JavaScript and Go use a remainder that takes
  // the sign of a; Dart exposes that one as a.remainder(n). The two agree
  // for non-negative numbers and differ for negative ones.
  // ---------------------------------------------------------------------
  section('2. Negative numbers: % vs remainder()');
  print('Dart  -7 % 3           = ${-7 % 3}    (always 0..n−1)');
  print(
    'Dart  (-7).remainder(3) = ${(-7).remainder(3)}   (same as C/Java/JS -7 % 3)',
  );
  print(
    'Dart  -7 ~/ 3 = ${-7 ~/ 3} (rounds towards 0): '
    '-7 = 3·(${-7 ~/ 3}) + (${(-7).remainder(3)})',
  );
  print('mathematician:        -7 = 3·(-3) + 2');
  const size = 8;
  const i = 0;
  print('ring buffer of $size, step back from index $i:');
  print('  Dart (i - 1) % size            = ${(i - 1) % size}');
  print(
    '  C/Java-style remainder          = ${(i - 1).remainder(size)}   (crash!)',
  );
  print(
    '  portable fix ((i-1) % n + n) % n = '
    '${((i - 1).remainder(size) + size).remainder(size)}',
  );

  // ---------------------------------------------------------------------
  // 3. CONGRUENCE: a ≡ b (mod n)
  //
  // Three bars, not two. It reads "a is congruent to b modulo n" and means
  // a % n == b % n. Equivalently n divides a − b exactly.
  // ---------------------------------------------------------------------
  section('3. a ≡ b (mod n) means "same remainder"');
  for (final (a, b, n) in [
    (38, 14, 12),
    (2, 14, 12),
    (-1, 11, 12),
    (7, 4, 5),
  ]) {
    print(
      '$a % $n = ${a % n}, $b % $n = ${b % n}   '
      '($a − $b) % $n = ${(a - b) % n}   '
      '-> $a ≡ $b (mod $n)? ${a % n == b % n}',
    );
  }

  // ---------------------------------------------------------------------
  // 4. REDUCE EARLY
  //
  // (a + b) % n == ((a % n) + (b % n)) % n, and the same for − and ×.
  // So you may take % after EVERY step. That keeps numbers small, which
  // matters because a 64-bit int silently wraps around past 2^63.
  // ---------------------------------------------------------------------
  section('4. Reduce early: + − × survive % at every step');
  const a4 = 123456789, b4 = 987654321, n4 = 1000;
  print(
    '(a + b) % n = ${(a4 + b4) % n4}   ((a%n) + (b%n)) % n = ${(a4 % n4 + b4 % n4) % n4}',
  );
  print(
    '(a − b) % n = ${(a4 - b4) % n4}   ((a%n) − (b%n)) % n = ${(a4 % n4 - b4 % n4) % n4}',
  );
  print(
    '(a × b) % n = ${(a4 * b4) % n4}   ((a%n) × (b%n)) % n = ${(a4 % n4 * (b4 % n4)) % n4}',
  );
  const p = 1000000007;
  var naive = 1;
  var reduced = 1;
  for (var k = 0; k < 100; k++) {
    naive *= 3; // overflows long before k = 100
    reduced = reduced * 3 % p;
  }
  final exact = BigInt.from(3).pow(100) % BigInt.from(p);
  print('3^100 mod 1000000007:');
  print('  multiply then % (int overflows) = ${naive % p}   wrong');
  print('  % after every step             = $reduced');
  print('  exact with BigInt              = $exact');
  print('  library modPow(3, 100, p)      = ${modPow(3, 100, p)}');
  const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  final today = DateTime.utc(2026, 12, 14);
  final later = today.add(const Duration(days: 1000));
  print(
    'day of week: today is ${days[today.weekday - 1]}; 1000 % 7 = '
    '${1000 % 7}, so in 1000 days it is ${days[(today.weekday - 1 + 1000) % 7]}'
    '   (DateTime agrees: ${days[later.weekday - 1]})',
  );

  // ---------------------------------------------------------------------
  // 5. DIVIDES AND GCD
  //
  // a | b ("a divides b") means b % a == 0. gcd(a, b) is the largest
  // number dividing both. Euclid: gcd(a, b) = gcd(b, a % b), because
  // a % b = a − q·b, so anything dividing a and b also divides a % b (and
  // back). The numbers shrink fast; stop when the second one hits 0.
  // ---------------------------------------------------------------------
  section('5. Divides and gcd: Euclid as a loop');
  print('3 | 12? ${12 % 3 == 0}   5 | 12? ${12 % 5 == 0}');
  var (x, y) = (1071, 462);
  while (y != 0) {
    print('gcd($x, $y): $x = ${x ~/ y}·$y + ${x % y}');
    (x, y) = (y, x % y);
  }
  print('gcd = $x   library gcd(1071, 462) = ${gcd(1071, 462)}');
  print('lcm(6, 10) = ${lcm(6, 10)}   (jobs every 6 and 10 min coincide)');

  // ---------------------------------------------------------------------
  // 6. PRIMES AND COPRIME
  //
  // A prime has exactly two divisors: 1 and itself. Every whole number > 1
  // is a product of primes in one way only. Two numbers are coprime when
  // they share no prime factor, i.e. gcd = 1 (neither needs to be prime).
  // ---------------------------------------------------------------------
  section('6. Primes and coprime');
  print('primes up to 50: ${primesUpTo(50)}');
  print('360  = ${primeFactors(360).join('·')}');
  print('3233 = ${primeFactors(3233).join('·')}');
  for (final (a, b) in [(8, 15), (8, 12), (17, 3120)]) {
    print('gcd($a, $b) = ${gcd(a, b)} -> coprime? ${gcd(a, b) == 1}');
  }

  // ---------------------------------------------------------------------
  // 7. MODULAR INVERSE
  //
  // There is no "÷" mod n. Instead, a⁻¹ mod n is the number that undoes ×a:
  // a·a⁻¹ ≡ 1 (mod n). It exists exactly when gcd(a, n) = 1. Extended
  // Euclid finds x, y with a·x + n·y = gcd; if gcd = 1, then a·x ≡ 1.
  // ---------------------------------------------------------------------
  section('7. Modular inverse: the number that undoes ×a');
  print(
    '3·k mod 7 for k = 0..6: ${[for (var k = 0; k < 7; k++) 3 * k % 7]}'
    '   -> 3·5 ≡ 1, so 3⁻¹ ≡ 5 (mod 7)',
  );
  print(
    'undo: 4·3 mod 7 = ${4 * 3 % 7}, then ×5: ${4 * 3 % 7 * 5 % 7}   (back to 4)',
  );
  print(
    '4·k mod 6 for k = 0..5: ${[for (var k = 0; k < 6; k++) 4 * k % 6]}'
    '   -> never 1: gcd(4, 6) = ${gcd(4, 6)}, no inverse',
  );
  print('extended Euclid for 17 and 3120 (each row: r = 17·s + 3120·t):');
  // Start with the two trivial rows 3120 = 17·0 + 3120·1, 17 = 17·1 + 3120·0
  // and keep subtracting q copies of the newer row from the older one.
  var (oldR, r) = (3120, 17);
  var (oldS, s) = (0, 1);
  var (oldT, t) = (1, 0);
  String row(int r, int s, int t) =>
      '  r = ${r.toString().padLeft(4)}  s = ${s.toString().padLeft(4)}  '
      't = ${t.toString().padLeft(2)}';
  print(row(oldR, oldS, oldT));
  print(row(r, s, t));
  while (r != 0) {
    final q = oldR ~/ r;
    (oldR, r) = (r, oldR - q * r);
    (oldS, s) = (s, oldS - q * s);
    (oldT, t) = (t, oldT - q * t);
    if (r != 0) print('${row(r, s, t)}   (q = $q)');
  }
  print('17·($oldS) + 3120·($oldT) = ${17 * oldS + 3120 * oldT}');
  print(
    '17⁻¹ mod 3120 = $oldS mod 3120 = ${oldS % 3120}   '
    'library modInverse(17, 3120) = ${modInverse(17, 3120)}',
  );
  print(
    'check: 17·2753 mod 3120 = ${17 * 2753 % 3120}   '
    'extendedGcd(17, 3120) = ${extendedGcd(17, 3120)}',
  );

  // ---------------------------------------------------------------------
  // 8. SQUARE-AND-MULTIPLY
  //
  // b^13 = b^8 · b^4 · b^1 because 13 = 1101 in binary. Square the base
  // once per bit (b, b², b⁴, b⁸ …) and multiply it in when the bit is 1.
  // About log₂(e) squarings instead of e − 1 multiplications.
  // ---------------------------------------------------------------------
  section('8. Fast modular exponentiation: square-and-multiply');
  const base = 7, exp = 13, mod = 11;
  print('$base^$exp mod $mod, exponent in binary = ${exp.toRadixString(2)}');
  var result = 1, b = base % mod, e = exp, power = 1;
  while (e > 0) {
    final bit = e & 1;
    if (bit == 1) result = result * b % mod;
    print(
      '  bit ${bit == 1 ? 1 : 0}: base^$power ≡ ${b.toString().padLeft(2)}'
      '${bit == 1 ? '  multiply in -> result = $result' : '  skip'}',
    );
    b = b * b % mod;
    e >>= 1;
    power *= 2;
  }
  var slow = 1;
  for (var k = 0; k < exp; k++) {
    slow = slow * base % mod;
  }
  print(
    'result = $result   slow loop = $slow   modPow = ${modPow(base, exp, mod)}',
  );
  for (final big in [65537, 1000000, 1000000000000]) {
    print(
      'exponent $big: ${big.bitLength} squarings + '
      '${big.toRadixString(2).replaceAll('0', '').length} multiplies '
      '(vs ${big - 1} for the slow loop)',
    );
  }
  print(
    'modPow(2, 1000000000000, 1000000007) = ${modPow(2, 1000000000000, p)}',
  );

  // ---------------------------------------------------------------------
  // 9. FERMAT AND EULER
  //
  // Fermat's little theorem: if p is prime and p does not divide a, then
  //   a^(p−1) ≡ 1 (mod p).
  // Powers of a cycle round the clock and land on 1 at step p − 1.
  // Euler's φ(n) ("phi", the totient) counts 1..n coprime to n. Euler's
  // theorem: a^φ(n) ≡ 1 (mod n) whenever gcd(a, n) = 1. For a prime p,
  // φ(p) = p − 1, so Fermat is a special case.
  // ---------------------------------------------------------------------
  section('9. Fermat: a^(p−1) ≡ 1 (mod p); Euler: a^φ(n) ≡ 1 (mod n)');
  print('powers a^k mod 7 (k = 1..6):');
  for (var a = 1; a < 7; a++) {
    print('  a = $a: ${[for (var k = 1; k <= 6; k++) modPow(a, k, 7)]}');
  }
  print(
    'mod 15 (not prime), a^14: '
    '${[for (var a = 1; a < 15; a++) modPow(a, 14, 15)]}',
  );
  final coprimeTo12 = [
    for (var a = 1; a <= 12; a++)
      if (gcd(a, 12) == 1) a,
  ];
  print(
    'coprime to 12: $coprimeTo12 -> φ(12) = ${coprimeTo12.length}   '
    'eulerPhi(12) = ${eulerPhi(12)}',
  );
  print(
    'a^4 mod 12 for those: ${[for (final a in coprimeTo12) modPow(a, 4, 12)]}',
  );
  print(
    'φ(7) = ${eulerPhi(7)}   φ(3233) = φ(61·53) = 60·52 = ${eulerPhi(3233)}',
  );

  // ---------------------------------------------------------------------
  // 10. RSA STEP BY STEP
  //
  //   p, q   two secret primes
  //   n = pq        public modulus
  //   φ = (p−1)(q−1)  secret
  //   e  public exponent, coprime to φ
  //   d = e⁻¹ mod φ    private exponent
  //   encrypt c = m^e mod n;  decrypt m = c^d mod n.
  // Why it works: e·d = 1 + k·φ, so m^(ed) = m · (m^φ)^k ≡ m · 1^k = m.
  // ---------------------------------------------------------------------
  section('10. RSA with p = 61, q = 53');
  const rp = 61, rq = 53, re = 17;
  const rn = rp * rq;
  const phi = (rp - 1) * (rq - 1);
  final rd = modInverse(re, phi);
  print(
    'n = p·q = $rn   φ = (p−1)(q−1) = $phi   e = $re   gcd(e, φ) = ${gcd(re, phi)}',
  );
  print('d = e⁻¹ mod φ = $rd   check e·d mod φ = ${re * rd % phi}');
  print('e·d = ${re * rd} = 1 + ${(re * rd - 1) ~/ phi}·$phi');
  const m = 65;
  final c = modPow(m, re, rn);
  print(
    'message m = $m -> cipher c = m^e mod n = $c -> c^d mod n = ${modPow(c, rd, rn)}',
  );
  print('why: m^φ mod n = ${modPow(m, phi, rn)}, so m^(ed) = m·(m^φ)^k ≡ m');
  final key = rsaKeyPair(rp, rq, e: re);
  print('library rsaKeyPair(61, 53, e: 17) = $key');
  print(
    'rsaEncrypt(65) = ${rsaEncrypt(m, key.e, key.n)}   '
    'rsaDecrypt(${rsaEncrypt(m, key.e, key.n)}) = '
    '${rsaDecrypt(rsaEncrypt(m, key.e, key.n), key.d, key.n)}',
  );
  final allOk = [
    for (var msg = 0; msg < rn; msg++)
      modPow(modPow(msg, re, rn), rd, rn) == msg,
  ].every((ok) => ok);
  print('every m in 0..${rn - 1} round-trips: $allOk');

  // ---------------------------------------------------------------------
  // 11. WHY TOY RSA IS NOT SECURE
  //
  // (a) n = 3233 factors instantly, then anyone can compute φ and d.
  // (b) Textbook RSA is deterministic: same letter -> same ciphertext.
  // Real RSA: 2048+ bit n (≈ 617 digits), random padding (OAEP), vetted
  // libraries.
  // ---------------------------------------------------------------------
  section('11. Breaking toy RSA');
  final f = primeFactors(rn);
  final stolenD = modInverse(re, (f[0] - 1) * (f[1] - 1));
  print(
    'attacker factors n: $rn = ${f.join('·')} -> d = $stolenD   '
    'decrypts $c to ${modPow(c, stolenD, rn)}',
  );
  const word = 'HELLO';
  print(
    '"$word" letter by letter: '
    '${[for (final u in word.codeUnits) modPow(u, re, rn)]}'
    '   (both Ls encrypt the same)',
  );
  print(
    'trial division needs up to √n tries: √3233 ≈ 57; '
    'a 2048-bit n has √n ≈ 10^308',
  );

  // ---------------------------------------------------------------------
  // 12. PRIMALITY TESTING
  //
  // Fermat test: if a^(n−1) mod n != 1 then n is certainly NOT prime. If it
  // is 1, n is "probably prime" – but some composites lie (341 for a = 2;
  // Carmichael numbers like 561 for every coprime a). Miller–Rabin adds a
  // check: modulo a prime the only square roots of 1 are 1 and n−1. It
  // walks a^d, a^2d, a^4d … (n − 1 = d·2^s) and catches a fake square root.
  // ---------------------------------------------------------------------
  section('12. Fermat liars and Miller–Rabin');
  for (final n in [7, 11, 15, 21, 341, 561, 1000000007]) {
    print(
      'n = ${n.toString().padRight(10)}  2^(n−1) mod n = '
      '${modPow(2, n - 1, n).toString().padRight(4)}  '
      'factors = ${primeFactors(n).join('·').padRight(10)}  '
      'isPrime = ${isPrime(n)}',
    );
  }
  print(
    '561 with every coprime a: a^560 mod 561 all 1? '
    '${[for (var a = 2; a < 561; a++)
      if (gcd(a, 561) == 1) modPow(a, 560, 561)].every((v) => v == 1)}',
  );
  print('Miller–Rabin on 561: 560 = 35·2^4, square repeatedly from 2^35:');
  var mr = modPow(2, 35, 561);
  final chain = [mr];
  for (var k = 0; k < 4; k++) {
    mr = mr * mr % 561;
    chain.add(mr);
  }
  print('  $chain   67² ≡ 1 but 67 is not ±1 -> composite');
  print(
    'isPrime(2^61 − 1) = ${isPrime((1 << 61) - 1)}   '
    'isPrime(2^61 + 1) = ${isPrime((1 << 61) + 1)}',
  );

  // ---------------------------------------------------------------------
  // 13. OTHER USES
  //
  // Hash buckets: bucket = hash % buckets. If keys share a factor with the
  // bucket count, buckets go unused; a prime count avoids that.
  // Luhn: card numbers are built so a weighted digit sum ≡ 0 (mod 10).
  // Consistent hashing: key % N moves most keys when N changes; a hash
  // ring (positions mod 2^32) moves only about 1/N.
  // LCG random numbers: x = (a·x + c) mod m.
  // ---------------------------------------------------------------------
  section('13. Other uses');
  final keys = [for (var k = 0; k < 40; k += 4) k];
  print('keys $keys');
  print('  % 8 buckets -> ${[for (final k in keys) k % 8]}   (only 2 used)');
  print('  % 7 buckets -> ${[for (final k in keys) k % 7]}   (all 7 used)');

  print(
    'Luhn: luhnIsValid("79927398713") = ${luhnIsValid('79927398713')}   '
    '"79927398710" = ${luhnIsValid('79927398710')}   '
    'luhnCheckDigit("7992739871") = ${luhnCheckDigit('7992739871')}',
  );
  print(
    'Luhn: luhnIsValid("4111 1111 1111 1111") = '
    '${luhnIsValid('4111 1111 1111 1111')}',
  );

  print('fnv1a("hello") = ${fnv1a('hello')}  (a real hash: × and ^, mod 2^32)');
  const keyCount = 10000;
  final names = [for (var k = 0; k < keyCount; k++) 'user-$k'];
  final movedMod = names.where((s) => fnv1a(s) % 4 != fnv1a(s) % 5).length;
  List<(int, int)> ring(int nodes) => [
    for (var node = 0; node < nodes; node++)
      for (var v = 0; v < 100; v++) (fnv1a('node-$node#$v'), node),
  ]..sort((x, y) => x.$1.compareTo(y.$1));
  int owner(List<(int, int)> r, String key) {
    final h = fnv1a(key);
    for (final (pos, node) in r) {
      if (pos >= h) return node;
    }
    return r.first.$2; // wrap around the ring: positions are mod 2^32
  }

  final ring4 = ring(4), ring5 = ring(5);
  final movedRing = names
      .where((s) => owner(ring4, s) != owner(ring5, s))
      .length;
  print('adding a 5th server to 4, $keyCount keys:');
  print('  hash % N    moves ${fixed(100 * movedMod / keyCount, 1)}% of keys');
  print('  hash ring   moves ${fixed(100 * movedRing / keyCount, 1)}% of keys');

  List<int> lcg(int a, int c, int m, int seed, int count) {
    final out = <int>[];
    var x = seed;
    for (var k = 0; k < count; k++) {
      x = (a * x + c) % m;
      out.add(x);
    }
    return out;
  }

  print(
    'LCG x = (5x + 3) mod 16: ${lcg(5, 3, 16, 0, 17)}   (all 16, then repeats)',
  );
  print(
    'LCG x = (4x + 2) mod 16: ${lcg(4, 2, 16, 0, 8)}   (stuck: bad constants)',
  );

  // ---------------------------------------------------------------------
  // 14. EXERCISE ANSWERS
  // ---------------------------------------------------------------------
  section('14. Exercise answers');
  const slots = 12;
  print(
    'Ex 1: (9 + 30) % $slots = ${(9 + 30) % slots}   '
    '(2 - 5) % $slots = ${(2 - 5) % slots}   '
    '(2 - 5).remainder($slots) = ${(2 - 5).remainder(slots)}',
  );

  final deploy = DateTime.utc(2026, 12, 16);
  final deployLater = deploy.add(const Duration(days: 250));
  print(
    'Ex 2: ${days[deploy.weekday - 1]} + 250 days: 250 % 7 = ${250 % 7} -> '
    '${days[(deploy.weekday - 1 + 250) % 7]}   '
    '(DateTime agrees: ${days[deployLater.weekday - 1]})',
  );

  print(
    'Ex 3: gcd(840, 612) = ${gcd(840, 612)} cm tiles, '
    '${840 ~/ gcd(840, 612)}·${612 ~/ gcd(840, 612)} = '
    '${(840 ~/ gcd(840, 612)) * (612 ~/ gcd(840, 612))} tiles   '
    'lcm(18, 30) = ${lcm(18, 30)} frames',
  );

  const hashKey = 'consistent-hashing-key';
  var hashNaive = 0, hashReduced = 0;
  var hashExact = BigInt.zero;
  for (final unit in hashKey.codeUnits) {
    hashNaive = hashNaive * 131 + unit;
    hashReduced = (hashReduced * 131 + unit) % p;
    hashExact = hashExact * BigInt.from(131) + BigInt.from(unit);
  }
  print(
    'Ex 4: "$hashKey" (${hashKey.length} chars): reduce every step = '
    '$hashReduced   exact BigInt % p = ${hashExact % BigInt.from(p)}   '
    'no reduction then % p = ${hashNaive % p}   '
    '(exact h has ${hashExact.bitLength} bits)',
  );

  print(
    'Ex 5: luhnCheckDigit("8675309") = ${luhnCheckDigit('8675309')}   '
    'luhnIsValid("86753092") = ${luhnIsValid('86753092')}',
  );

  final inv7 = modInverse(7, 26);
  print(
    'Ex 6: 7⁻¹ mod 26 = $inv7   7·$inv7 mod 26 = ${7 * inv7 % 26}   '
    'unscramble 11 -> 11·$inv7 mod 26 = ${11 * inv7 % 26}   '
    'check ${11 * inv7 % 26}·7 mod 26 = ${11 * inv7 % 26 * 7 % 26}   '
    'gcd(13, 26) = ${gcd(13, 26)}',
  );

  const fermatExp = 200;
  print(
    'Ex 7: $fermatExp = ${fermatExp.toRadixString(2)}₂: '
    '${fermatExp.bitLength} squarings + '
    '${fermatExp.toRadixString(2).replaceAll('0', '').length} multiplies   '
    '200 % 12 = ${200 % 12}   3^200 mod 13 = ${modPow(3, 200, 13)}   '
    '3^8 mod 13 = ${modPow(3, 8, 13)}   '
    'φ(100) = ${eulerPhi(100)}   7^402 mod 100 = ${modPow(7, 402, 100)}',
  );

  final toy = rsaKeyPair(11, 17, e: 7);
  final toyC = rsaEncrypt(42, toy.e, toy.n);
  print(
    'Ex 8: rsaKeyPair(11, 17, e: 7) = $toy   φ = ${10 * 16}   '
    'c = 42^7 mod 187 = $toyC   c^d mod 187 = ${rsaDecrypt(toyC, toy.d, toy.n)}',
  );
}
