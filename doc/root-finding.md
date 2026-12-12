# Root finding

Source: [lib/root_finding.dart](../lib/root_finding.dart) ·
Tour: [bin/modules_example.dart](../bin/modules_example.dart) ·
Further reading: OpenStax *Calculus Volume 1* (Newton's method), in
[references/](../references/README.md)

**Root finding = "find the input that makes this function return zero".**
Any "find the x where f(x) hits a target" question becomes a root-finding
problem: solve `f(x) - target == 0`.

| Question | Function whose root you want |
|---|---|
| Max request rate that keeps latency under the SLO? | `latency(rate) - slo` |
| Interest or growth rate that reaches a goal? | `value(rate) - goal` |
| Where do two cost curves cross? | `costA(n) - costB(n)` |
| Break-even point? | `revenue(x) - cost(x)` |

For polynomials the library also has closed-form and all-roots solvers
([equations.md](equations.md)). The methods here work on **any** function,
including black boxes like simulations or benchmarks.

## The four methods

All return a `RootResult(root, iterations, converged)`, so you can check
`converged` instead of trusting a silent answer.

| Method | Update | Speed | Needs | Can fail when |
|---|---|---|---|---|
| `bisection(f, a, b)` | halve the bracket keeping the sign change | 1 bit per step (~40 steps for 1e-12) | `f(a)`, `f(b)` with opposite signs | never, if f is continuous; throws if no sign change |
| `newtonRaphson(f, df, x0)` | $x - f(x)/f'(x)$ | digits **double** each step (~5 steps) | derivative `df`, good start | bad start, `f' = 0`, cycles |
| `secant(f, x0, x1)` | Newton with slope from the last two points | ~1.6× digits per step | two starting points | like Newton |
| `fixedPoint(g, x0)` | $x \leftarrow g(x)$ | linear | rewrite as $x = g(x)$ | $\lvert g'\rvert \ge 1$ near the answer |

```dart
double f(double x) => x * x - 2;
bisection(f, 0, 2);                 // ~41 iterations
newtonRaphson(f, (x) => 2 * x, 1);  // 5 iterations
secant(f, 1, 2);
fixedPoint((x) => (x + 2 / x) / 2, 1);
```

**Practical recipe:** use bisection when you can bracket the root and need a
guarantee. Use Newton or secant when you're close and need speed. Robust
libraries (Brent's method) combine both: try a fast step, and fall back to
bisection when it misbehaves.

### Bisection is binary search

```dart
final mid = lo + (hi - lo) / 2;  // same overflow-safe midpoint as binary search
if (f(lo) * f(mid) < 0) hi = mid; else lo = mid;
```

It needs only a sign, not a value, so it works on any monotone yes/no
question too. That is `lastTrue`.

### `lastTrue`: bisection on integers

```dart
// Largest n in [lo, hi] where a monotone predicate holds.
lastTrue(1, 1000000, (batch) => latencyMs(batch) <= 100);
```

| Scenario | Predicate |
|---|---|
| `git bisect`: first bad commit | `!testsPass(commit)` (flip for "last good") |
| Largest batch or page size under an SLO | `latency(size) <= slo` |
| Capacity testing | `errorRate(load) < 0.1%` |
| Minimum replicas for a target | `availability(n) >= target` |

$O(\log n)$ evaluations, so searching a million candidates takes about 20
benchmark runs.

### Newton's method: why it's so fast

Near a simple root, the error **squares** each step:
$e_{n+1} \approx C e_n^2$. So 1e-2 → 1e-4 → 1e-8 → 1e-16. Hardware and
libraries compute `sqrt` and division this way, and so does the famous
"fast inverse square root" from Quake III.

Watch out for:

- **Zero derivative:** throws `StateError` instead of dividing by zero.
- **Bad starting point:** can diverge or cycle. Check `converged`.
- **Repeated roots:** convergence drops to linear (same cause as the
  [polynomial accuracy limit](equations.md#polynomial-equations)).

## Stopping criteria

Each method stops when the step is below `tolerance × (1 + |x|)`. This
behaves like an absolute tolerance near zero and a relative one for large
values, the same mixed test that `closeTo`-style comparisons should use.
`maxIterations` guarantees the loop terminates.
