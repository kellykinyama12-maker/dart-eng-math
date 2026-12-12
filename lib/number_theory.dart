import 'dart:math' as math;

/// Greatest common divisor (Euclid's algorithm), always >= 0.
int gcd(int a, int b) {
  a = a.abs();
  b = b.abs();
  while (b != 0) {
    (a, b) = (b, a % b);
  }
  return a;
}

/// Least common multiple, e.g. when two periodic jobs next coincide.
int lcm(int a, int b) => a == 0 || b == 0 ? 0 : (a ~/ gcd(a, b) * b).abs();

/// Extended Euclid: returns gcd and Bézout coefficients with a·x + b·y = gcd.
({int gcd, int x, int y}) extendedGcd(int a, int b) {
  var (oldR, r) = (a, b);
  var (oldS, s) = (1, 0);
  var (oldT, t) = (0, 1);
  while (r != 0) {
    final q = oldR ~/ r;
    (oldR, r) = (r, oldR - q * r);
    (oldS, s) = (s, oldS - q * s);
    (oldT, t) = (t, oldT - q * t);
  }
  return oldR < 0
      ? (gcd: -oldR, x: -oldS, y: -oldT)
      : (gcd: oldR, x: oldS, y: oldT);
}

// Products of two values below this bound fit in a 64-bit int.
const int _safeMulBound = 3037000499;

int _mulMod(int a, int b, int m) => m <= _safeMulBound
    ? a * b % m
    : (BigInt.from(a) * BigInt.from(b) % BigInt.from(m)).toInt();

/// base^exponent mod modulus by square-and-multiply, O(log exponent).
int modPow(int base, int exponent, int modulus) {
  if (modulus < 1) {
    throw ArgumentError.value(modulus, 'modulus', 'must be >= 1');
  }
  if (exponent < 0) {
    return modPow(modInverse(base, modulus), -exponent, modulus);
  }
  if (modulus == 1) return 0;
  var result = 1;
  var b = base % modulus;
  var e = exponent;
  while (e > 0) {
    if (e.isOdd) result = _mulMod(result, b, modulus);
    b = _mulMod(b, b, modulus);
    e >>= 1;
  }
  return result;
}

/// x with a·x ≡ 1 (mod m). Throws if gcd(a, m) != 1.
int modInverse(int a, int m) {
  final r = extendedGcd(a % m, m);
  if (r.gcd != 1) throw ArgumentError('$a has no inverse modulo $m');
  return r.x % m;
}

/// Deterministic Miller–Rabin primality test for all 64-bit integers.
bool isPrime(int n) {
  if (n < 2) return false;
  const smallPrimes = [2, 3, 5, 7, 11, 13, 17, 19, 23, 29, 31, 37];
  for (final p in smallPrimes) {
    if (n % p == 0) return n == p;
  }
  var d = n - 1, s = 0;
  while (d.isEven) {
    d >>= 1;
    s++;
  }
  // These witnesses are sufficient for every n < 3.3·10^24.
  witnessLoop:
  for (final a in smallPrimes) {
    var x = modPow(a, d, n);
    if (x == 1 || x == n - 1) continue;
    for (var r = 1; r < s; r++) {
      x = _mulMod(x, x, n);
      if (x == n - 1) continue witnessLoop;
    }
    return false;
  }
  return true;
}

/// All primes <= [limit] by the Sieve of Eratosthenes, O(n log log n).
List<int> primesUpTo(int limit) {
  if (limit < 2) return [];
  final composite = List<bool>.filled(limit + 1, false);
  for (var i = 2; i * i <= limit; i++) {
    if (!composite[i]) {
      for (var j = i * i; j <= limit; j += i) {
        composite[j] = true;
      }
    }
  }
  return [
    for (var i = 2; i <= limit; i++)
      if (!composite[i]) i,
  ];
}

/// Prime factors with multiplicity, e.g. 360 -> [2, 2, 2, 3, 3, 5].
List<int> primeFactors(int n) {
  if (n < 1) throw ArgumentError.value(n, 'n', 'must be >= 1');
  final factors = <int>[];
  for (var p = 2; p * p <= n; p++) {
    while (n % p == 0) {
      factors.add(p);
      n ~/= p;
    }
  }
  if (n > 1) factors.add(n);
  return factors;
}

/// Euler's totient φ(n): count of 1..n coprime to n.
int eulerPhi(int n) {
  var result = n;
  for (final p in primeFactors(n).toSet()) {
    result = result ~/ p * (p - 1);
  }
  return result;
}

/// Smallest x >= 0 with x ≡ remainders[i] (mod moduli[i]) for pairwise
/// coprime moduli (Chinese Remainder Theorem).
int chineseRemainder(List<int> remainders, List<int> moduli) {
  if (remainders.length != moduli.length) {
    throw ArgumentError('remainders and moduli must have the same length');
  }
  var x = 0, m = 1;
  for (var i = 0; i < moduli.length; i++) {
    final mi = moduli[i];
    if (gcd(m, mi) != 1) throw ArgumentError('Moduli must be pairwise coprime');
    // Solve x + m·t ≡ r_i (mod m_i) for t.
    final t = _mulMod(
      ((remainders[i] - x) % mi + mi) % mi,
      modInverse(m % mi, mi),
      mi,
    );
    x += m * t;
    m *= mi;
  }
  return x % m;
}

/// Textbook RSA key pair from two primes. **For learning only**: real RSA
/// needs 2048+ bit primes, padding (OAEP) and a vetted crypto library.
({int n, int e, int d}) rsaKeyPair(int p, int q, {int e = 65537}) {
  if (!isPrime(p) || !isPrime(q) || p == q) {
    throw ArgumentError('p and q must be distinct primes');
  }
  final phi = (p - 1) * (q - 1);
  return (n: p * q, e: e, d: modInverse(e, phi));
}

int rsaEncrypt(int message, int e, int n) => modPow(message, e, n);

int rsaDecrypt(int cipher, int d, int n) => modPow(cipher, d, n);

/// n-th Fibonacci number exactly, by fast doubling in O(log n):
/// F(2k) = F(k)·(2F(k+1) − F(k)),  F(2k+1) = F(k)² + F(k+1)².
BigInt fibonacci(int n) {
  if (n < 0) throw ArgumentError.value(n, 'n', 'must be >= 0');
  (BigInt, BigInt) fib(int k) {
    if (k == 0) return (BigInt.zero, BigInt.one);
    final (a, b) = fib(k >> 1);
    final c = a * (b * BigInt.two - a);
    final d = a * a + b * b;
    return k.isEven ? (c, d) : (d, c + d);
  }

  return fib(n).$1;
}

/// Number of bits needed to represent [count] distinct values: ⌈log₂ count⌉.
int bitsNeeded(int count) {
  if (count < 1) throw ArgumentError.value(count, 'count', 'must be >= 1');
  return count == 1 ? 0 : (count - 1).bitLength;
}

/// Probability of at least one collision when [items] random values are
/// drawn from [space] equally likely values (birthday problem), computed
/// stably as 1 − Π(1 − i/space).
double collisionProbability(int items, num space) {
  var logNoCollision = 0.0;
  for (var i = 1; i < items; i++) {
    logNoCollision += math.log(1 - i / space);
  }
  return 1 - math.exp(logNoCollision);
}
