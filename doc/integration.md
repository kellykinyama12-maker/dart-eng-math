# Integration for programmers

Runnable companion: [bin/integration_intuition.dart](../bin/integration_intuition.dart)
(every number on this page comes from running it) ·
API and techniques: [calculus.md](calculus.md#4-integrals-totals-from-rates) ·
Related: [series.md](series.md), [statistics.md](statistics.md) ·
Further reading: OpenStax *Calculus* Volumes 1 and 2, in
[references/](../references/README.md)

This page builds integration up from things programmers already do. No
prior calculus is needed.

## The one-line version

**Integration is a running total.** If you know a **rate**, the integral
gives you the **total**:

| Rate | Integral gives |
|---|---|
| requests per second | total requests |
| bytes per second (bandwidth) | bytes transferred |
| dollars per hour (cloud cost) | the bill |
| watts (power draw) | energy used |
| probability density | probability |

$$\text{total} = \int_a^b \text{rate}(t)\,dt$$

The $\int$ is a stretched "S" for **sum**, and $dt$ is "a tiny step of
time". Read it as "add up rate × tiny step, from $a$ to $b$".

## 1. You've written this loop before

```dart
var total = 0.0;
for (var t = 0.0; t < 45; t += dt) {
  total += rate(t) * dt;   // assume the rate is flat for one step
}
```

That's a **Riemann sum**, and it's the definition of the integral. Each
iteration is a thin rectangle of height `rate(t)` and width `dt`. The
rectangles stack up into the **area under the rate curve**, so "integral"
and "area under the curve" mean the same thing.

The only error comes from pretending the rate is flat within each step.
Shrink `dt` and the rectangles hug the curve. The integral is what the loop
converges to as `dt` → 0.

For traffic $r(t) = 100 + 50\sin(\pi t/30)$ req/s over 45 s (exact total
4977.46 requests):

| `dt` | Steps | Loop result | Error |
|---|---|---|---|
| 5 s | 9 | 5091.51 | 110 |
| 1 s | 45 | 5002.03 | 25 |
| 0.1 s | 450 | 4979.96 | 2.5 |
| 0.01 s | 4500 | 4977.71 | 0.25 |

10× smaller steps give 10× less error, and cost 10× more work. In Big-O
terms, the error of this simple loop is $O(dt)$.

## 2. Better shapes beat more steps

Flat rectangles are a crude fit to a curve. Other shapes use the **same
number of `rate()` calls** but follow the curve much more closely:

| Method | Shape in each step | Error shrinks like | Result with ~10 calls | Error |
|---|---|---|---|---|
| Left rectangles | flat, at the step's start | $dt$ | 5081.10 | 100 |
| Midpoint | flat, at the step's middle | $dt^2$ | 4981.91 | 4.4 |
| Trapezoid | straight line between the ends | $dt^2$ | 4966.51 | 11 |
| Simpson | parabola through three points | $dt^4$ | 4977.80 | 0.33 |
| Gauss–Legendre | optimally placed points and weights | exact for degree ≤ 9 per panel | 4977.464831 | 0.0000012 |

Same budget, eight orders of magnitude apart. This is the
algorithm-versus-hardware lesson: **choosing the right method beats
throwing compute at a bad one.**

Library: `riemannSum`, `trapezoidal`, `trapezoidalSamples` (for recorded
metrics), `simpson`, `gaussLegendre`, `adaptiveSimpson`.

## 3. Prefix sums *are* the fundamental theorem of calculus

A classic interview trick: to answer "sum of `a[i..j]`" many times,
precompute **prefix sums**

```dart
prefix[k] = a[0] + a[1] + … + a[k − 1];
sum(i..j) = prefix[j] − prefix[i];   // O(1) per query
```

Calculus has exactly the same idea for continuous rates. Find a function
$F$, a **running-total function** whose rate of change is the rate
($F' = r$). Then any range total is one subtraction:

$$\int_a^b r(t)\,dt = F(b) - F(a)$$

That's the **fundamental theorem of calculus**, and $F$ is called the
**antiderivative**: the continuous version of the prefix-sum array.
(Every symbol here, including $F'$, $\frac{dy}{dx}$ and "$+C$", is built up
from scratch in [fundamental-theorem.md](fundamental-theorem.md).)

It works in both directions:

| Discrete (arrays) | Continuous (calculus) |
|---|---|
| prefix sum | integral / antiderivative |
| difference of neighbours `a[k+1] − a[k]` | derivative |
| differences of the prefix array give back `a` | differentiating $F$ gives back $r$ |
| `prefix[j] − prefix[i]` | $F(b) - F(a)$ |

In the demo, requests in [10 s, 30 s) come to 2716.52 from per-second
prefix sums and 2716.20 from $F(30) - F(10)$. The small gap is because the
array samples the smooth rate once per second, a step approximation.

## 4. Antiderivatives: undoing differentiation

Finding $F$ means running differentiation backwards: "which function has
this as its rate of change?" It's like **decompiling**: the forward
direction is mechanical, the reverse needs pattern matching and can fail.

- **Differentiation** always succeeds by fixed rules (see
  [calculus.md](calculus.md)).
- **Integration** needs a toolbox of techniques (substitution,
  integration by parts, and others), and for some ordinary-looking
  functions **no formula exists at all**. The bell curve $e^{-x^2}$ is the
  famous example. This isn't a missing library feature; it's been proved
  impossible to write with elementary functions.

```dart
Expr.parse('x*sin(x)').antiderivative('x');   // sin(x) - x*cos(x)
Expr.parse('x*exp(x^2)').antiderivative('x'); // 0.5*exp(x^2)
Expr.parse('exp(-x^2)').antiderivative('x');  // throws UnsupportedError
adaptiveSimpson((x) => math.exp(-x * x), 0, 1); // 0.7468241328 numerically
```

Whatever technique finds $F$, **checking** it is easy: differentiate and
compare with the integrand. It's like a hard problem with an easy-to-verify
answer, as with NP problems. The library runs that check on every result
before returning it.

## 5. Averages over time: why a plain mean can lie

The true average of a quantity over a time window is **area ÷ width**:

$$\text{average} = \frac{1}{T}\int_0^T \text{value}(t)\,dt$$

A plain mean of samples only equals this when samples are **evenly
spaced**. Monitoring data often isn't: agents sample faster during
incidents, and events arrive in bursts.

Example: CPU sits at 20% for a minute, except a 5-second spike to 95% that
happened to be sampled four times:

| Method | Result |
|---|---|
| Mean of the 8 samples | **57.5%** |
| Time-weighted (trapezoids with uneven widths) | **25.0%** |

The integral weights each value by **how long it lasted**, not by how
often it was recorded. Use time-weighted averages for utilisation,
cost-per-hour and SLO dashboards. The same reasoning is why an average over
requests differs from an average over time.

## 6. Probability is area

A **probability density** $p(x)$ describes how likely values are near $x$.
The chance of landing in a range is the **area under $p$** over that range,
and the total area is 1:

$$P(\text{latency} < 180\text{ ms}) = \int_{-\infty}^{180} p(x)\,dx
\qquad
E[X] = \int x\,p(x)\,dx$$

- **SLO checks.** With latency ~ Normal(120 ms, 30 ms), integrating the
  density up to 180 ms gives 0.977250, the same as the library's
  `normalCdf`, which is just this integral precomputed.
- **Expected values are weighted averages.** For failures at 1 per 200 h
  (exponential distribution), $\int t\,p(t)\,dt$ = **200.00 h**, the mean
  time between failures.

See [statistics.md](statistics.md) for the distributions.

## 7. Infinite horizons: finite or not?

Can a total over **forever** be finite? Yes, if the rate dies away fast
enough:

| Rate | Total from 0 (or 1) to ∞ |
|---|---|
| retry traffic after an outage, $1000\,e^{-t/60}$ | **60 000 requests**, ever |
| $1/t$ | 4.61 by 100, 9.21 by 10⁴, 18.42 by 10⁸… **grows forever** (like $\ln t$) |

Whether the tail shrinks fast enough decides whether "eventually" is
bounded. It's the same question as whether a backlog, a log file or a
cache stays finite. `improperIntegral` handles ±∞ bounds by integrating
over doubling intervals until the contributions become negligible. That
only makes sense when the integral converges.

## 8. Monte Carlo: integrating with random darts

Throw random points into a 1×1 square. The fraction inside the quarter
circle $x^2 + y^2 \le 1$ estimates its area, $\pi/4$. In general:

$$\int f \;\approx\; \text{(volume of the region)} \times \text{(average of } f \text{ at random points)}$$

| Darts | π estimate | Actual error | Typical error |
|---|---|---|---|
| 100 | 3.40000 | 0.26 | ±0.16 |
| 10 000 | 3.14280 | 0.0012 | ±0.016 |
| 1 000 000 | 3.14067 | 0.00092 | ±0.0016 |

- Any single run involves luck (the 10 000-dart run got lucky). The
  **typical** error shrinks like $1/\sqrt N$: 100× more darts for 10× more
  accuracy.
- That's slow, but it **doesn't get worse with more dimensions**, while
  grid methods need $n^d$ points. That's why ray tracers, financial risk
  models and Bayesian inference use random sampling.
- Seed the generator (`Random(42)`) to make results reproducible in tests.

## 9. Adaptive integration: divide and conquer

A latency curve that is flat except for a 0.1-second spike. Evenly spaced
points can step right over it:

| Method | Calls | Result (exact 18.862269) |
|---|---|---|
| Simpson, evenly spaced | 21 | 10.000008, **missed the spike** |
| Adaptive Simpson | 1753 | 18.862269 |

Adaptive Simpson compares an estimate on an interval with the estimates on
its two halves. If they agree, it's done; if not, it recurses into each
half. Effort piles up exactly where the function is hard, like a quadtree
refining only the busy regions. Its default tolerance is tight, which is
why it spends many calls here; loosen `tolerance:` when speed matters more
than digits.

## Cheat sheet

| Situation | Use |
|---|---|
| Total from recorded, evenly spaced samples | `trapezoidalSamples(values, dt)` |
| Total from uneven samples | trapezoids with each interval's own width (section 5) |
| Smooth function you can call | `adaptiveSimpson` (safe default) or `gaussLegendre` (few calls) |
| Exact answer / formula | `Expr.antiderivative`, `Expr.definiteIntegral` |
| A bound is ±∞ | `improperIntegral` |
| Many dimensions or an odd-shaped region | `monteCarloIntegrate`, `doubleIntegral` |
| A probability | the distribution's CDF (`normalCdf`, `poissonCdf`, …) |
| Average over time | area ÷ width, never a plain mean of uneven samples |
