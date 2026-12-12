# Series: power series, generating functions, Fourier series

Source: [lib/series.dart](../lib/series.dart) ·
Tour: [bin/series_laplace_example.dart](../bin/series_laplace_example.dart) ·
Related: [calculus.md](calculus.md) (Taylor polynomials of expressions),
[binomial-theorem.md](binomial-theorem.md) (the binomial series) ·
Further reading: OpenStax *Calculus Volume 2* (sequences and series;
download link in [references/](../references/README.md)), *Mathematics for
Computer Science* (generating functions)

A **series** is an infinite sum. Programmers meet series in three forms:

| Form | Looks like | Used for |
|---|---|---|
| Power series | $\sum c_n x^n$ | how `exp`, `sin` and friends are computed; fast approximations; error analysis |
| Generating function | $\sum a_n x^n$ where $a_n$ counts something | counting combinations, solving recurrences |
| Fourier series | $\sum a_n\cos n\omega t + b_n\sin n\omega t$ | periodic signals: clocks, audio, daily traffic cycles |

## Power series: `PowerSeries`

A power series is an infinite polynomial. A computer keeps the first $n$
coefficients and tracks the rest as $O(x^n)$, "error of order $x^n$":

```dart
PowerSeries.exp(6);  // 1 + x + 0.5x^2 + 0.166667x^3 + … + O(x^6)
```

Think of it as a `List<double>` of coefficients with exact arithmetic on
the kept terms. Results are truncated to the shorter operand, so **every
coefficient you get back is correct**, a nice invariant to rely on.

### Maclaurin and Taylor series

A smooth function is determined near a point $a$ by its derivatives there:

$$f(x) = \sum_{n=0}^{\infty}\frac{f^{(n)}(a)}{n!}(x-a)^n$$

The **Maclaurin series** is the special case $a = 0$.

| Built in | Series | Converges for |
|---|---|---|
| `PowerSeries.exp` | $\sum x^n/n!$ | all $x$ |
| `.sin`, `.cos`, `.sinh`, `.cosh` | alternating / all odd or even factorial terms | all $x$ |
| `.ln1p` | $\ln(1+x) = x - x^2/2 + x^3/3 - \dots$ | $-1 < x \le 1$ |
| `.atan` | $x - x^3/3 + x^5/5 - \dots$ | $\lvert x\rvert \le 1$ |
| `.geometric` | $1/(1-x) = 1 + x + x^2 + \dots$ | $\lvert x\rvert < 1$ |
| `.binomial(r, n)` | $(1+x)^r = \sum\binom{r}{k}x^k$ | $\lvert x\rvert < 1$ |

For any expression, `maclaurinSeries` and `taylorSeries` differentiate
symbolically:

```dart
maclaurinSeries(Expr.parse('1/(1 + exp(-x))'), 'x', 6);
// 0.5 + 0.25x - 0.0208333x^3 + … : sigmoid ≈ 0.5 + x/4 near 0
taylorSeries(Expr.parse('ln(x)'), 'x', 1, 4); // (x − 1) − 0.5(x − 1)^2 + …
```

**Why this matters in practice:**

- **Library implementations.** `sin`, `exp` and `log` are short polynomials
  (often minimax-tuned Taylor polynomials) evaluated after reducing the
  input into a small range. The tour shows why: the error of 6 terms of
  $e^x$ grows from $10^{-9}$ at $x = 0.1$ to 2% at $x = 2$.
- **Fast approximations** in shaders, games, embedded code and ML kernels
  (GELU and sigmoid approximations, `fastExp`).
- **Error analysis.** Finite differences, ODE steppers and the
  $(1+x)^r \approx 1 + rx$ estimate are all "truncated Taylor series", and
  their error is the first dropped term.

### Series arithmetic: build new expansions from old ones

| Operation | Rule | Notes |
|---|---|---|
| `a + b`, `a - b`, `scale(k)` | term by term | |
| `a * b` | Cauchy product $c_n = \sum_k a_k b_{n-k}$ | a convolution, so $O(n^2)$ (FFT could make it $O(n\log n)$, see [fourier.md](fourier.md)) |
| `a / b`, `reciprocal()` | solve $b \cdot c = a$ term by term | needs $b_0 \ne 0$ |
| `compose(inner)` | $f(g(x))$ by Horner's rule on series | needs $g(0) = 0$ |
| `derivative()`, `integral()` | term by term | integration adds one exact term |
| `expOf()`, `logOf()`, `pow(r)` | $O(n^2)$ recurrences derived from $g' = f'g$ | no symbolic differentiation needed |

```dart
PowerSeries.exp(7).compose(PowerSeries.sin(7)); // exp(sin x)
PowerSeries.cos(6).reciprocal();                // sec x = 1 + x²/2 + 5x⁴/24 + …
PowerSeries([1, 1, 0, 0, 0]).pow(0.5);          // √(1+x)
```

This is how computer algebra systems expand complicated functions: combine
the series of the parts instead of differentiating a growing expression.

### Convergence

A power series converges inside a **radius of convergence** $R$: for
$|x| < R$ the terms shrink geometrically, and outside they blow up.
`radiusOfConvergence` estimates $R$ from the last coefficients
($|c_m/c_n|^{1/(n-m)}$). It's about 1 for $\ln(1+x)$ and $1/(1-x)$, and it
keeps growing with more terms for $e^x$ and $\sin x$, whose true radius is
infinite.

Outside the radius, partial sums are useless no matter how many terms you
add. `partialSums(x)` lets you watch this happen.

## Generating functions: counting with series

Put a sequence into the coefficients of a series,
$A(x) = a_0 + a_1x + a_2x^2 + \dots$, and multiplication of series becomes
**combining choices**. The coefficient of $x^n$ in $A(x)B(x)$ counts the
ways to split $n$ between "choose from A" and "choose from B".

```dart
// 1/(1 − x^d) = 1 + x^d + x^(2d) + …: "use coin d any number of times"
PowerSeries coin(int d) =>
    PowerSeries.rational([1], [1, ...List.filled(d - 1, 0), -1], 101);
(coin(1) * coin(5) * coin(10) * coin(25) * coin(50)).coefficients[100]; // 292
```

| Problem | Generating function |
|---|---|
| Ways to make change (coin change) | $\prod_d \frac{1}{1 - x^d}$ |
| Integer partitions | $\prod_{k\ge1}\frac{1}{1 - x^k}$ (42 partitions of 10) |
| Fibonacci numbers | $\frac{x}{1 - x - x^2}$ |
| Subsets of size $k$ from $n$ | $(1 + x)^n$, the [binomial theorem](binomial-theorem.md) |
| Any linear recurrence | a rational function whose denominator is the characteristic polynomial |

`PowerSeries.rational(numerator, denominator, terms)` expands a rational
generating function, with coefficients in **ascending** powers here. Series
division is exactly the dynamic-programming recurrence you'd write by hand
for these problems. The generating function is just a compact way to
derive and reason about it.

Coefficients are `double`, so counts are exact up to $2^{53}$; use `BigInt`
DP beyond that.

## Summing infinite series: `sumSeries`

```dart
sumSeries((n) => (n.isEven ? 1 : -1) / (n + 1)); // ln 2 in 19 terms
```

Adding terms one by one is often hopeless: $1 - \frac12 + \frac13 - \dots$
needs about $10^{12}$ terms for 12 digits. `sumSeries` keeps the recent
partial sums and applies **Wynn's ε-algorithm**, which fits and cancels the
pattern in how the partial sums approach their limit (a form of sequence
extrapolation, like the Richardson extrapolation used by `limit`). It stops
when the accelerated estimate is stable.

| Series behaviour | Result |
|---|---|
| Alternating, geometric | converges in tens of terms |
| Slow, logarithmic ($\sum 1/n^2$) | not accelerated well; `converged` may be false |
| Divergent ($\sum 1/n$) | `converged: false` after `maxTerms` |

**Always check `converged`.** Treat the result like a network call that
can fail.

## Fourier series: `fourierSeries`

A periodic signal of period $T$ is a sum of sines and cosines at multiples
of the base frequency $\omega = 2\pi/T$:

$$f(t) = \frac{a_0}{2} + \sum_{n=1}^{\infty}\left(a_n\cos n\omega t + b_n\sin n\omega t\right)$$

$$a_n = \frac{2}{T}\int_0^T f(t)\cos(n\omega t)\,dt,\qquad b_n = \frac{2}{T}\int_0^T f(t)\sin(n\omega t)\,dt$$

```dart
final clock = fourierSeries((t) => t < 0.5 ? 1 : -1, 1, 9);
clock.b;          // 4/π, 0, 4/(3π), 0, 4/(5π), …  only odd harmonics
clock.amplitudes; // strength of each harmonic
clock(0.25);      // the partial sum evaluated
```

Each coefficient is an integral, computed with Gauss–Legendre panels. Put
any jumps of $f$ on panel boundaries for best accuracy.

**What it tells you:**

- A **square wave** (a clock signal, an on/off load pattern) contains every
  odd harmonic, falling only as $1/n$. Sharp edges need a lot of
  high-frequency content, which is why fast digital signals need bandwidth
  and why sharp edges in images compress poorly.
- **Gibbs phenomenon:** partial sums overshoot near a jump by about 9%,
  however many terms you add. It's the same ringing you see around sharp
  edges in heavily compressed JPEGs.
- **Smooth signals** have rapidly decaying coefficients, which is why a few
  harmonics describe daily traffic well. Lossy compression works by keeping
  only the large coefficients.

Fourier **series** are for continuous periodic functions. The discrete
version for sampled data, the DFT and FFT, is in [fourier.md](fourier.md).
