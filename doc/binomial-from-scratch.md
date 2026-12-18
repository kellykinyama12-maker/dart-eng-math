# The binomial theorem and n-choose-k from scratch

Runnable companion: [bin/binomial_intuition.dart](../bin/binomial_intuition.dart)
(every number on this page is printed by it) ·
Related: [binomial-theorem.md](binomial-theorem.md) (library API and theory),
[binomial-applications.md](binomial-applications.md) (estimates, failure
probabilities, k-of-n redundancy), [cs-examples.md](cs-examples.md) (worked
scenarios), [statistics.md](statistics.md#distributions-modelling-traffic-and-failures)

No maths is assumed. By the end, this line should read like code:

$$(a + b)^n = \sum_{k=0}^{n}\binom{n}{k}\,a^{n-k}\,b^k$$

```sh
dart run bin/binomial_intuition.dart
```

## The one-line version

**"$n$ choose $k$" counts the ways to pick $k$ things out of $n$ when order
doesn't matter.** Multiplying out $(a + b)^n$ means picking either $a$ or
$b$ from each of $n$ brackets. So the number of terms with exactly $k$
$b$'s is "$n$ choose $k$". That's the whole binomial theorem.

Everything else on this page builds those two sentences from counting
loops you could write yourself.

## Symbol cheat sheet

| Symbol | Plain meaning | In code |
|---|---|---|
| $n!$ | "n factorial": $n\cdot(n-1)\cdots2\cdot1$, the number of ways to order $n$ things; $0! = 1$ | a running product |
| $_nP_k$, $P(n, k)$ | ordered picks of $k$ from $n$ (permutations): $\frac{n!}{(n-k)!}$ | nested loops skipping repeats |
| $\binom{n}{k}$ | "n choose k": unordered picks of $k$ from $n$ (combinations): $\frac{n!}{k!\,(n-k)!}$ | `nCr(n, k)` |
| $C(n, k)$, $_nC_k$, nCk | the same thing as $\binom{n}{k}$, different notation | `nCr(n, k)` |
| $a^m$ | $a$ multiplied by itself $m$ times; $a^0 = 1$ | `math.pow(a, m)` |
| $\sum_{k=0}^{n}$ | "sum for k from 0 to n": a `for` loop adding terms | `for (var k = 0; k <= n; k++) total += …` |
| $2^n$ | number of subsets of $n$ items; number of $n$-bit masks | `1 << n` |
| $p$ | probability of "success" in one trial (between 0 and 1) | `p` |
| $1 - p$ | probability of "failure" in one trial | `1 - p` |
| $P(X = k)$ | probability of exactly $k$ successes | `binomialProbability(n, k, p)` |
| $\approx$ | "approximately equal" | |
| $\lvert x\rvert \ll 1$ | $x$ is much smaller than 1 in size (e.g. 0.01) | `x.abs() < 0.05` |

$\binom{n}{k}$ is just a tall bracket with $n$ on top and $k$ underneath.
It is **not** a fraction. Calculators write it nCr; textbooks use all three
forms.

## 1. $n!$ counts orderings

You have 3 songs, A, B and C. How many ways can you order a playlist? There
are 3 choices for the first slot, then 2 left for the second, then 1 for the
last: $3\cdot2\cdot1 = 6$.

```text
orderings of [A, B, C]: ABC ACB BAC BCA CAB CBA
count = 6   3! = 6
```

That product has a name, **factorial**, written with an exclamation mark:

$$n! = n\cdot(n-1)\cdot(n-2)\cdots2\cdot1$$

```dart
int factorial(int n) {
  var result = 1;
  for (var i = 2; i <= n; i++) result *= i;
  return result;
}
```

```text
0! = 1
1! = 1
2! = 2
3! = 6
4! = 24
5! = 120
6! = 720
7! = 5040
8! = 40320
9! = 362880
10! = 3628800
```

It grows *very* fast: 10 songs already have over 3.6 million orderings.

### Why $0! = 1$

Two reasons, and they agree:

- **Counting:** there is exactly one way to arrange nothing: the empty
  playlist. The script's recursive `orderings([])` returns one ordering,
  the empty list:

  ```text
  orderings of []: [[]]   count = 1   0! = 1
  ```

- **The pattern:** $n! = n\cdot(n-1)!$. Put $n = 1$: $1! = 1\cdot0!$, so
  $0!$ must be 1. It's also what the loop above returns (the empty product
  is 1, just as an empty sum is 0).

## 2. Permutations: ordered picks

Eight runners race for gold, silver and bronze. Order matters: gold-Ann,
silver-Bob isn't the same podium as gold-Bob, silver-Ann. There are 8
choices for gold, 7 for silver, 6 for bronze. The script also counts it
with three nested loops that skip repeated runners:

```text
brute-force podiums from 8 runners = 336
8 · 7 · 6 = 336
8! / 5! = 40320 / 120 = 336
```

$8\cdot7\cdot6$ is $8!$ with the tail $5\cdot4\cdot3\cdot2\cdot1 = 5!$
chopped off. In general, ordered picks of $k$ from $n$ ("permutations") are

$$_nP_k = n\cdot(n-1)\cdots(n-k+1) = \frac{n!}{(n-k)!}$$

The $(n-k)!$ is the tail of runners we *didn't* place.

## 3. Combinations: divide out the repeats

Now order doesn't matter. Pick 2 code reviewers from A, B, C, D. Ordered
picks give $4\cdot3 = 12$, but AB and BA are the same pair of people:

```text
ordered pairs (12): AB AC AD BA BC BD CA CB CD DA DB DC
as sets (6): AB AC AD BC BD CD
12 / 2! = 6   nCr(4, 2) = 6
podium: 336 / 3! = 56   nCr(8, 3) = 56
```

Every set of $k$ people appears $k!$ times in the ordered list: once for
each of its orderings (section 1). So divide by $k!$:

$$\binom{n}{k} = \frac{_nP_k}{k!} = \frac{n!}{k!\,(n-k)!}$$

Read it as: "$n!$ orders of everyone, divided by the orders *inside* the
chosen group ($k!$) and the orders *inside* the rest ($(n-k)!$), because
neither changes which group you chose."

So 56 different *groups* of 3 runners could make the podium, even though
there are 336 different podiums.

Two facts drop straight out:

- $\binom{n}{0} = \binom{n}{n} = 1$: one way to pick nobody, one way to
  pick everybody.
- $\binom{n}{k} = \binom{n}{n-k}$: choosing who's **in** is the same as
  choosing who's **out**.

## 4. Brute force: count subsets with bitmasks

Don't trust the formula; count. Each integer from $0$ to $2^n - 1$ is a
subset of $n$ items: bit $i$ set means "item $i$ is in". Count the masks
with exactly $k$ bits set:

```dart
final counts = List.filled(n + 1, 0);
for (var mask = 0; mask < (1 << n); mask++) {
  counts[popCount(mask)]++; // popCount = number of 1 bits
}
```

```text
n = 5: masks 0..31
k = 0  masks with 0 bits set = 1   nCr(5, 0) = 1
k = 1  masks with 1 bits set = 5   nCr(5, 1) = 5
k = 2  masks with 2 bits set = 10   nCr(5, 2) = 10
k = 3  masks with 3 bits set = 10   nCr(5, 3) = 10
k = 4  masks with 4 bits set = 5   nCr(5, 4) = 5
k = 5  masks with 5 bits set = 1   nCr(5, 5) = 1
4 people, k = 2: 0011=AB 0101=AC 0110=BC 1001=AD 1010=BD 1100=CD
```

The last line is the reviewer pairs again, as bitmasks (bit 0 = A, on the
right).

## 5. Pascal's triangle is a DP table

Here's a second way to compute $\binom{n}{k}$, with no division at all.
Look at the last item, item $n$. Any subset of size $k$ either:

- **contains item $n$**: then pick the other $k - 1$ from the first
  $n - 1$ items, $\binom{n-1}{k-1}$ ways; or
- **doesn't contain item $n$**: then pick all $k$ from the first $n - 1$,
  $\binom{n-1}{k}$ ways.

Never both, so add them:

$$\binom{n}{k} = \binom{n-1}{k-1} + \binom{n-1}{k},\qquad \binom{n}{0} = \binom{n}{n} = 1$$

That's a dynamic-programming recurrence. Fill the table row by row; each
entry is the sum of the two above it:

```dart
for (var n = 1; n <= rows; n++) {
  final prev = table[n - 1];
  table.add([
    for (var k = 0; k <= n; k++)
      (k == 0 || k == n) ? 1 : prev[k - 1] + prev[k],
  ]);
}
```

```text
              1
            1   1
          1   2   1
        1   3   3   1
      1   4   6   4   1
    1   5  10  10   5   1
  1   6  15  20  15   6   1
matches pascalTriangle(6): true
C(5, 2) = C(4, 1) + C(4, 2) = 4 + 6 = 10
```

Row $n$, position $k$ (both counted from 0) is $\binom{n}{k}$. The library
has `pascalRow(n)` and `pascalTriangle(n)`; see
[binomial-theorem.md](binomial-theorem.md#pascals-triangle-is-a-dp-table).

## 6. Expanding $(a + b)^n$ by hand

$(a + b)^2$ means $(a + b)(a + b)$. Multiplying out brackets means: take one
thing from the first bracket, one from the second, multiply, and do that
for **every** combination of picks:

$$(a + b)(a + b) = aa + ab + ba + bb = a^2 + 2ab + b^2$$

The 2 appears because $ab$ and $ba$ are the same product, reached by two
different picks. With 3 brackets there are $2^3 = 8$ picks. Write each
pick as a word, letter $i$ being what you took from bracket $i$, and group
the words by how many $b$'s they contain:

```text
n = 2: 4 picks
  0 b's: aa           count = 1   C(2, 0) = 1
  1 b's: ab ba        count = 2   C(2, 1) = 2
  2 b's: bb           count = 1   C(2, 2) = 1
n = 3: 8 picks
  0 b's: aaa          count = 1   C(3, 0) = 1
  1 b's: aab aba baa  count = 3   C(3, 1) = 3
  2 b's: abb bab bba  count = 3   C(3, 2) = 3
  3 b's: bbb          count = 1   C(3, 3) = 1
```

So $(a + b)^3 = a^3 + 3a^2b + 3ab^2 + b^3$.

**Why are the counts exactly $\binom{n}{k}$?** A word with $k$ $b$'s is
fully described by *which* $k$ of the $n$ brackets you took $b$ from. That
is choosing $k$ brackets out of $n$, order irrelevant. Same bitmask loop as
section 4, with $b$ = bit set. The library agrees:

```text
library: (x + 1)^2 = x^2 + 2x + 1
library: (x + 1)^3 = x^3 + 3x^2 + 3x + 1
```

## 7. The binomial theorem, symbol by symbol

Section 6 for any $n$:

$$(a + b)^n = \sum_{k=0}^{n}\binom{n}{k}\,a^{n-k}\,b^k$$

| Piece | Meaning |
|---|---|
| $(a + b)^n$ | $n$ copies of the bracket $(a + b)$ multiplied together |
| $\sum_{k=0}^{n}$ | loop $k = 0, 1, \dots, n$ and add up the terms |
| $k$ | how many brackets you took $b$ from |
| $b^k$ | those $k$ $b$'s multiplied together |
| $a^{n-k}$ | the other $n - k$ brackets gave $a$ |
| $\binom{n}{k}$ | how many different picks give that same product |

"Binomial" just means "two names": the bracket has two terms, $a$ and $b$.
Check with $a = 2$, $b = 3$, $n = 5$; the loop should give $5^5$:

```text
k = 0: C(5,0)·2^5·3^0 = 1·32·1 = 32
k = 1: C(5,1)·2^4·3^1 = 5·16·3 = 240
k = 2: C(5,2)·2^3·3^2 = 10·8·9 = 720
k = 3: C(5,3)·2^2·3^3 = 10·4·27 = 1080
k = 4: C(5,4)·2^1·3^4 = 5·2·81 = 810
k = 5: C(5,5)·2^0·3^5 = 1·1·243 = 243
sum = 3125   (2 + 3)^5 = 3125
library: (2x + 3)^4 = 16x^4 + 96x^3 + 216x^2 + 216x + 81
```

```dart
binomialExpansionString(2, 3, 4);       // "16x^4 + 96x^3 + 216x^2 + 216x + 81"
binomialExpansionCoefficients(2, 3, 4); // [16, 96, 216, 216, 81]
coefficientOf(2, 3, 4, 2);              // 216, the x^2 coefficient
```

More on these, and on solving $(ax + b)^n = y$, in
[binomial-theorem.md](binomial-theorem.md#the-binomial-theorem).

## 8. Consequence: $\sum_k \binom{n}{k} = 2^n$

Put $a = b = 1$ in the theorem. Every $a^{n-k}b^k$ becomes 1, so

$$2^n = (1 + 1)^n = \sum_{k=0}^{n}\binom{n}{k}$$

Counting gives the same answer: every subset has *some* size $k$, so adding
"subsets of size 0" + "of size 1" + … counts all $2^n$ subsets (all $n$-bit
masks). Each row of Pascal's triangle sums to a power of two:

```text
n =  0  sum of row = 1   2^n = 1
n =  1  sum of row = 2   2^n = 2
n =  2  sum of row = 4   2^n = 4
n =  3  sum of row = 8   2^n = 8
n =  4  sum of row = 16   2^n = 16
n =  5  sum of row = 32   2^n = 32
n = 10  sum of row = 1024   2^n = 1024
n = 20  sum of row = 1048576   2^n = 1048576
```

That's why brute-forcing "try every subset of $n$ features/flags/tests"
costs $2^n$ and dies around $n = 30$.

## 9. Consequence: $(1 + x)^n \approx 1 + nx$ for small $x$

Put $a = 1$, $b = x$:

$$(1 + x)^n = 1 + nx + \binom{n}{2}x^2 + \binom{n}{3}x^3 + \dots$$

(using $\binom{n}{1} = n$). If $x$ is small, say $0.01$, then $x^2 = 0.0001$
and $x^3 = 0.000001$: the later terms barely matter. Keep the first two:

$$(1 + x)^n \approx 1 + nx \qquad\text{when } |x| \ll 1$$

In words: **small percentage changes roughly add.** Twelve months of 1%
growth is about 12%, not exactly:

```text
(1 + 0.01)^5: exact = 1.05101   1 + nx = 1.05000   with x² term = 1.05100   error of 1 + nx = 0.10%
(1 + 0.01)^12: exact = 1.12683   1 + nx = 1.12000   with x² term = 1.12660   error of 1 + nx = 0.61%
(1 + 0.02)^10: exact = 1.21899   1 + nx = 1.20000   with x² term = 1.21800   error of 1 + nx = 1.56%
(1 − 0.001)^5: exact = 0.99501   1 + nx = 0.99500   with x² term = 0.99501   error of 1 + nx = 0.00%
(1 + 0.05)^20: exact = 2.65330   1 + nx = 2.00000   with x² term = 2.47500   error of 1 + nx = 24.62%
```

The gap is compound growth: the $\binom{n}{2}x^2$ "interest on interest"
term. It stays small while $nx$ is small, and takes over once $nx$ grows
(twenty 5% slowdowns are $2.65\times$, not $2\times$). The fourth line is
five services at 99.9% availability in a chain: about $1 - 5\times0.001$.

```dart
binomialApproximation(0.01, 12);          // 1.12   (1 + nx)
binomialSeries(0.01, 12, terms: 3);       // 1.1266 (add the x² term)
binomialApproximationError(0.01, 12);     // 0.0061 (how wrong 1 + nx is)
```

More scenarios in
[binomial-applications.md](binomial-applications.md#1-back-of-envelope-estimates).
The same series also works for non-whole powers like $\sqrt{1 + x}$; see
[binomial-theorem.md](binomial-theorem.md#generalised-coefficients-and-infinite-series).

## 10. The binomial distribution

A test fails 5% of the time at random (it's flaky). CI runs it 20 times a
day. How likely are exactly $k$ failures?

Name things first:

- $n = 20$: number of **trials** (runs).
- $p = 0.05$: chance a single run "succeeds" at the thing we count. Here
  the thing we count is *failing*, so $p$ is the failure rate.
- $1 - p = 0.95$: chance a run doesn't.
- Runs are **independent**: one run's result doesn't affect another's.

**One particular pattern**, say "runs 3 and 17 fail, the other 18 pass",
has probability $p\cdot p\cdot(1-p)^{18} = p^2(1-p)^{18}$. For independent
events you multiply. Every pattern with exactly $k$ failures has the same
probability $p^k(1-p)^{n-k}$, and there are $\binom{n}{k}$ such patterns
(which $k$ runs failed). Add them up:

$$P(X = k) = \binom{n}{k}\,p^k\,(1-p)^{n-k}$$

$X$ is "the number of failures", and $P(X = k)$ reads "the probability that
$X$ equals $k$". Notice this is term $k$ of the binomial theorem with
$a = 1 - p$ and $b = p$. Since $(1 - p) + p = 1$, all the probabilities
add up to $1^n = 1$, as they should.

The script computes it three ways: by hand, with the library, and by
simulating 100,000 days of 20 runs with a seeded `Random(42)`:

```text
k = 0 fails: C(20,0)·0.05^0·0.95^20 = 0.3585   binomialProbability = 0.3585   simulated = 0.3593
k = 1 fails: C(20,1)·0.05^1·0.95^19 = 0.3774   binomialProbability = 0.3774   simulated = 0.3752
k = 2 fails: C(20,2)·0.05^2·0.95^18 = 0.1887   binomialProbability = 0.1887   simulated = 0.1887
k = 3 fails: C(20,3)·0.05^3·0.95^17 = 0.0596   binomialProbability = 0.0596   simulated = 0.0606
k = 4 fails: C(20,4)·0.05^4·0.95^16 = 0.0133   binomialProbability = 0.0133   simulated = 0.0135
P(at least 1 failure) = 1 − 0.95^20 = 0.6415   binomialAtLeast = 0.6415   simulated = 0.6407
mean failures n·p = 1.00
```

A "5% flaky" test turns at least one daily build red **64% of days**.
"At least 1" is easiest as $1 - P(\text{none})$.

### k-of-n replicas

A database has 5 replicas, each up 90% of the time, independently. It
needs a **quorum** of 3 up to serve writes. Now $p = 0.9$ is "replica up":

```text
exactly 0 up: C(5,0)·0.9^0·0.1^5 = 0.00001
exactly 1 up: C(5,1)·0.9^1·0.1^4 = 0.00045
exactly 2 up: C(5,2)·0.9^2·0.1^3 = 0.00810
exactly 3 up: C(5,3)·0.9^3·0.1^2 = 0.07290
exactly 4 up: C(5,4)·0.9^4·0.1^1 = 0.32805
exactly 5 up: C(5,5)·0.9^5·0.1^0 = 0.59049
P(at least 3 up) = 0.99144   simulated = 0.99154
one replica alone = 0.90000   all 5 needed = 0.59049
```

Five 90% machines needing any 3 beat one machine (99.1% vs 90%). Needing
*all* 5 is far worse (59%). The binomial coefficients count how many ways
there are to survive.

```dart
binomialProbability(20, 2, 0.05); // 0.1887  P(exactly 2 failures)
binomialAtLeast(20, 1, 0.05);     // 0.6415  P(at least 1)
kOutOfNReliability(3, 5, 0.9);    // 0.99144 quorum availability
```

More in [binomial-applications.md](binomial-applications.md#2-probability-of-n-independent-events)
and [binomial-applications.md](binomial-applications.md#3-k-of-n-redundancy).

## 11. Overflow: don't compute factorials

A 64-bit `int` holds up to about $9.2\times10^{18}$. $20!$ fits; $21!$
doesn't, and on the Dart VM it **silently wraps around** to garbage:

```text
20! = 2432902008176640000
21! = -4249290049419214848   (wrapped around!)
C(25, 3) via factorials = 0   nCr(25, 3) = 2300
```

$\binom{25}{3} = 2300$ is tiny, but $\frac{25!}{3!\,22!}$ overflows on the
way there. The fix is to cancel first. $\frac{n!}{(n-k)!}$ is only $k$
factors, so

$$\binom{n}{k} = \frac{n-k+1}{1}\cdot\frac{n-k+2}{2}\cdots\frac{n}{k}$$

Multiply then divide, one factor at a time. After step $i$ the running
value is $\binom{n-k+i}{i}$, a whole number, so the division is always
exact:

```text
multiplicative steps for C(25, 3): [23, 276, 2300]
nCr(66, 33) = 7219428434016265740
nCr(68, 34) -> nCr(68, 34) overflows int; use nCrBig
nCrBig(68, 34) = 28453041475240576740
logNCr(1000000, 500000) = 693140.0   (C is about 10^301026)
```

`nCr` uses this (plus `gcd` cancelling) and throws rather than wrap.
`nCrBig` is exact for any size. `logNCr` works with logarithms, which is
how `binomialProbability` handles $n$ in the millions without overflow.
Details in
[binomial-theorem.md](binomial-theorem.md#implementation-avoid-factorials).

## Why developers care

| You want to… | Binomial view |
|---|---|
| Know how many test cases / feature-flag combos exist | $\binom{n}{k}$ for size-$k$ groups; $2^n$ for all of them |
| Estimate compound growth, slowdowns, chained availability | $(1 + x)^n \approx 1 + nx$ |
| Decide how many retries or reruns to allow | $P(\text{at least 1 success}) = 1 - (1-p)^n$ |
| Size a quorum or replica set | `kOutOfNReliability(k, n, r)` |
| Judge whether a flaky-test rate is acceptable | binomial distribution of daily failures |
| Count grid paths, lottery odds, poker hands, hash collisions | $\binom{n}{k}$; `latticePaths` |
| Compute big counts safely | multiplicative `nCr`, `nCrBig`, `logNCr`; never raw factorials |

## Exercises

Every numeric answer is printed in section 12 of the script.

1. A release train ships 6 services, one at a time. In how many different
   orders could the deploy queue run?

   <details><summary>Answer</summary>

   Any of 6 can go first, then any of the remaining 5, and so on:
   $6! = 6\cdot5\cdot4\cdot3\cdot2\cdot1$.

   ```text
   Ex 1: orderings of 6 deploys = 720
   ```

   </details>

2. Ten teams enter an internal hackathon. How many ways are there to award
   gold, silver and bronze? How many ways to pick 3 unranked finalists? Why
   is one exactly 6 times the other?

   <details><summary>Answer</summary>

   The podium is ordered: $_{10}P_3 = 10\cdot9\cdot8$. Finalists are a
   group, so divide out the $3! = 6$ orders each group can be ranked in:
   $\binom{10}{3}$.

   ```text
   Ex 2: podium (ordered) = 720   finalists (unordered) = 120   ratio = 6
   ```

   </details>

3. A service has 12 boolean feature flags. A test plan wants one test for
   every pair of flags switched on together, and a stricter plan wants
   every triple. How many tests does each need? How many on/off
   configurations exist in total?

   <details><summary>Answer</summary>

   Pairs are $\binom{12}{2}$, triples $\binom{12}{3}$. Every flag is
   independently on or off, so all configurations number $2^{12}$, which is
   also $\sum_k\binom{12}{k}$ (section 8).

   ```text
   Ex 3: flag pairs = 66   flag triples = 220   all on/off configs = 4096
   ```

   </details>

4. Read row 7 of Pascal's triangle. Then find the coefficient of $x^3$ in
   $(2x - 1)^5$.

   <details><summary>Answer</summary>

   Row 7 holds $\binom{7}{0}$ to $\binom{7}{7}$. For $(2x - 1)^5$ the $x^3$
   term picks $2x$ from 3 brackets and $-1$ from the other 2:
   $\binom{5}{3}\cdot2^3\cdot(-1)^2 = 10\cdot8\cdot1$. In code that is
   `coefficientOf(2, -1, 5, 3)`.

   ```text
   Ex 4: pascalRow(7) = [1, 7, 21, 35, 35, 21, 7, 1]   coefficient of x^3 in (2x - 1)^5 = 80
   ```

   </details>

5. Each of 20 middleware layers adds 0.3% to request latency. Estimate the
   total slowdown factor with $(1 + x)^n \approx 1 + nx$, then compare
   with the exact value.

   <details><summary>Answer</summary>

   Estimate: $1 + 20\times0.003 = 1.06$, a 6% slowdown. The exact
   $1.003^{20}$ is slightly bigger because the dropped
   $\binom{20}{2}x^2$ term and beyond are all positive.

   ```text
   Ex 5: 20 layers at +0.3%: estimate = 1.06000   exact = 1.06174
   ```

   </details>

6. A flaky test fails on 2% of runs, independently. CI runs it 30 times a
   day. What is the chance of seeing at least one red build from it on a
   given day?

   <details><summary>Answer</summary>

   "At least one failure" is the complement of "no failures":
   $1 - 0.98^{30}$. The library call `binomialAtLeast(30, 1, 0.02)` agrees.
   A "rare" 2% flake turns up on almost half of all days.

   ```text
   Ex 6: P(flaky test fails at least once in 30 runs) = 0.4545   check 1 - 0.98^30 = 0.4545
   ```

   </details>

7. A cluster has 7 replicas, each up 95% of the time, independently. It
   stays available while a majority (at least 4) is up. What is its
   availability? Compare with a design that needs all 7.

   <details><summary>Answer</summary>

   Sum the binomial probabilities for $k = 4, 5, 6, 7$ up, i.e.
   `kOutOfNReliability(4, 7, 0.95)`. Needing all 7 is just $0.95^7$.

   ```text
   Ex 7: P(at least 4 of 7 replicas up) = 0.999806   P(all 7 up) = 0.698337
   ```

   </details>

8. A junior engineer computes $\binom{30}{15}$ as
   `factorial(30) ~/ (factorial(15) * factorial(15))` with 64-bit ints.
   What comes out, what is the right answer, and how would you get
   $\binom{100}{50}$?

   <details><summary>Answer</summary>

   $30!$ is far past the 64-bit limit, so it wraps and the result is
   garbage. The multiplicative `nCr` keeps every intermediate small and
   gets it right. $\binom{100}{50}$ is about $10^{29}$, too big for any
   `int`, so use `nCrBig`. See
   [section 11](#11-overflow-dont-compute-factorials).

   ```text
   Ex 8: C(30, 15) via factorials = 9   nCr(30, 15) = 155117520   nCrBig(100, 50) = 100891344545564193334812497256
   ```

   </details>

## Recap

1. $n!$ counts orderings of $n$ things; $0! = 1$ (one empty arrangement).
2. Ordered picks: $_nP_k = \frac{n!}{(n-k)!}$ (podium places).
3. Unordered picks: divide out the $k!$ orders of each group,
   $\binom{n}{k} = \frac{n!}{k!\,(n-k)!}$. Checked by counting bitmasks.
4. Pascal's rule, "item $n$ is in or it isn't":
   $\binom{n}{k} = \binom{n-1}{k-1} + \binom{n-1}{k}$, a DP table.
5. Expanding $(a + b)^n$ picks $a$ or $b$ from each bracket; terms with $k$
   $b$'s number $\binom{n}{k}$. That's the binomial theorem.
6. $a = b = 1$ gives $\sum_k\binom{n}{k} = 2^n$; $a = 1, b = x$ gives
   $(1 + x)^n \approx 1 + nx$ for small $x$.
7. $a = 1 - p$, $b = p$ gives the binomial distribution
   $P(X = k) = \binom{n}{k}p^k(1-p)^{n-k}$, which simulation confirms.
8. Compute $\binom{n}{k}$ multiplicatively; factorials overflow past $20!$.
