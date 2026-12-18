# Limits from scratch

Runnable companion: [bin/limits_intuition.dart](../bin/limits_intuition.dart)
(every number on this page is printed by it) ·
Source: `limit`, `limitAtInfinity` in [lib/calculus.dart](../lib/calculus.dart) ·
Related: [calculus.md](calculus.md#3-limits-behaviour-at-the-edge) (library API),
[derivatives.md](derivatives.md), [fundamental-theorem.md](fundamental-theorem.md),
[series.md](series.md#summing-infinite-series-sumseries)

No maths is assumed beyond basic programming. By the end, this line should
read like a unit test:

$$\lim_{x\to a} f(x) = L \iff \text{for every } \varepsilon > 0 \text{ there is a } \delta > 0 \text{ with } 0 < |x - a| < \delta \implies |f(x) - L| < \varepsilon$$

```sh
dart run bin/limits_intuition.dart
```

## The one-line version

A **limit** is the value a loop's output settles towards as you keep
shrinking the step. You've seen it every time you watched an iterative
algorithm converge and read the answer off the last few lines.

$\lim_{x\to a} f(x) = L$ means: **feed $f$ inputs ever closer to $a$ (but
never $a$ itself) and the outputs home in on $L$.** The limit exists even
when $f(a)$ is `NaN`.

```dart
// The whole idea, as code: shrink h and watch the output settle.
for (var h = 0.1; h > 1e-5; h /= 10) {
  print('${f(a - h)}  ${f(a + h)}'); // both columns approach the limit L
}
```

Calculus is built on this one move. A derivative is a limit, an integral is
a limit, $e$ is a limit, and an infinite sum is a limit.

## Symbol cheat sheet

| Symbol | Plain meaning | In code |
|---|---|---|
| $\lim$ | "limit": short for the Latin *limes*, a boundary | the value the loop settles on |
| $x \to a$ | "x goes to a": $x$ gets as close to $a$ as you like, but never equals it | `x = a + h` with `h` shrinking |
| $\lim_{x\to a} f(x) = L$ | "the limit of f(x) as x goes to a is L" | `limit(f, a) == L` |
| $h$ | a small gap between $x$ and $a$ | `h = 0.1, 0.01, …` |
| $x \to 0^+$ | approach 0 from the right (positive side) | `x = 0 + h` |
| $x \to 0^-$ | approach 0 from the left (negative side) | `x = 0 - h` |
| $\infty$ | "infinity": not a number, but "bigger than any number you name" | `double.infinity` |
| $x \to \infty$ | $x$ grows without end | `x = 10, 100, 1000, …` |
| $f(x) \to \infty$ | the output grows without bound (it doesn't settle) | `limit` returns `Infinity` |
| $\lvert x - a\rvert$ | absolute value: the distance between $x$ and $a$ | `(x - a).abs()` |
| $\varepsilon$ | epsilon, Greek "e" for **error**: how close the output must be | the tolerance in `closeTo(L, eps)` |
| $\delta$ | delta, Greek "d" for **distance**: how close the input must be | the window `|x - a| < delta` |
| $\Delta x$, $\Delta y$ | capital delta, "change in" | `x2 - x1`, `y2 - y1` |
| $\frac{0}{0}$ | an **indeterminate form**: the formula alone can't tell you the answer | `0.0 / 0.0` is `NaN` |
| $\sum_{n=1}^{\infty}$ | add terms forever; means the limit of the running total | `for (n = 1; …) sum += …` |
| $S_n$ | the **partial sum**: total of the first $n$ terms | `sum` after `n` loop passes |
| $e$ | 2.71828…, the limit of $(1 + 1/n)^n$ | `math.e` |

The arrow $\to$ became standard in the early 1900s; before that people
wrote "as $x$ approaches $a$" in words. $\varepsilon$ and $\delta$ come
from Cauchy and Weierstrass in the 1800s. The usual story is that they're
Greek initials for *erreur* (error) and *différence* (distance). Most of
the time you can
read them as "a tolerance on the output" and "a window on the input".

## 1. Watching a loop converge

Pick a target input $a = 3$ and the function $f(x) = x^2$. Step towards 3
from both sides with a gap $h$ that shrinks by 10 each time:

```text
h = 1.0     f(3 − h) =  4.000000  f(3 + h) = 16.000000
h = 0.1     f(3 − h) =  8.410000  f(3 + h) =  9.610000
h = 0.01    f(3 − h) =  8.940100  f(3 + h) =  9.060100
h = 0.001   f(3 − h) =  8.994001  f(3 + h) =  9.006001
h = 0.0001  f(3 − h) =  8.999400  f(3 + h) =  9.000600
```

Both columns close in on 9. That settled value is the limit:

$$\lim_{x\to 3} x^2 = 9$$

Notice we never computed $f(3)$. A limit only looks at inputs *near* $a$.
Here $f(3)$ is also 9, so the limit tells us nothing new. The next section
is the case where it does.

## 2. Holes: when $f(a)$ is $\frac{0}{0}$

Try $g(x) = \frac{x^2 - 1}{x - 1}$ at $x = 1$. The top is $1 - 1 = 0$ and
the bottom is $1 - 1 = 0$. Dart gives `NaN` ("not a number"), and so does
$\frac{\sin x}{x}$ at 0:

```text
g(1) = (1² − 1)/(1 − 1) = NaN    sin(0)/0 = NaN
h = 0.1     g(1 − h) = 1.900000  g(1 + h) = 2.100000  sin(h)/h = 0.9983341665
h = 0.01    g(1 − h) = 1.990000  g(1 + h) = 2.010000  sin(h)/h = 0.9999833334
h = 0.001   g(1 − h) = 1.999000  g(1 + h) = 2.001000  sin(h)/h = 0.9999998333
h = 0.0001  g(1 − h) = 1.999900  g(1 + h) = 2.000100  sin(h)/h = 0.9999999983
```

Nearby, everything is calm: $g$ settles on 2 and $\frac{\sin x}{x}$ on 1.

Why? For every $x$ except 1, $x^2 - 1 = (x - 1)(x + 1)$, so the $(x - 1)$
cancels and $g(x) = x + 1$. The graph of $g$ is the straight line
$y = x + 1$ with **one point missing**: a hole at $(1, 2)$.

So $\frac{0}{0}$ isn't an error in the maths. It means "the formula can't
decide on its own; look nearby". Mathematicians call it an
**indeterminate form**. The limit fills the hole:

$$\lim_{x\to 1}\frac{x^2 - 1}{x - 1} = 2 \qquad \lim_{x\to 0}\frac{\sin x}{x} = 1$$

In code, you fill the hole with a special case. This is exactly how
`sinc` functions in signal-processing libraries are written:

```dart
double sinc(double x) => x == 0 ? 1.0 : math.sin(x) / x;
```

```text
filled sinc: x == 0 ? 1.0 : sin(x)/x  ->  at 0: 1.0
```

## 3. One-sided limits, and when a limit doesn't exist

You can approach a point from two directions:

- $x \to 0^+$: from the **right**, through positive numbers ($x = +h$).
  The little $+$ means "from the plus side".
- $x \to 0^-$: from the **left**, through negative numbers ($x = -h$).

A normal (two-sided) limit exists only if **both sides settle on the same
value**. Three ways that fails:

```text
h = 0.1     1/(+h) =    10  1/(−h) =    -10  sign(+h) = 1.0  sign(−h) = -1.0
h = 0.01    1/(+h) =   100  1/(−h) =   -100  sign(+h) = 1.0  sign(−h) = -1.0
h = 0.001   1/(+h) =  1000  1/(−h) =  -1000  sign(+h) = 1.0  sign(−h) = -1.0
h = 0.0001  1/(+h) = 10000  1/(−h) = -10000  sign(+h) = 1.0  sign(−h) = -1.0
```

1. **Blows up in opposite directions.** $\frac{1}{x}$: the right side grows
   without bound ($\lim_{x\to0^+}\frac1x = +\infty$), the left side falls
   without bound ($\lim_{x\to0^-}\frac1x = -\infty$). No single answer.
2. **A jump.** `sign(x)` is 1 on the right and −1 on the left. Each side
   settles, but on different values. Think of a feature flag flipping at a
   timestamp.
3. **Oscillation.** $\sin\frac1x$ never settles at all. As $x$ shrinks,
   $\frac1x$ races through whole turns faster and faster, so the output
   keeps swinging between −1 and 1:

```text
x = 0.1      sin(1/x) = -0.5440
x = 0.01     sin(1/x) = -0.5064
x = 0.001    sin(1/x) = 0.8269
x = 0.0001   sin(1/x) = -0.3056
x = 0.00001  sin(1/x) = 0.0357
x = 3.1815e-4 … 3.1657e-4: sin(1/x) = 1, -1, 1, -1, 1, -1
```

The last line picks six tiny inputs that are almost equal, and the outputs
flip between 1 and −1. However close you get, there's no value to settle
on. It's a loop that never converges.

## 4. Limits at infinity

$x \to \infty$ means "let $x$ grow larger than any number you name". The
question is the same: does the output settle?

```text
x = 1e+1   1/x = 0.100000  (3x² + 1)/(x² + 5) = 2.86666667  x² = 1e+2
x = 1e+2   1/x = 0.010000  (3x² + 1)/(x² + 5) = 2.99860070  x² = 1e+4
x = 1e+3   1/x = 0.001000  (3x² + 1)/(x² + 5) = 2.99998600  x² = 1e+6
x = 1e+6   1/x = 0.000001  (3x² + 1)/(x² + 5) = 3.00000000  x² = 1e+12
```

- $\lim_{x\to\infty}\frac1x = 0$. The graph gets ever closer to the line
  $y = 0$ without touching it. Such a line is a **horizontal asymptote**
  (Greek for "not falling together").
- $\lim_{x\to\infty}\frac{3x^2 + 1}{x^2 + 5} = 3$. For huge $x$, the $+1$
  and $+5$ are crumbs next to $3x^2$ and $x^2$, so the ratio is about
  $\frac{3x^2}{x^2} = 3$. The asymptote is $y = 3$.
- $x^2$ doesn't settle. We write $\lim_{x\to\infty}x^2 = \infty$, but
  that's shorthand for "**grows without bound**", not "equals a number
  called infinity". The limit, strictly, doesn't exist.

## 5. ε–δ: the definition as a test

"Settles towards" is vague. In the 1800s mathematicians turned it into a
precise contract with two parties:

1. **You** name an output tolerance $\varepsilon$ (epsilon, for *error*),
   as tight as you like: 0.1, 0.001, $10^{-6}$…
2. **I** must reply with an input window $\delta$ (delta, for *distance*),
   so that **every** $x$ within $\delta$ of $a$ (other than $a$ itself)
   gives an output within $\varepsilon$ of $L$.

If I can always reply, **whatever** $\varepsilon$ you pick, then
$\lim_{x\to a} f(x) = L$. In symbols:

$$\forall\varepsilon > 0\ \ \exists\delta > 0:\quad 0 < |x - a| < \delta \implies |f(x) - L| < \varepsilon$$

Read $\forall$ as "for every", $\exists$ as "there exists", and
$\implies$ as "guarantees". The $0 < |x - a|$ part says "but not $x = a$
itself": that's what lets holes have limits.

It's an SLA: "for any latency target you name, I can name a load level
that keeps us under it." Or a test with a tolerance:

```dart
expect(f(x), closeTo(L, epsilon)); // must pass for EVERY x with 0 < |x - a| < delta
```

The script runs this test. It samples 2,000 inputs inside the window and
halves $\delta$ until they all pass:

```text
ε = 0.1       δ for g(x) → 2 at 1: 0.0625                  δ for sin(x)/x → 1 at 0: 0.5
ε = 0.01      δ for g(x) → 2 at 1: 0.0078125               δ for sin(x)/x → 1 at 0: 0.125
ε = 0.001     δ for g(x) → 2 at 1: 0.0009765625            δ for sin(x)/x → 1 at 0: 0.0625
ε = 0.000001  δ for g(x) → 2 at 1: 9.5367431640625e-7      δ for sin(x)/x → 1 at 0: 0.001953125
sign(x) → 0 at 0 with ε = 0.5: δ = null   (no window works: the jump fails the test)
```

A tighter $\varepsilon$ needs a narrower $\delta$, but there's always one.
For $g(x) = x + 1$ the output error equals the input distance, so
$\delta = \varepsilon$ works (the search finds the next power of 2 below).
For the jump, no window around 0 keeps `sign(x)` within 0.5 of any single
value, so the contract can't be met.

A sampled test can't *prove* the contract (it checks 2,000 points, not
all of them). A proof does the algebra once for every $x$. The test still
shows what the definition is asking.

## 6. The derivative is a limit

The **slope** between $x$ and $x + h$ is change in output over change in
input:

$$\frac{\Delta y}{\Delta x} = \frac{f(x + h) - f(x)}{h}$$

At $h = 0$ this is $\frac{0}{0}$, a hole just like section 2. The
**derivative** is the limit that fills it:

$$f'(x) = \lim_{h\to0}\frac{f(x + h) - f(x)}{h}$$

For $f(x) = x^2$ at $x = 3$, algebra gives
$\frac{(3 + h)^2 - 9}{h} = \frac{6h + h^2}{h} = 6 + h$, which goes to 6:

```text
h = 1.0    Δy/Δx = 7.000000
h = 0.1    Δy/Δx = 6.100000
h = 0.01   Δy/Δx = 6.010000
h = 0.001  Δy/Δx = 6.001000
at h = 0 itself: (f(3 + 0) − f(3))/0 = NaN
```

The integral is a limit too: a sum of thin slices as the slice width goes
to 0. See [fundamental-theorem.md](fundamental-theorem.md) and
[integration.md](integration.md).

## 7. $e$ is a limit: compound interest

A bank pays 100% interest a year. Paid once, £1 becomes £2. Split into $n$
payments of $\frac1n$ each, compounded, it becomes $(1 + \frac1n)^n$. More
payments help, but less and less:

```text
yearly        n = 1         £2.000000
monthly       n = 12        £2.613035
daily         n = 365       £2.714567
hourly        n = 8760      £2.718127
every second  n = 31536000  £2.718282
e = math.e      £2.718282
```

The amount settles on 2.71828…, which is the number $e$:

$$e = \lim_{n\to\infty}\left(1 + \frac1n\right)^n$$

This is why $e$ appears in continuous growth, decay, and the maths of
retries and queues. [series.md](series.md#4-three-worked-examples) shows
another route to the same number.

## 8. Infinite series: the limit of the partial sums

What can $\frac12 + \frac14 + \frac18 + \dots = 1$ mean, when no computer
can add forever? It means: the running total after $n$ terms, called the
**partial sum** $S_n$, has limit 1 as $n \to \infty$:

$$\sum_{n=1}^{\infty} a_n = \lim_{n\to\infty} S_n, \qquad S_n = a_1 + a_2 + \dots + a_n$$

```text
n = 1        S_n of 1/2ⁿ = 0.5000000000  S_n of 1/n = 1.0000
n = 10       S_n of 1/2ⁿ = 0.9990234375  S_n of 1/n = 2.9290
n = 100      S_n of 1/2ⁿ = 1.0000000000  S_n of 1/n = 5.1874
n = 1000     S_n of 1/2ⁿ = 1.0000000000  S_n of 1/n = 7.4855
n = 10000    S_n of 1/2ⁿ = 1.0000000000  S_n of 1/n = 9.7876
n = 100000   S_n of 1/2ⁿ = 1.0000000000  S_n of 1/n = 12.0901
n = 1000000  S_n of 1/2ⁿ = 1.0000000000  S_n of 1/n = 14.3927
sumSeries 1/2ⁿ: sum = 1.0, converged = true   sumSeries 1/n: converged = false
```

The halves **converge** to 1. The **harmonic series** $1 + \frac12 +
\frac13 + \dots$ creeps up forever, even though its terms shrink to 0. It
**diverges**. Shrinking terms aren't enough; they must shrink fast
enough. The library's `sumSeries` reports which case it saw:

```dart
sumSeries((n) => math.pow(0.5, n).toDouble(), start: 1); // sum 1.0, converged: true
sumSeries((n) => 1 / n, start: 1, maxTerms: 2000);       // converged: false
```

## 9. Big-O and the dominant term

An algorithm costs $n^2 + 100n$ steps. Why do we call it $O(n^2)$ and drop
the $100n$? Because of a limit. Divide by $n^2$:

$$\frac{n^2 + 100n}{n^2} = 1 + \frac{100}{n} \;\xrightarrow{\;n\to\infty\;}\; 1$$

```text
n = 10       (n² + 100n)/n² = 11.0000  share of 100n = 90.91%  (n log₂ n)/n² = 0.332193
n = 100      (n² + 100n)/n² =  2.0000  share of 100n = 50.00%  (n log₂ n)/n² = 0.066439
n = 1000     (n² + 100n)/n² =  1.1000  share of 100n =  9.09%  (n log₂ n)/n² = 0.009966
n = 10000    (n² + 100n)/n² =  1.0100  share of 100n =  0.99%  (n log₂ n)/n² = 0.001329
n = 1000000  (n² + 100n)/n² =  1.0001  share of 100n =  0.01%  (n log₂ n)/n² = 0.000020
```

For small $n$ the $100n$ part is most of the work (91% at $n = 10$). For
large $n$ it vanishes, and $n^2$ is the **dominant term**. Big-O is a
statement about the limit as $n \to \infty$: $f$ is $O(g)$ when
$\frac{f(n)}{g(n)}$ stays bounded. And $\frac{n\log_2 n}{n^2} \to 0$ says
an $O(n\log n)$ sort eventually beats an $O(n^2)$ one, whatever the
constants.

The same move gives the amortised cost of a growable array (about 2 copies
per element as $n \to \infty$); see
[calculus.md](calculus.md#3-limits-behaviour-at-the-edge).

## 10. Floating-point pitfalls

The obvious way to compute a limit numerically is "plug in a really small
$h$". With `double`s that backfires. Take
$\lim_{x\to0}\frac{1 - \cos x}{x^2} = 0.5$:

```text
x = 0.1      (1 − cos x)/x² = 0.49958347219741783
x = 0.001    (1 − cos x)/x² = 0.49999995832550326
x = 0.00001  (1 − cos x)/x² = 0.5000000413701854
x = 1e-7     (1 − cos x)/x² = 0.4996003610813205
x = 1e-8     (1 − cos x)/x² = 0.0
x = 1e-9     (1 − cos x)/x² = 0.0
```

It gets better, then worse, then plain wrong. A `double` holds about 16
significant digits. For tiny $x$, $\cos x$ is $0.99999\dots$ and
$1 - \cos x$ cancels nearly all of them, leaving rounding noise. This is
**catastrophic cancellation**. Below $x \approx 10^{-8}$, `cos(x)` rounds
to exactly `1.0` and the answer collapses to 0.

The compound-interest limit breaks the same way:

```text
n = 1e+8   (1 + 1/n)^n = 2.7182817983473577   1 + 1/n == 1? false
n = 1e+15  (1 + 1/n)^n = 3.035035206549262   1 + 1/n == 1? false
n = 1e+16  (1 + 1/n)^n = 1.0   1 + 1/n == 1? true
```

At $n = 10^{16}$, $1 + 10^{-16}$ rounds to exactly 1, and $1^n = 1$. The
same trade-off decides the step size for numerical derivatives; see
[derivatives.md](derivatives.md#choosing-h-the-classic-floating-point-trade-off).

**Rule of thumb:** when a limit is $\frac{0}{0}$ in floating point, don't
shrink $h$ until it breaks. Either simplify the formula first (as in
section 2), or use moderate $h$ values and extrapolate, which is what the
library does.

## 11. The library: `limit` and `limitAtInfinity`

```dart
import 'package:dart_eng_math/dart_eng_math.dart';

limit((x) => math.sin(x) / x, 0);                 // 1
limit((x) => 1 / x, 0, side: LimitSide.right);    // Infinity  (x → 0⁺)
limit((x) => 1 / x, 0);                           // throws StateError
limitAtInfinity((n) => math.pow(1 + 1 / n, n).toDouble()); // e
```

```text
limit(sin(x)/x, 0)            = 1.0000000000000002
limit((x² − 1)/(x − 1), 1)    = 1.9999999999999991
limit((1 − cos x)/x², 0)      = 0.5000000000195215
limit(1/x, 0, right)          = Infinity
limit(1/x, 0, left)           = -Infinity
limit(1/x, 0)                 = StateError: Limit at 0 does not exist: left -Infinity, right Infinity
limit(sign(x), 0)             = StateError: Limit at 0 does not exist: left -1.0, right 1.0
limitAtInfinity((1 + 1/n)^n)  = 2.7182818284583896
limitAtInfinity((3x² + 1)/(x² + 5)) = 3.000000000015369
```

How it avoids section 10's trap:

1. It **never evaluates $f(a)$**, so holes don't matter.
2. It samples $f(a \pm h)$ at safe sizes $h = 0.1, 0.05, 0.025, \dots$
   (7 values, halving each time).
3. It fits a smooth curve through those points and reads off its value at
   $h = 0$. This is **Richardson extrapolation** (via Neville's
   algorithm): predict where the loop is heading instead of running it
   into the rounding noise. That's how $(1 - \cos x)/x^2$ comes out as
   0.5 to 10 digits, where the direct loop gave 0.
4. If the extrapolation isn't self-consistent (a jump, blow-up, or
   non-smooth function), it falls back to direct evaluation at
   $h = 10^{-3} \dots 10^{-12}$, detects growth towards $\pm\infty$, or
   throws.
5. It computes both one-sided limits and **throws `StateError`** if they
   disagree, just like the ε–δ test in section 5 failing.
6. `limitAtInfinity` substitutes $x = 1/t$ and takes $t \to 0^+$, turning
   "huge $x$" into "tiny $t$".

Treat the result like any numerical answer: accurate, not exact (note the
`1.0000000000000002`), and wrapped in a `try` when the limit might not
exist.

## Why developers care

| You want to… | Limit view |
|---|---|
| Write `sinc`, `x·log(x)` or `(e^x − 1)/x` without `NaN` at 0 | the limit is the value to special-case the hole with |
| Compare algorithms | Big-O is the limit of a cost ratio as $n \to \infty$; the dominant term wins |
| Pick a step size for numerical derivatives | shrink $h$ until truncation and rounding errors balance; see [derivatives.md](derivatives.md) |
| Decide whether an iterative loop has converged | the ε–δ idea: stop when outputs stay within a tolerance |
| Bound the best-case speed-up from parallelism | Amdahl's law: $\lim_{p\to\infty}$ speed-up $= 1/s$ |
| Model continuous growth or decay | $e = \lim (1 + 1/n)^n$; `math.exp` everywhere |
| Sum an infinite series (probabilities, retries, geometric back-off) | the limit of the partial sums; check `converged` |
| Write tolerance-based tests | `closeTo(L, epsilon)` is the ε half of the definition |

## Exercises

Every numeric answer is printed in section 12 of the script.

1. A helper that converts a continuous growth rate into a per-step factor
   computes `(math.exp(2 * x) - 1) / x`. Your dashboard calls it with
   `x = 0` and shows `NaN`. Which value should the `x == 0` special case
   return?

   <details><summary>Answer</summary>

   It's $\frac00$ at 0, so look nearby (section 2). Just left and right of
   0 the outputs sit either side of 2, and the library agrees. Return
   `2.0`.

   ```text
   Ex 1: growth(0) = NaN   growth(±0.001) = 1.998001, 2.002001   limit = 2.000000
   ```

   </details>

2. Storage costs 10 cents per GB below 100 GB and 8 cents per GB from
   100 GB up. What do the one-sided limits of the price at 100 GB say, and
   is there a two-sided limit?

   <details><summary>Answer</summary>

   Coming from below you see 10; coming from above you see 8. Both sides
   settle, but on different values: a jump, like `sign(x)` in section 3.
   So there's no two-sided limit and `limit` throws.

   ```text
   Ex 2: left = 10.0   right = 8.0
         two-sided: StateError: Limit at 100 does not exist: left 10.0, right 8.0
   ```

   </details>

3. A batch writer handles $n$ records per flush, and each flush has a fixed
   overhead, so its throughput is $\frac{500n}{n + 20}$ records/s. What
   ceiling does throughput approach as batches grow, and what batch size
   gets you half of it?

   <details><summary>Answer</summary>

   For huge $n$ the $+20$ is a crumb next to $n$, so the ratio heads to
   $\frac{500n}{n} = 500$: a horizontal asymptote (section 4). At
   $n = 20$ the bottom is $2n$, giving exactly half.

   ```text
   Ex 3: throughput(20) = 250.0   throughput(1000) = 490.20   limit as n → ∞ = 500.0000
   ```

   </details>

4. Algorithm A costs $50\,n\log_2 n$ steps and algorithm B costs $n^2$.
   Find $\lim_{n\to\infty}\frac{50\,n\log_2 n}{n^2}$. From which $n$ is B
   the more expensive one?

   <details><summary>Answer</summary>

   The ratio simplifies to $\frac{50\log_2 n}{n}$, and $n$ outgrows
   $\log_2 n$, so the limit is 0: A eventually wins, whatever the 50
   (section 9). A loop finds the first $n$ where $n^2$ is bigger.

   ```text
   Ex 4: ratio at n = 1e6: 0.000997   n² first exceeds 50·n·log₂ n at n = 439
   ```

   </details>

5. A job is 5% serial and 95% parallel. On $p$ cores Amdahl's law gives a
   speed-up of $\frac{1}{0.05 + 0.95/p}$. What's the best you can ever get,
   however many cores you buy?

   <details><summary>Answer</summary>

   As $p \to \infty$, $\frac{0.95}{p} \to 0$ and the speed-up tends to
   $\frac{1}{0.05} = 20$. Going from 8 to 64 cores already shows the
   flattening.

   ```text
   Ex 5: speed-up on 8 cores = 5.93   on 64 = 15.42   limit as p → ∞ = 20.0000
   ```

   </details>

6. A client polls with delays of 200 ms, 100 ms, 50 ms, … (halving each
   time, forever). What's the total wait? Separately, each attempt of a
   request succeeds with probability 0.8, independently; the expected
   number of attempts is $\sum_{k\ge1} k\cdot0.8\cdot0.2^{k-1}$. What does
   that series converge to?

   <details><summary>Answer</summary>

   The delays are $200 \cdot \frac{1}{2^k}$, and their partial sums settle
   on $200 \cdot 2 = 400$ (section 8). The attempt series converges to
   $\frac{1}{0.8} = 1.25$. `sumSeries` confirms both.

   ```text
   Ex 6: total wait = 400.0000 ms (converged = true)   expected attempts = 1.2500
   ```

   </details>

7. A sensor calibration is $f(x) = 3x + 1$, so $\lim_{x\to2} f(x) = 7$. A
   test requires outputs within $\varepsilon = 0.003$ of 7. Find the
   widest input window $\delta$ that works, and compare with what
   section 5's halving search returns.

   <details><summary>Answer</summary>

   $|f(x) - 7| = |3x - 6| = 3|x - 2|$. That's below $\varepsilon$ exactly
   when $|x - 2| < \frac{\varepsilon}{3}$, so $\delta = 0.001$. The search
   only tries powers of 2, so it returns the first one below 0.001.

   ```text
   Ex 7: exact δ = ε/3 = 0.001000   findDelta(3x + 1 → 7 at 2, ε = 0.003) = 0.0009765625
   ```

   </details>

8. A statistics routine computes $\frac{\sqrt{1 + x} - 1}{x}$, whose limit
   at 0 is 0.5. Explain what goes wrong for tiny $x$ in floating point,
   and rewrite the formula so it stays accurate.

   <details><summary>Answer</summary>

   $\sqrt{1 + x}$ is $1.000\dots$, so subtracting 1 throws away most of the
   digits: catastrophic cancellation (section 10). Multiply top and bottom
   by $\sqrt{1 + x} + 1$. The top becomes $(1 + x) - 1 = x$, which cancels
   with the bottom, leaving $\frac{1}{\sqrt{1 + x} + 1}$ with no
   subtraction at all.

   ```text
   Ex 8: x = 0.000001  direct = 0.4999998750587764   rewritten = 0.49999987500006243
   Ex 8: x = 1e-12     direct = 0.5000444502911705   rewritten = 0.499999999999875
   Ex 8: x = 1e-17     direct = 0.0                  rewritten = 0.5
   ```

   </details>

## Recap

1. $\lim_{x\to a} f(x) = L$: as inputs get closer to $a$ (never equal),
   outputs settle on $L$. It's the last line of a converging loop.
2. $f(a)$ can be $\frac00$ (`NaN`) and the limit still exist: a hole you
   can fill, like `x == 0 ? 1.0 : sin(x) / x`.
3. $0^+$ and $0^-$ mean "from the right" and "from the left". A limit needs
   both sides to agree; blow-ups, jumps and oscillation all fail.
4. $x \to \infty$ asks where the output heads for huge inputs; a settled
   value is a horizontal asymptote. "$\to \infty$" means "grows without
   bound".
5. ε–δ is a contract: for every output tolerance $\varepsilon$ there's an
   input window $\delta$. It's `closeTo` for every input near $a$.
6. Derivatives ($\Delta y/\Delta x$ as $h \to 0$), $e$
   ($(1 + 1/n)^n$), infinite series (partial sums) and Big-O (cost ratios)
   are all limits.
7. In floating point, shrinking $h$ too far causes catastrophic
   cancellation. `limit` uses moderate $h$ plus Richardson extrapolation
   instead.
