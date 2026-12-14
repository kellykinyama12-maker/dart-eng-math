# Binomial coefficients

Source: [lib/binomial.dart](../lib/binomial.dart) ·
Tour: [bin/binomial_example.dart](../bin/binomial_example.dart) ·
Applications: [binomial-applications.md](binomial-applications.md),
[cs-examples.md](cs-examples.md)

> New to n!, n-choose-k or the binomial theorem? Start with
> [binomial-from-scratch.md](binomial-from-scratch.md).

## `nCr(n, k)`: counting subsets

$\binom{n}{k}$ is the number of **k-element subsets of an n-element set**, or
equivalently the number of **n-bit strings with exactly k ones**.

```dart
nCr(5, 2) // 10: {ab, ac, ad, ae, bc, bd, be, cd, ce, de}
```

| Question | Answer |
|---|---|
| Unordered pairs among n items (`for i, for j > i`) | `nCr(n, 2)` = $\frac{n(n-1)}{2}$ |
| Feature-flag configs with exactly k flags on | `nCr(flags, k)` |
| Ways to choose k replicas out of n nodes | `nCr(n, k)` |
| Bitmasks of width n with popcount k | `nCr(n, k)` |

### Implementation: avoid factorials

The textbook formula $\frac{n!}{k!(n-k)!}$ is a trap: $21!$ already overflows
a 64-bit `int`, even when the answer is small. The library uses the
multiplicative form instead:

```dart
int nCr(int n, int k) {
  if (k < 0 || k > n) return 0;
  k = min(k, n - k);                       // symmetry: C(n,k) == C(n,n-k)
  var result = 1;
  for (var i = 1; i <= k; i++) {
    final g = gcd(result, i);              // cancel common factors first
    final factor = (n - k + i) ~/ (i ~/ g);
    if (result ~/ g > maxInt ~/ factor) throw ArgumentError('use nCrBig');
    result = result ~/ g * factor;         // exact: always an integer here
  }
  return result;
}
```

- **Correctness of `~/`:** after step `i`, `result` equals
  $\binom{n-k+i}{i}$, which is an integer, so every division is exact and
  there is no floating-point rounding.
- **Why the gcd:** the naive `result * (n - k + i) ~/ i` multiplies before
  dividing, so the intermediate value can overflow even when the answer
  fits. `nCr(62, 31)` fails that way. Cancelling $\gcd(\text{result}, i)$
  first keeps every intermediate no larger than the next coefficient.
- **Complexity:** $O(\min(k, n-k))$ steps, each with an $O(\log)$ gcd, and
  $O(1)$ space.
- **Overflow is an error, not garbage:** a 64-bit `int` holds results up to
  about $n = 66$ for $k \approx n/2$. Beyond that, `nCr` throws
  `ArgumentError` instead of silently wrapping around. Use:
  - `nCrBig(n, k)`: the exact `BigInt` for any size, e.g.
    `nCrBig(100, 50)` = 100891344545564193334812497256.
  - `logNCr(n, k)`: $\ln\binom{n}{k}$ as a `double`, which never overflows.
    All probability functions use it.

## Pascal's triangle is a DP table

`pascalRow(n)` and `pascalTriangle(n)`. Each cell is the sum of the two cells
above it:

$$\binom{n}{k} = \binom{n-1}{k-1} + \binom{n-1}{k}$$

```
n=0        1
n=1       1 1
n=2      1 2 1
n=3     1 3 3 1
n=4    1 4 6 4 1
```

That recurrence is the classic **memoised recursion → bottom-up DP**
pattern. *Either the subset includes element n (choose k−1 from the rest) or
it doesn't (choose k from the rest).* The
[unique grid paths](cs-examples.md#18-dynamic-programming-unique-grid-paths-leetcode-62)
DP table is this triangle rotated 45°.

Useful identities:

- **Row sum:** $\sum_k\binom{n}{k} = 2^n$, the total number of subsets
  (bitmasks of width n).
- **Symmetry:** $\binom{n}{k} = \binom{n}{n-k}$. Choosing what to include is
  the same as choosing what to exclude.

## The binomial theorem

$$(x + y)^n = \sum_{k=0}^{n}\binom{n}{k}x^{n-k}y^k$$

**Why, as code:** expanding $(x+y)(x+y)\cdots(x+y)$ means picking `x` or `y`
from each of the $n$ brackets. That is enumerating all $2^n$ bitstrings.
Group them by popcount: the strings with exactly $k$ y's all produce
$x^{n-k}y^k$, and there are $\binom{n}{k}$ of them.

```dart
// Brute force — O(2^n). The theorem collapses this to O(n) terms.
for (var mask = 0; mask < (1 << n); mask++) {
  final k = popCount(mask);
  terms[k] += pow(x, n - k) * pow(y, k);
}
```

| Function | Returns |
|---|---|
| `generalTerm(x, y, n, k)` | the term at index `k`: $\binom{n}{k}x^{n-k}y^k$ |
| `middleTerms(x, y, n)` | the term(s) at the centre of the row, where the coefficient is largest. One term if `n` is even, two if odd |

## Expansion coefficients of $(ax + b)^n$

$$(ax + b)^n = \sum_{k=0}^{n}\underbrace{\binom{n}{k}a^{n-k}b^k}_{\text{coefficient}}\;x^{n-k}$$

| Function | Returns |
|---|---|
| `binomialExpansionCoefficients(a, b, n)` | `List<num>`, highest power first, in the same format `polynomial()` accepts |
| `coefficientOf(a, b, n, p)` | just the coefficient of $x^p$, in $O(p)$ without building the list |
| `binomialExpansionString(a, b, n)` | `"16x^4 - 96x^3 + 216x^2 - 216x + 81"` for debugging and logs |

```dart
binomialExpansionCoefficients(2, -3, 4); // [16, -96, 216, -216, 81]
```

**Free unit test:** substituting $x = 1$ gives $(a + b)^n$, which must equal
the sum of the coefficients. Here $(2 - 3)^4 = 1$ and
$16 - 96 + 216 - 216 + 81 = 1$. ✓ Checksums like this make good
property-based tests.

**Where it's used:** Bézier curves (CSS easing, SVG paths, font glyphs) use
Bernstein polynomials $\binom{n}{k}t^k(1-t)^{n-k}$. The cubic case, with
weights `1 3 3 1` (Pascal row 3), is
[worked through here](cs-examples.md#6-front-end-css-cubic-bezier-timing-functions).

## Solving via expansion

`solveBinomialByExpansion(y, a, b, n)` = `polynomial(y, binomialExpansionCoefficients(a, b, n))`.

It converts a factored form into the general coefficient-list representation
and delegates to the general solver. The closed-form [`binomial`](equations.md#binomial-equations)
solver is faster and more precise. The value of this one is as an
**independent implementation to cross-check against**.

## Generalised coefficients and infinite series

`generalizedNCr(r, k)` extends $\binom{r}{k}$ to any real `r`:

$$\binom{r}{k} = \frac{r(r-1)\cdots(r-k+1)}{k!}$$

For whole-number `r` the sequence hits zero at $k = r + 1$ and stays zero, so
the series is finite. For other `r` it never hits zero, giving an
**infinite series**:

$$(1 + x)^r = 1 + rx + \frac{r(r-1)}{2}x^2 + \frac{r(r-1)(r-2)}{6}x^3 + \cdots$$

`binomialSeries(x, r, terms: N)` takes the first `N` terms, like
`.take(N)` on a lazy infinite `Iterable`:

- It **converges only for `|x| < 1`**. Outside that range the terms grow
  without bound, so the function throws `ArgumentError` rather than return
  garbage.
- **Error ≈ size of the first dropped term.** Each term is smaller than the
  last by about a factor of $|x|$, so with $x = 0.01$ every extra term adds
  about 2 more correct digits.

The first two terms alone, $(1 + x)^r \approx 1 + rx$, are the
programmer's most useful estimation tool. See
[binomial-applications.md](binomial-applications.md#1-back-of-envelope-estimates).
