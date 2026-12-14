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

## Where power series come from: the intuition

If formulas like $\sum \frac{f^{(n)}(0)}{n!}x^n$ look like magic, this
section builds them up from scratch, with no prior knowledge of series
needed. Run [bin/power_series_intuition.dart](../bin/power_series_intuition.dart)
alongside it to see every number below computed.

### 1. The problem: computers can only add and multiply

A CPU has instructions for `+`, `−`, `×` and `÷`, and nothing for `sin`,
`exp` or `ln`. So how does `math.sin(1.0)` return 0.8414709848?

Anything built only from `+` and `×` is a **polynomial**:
$c_0 + c_1x + c_2x^2 + c_3x^3 + \dots$. If we can find a polynomial that
behaves like $\sin x$, the computer can evaluate it. A power series is the
recipe for finding that polynomial.

#### Where that shape comes from

Why should *anything* built from `+` and `×` end up looking like
$c_0 + c_1x + c_2x^2 + \dots$? Imagine a function whose only input is `x`,
whose only other ingredients are fixed numbers, and whose only operations
are `+`, `−` and `×`. Look at what each operation can produce:

| You write | You get | Why |
|---|---|---|
| `x * x * x` | $x^3$ | **repeated `×` makes powers.** $x^n$ is just shorthand for "$x$ multiplied $n$ times" |
| `5 * x * x` | $5x^2$ | a fixed number times a power: a **coefficient** times a power |
| `5*x*x + 2*x*x + x` | $7x^2 + x$ | **`+` collects equal powers**: $5x^2 + 2x^2 = 7x^2$, like adding counts in the same bucket |
| `(x + 1) * (x - 2)` | $x^2 - x - 2$ | `×` of two sums: every term times every term ($x^i \cdot x^j = x^{i+j}$), then collect |
| `a - b` | | the same as `a + (-1) * b` |

However long or nested the function is, you can keep applying these rules
from the innermost brackets outwards, and the result always tidies up into
**one number per power of $x$**. Formally that's induction over the
expression tree: `x` and constants are polynomials, and `+` or `×` of two
polynomials is again a polynomial. Those per-power numbers are the
coefficients, and that's all the notation says:

| Piece | Meaning | In code |
|---|---|---|
| $x$ | the input | `double x` |
| $x^k$ | $x$ multiplied by itself $k$ times; $x^1 = x$ and $x^0 = 1$ (multiplying by nothing) | `math.pow(x, k)` |
| $c_k$ | "c sub k": **the number in front of $x^k$**. The subscript isn't maths, it's an index saying *which power* | `c[k]` |
| $c_0$ | the number in front of $x^0 = 1$: the constant term, the value at $x = 0$ | `c[0]` |
| $c_0 + c_1x + c_2x^2 + \dots$ | "add up each coefficient times its power" | `for (k…) sum += c[k] * pow(x, k)` |
| $\dots$ | more terms follow the same pattern. A polynomial **stops** at some highest power (its *degree*); a power series **doesn't stop** | `List` vs. a lazy, infinite `Iterable` |

So a polynomial is really a **data structure**: a list of numbers indexed by
power. The companion script runs one function twice: once on plain numbers,
and once on coefficient lists where `x` is the list `[0, 1]` (meaning
$0 + 1\cdot x$). Adding lists adds bucket by bucket. Multiplying adds
`c[i] * d[j]` into bucket `i + j`:

```text
x + 1                 -> c = [1.0, 1.0]   1 + x
x − 2                 -> c = [-2.0, 1.0]   −2 + x
(x + 1)(x − 2)        -> c = [-2.0, -1.0, 1.0]   −2 − x + x^2
… × x                 -> c = [0.0, -2.0, -1.0, 1.0]   −2x − x^2 + x^3
… + 3                 -> c = [3.0, -2.0, -1.0, 1.0]   3 − 2x − x^2 + x^3
x = 10.0:  program 883.0   Horner on c 883.0   Polynomial 883.0
```

The function `(x + 1) * (x - 2) * x + 3` and the list `[3, -2, -1, 1]`
are the same function, written two ways. (This library's `Polynomial`
stores the same list highest power first, `[1, -1, -2, 3]`, like the
digits of a number.)

The list form is also how a CPU evaluates it cheaply, using **Horner's
rule**, which nests the multiplications so no powers are computed:

$$c_0 + c_1x + c_2x^2 + c_3x^3 = c_0 + x\big(c_1 + x\,(c_2 + x\,c_3)\big)$$

```dart
double horner(List<double> c, double x) =>
    c.reversed.fold(0.0, (acc, ck) => acc * x + ck); // one × and one + per coefficient
```

Two honest footnotes:

- **Division.** Dividing by a fixed number just scales the coefficients
  ($x/6 = \tfrac16 x$). Dividing by something that contains $x$ gives a
  ratio of two polynomials (a *rational function*). Some libraries use
  those too, but the idea is the same.
- **A polynomial can only *imitate* $\sin$.** Its highest power always wins
  for large $x$, so it eventually shoots off to $\pm\infty$, while $\sin$
  stays between −1 and 1 forever. That's why the polynomial is only
  trusted near one point, and why libraries first shrink $x$ into a small
  range:

```text
x − x³/6 + x⁵/120 at x =  0.5:     0.4794   sin x = 0.4794
x − x³/6 + x⁵/120 at x =  2.0:     0.9333   sin x = 0.9093
x − x³/6 + x⁵/120 at x = 10.0:   676.6667   sin x = -0.5440
```

So the real question is: **which coefficients $c_0, c_1, c_2, \dots$ make a
polynomial behave like $\sin x$ near 0?** The rest of this section answers
it.

### 2. You already know one: dead reckoning

A car is at position $s_0$, moving at speed $v$, with acceleration $a$.
Where will it be after a short time $t$?

$$s(t) \approx s_0 + v\,t + \tfrac12 a\,t^2$$

That *is* a power series. You predict the future of a function using only
what you know **right now**:

| Known now | Term | Improves the guess by accounting for |
|---|---|---|
| position $s_0$ | $s_0$ | where you are |
| speed $v = s'$ | $+\,v\,t$ | which way and how fast you're going |
| acceleration $a = s''$ | $+\,\tfrac12 a\,t^2$ | how the speed is changing |
| jerk $j = s'''$ | $+\,\tfrac16 j\,t^3$ | how the acceleration is changing |

Each term is a **correction** to the previous guess. The guess is very good
for small $t$ and drifts the further ahead you predict. That is exactly how
a power series behaves. Game engines and GPS do this to extrapolate
positions between updates.

### 3. The matching game: deriving the coefficients

Suppose $f(x)$ *can* be written as a polynomial with unknown coefficients:

$$f(x) = c_0 + c_1x + c_2x^2 + c_3x^3 + c_4x^4 + \dots$$

We find each $c$ by asking the polynomial to **match $f$ at $x = 0$**:
same value, same slope, same curvature, and so on. The trick is that
setting $x = 0$ makes every term containing $x$ vanish.

**Match the value.** Put $x = 0$. Everything except $c_0$ disappears:

$$f(0) = c_0$$

**Match the slope.** Differentiate both sides once (the power rule takes
each $x^k$ to $k x^{k-1}$):

$$f'(x) = c_1 + 2c_2x + 3c_3x^2 + 4c_4x^3 + \dots$$

Put $x = 0$: $f'(0) = c_1$.

**Match the curvature.** Differentiate again:

$$f''(x) = 2c_2 + 6c_3x + 12c_4x^2 + \dots$$

Put $x = 0$: $f''(0) = 2c_2$, so $c_2 = \frac{f''(0)}{2}$.

**Once more:**

$$f'''(x) = 6c_3 + 24c_4x + \dots \quad\Rightarrow\quad c_3 = \frac{f'''(0)}{6}$$

**Spot the pattern.** The numbers dividing are $1, 1, 2, 6, 24, \dots$.
Differentiating $x^n$ $n$ times gives $n \cdot (n-1) \cdots 2 \cdot 1 = n!$.
So in general:

$$\boxed{c_n = \frac{f^{(n)}(0)}{n!}}$$

That's the whole Maclaurin formula: **the $n$-th coefficient is the $n$-th
derivative at 0, divided by $n!$ to undo the multiplying that
differentiation did.** `maclaurinSeries` runs exactly this loop:
differentiate, plug in 0, divide by $n!$, repeat.

A **Taylor series** plays the same game at any other point $a$, using
powers of $(x - a)$ so that those terms vanish at $x = a$ instead.

### 4. Three worked examples

**$e^x$: the function that is its own derivative.** Every derivative of
$e^x$ is $e^x$, and $e^0 = 1$. So every $f^{(n)}(0) = 1$ and $c_n = 1/n!$:

$$e^x = 1 + x + \frac{x^2}{2} + \frac{x^3}{6} + \frac{x^4}{24} + \dots$$

Add the terms at $x = 1$ and watch them home in on $e = 2.71828\dots$:

| Terms | 1 | 2 | 3 | 4 | 5 | 6 | 10 |
|---|---|---|---|---|---|---|---|
| Sum | 1 | 2 | 2.5 | 2.667 | 2.708 | 2.717 | 2.7182815 |

**$\sin x$: derivatives that go round in a cycle.** The derivatives of
$\sin$ are $\cos, -\sin, -\cos, \sin, \dots$, repeating every four steps.
At 0 these are $0, 1, 0, -1, 0, 1, 0, -1, \dots$. The zeros remove every
even power, and the signs alternate:

$$\sin x = x - \frac{x^3}{6} + \frac{x^5}{120} - \frac{x^7}{5040} + \dots$$

At $x = 1$: $1 \to 0.8333 \to 0.841667 \to 0.841468$, against the true
value $0.841471$. Four terms already give 5 correct digits. A
`math.sin` implementation is essentially this, after first using symmetry
to bring $x$ close to 0.

> **Next step: Euler's formula.** Feed $x = i\theta$ into the series for
> $e^x$ and the terms sort themselves into the series for $\cos\theta$ and
> $\sin\theta$, giving $e^{i\theta} = \cos\theta + i\sin\theta$. The full
> derivation is in [euler-formula.md](euler-formula.md).

**$\frac{1}{1-x}$: no calculus needed.** Call the answer $S$. Since
$S = \frac{1}{1-x}$, we have $S - xS = 1$, so $S = 1 + xS$. Now substitute
that into itself, over and over, like expanding a recursive function call:

$$S = 1 + x(1 + xS) = 1 + x + x^2S = 1 + x + x^2 + x^3 + \dots$$

This is the **geometric series**. Many other series come from it by
substitution or calculus. Replace $x$ with $-x$ and integrate term by
term, and you get
$\ln(1+x) = x - \frac{x^2}{2} + \frac{x^3}{3} - \dots$.

### 5. Why the series sometimes stops working

Try the geometric series at $x = 2$. The true value is
$\frac{1}{1-2} = -1$, but the sum $1 + 2 + 4 + 8 + \dots$ races off to
infinity. The series only works for $-1 < x < 1$.

The reason is that the function has a **wall** at $x = 1$, where it
divides by zero. The series is built from information at $x = 0$, and it
can only be trusted out to the nearest wall. That distance is the
**radius of convergence**.

| Function | Nearest trouble | Series works for |
|---|---|---|
| $e^x$, $\sin x$, $\cos x$ | none | every $x$ (but needs more terms far from 0) |
| $\frac{1}{1-x}$ | $x = 1$ | $\lvert x\rvert < 1$ |
| $\ln(1+x)$ | $x = -1$ | $-1 < x \le 1$ |
| $\frac{1}{1+x^2}$ | $x = \pm i$, a complex "wall" | $\lvert x\rvert < 1$, even though nothing looks wrong on the real line |

The last row is a surprise that shows why
[complex numbers](complex-numbers.md) matter: series "see" problems that
are invisible on the real number line.

### 6. Why it matters for programmers

- **It's how maths libraries work.** Reduce the input to a small range,
  then evaluate a short polynomial with Horner's rule. That's a handful of
  multiply-adds, which is fast on any CPU or GPU.
- **Cheap approximations.** Near 0, $\sin x \approx x$ and
  $e^x \approx 1 + x$. Games, shaders and embedded code use the first few
  terms when full precision isn't needed.
- **Error estimates for free.** The first term you drop is roughly the
  error you make. Keeping up to $x^3$ in $\sin x$ at $x = 0.1$ means an
  error near $0.1^5/120 \approx 10^{-7}$.
- **Understanding other approximations.** Finite differences, ODE
  steppers such as RK4, Newton's method and the $(1+x)^r \approx 1 + rx$
  rule of thumb are all "keep the first few terms of a power series".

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

New to Fourier series, or unsure where $\omega$, $a_n$ or the $\frac{2}{T}$
come from? Read [fourier-series.md](fourier-series.md) first; it builds
everything below from scratch.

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
