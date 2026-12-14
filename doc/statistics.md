# Statistics, probability and queueing

Source: [lib/statistics.dart](../lib/statistics.dart) ·
Tour: [bin/modules_example.dart](../bin/modules_example.dart) ·
Binomial distribution: [binomial-applications.md](binomial-applications.md) ·
Further reading: OpenStax *Introductory Statistics*, *Mathematics for
Machine Learning* (probability chapter), in [references/](../references/README.md)

> New to μ, σ, E[X] or P(A|B)? Start with
> [statistics-from-scratch.md](statistics-from-scratch.md).

## Describing data: latency, benchmarks, metrics

| Function | Notes |
|---|---|
| `mean(xs)` | sensitive to outliers. One 10 s request moves it a lot |
| `median(xs)` / `percentile(xs, p)` | **use these for latency SLOs** (p50, p95, p99). Linear interpolation between ranks, the same method as NumPy's default and Excel's `PERCENTILE.INC` |
| `variance(xs)`, `standardDeviation(xs)` | `sample: true` (default) divides by n−1 for samples; `false` for whole populations |
| `zScore(x, mean, sd)` | "how unusual is this point?" Simple anomaly detection: alert if \|z\| > 3 |
| `RunningStats` | streaming count, mean, variance, min and max in $O(1)$ memory |

**Why percentiles beat averages:** latency distributions have long tails.
In the tour, mean = 50 ms but p99 = 192 ms. A user making 100 requests per
page load will almost certainly hit the p99. Averages hide exactly the
requests users complain about.

### `RunningStats`: Welford's algorithm

The textbook one-pass variance, $\frac{\sum x^2 - n\bar x^2}{n-1}$, subtracts
two huge, nearly equal numbers. With values around 1e9, it can return
garbage or even negative variances. Welford's method updates the mean and a
running sum of squared deviations incrementally:

```dart
count++;
final delta = x - mean;
mean += delta / count;
m2 += delta * (x - mean);
```

It's numerically stable, needs one pass and $O(1)$ memory, so it's the right
choice for metrics agents, stream processors and benchmark harnesses.

## Relationships: correlation and regression

| Function | Returns |
|---|---|
| `pearsonCorrelation(xs, ys)` | $r \in [-1, 1]$: strength of the *linear* relationship |
| `linearRegression(xs, ys)` | `(slope, intercept, r2)` least-squares fit |
| `complexityExponent(sizes, times)` | fitted $k$ in time $\approx c\,n^k$ |

**Measure your algorithm's real complexity:** fit a straight line to
`log(time)` vs `log(n)`. Its slope is the exponent. About 1 means linear,
about 2 quadratic, and $n\log n$ shows up as roughly 1.1. This catches
accidental $O(n^2)$ code (like a `list.contains` inside a loop) from
benchmark data alone.

**Capacity forecasting:** `linearRegression(days, diskUsedGb)` gives growth
per day. Solve for when it hits capacity. Check `r2` before trusting it.

## Distributions: modelling traffic and failures

| Function | Models | Example |
|---|---|---|
| `poissonProbability(k, λ)`, `poissonCdf` | count of independent events per interval at average rate λ | requests/sec, errors/min, page faults |
| `exponentialCdf(t, rate)` | waiting time between Poisson events | time until next request or failure; timeout tuning |
| `normalPdf`, `normalCdf(x, mean:, sd:)` | sums of many small effects | aggregated latencies, measurement noise; the 68–95–99.7 rule |
| `erf(x)` | building block of `normalCdf` | Abramowitz–Stegun approximation, error < 1.5e-7 |
| binomial (in [binomial.dart](../lib/binomial.dart)) | successes in n trials | flaky tests, quorums, A/B tests |

**Is this spike an incident?** With an average of 4 errors/min,
`1 - poissonCdf(9, 4)` = 0.8% chance of 10+ in a minute from randomness
alone. Rare, but over a day it happens about 12 times. Set alert thresholds
with this in mind.

## Bayes: alert precision

```dart
bayesPosterior(prior: 0.001, truePositiveRate: 0.99, falsePositiveRate: 0.01); // 9%
```

$$P(\text{real}\mid\text{alert}) = \frac{P(\text{alert}\mid\text{real})\,P(\text{real})}{P(\text{alert})}$$

A detector that is "99% accurate" on events that happen 0.1% of the time
produces alerts that are **91% false**. This **base-rate effect** drives
alert fatigue, spam filter tuning, fraud detection and medical test design.
To fix it, cut the false-positive rate or raise the prior by pre-filtering.

## Information: `entropyBits`

$H = -\sum p_i\log_2 p_i$ is the average number of bits per symbol for the
best possible encoding. A fair coin has 1 bit. It bounds compression ratios,
measures password strength (a random 12-character alphanumeric password has
$12\log_2 62 \approx 71$ bits), and is the split criterion in decision trees.

## Queueing: why servers fall over at high utilisation

```dart
mm1Queue(arrivalRate: 90, serviceRate: 100);
// utilization 0.9, avgTimeInSystem 0.1 s, avgInSystem 9
littlesLaw(arrivalRate: 200, timeInSystem: 0.05); // 10 requests in flight
```

**M/M/1** = random (Poisson) arrivals, random (exponential) service times,
one server. With utilisation $\rho = \lambda/\mu$:

$$W = \frac{1}{\mu - \lambda},\qquad L = \frac{\rho}{1 - \rho}$$

| Utilisation | Avg latency (μ = 100/s) | In flight |
|---|---|---|
| 50% | 20 ms | 1 |
| 80% | 50 ms | 4 |
| 90% | 100 ms | 9 |
| 95% | 200 ms | 19 |
| 99% | 1000 ms | 99 |

Latency is $\frac{1}{1-\rho}$ times the service time, so it **explodes as
utilisation → 100%**. That's why autoscalers target 60–70% CPU and why a
"small" traffic increase on a busy system causes an outage.

**Little's law** ($L = \lambda W$) holds for *any* stable system. Use it to
size thread pools, connection pools and concurrency limits: 200 req/s × 50 ms
means at least 10 concurrent workers.
