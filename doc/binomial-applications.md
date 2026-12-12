# Binomial applications

Source: [lib/binomial.dart](../lib/binomial.dart) ·
Theory: [binomial-theorem.md](binomial-theorem.md) ·
Worked scenarios: [cs-examples.md](cs-examples.md)

This page covers the three reusable patterns behind most of the
[cookbook](cs-examples.md). Learn the pattern once and you can apply it to any
system.

## 1. Back-of-envelope estimates

$$\boxed{(1 + x)^r \approx 1 + rx \quad\text{when } |x| \ll 1}$$

**Rule of thumb:** small percentages add. $r$ changes of $x\%$ compound to
about $r \cdot x\%$.

| Scenario | Exact | Estimate |
|---|---|---|
| 10 releases, each 2% slower | $1.02^{10} = 1.219$ | $1 + 10(0.02) = 1.20$ |
| 5 chained services at 99.9% | $0.999^5 = 0.99501$ | $1 - 5(0.001) = 0.995$ |
| Dataset grows 1%, O(n^1.5) algorithm | $1.01^{1.5} = 1.01504$ | $1 + 1.5(0.01) = 1.015$ |
| Latency drops 3%, throughput $\propto$ latency$^{-1}$ | $0.97^{-1} = 1.0309$ | $1 + 0.03 = 1.03$ |

```dart
binomialApproximation(0.02, 10);       // 1.2   (the estimate)
binomialSeries(0.02, 10, terms: 3);    // 1.218 (add the compounding term)
binomialApproximationError(0.02, 10);  // 1.6%  (how wrong the estimate is)
```

**When does the estimate break down?** The first dropped term is
$\frac{r(r-1)}{2}x^2$. The estimate is good while $r\cdot x$ is small. Once
$r\cdot x$ approaches about 0.3, compounding dominates: twenty 5% regressions
are $2.65\times$ slower, not $2\times$. Use `binomialApproximationError` to
check.

## 2. Probability of N independent events

Many reliability and statistics questions have this shape: *n independent
trials, each succeeds with probability p; how many succeed?* The count
follows the **binomial distribution**:

$$P(X = k) = \underbrace{\binom{n}{k}}_{\text{which }k\text{ succeed}}\cdot\underbrace{p^k}_{\text{they succeed}}\cdot\underbrace{(1-p)^{n-k}}_{\text{the rest fail}}$$

| Function | Question |
|---|---|
| `binomialProbability(n, k, p)` | exactly `k` successes? |
| `binomialCdf(n, k, p)` | at most `k`? |
| `binomialAtLeast(n, k, p)` | at least `k`? |
| `binomialMean(n, p)` | how many on average? $np$ |
| `binomialVariance(n, p)` | how much spread? $np(1-p)$; std dev = `sqrt` of it |

### The "all N must succeed" special case

$P(\text{all succeed}) = p^n$, or `binomialProbability(n, 0, pFail)`. Even a
tiny failure rate becomes near-certain failure at scale:

| Per-item failure | N = 10 | N = 100 | N = 1000 |
|---|---|---|---|
| 0.1% | 99.0% ok | 90.5% ok | **36.8% ok** |
| 1% | 90.4% ok | **36.6% ok** | ~0% ok |

This is why large test suites are rarely all green, why microservice fan-out
hurts tail latency, and why big batch jobs need retries and checkpoints.

### Making it fast and safe for large n

The naive computation fails twice at realistic scales (n = 10⁴ requests,
users or packets): `nCr` overflows `int`, and `pow(p, k)` underflows to `0.0`.
The library computes the probability in **log space**, turning products into
sums:

```dart
exp(logNCr(n, k) + k * log(p) + (n - k) * log(1 - p))
```

ML code uses the same trick (log-softmax, log-likelihood) for the same
reason.

## 3. k-of-n redundancy

A system of `n` independent replicas **works if at least `k` work**:

$$R_\text{system} = \sum_{i=k}^{n}\binom{n}{i}R^i(1-R)^{n-i}
\quad=\quad\texttt{kOutOfNReliability(k, n, R)}$$

| Configuration | `k`-of-`n` | Example |
|---|---|---|
| Series: everything must work | n-of-n | request through a chain of microservices |
| Parallel: any one is enough | 1-of-n | load-balanced stateless replicas, multi-region failover |
| Majority quorum | ⌊n/2⌋+1 of n | Raft / Paxos (etcd, Consul, ZooKeeper, CockroachDB) |
| Erasure coding | d-of-(d+p) | RAID 5/6, S3, HDFS, Ceph, QR codes, FEC in QUIC/WebRTC |

```dart
kOutOfNReliability(1, 2, 0.99);  // 2 replicas behind an LB: 99.99%
kOutOfNReliability(3, 5, 0.99);  // 5-node Raft cluster:     99.999%
kOutOfNReliability(5, 5, 0.99);  // 5 chained services:      95.1%
```

**Design insight:** with the same per-node reliability, the *topology* changes
the system's availability by orders of magnitude. Redundancy multiplies
failure probabilities together, which shrinks them. Dependency chains
multiply success probabilities together, which shrinks those.

## 4. Counting

Many "how many ways" questions reduce to `nCr`:

| Question | Formula | Call |
|---|---|---|
| Right/down paths across a grid | $\binom{r+c}{r}$ | `latticePaths(r, c)` |
| Pairs to compare for deduplication | $\binom{n}{2}$ | `nCr(n, 2)` |
| Expected hash collisions, k keys in N buckets | $\binom{k}{2}/N$ | `nCr(k, 2) / N` |
| Exhaustive test configs for n flags | $2^n = \sum_k\binom{n}{k}$ | `pascalRow(n).reduce(+)` |
| Ways to pick k of n nodes for a placement | $\binom{n}{k}$ | `nCr(n, k)` |

The hash-collision row is the **birthday problem**. Because the number of
pairs grows like $k^2$, collisions appear around $k \approx \sqrt N$ keys.
That is why 32-bit hashes are too small for IDs, and why UUIDs and content
hashes use 128+ bits.
