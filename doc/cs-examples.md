# Real-world examples for software engineers

Runnable code: [bin/cs_examples.dart](../bin/cs_examples.dart)

```sh
dart run bin/cs_examples.dart
```

Each section below gives the scenario, the maths in one line, the library call,
and what the result means. The theory is in
[equations.md](equations.md), [binomial-theorem.md](binomial-theorem.md) and
[binomial-applications.md](binomial-applications.md).

---

## Quadratic equations

### 1. Algorithm crossover: when does O(n²) beat O(n)?

Big-O hides constants. Suppose insertion sort costs $2n^2$ steps and a
"better" algorithm costs $100n + 500$. The cheaper one switches where they are
equal:

$$2n^2 = 100n + 500 \;\Rightarrow\; 2n^2 - 100n - 500 = 0$$

```dart
final (n1, n2) = quadratic(0, 2, -100, -500); // n ≈ 54.6 (other root negative)
```

**Meaning:** below about 55 elements the O(n²) algorithm is faster. This is
why Timsort, introsort and `std::sort` use insertion sort for small slices.
Profile to find your constants, then solve for the crossover.

### 2. Reverse-engineering n from a count

Nested loops `for i in 0..n, for j in i+1..n`, full-mesh networks and
handshake problems all perform $\frac{n(n-1)}{2} = \tfrac12 n^2 - \tfrac12 n$
operations. Given the count, solve for $n$:

```dart
quadratic(4950, 0.5, -0.5, 0); // n = 100 services for 4950 mesh links
nCr(10000, 2);                 // 49,995,000 pairwise comparisons for dedup
```

**Meaning:** a full service mesh grows quadratically. 100 services need 4950
connections, which is why meshes use sidecars and gateways.

### 4. Game dev / ray tracing: ray–sphere collision

A ray $\mathbf p(t) = \mathbf o + t\mathbf d$ hits a sphere
$|\mathbf p - \mathbf c| = r$ when

$$(\mathbf d\cdot\mathbf d)\,t^2 + 2\,\mathbf d\cdot(\mathbf o - \mathbf c)\,t + |\mathbf o - \mathbf c|^2 - r^2 = 0$$

```dart
final (t1, t2) = quadratic(0, a, b, c);
```

| Discriminant | Roots | Meaning |
|---|---|---|
| $> 0$ | two real | ray enters at the smaller $t$ and exits at the larger |
| $= 0$ | one repeated | ray grazes the surface |
| $< 0$ | **complex** | **miss** |

So complex roots have a concrete meaning here: no collision. Every ray tracer
and physics engine evaluates this test millions of times per frame.

---

## Polynomial and binomial equations

### 3. Capacity planning for O(n³)

With about $10^9$ simple operations per second, what is the largest input
that finishes in about 1 s?

```dart
polynomial(1e9, [1, 0, 0, 0]); // n³ = 1e9 -> n ≈ 1000
```

**Meaning:** naive matrix multiplication handles about 1000×1000 in a second.
For $5n^3 + 200n^2 = 10^9$ just change the coefficients:
`polynomial(1e9, [5, 200, 0, 0])`.

### 6. Front-end: CSS `cubic-bezier` timing functions

`transition-timing-function: ease` is `cubic-bezier(0.25, 0.1, 0.25, 1)`.
Each axis is a cubic **Bernstein polynomial**, whose weights $1, 3, 3, 1$ are
row 3 of Pascal's triangle:

$$B(t) = 3(1-t)^2t\,p_1 + 3(1-t)t^2\,p_2 + t^3
= (1 + 3p_1 - 3p_2)t^3 + (3p_2 - 6p_1)t^2 + 3p_1 t$$

Browsers know the elapsed time $x$, not $t$. To find the animation progress:

1. Solve $B_x(t) = x$ for $t \in [0, 1]$ with `polynomial`.
2. Evaluate $B_y(t)$.

```dart
cubicBezierEase(0.5, x1: 0.25, y1: 0.1, x2: 0.25, y2: 1); // 0.8024
```

**Meaning:** halfway through an `ease` animation, the element has already
moved 80% of the way, which is why it feels fast and then settles.

### 7. Signal processing: FFT twiddle factors

The Fast Fourier Transform (FFT) relies on the $n$ solutions of $x^n = 1$,
the **roots of unity** $\omega_k = e^{-2\pi i k/n}$:

```dart
binomial(1, 1, 0, 8); // the 8 twiddle factors of an 8-point FFT
```

They sit evenly around the unit circle. Their symmetry
($\omega^{k + n/2} = -\omega^k$) is what lets the FFT reuse work and run in
$O(n\log n)$ instead of $O(n^2)$. FFTs power audio and image processing,
compression (JPEG, MP3) and fast big-integer multiplication.

### 8. Growth targets

What monthly growth rate doubles your users in a year?

$$(1 + r)^{12} = 2$$

```dart
binomial(2, 1, 1, 12); // real positive root: r ≈ 5.95%/month
```

The same equation gives the interest rate, the CAGR, or the per-step decay of
a cache-hit ratio.

---

## Complex numbers

### 5. Rotating sprites and vectors

Treat a 2D point $(x, y)$ as $x + yi$. Multiplying by $e^{i\theta}$ rotates it
by $\theta$ around the origin:

```dart
const sprite = Complex(3, 4);
sprite * Complex.polar(1, math.pi / 2); // (-4, 3)
```

Combining rotations is just multiplication. This is the 2D version of how
game engines use **quaternions** for 3D rotation.

---

## Binomial coefficients

### 16. Test planning: feature-flag combinations

With $n$ boolean flags:

| Question | Answer | Code |
|---|---|---|
| All configurations | $2^n = \sum_k\binom{n}{k}$ | `pascalRow(10).reduce(+)` → 1024 |
| Configs with exactly $k$ flags on | $\binom{n}{k}$ | `nCr(10, 3)` → 120 |
| Pairwise (all-pairs) test targets | $\binom{n}{2}\times 4$ | `nCr(10, 2) * 4` → 180 |

**Meaning:** exhaustive testing grows exponentially. Pairwise testing, which
catches most interaction bugs, grows only quadratically.

### 17. Hash collisions (birthday problem)

Each pair of keys collides with probability $1/N$ for $N$ buckets, so

$$E[\text{collisions}] = \frac{\binom{k}{2}}{N}$$

```dart
nCr(100000, 2) / 4294967296; // ≈ 1.16 collisions for 100k keys in a 32-bit hash
```

**Meaning:** collisions appear around $k \approx \sqrt{N}$, not $N$. A 32-bit
hash already collides at about 77k keys, which is why IDs and content hashes
use 128 bits or more.

### 18. Dynamic programming: unique grid paths (LeetCode 62)

A robot on an $m \times n$ grid moving only right or down makes $(m-1)$ downs
and $(n-1)$ rights. Choose where the downs go:

```dart
latticePaths(2, 6); // 3×7 grid -> C(8, 2) = 28
```

The DP table you would normally build *is* Pascal's triangle. Each cell is the
sum of the cell above and the cell to the left, which is Pascal's rule.

---

## Binomial approximation $(1 + x)^r \approx 1 + rx$

### 9. Performance regressions compound

Each release is 2% slower. After 10 releases:

```dart
math.pow(1.02, 10);              // 1.219 exact
binomialApproximation(0.02, 10); // 1.20  mental-math estimate
```

**Rule of thumb:** small percentages add up, so $n$ changes of $x\%$ give
about $n\cdot x\%$ total. The estimate becomes optimistic as $n\cdot x$ grows,
because the compounding term $\tfrac{n(n-1)}{2}x^2$ starts to matter.

### 10. SLOs: microservice chains

A request crosses 5 services, each 99.9% available. All must be up:

$$0.999^5 = (1 - 0.001)^5 \approx 1 - 5(0.001) = 99.5\%$$

```dart
kOutOfNReliability(5, 5, 0.999);     // 99.501%
binomialApproximation(-0.001, 5);    // 99.500%
```

**Meaning:** availability drops linearly with dependency depth. Five "three
nines" services give about 44 hours of downtime per year, not 9.

---

## Binomial probability

All of these model *n independent trials with success probability p*.

### 11. Distributed consensus: Raft / Paxos quorums

A cluster of $n$ nodes stays available while a **majority**
($\lfloor n/2\rfloor + 1$) is up. That is a k-out-of-n system:

```dart
kOutOfNReliability(3, 5, 0.99); // 5 nodes at 99% each -> 99.999%
```

| Nodes | Quorum | Tolerates | Availability (99% nodes) |
|---|---|---|---|
| 1 | 1 | 0 failures | 99% |
| 3 | 2 | 1 | 99.97% |
| 5 | 3 | 2 | 99.999% |
| 7 | 4 | 3 | 99.99997% |

**Meaning:** clusters use odd sizes because adding a 4th node to 3 raises the
quorum to 3 without tolerating any more failures. etcd, Consul, ZooKeeper and
Kafka KRaft all use this sizing.

### 12. Storage: RAID 5 vs RAID 6

8 disks, each with a 2% chance of failing before a rebuild finishes:

```dart
binomialCdf(8, 1, 0.02); // RAID 5 survives ≤ 1 failure: 98.97%
binomialCdf(8, 2, 0.02); // RAID 6 survives ≤ 2 failures: 99.96%
```

One extra parity disk cuts the data-loss risk about 25-fold. The same maths
applies to erasure coding in S3, HDFS and Ceph.

### 13. CI pipelines: flaky tests

200 tests, each flaky 0.5% of the time:

```dart
binomialProbability(200, 0, 0.005);          // 36.7% chance the build is green
binomialProbability(200, 0, 0.005 * 0.005);  // 99.5% with one retry per test
binomialMean(200, 0.005);                    // 1 spurious failure per run
```

**Meaning:** individually rare flakes make most builds red at scale. Retrying
a failed test squares its failure probability, which is why CI systems offer
automatic retries. Fixing the flakes is still the real cure.

### 14. Networking: packet loss and forward error correction

With 1% packet loss:

```dart
binomialAtLeast(10, 1, 0.01);       // 9.56% chance a 10-packet message loses one
kOutOfNReliability(10, 12, 0.99);   // 99.98% with 2 FEC parity packets
```

**Meaning:** sending a few extra parity packets, so the message can be
rebuilt from **any** 10 of the 12, avoids retransmission round-trips. QUIC,
WebRTC video, QR codes and satellite links rely on this.

### 15. A/B testing: real lift or luck?

Baseline conversion is 5%. The new variant converts 65 of 1000 visitors.
If nothing really changed, how likely is 65 or more by chance?

```dart
binomialMean(1000, 0.05);               // 50 expected
math.sqrt(binomialVariance(1000, 0.05)); // ± 6.9
binomialAtLeast(1000, 65, 0.05);        // p-value ≈ 2.07% -> significant at 5%
```

This is an exact one-sided **binomial test**. `binomialProbability` works in
log space (`logNCr`), so large samples like this one, where $\binom{1000}{65}$
would overflow an `int`, still work.

---

## Cheat sheet

| You want to know… | Use |
|---|---|
| Where two cost curves cross | `quadratic` / `polynomial` |
| Max input size for a time budget | `polynomial(budget, costCoefficients)` |
| Does a ray hit a circle/sphere? | `quadratic` — complex roots mean miss |
| Rotate a 2D point | `Complex` × `Complex.polar(1, θ)` |
| FFT twiddle factors | `binomial(1, 1, 0, n)` |
| Rate for target growth | `binomial(target, 1, 1, periods)` |
| Number of pairs / combos | `nCr` |
| Quick estimate of compounding | `binomialApproximation` |
| Chance all N things succeed | `binomialProbability(n, 0, pFail)` |
| Chance a quorum / k-of-n survives | `kOutOfNReliability` |
| Statistical significance of a count | `binomialAtLeast` |
