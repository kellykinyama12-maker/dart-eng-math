# Number theory

Source: [lib/number_theory.dart](../lib/number_theory.dart) ·
Tour: [bin/modules_example.dart](../bin/modules_example.dart) ·
Further reading: *Mathematics for Computer Science* (MIT, number theory and
recurrences chapters), in [references/](../references/README.md)

> New to mod, ≡ or RSA? Start with
> [modular-arithmetic.md](modular-arithmetic.md).

Number theory is the maths of integers: divisibility, primes and modular
arithmetic. It underpins **cryptography, hashing, checksums, random number
generators and scheduling**.

## Divisibility

| Function | Algorithm | Cost | Use |
|---|---|---|---|
| `gcd(a, b)` | Euclid: `(a, b) = (b, a % b)` until `b == 0` | $O(\log\min(a,b))$ | reducing fractions, aspect ratios |
| `lcm(a, b)` | $a / \gcd(a,b) \cdot b$ (divide first to avoid overflow) | same | when do jobs every 6 min and every 10 min coincide? every 30 min |
| `extendedGcd(a, b)` | also returns $x, y$ with $ax + by = \gcd$ | same | modular inverses, Diophantine equations |

Euclid's algorithm terminates quickly because the remainders shrink at least
as fast as the Fibonacci numbers.

## Modular arithmetic: clock maths

$a \bmod m$ wraps numbers into $0..m-1$, like a ring buffer index or a hash
bucket. Modular arithmetic keeps big computations small: you can reduce
after every operation without changing the final remainder.

| Function | Notes |
|---|---|
| `modPow(base, exp, m)` | **square-and-multiply**: $O(\log\text{exp})$ multiplications instead of exp |
| `modInverse(a, m)` | $x$ with $ax \equiv 1 \pmod m$, via extended Euclid. Exists only when $\gcd(a, m) = 1$ |
| `chineseRemainder(rs, ms)` | rebuild $x$ from its remainders mod coprime moduli |

### Square-and-multiply

Walk the exponent's bits. Square the base at each bit, and multiply it into
the result when the bit is 1:

```dart
while (e > 0) {
  if (e.isOdd) result = result * b % m;
  b = b * b % m;
  e >>= 1;
}
```

$2^{1000000}$ takes 20 squarings. The same idea powers `Matrix.pow`,
fast Fibonacci and exponentiation by squaring in every crypto library.

**Overflow handling:** `a * b` overflows a 64-bit int once both exceed about
$3\times10^9$. The library multiplies with plain `int` below that bound and
switches to `BigInt` above it, so `modPow` and `isPrime` are correct for the
full 64-bit range.

## Primes

| Function | Algorithm | Cost |
|---|---|---|
| `isPrime(n)` | deterministic **Miller–Rabin** with the first 12 prime bases | $O(\log^3 n)$; exact for all 64-bit ints |
| `primesUpTo(limit)` | **Sieve of Eratosthenes** | $O(n\log\log n)$ time, $O(n)$ memory |
| `primeFactors(n)` | trial division up to $\sqrt n$ | $O(\sqrt n)$ |
| `eulerPhi(n)` | $n\prod_{p\mid n}(1 - 1/p)$ | via factorisation |

**Miller–Rabin** builds on Fermat's little theorem ($a^{p-1} \equiv 1 \bmod p$
for prime $p$) with an extra square-root check. It catches composites that
fool the plain Fermat test. Randomised versions with many bases are how
cryptographic libraries generate 2048-bit primes. The fixed bases used here
are *proven* sufficient for every $n < 3.3\times10^{24}$.

**Where primes show up:** hash table sizes (prime moduli spread keys
evenly), polynomial rolling hashes (Rabin–Karp, which often uses the
Mersenne prime $2^{61}-1$), and pseudo-random generators.

## RSA in five lines (for learning only)

```dart
final key = rsaKeyPair(61, 53, e: 17); // n = 3233, d = 2753
final c = rsaEncrypt(42, key.e, key.n); // 42^e mod n
rsaDecrypt(c, key.d, key.n);            // c^d mod n == 42
```

1. Pick primes $p, q$. Public modulus $n = pq$.
2. $\varphi(n) = (p-1)(q-1)$.
3. Public exponent $e$ (commonly 65537), private $d = e^{-1} \bmod \varphi(n)$.
4. Encrypt $c = m^e \bmod n$. Decrypt $m = c^d \bmod n$.

It works because $m^{ed} \equiv m \pmod n$ (Euler's theorem). It's secure
because recovering $d$ requires factoring $n$.

> **Never use this for real security.** Real RSA needs 2048+ bit primes,
> padding (OAEP/PSS), constant-time arithmetic and a vetted library. Use
> `package:cryptography` or your platform's crypto APIs.

## Recurrences and counting

| Function | Notes |
|---|---|
| `fibonacci(n)` | exact `BigInt` by **fast doubling**, $O(\log n)$ multiplications. `fibonacci(1000)` is instant |
| `bitsNeeded(count)` | $\lceil\log_2 \text{count}\rceil$: bits for an ID, enum or bitfield. 10 million users need 24 bits |
| `collisionProbability(items, space)` | **birthday problem**, computed in log space for stability |

Fast doubling uses
$F_{2k} = F_k(2F_{k+1} - F_k)$ and $F_{2k+1} = F_k^2 + F_{k+1}^2$. It is the
matrix-power method ([linear-algebra.md](linear-algebra.md)) with the
redundant work removed.

**Choosing ID sizes:** `collisionProbability(77000, pow(2, 32))` ≈ 50%. With
only 77k random 32-bit IDs you have a coin-flip chance of a duplicate. The
rule of thumb is that collisions become likely around $\sqrt{\text{space}}$
items, so 64-bit random IDs are safe to about 10⁸ items and 128-bit UUIDs
to astronomically many.
