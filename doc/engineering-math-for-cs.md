# Engineering maths for software developers

A reference sheet of the formulae and techniques from a typical
higher-engineering-mathematics syllabus that matter most in software. Each
entry gives the formula, **where you'll meet it as a developer**, and a short
Dart snippet. Written for this project. It is not a summary of any
particular textbook; use one alongside it for full derivations and exercises.

Related pages: [notation as code](README.md#reading-maths-notation-as-code) ·
[complex numbers](complex-numbers.md) · [equations](equations.md) ·
[binomial](binomial-theorem.md) · [derivatives](derivatives.md) ·
[cookbook](cs-examples.md) · [free textbooks](../references/README.md)

**No maths background?** Every symbol on this page is decoded in the table
below. For a longer guide, start with [maths-notation.md](maths-notation.md).
Each section also points to a from-scratch page where one exists.

**How to read this page**

Most odd-looking symbols are just Greek or stretched Latin letters chosen as
abbreviations. Once you know what each one stands for, a formula reads like
a line of code.

| Symbol | Read as | Plain meaning | Code equivalent |
|---|---|---|---|
| $x_i$, $a_n$ | "x sub i" | item number $i$ of a list | `x[i]` |
| $\sum_{i=1}^{n} x_i$ | "sum of x i, for i from 1 to n" | add up all the items. $\Sigma$ (sigma) is the Greek capital **S**, for **S**um | `for (var i = 1; i <= n; i++) s += x[i];` |
| $\int_a^b f(x)\,dx$ | "integral of f from a to b" | add up $f(x)$ times tiny widths $dx$ from $a$ to $b$: the area under the curve. $\int$ is a stretched **S**, again for **S**um | a loop with a tiny step: `s += f(x) * dx` |
| $\Delta x$ | "delta x" | a change in $x$: new minus old. $\Delta$ is the Greek capital **D**, for **D**ifference | `x2 - x1` |
| $\frac{dy}{dx}$, $f'(x)$ | "dee y by dee x", "f prime of x" | the slope (rate of change) at one point: the **derivative**. $f''$ ("f double prime") is the slope of the slope | `(f(x + h) - f(x)) / h` for a tiny `h` |
| $\frac{\partial f}{\partial x}$ | "partial f by partial x" | slope of $f$ when only $x$ moves and every other input is held still. $\partial$ is a curly **d**, for **p**artial | nudge one argument, keep the others fixed |
| $\nabla f$ | "nabla f", "grad f" | the **gradient**: the list of all partial slopes, which points uphill. $\nabla$ is named after a harp shape (Greek *nabla*) | `[for (i…) partial(f, i)]` |
| $\lim_{h\to0}$ | "limit as h goes to 0" | the value the answer settles to as $h$ shrinks | run with smaller and smaller `h` |
| $\infty$ | "infinity" | goes on forever; no last term | a loop with no end (in practice, stop when terms are tiny) |
| $\mu$ | "mu" | the **mean** (average) of a whole population. Greek **m**, for **m**ean | `xs.reduce((a, b) => a + b) / xs.length` |
| $\bar x$ | "x bar" | the mean of a sample of data | same as above |
| $\sigma$ | "sigma" (lower case) | the **standard deviation**: typical distance from the mean. Greek **s**, for **s**tandard deviation. $\sigma^2$ is the **variance**. Section 9 also uses $\sigma(x)$ for the sigmoid function | see section 13 |
| $\lambda$ | "lambda" | a **rate** (events per second) in section 12; an **eigenvalue** in section 8 | `ratePerSecond` |
| $\alpha$, $\tau$ | "alpha", "tau" | a smoothing weight between 0 and 1; a time constant | `alpha`, `tau` |
| $\theta$, $\omega$ | "theta", "omega" | an angle in radians; an angular speed (radians per second) | `theta`, `omega` |
| $\pi$ | "pi" | 3.14159…; half a turn in radians | `math.pi` |
| $e$ | "e" | 2.71828…, the base of natural growth | `math.e`, `math.exp(x)` for $e^x$ |
| $\varepsilon$ | "epsilon" | a tiny error or tolerance. Greek **e**, for **e**rror | `1e-12` |
| $\varphi$, $\psi$ | "phi", "psi" | just names for two numbers (here, roots of an equation) | `phi`, `psi` |
| $i$ | "i" | (in section 6 and later) the imaginary unit, with $i\cdot i = -1$; elsewhere just a loop index | `Complex(0, 1)` |
| $\log_b x$, $\ln x$ | "log base b of x", "natural log of x" | the power you raise $b$ (or $e$) to, to get $x$ | `math.log(x) / math.log(b)`, `math.log(x)` |
| $n!$ | "n factorial" | $1\cdot2\cdot3\cdots n$, with $0! = 1$ | a running product |
| $\binom nk$ | "n choose k" | number of ways to pick $k$ items from $n$ | `nCr(n, k)` (this library) |
| $\lceil x\rceil$ | "ceiling of x" | round up to a whole number | `x.ceil()` |
| $\lvert x\rvert$ | "absolute value of x" or "length of x" | size without the sign; for a vector or complex number, its length | `x.abs()`, `z.modulus` |
| $\mathbf a$ (bold) | "vector a" | a list of numbers treated as one thing | `List<double> a` |
| $A$, $A_{ij}$ | "matrix A", "A i j" | a grid of numbers; the entry in row $i$, column $j$ | `a[i][j]` |
| $\det A$ | "determinant of A" | one number that says how much $A$ stretches area or volume | see section 8 |
| $\cdot$, $\times$ | "dot", "times" or "cross" | multiply (between vectors: dot or cross product) | `*`, `dot(a, b)` |
| $A\cdot B$, $A + B$, $\bar A$, $A\oplus B$ | "A and B", "A or B", "not A", "A xor B" | Boolean logic (section 2 only) | `a && b`, `a \|\| b`, `!a`, `a ^ b` |
| $P(A)$, $P(A\mid B)$ | "probability of A", "probability of A given B" | how likely $A$ is (0 to 1); how likely $A$ is once you know $B$ happened | |
| $a \equiv b \pmod m$ | "a is congruent to b mod m" | $a$ and $b$ leave the same remainder when divided by $m$. $\equiv$ is "same as" (in this sense). Not used below, but common on the related number-theory pages | `a % m == b % m` |
| $\approx$ | "approximately equals" | close enough for the purpose | `(a - b).abs() < tol` |
| $O(n^2)$ | "big O of n squared" | how cost (or error) grows with input size (or step size), ignoring constant factors | |
| $\to$ | "goes to", "becomes" | tends towards; or "is turned into" | |

For more from-scratch background, see the related pages linked in each
section, or [logic-and-sets.md](logic-and-sets.md) for the logic and set
symbols.

**Implemented in this library** (`import 'package:dart_eng_math/dart_eng_math.dart'`):

| Section | Module | Guide |
|---|---|---|
| 1, 4 | `bitsNeeded`, `collisionProbability`, `fibonacci`, `gcd`, `modPow`, `isPrime`… | [number-theory.md](number-theory.md) |
| 1 | `popCount`, `parityBit`, `crc32`, `luhnIsValid`, `hamming74Encode` | [codes.md](codes.md) |
| 2 | `truthTable`, `areEquivalent`, `findCounterexample`, `simplifyBoolean` | [logic.md](logic.md) |
| 5 | `bisection`, `newtonRaphson`, `secant`, `fixedPoint`, `lastTrue` | [root-finding.md](root-finding.md) |
| 6 | `Complex` | [complex-numbers.md](complex-numbers.md) |
| 7, 8 | `dot`, `cosineSimilarity`, `cross`, `Matrix`, `powerIteration`, `pageRank` | [linear-algebra.md](linear-algebra.md) |
| 9, 10, 11 | `centralDifference`, `gradientDescent`, `simpson`, `monteCarloIntegrate`, `rk4Step`, `semiImplicitEuler` | [numerical-calculus.md](numerical-calculus.md) |
| 4, 9, 10 | `Expr` (symbolic derivative, gradient, Taylor), `Dual`/`GradNode` (autodiff), `Polynomial`, `limit`, `adaptiveSimpson`, `improperIntegral`, `findExtrema` | [calculus.md](calculus.md) |
| 12, 13 | `percentile`, `RunningStats`, `linearRegression`, `poissonCdf`, `normalCdf`, `bayesPosterior`, `mm1Queue` | [statistics.md](statistics.md) |
| 12 | `MarkovChain` (stationary distribution, hitting times) | [markov-chains.md](markov-chains.md) |
| 14 | `fft`, `inverseFft`, `dominantFrequency`, `convolve` | [fourier.md](fourier.md) |
| 15 | `polynomial` + `Complex.modulus` for stability checks | [equations.md](equations.md) |
| — | `bfs`, `topologicalSort`, `dijkstra`, `UnionFind`, `minimumSpanningTree` | [graphs.md](graphs.md) |
| — | `lerp`, `bezier`, `cubicBezierEasing`, `naturalCubicSpline` | [interpolation.md](interpolation.md) |

The snippets below are minimal versions to show the idea. Use the library
functions for edge-case handling and tests.

**Contents**

1. [Number systems](#1-number-systems)
2. [Boolean algebra and logic](#2-boolean-algebra-and-logic)
3. [Logarithms and exponentials](#3-logarithms-and-exponentials)
4. [Series](#4-series)
5. [Iterative root finding](#5-iterative-root-finding)
6. [Complex numbers](#6-complex-numbers)
7. [Vectors](#7-vectors)
8. [Matrices and determinants](#8-matrices-and-determinants)
9. [Differentiation](#9-differentiation)
10. [Integration and numerical integration](#10-integration-and-numerical-integration)
11. [Differential equations, solved numerically](#11-differential-equations-solved-numerically)
12. [Probability distributions](#12-probability-distributions)
13. [Statistics, correlation and regression](#13-statistics-correlation-and-regression)
14. [Fourier series and transforms](#14-fourier-series-and-transforms)
15. [Laplace and z-transforms](#15-laplace-and-z-transforms)

---

## 1. Number systems

New to this? Start with [maths-notation.md](maths-notation.md); for
remainders and "clock arithmetic", see
[modular-arithmetic.md](modular-arithmetic.md).

In the table, $b$ is the base (2 for binary, 10 for decimal, 16 for hex),
$d_i$ is the digit in position $i$ counting from 0 on the right, and
$\sum_i$ means "add up over every position". So $N = \sum_i d_i\,b^i$ says
"each digit is worth its value times the base raised to its position":
`0x2F` is $2\cdot16^1 + 15\cdot16^0 = 47$.

| Concept | Formula | Where you'll meet it |
|---|---|---|
| Positional value | $N = \sum_i d_i\,b^i$ | parsing and printing numbers, `int.parse(s, radix: b)` |
| Base conversion | repeatedly divide by $b$, collect remainders | `n.toRadixString(16)`, base64 and base58 IDs |
| Bits needed for $N$ values | $\lceil\log_2 N\rceil$ (how many times you must double 1 to reach at least $N$) | ID widths, enum packing, bitfields |
| Two's complement | $-x = \lnot x + 1$ ($\lnot$ = flip every bit, `~x`) | signed ints, overflow behaviour |
| IEEE-754 double | $(-1)^s \cdot 1.f \cdot 2^{e-1023}$ for normal numbers: sign bit $s$, 52 stored fraction bits $f$ (53 bits of precision with the hidden leading 1), 11-bit exponent $e$ | why `0.1 + 0.2 != 0.3`; machine epsilon $\varepsilon = 2^{-52}$, the gap between 1.0 and the next double |

```dart
int.parse('ff', radix: 16);       // 255
255.toRadixString(2);             // '11111111'
(1 << 10) - 1;                    // 1023: a 10-bit mask
(0.1 + 0.2 - 0.3).abs() < 1e-12;  // compare floats with a tolerance
```

## 2. Boolean algebra and logic

New to this? Start with [logic-and-sets.md](logic-and-sets.md).

Boolean algebra borrows arithmetic symbols for logic. Read $A\cdot B$ (or
just $AB$) as `a && b`, $A + B$ as `a || b`, $\bar A$ ("A bar") as `!a`,
and $A\oplus B$ as `a ^ b` (XOR: true when exactly one is true). $1$ means
`true` and $0$ means `false`. A line over a whole expression,
$\overline{A\cdot B}$, negates all of it: `!(a && b)`.

| Law | Statement | Use |
|---|---|---|
| Identity / null | $A\cdot1 = A$, $A + 0 = A$, $A\cdot0 = 0$, $A + 1 = 1$ | short-circuit evaluation |
| Idempotent | $A\cdot A = A$, $A + A = A$ | removing duplicate conditions |
| Complement | $A\cdot\bar A = 0$, $A + \bar A = 1$ | dead-code and always-true detection |
| Distributive | $A(B + C) = AB + AC$, $A + BC = (A+B)(A+C)$ | refactoring conditionals |
| Absorption | $A + AB = A$, $A(A + B) = A$ | simplifying `if` chains |
| **De Morgan** | $\overline{A\cdot B} = \bar A + \bar B$, $\overline{A + B} = \bar A\cdot\bar B$ | `!(a && b) == (!a \|\| !b)`, inverting guards |
| XOR | $A\oplus B = A\bar B + \bar AB$ | swap tricks, parity, checksums, RAID 5 parity |

**Techniques:**

- **Truth tables** enumerate all $2^n$ input combinations ($n$ inputs, each
  true or false), which is exhaustive testing of a predicate.
- **Karnaugh maps** minimise a Boolean expression by grouping adjacent 1-cells
  in powers of two. They're useful for simplifying complex feature-flag or
  permission logic.
- **Sum-of-products / product-of-sums** are the canonical forms used by
  SAT solvers and rule engines.

```dart
// De Morgan: these guards are equivalent.
if (!(isAdmin && isActive)) deny();
if (!isAdmin || !isActive) deny();

final parity = data.fold(0, (p, byte) => p ^ byte); // XOR checksum
```

## 3. Logarithms and exponentials

A logarithm answers "what power do I need?": $\log_b x$ is the number of
times you multiply $b$ together to reach $x$, so $\log_2 8 = 3$. $\ln$ is
the natural log, which uses base $e \approx 2.718$ (`math.log` in Dart).
$\log$ with no base means "any fixed base" in the rules below.
$e^{kt}$ is the exponential: `math.exp(k * t)`.

| Rule | Formula |
|---|---|
| Product / quotient / power | $\log(ab) = \log a + \log b$, $\log(a/b) = \log a - \log b$, $\log a^n = n\log a$ |
| Change of base | $\log_b x = \dfrac{\ln x}{\ln b}$ |
| Exponential growth/decay | $y = y_0e^{kt}$ ($y_0$ = starting value, $k$ = growth rate, negative for decay, $t$ = time); doubling time $t_2 = \ln 2 / k$ |
| Rule of 72 | doubling time ≈ $72 / (\text{rate in \%})$ (a good estimate for rates of roughly 2–15% per period) |

**Where you'll meet them:**

- **Complexity:** binary search and balanced trees take $\log_2 n$ steps,
  and sorting takes $n\log n$.
- **Log-space arithmetic:** multiply tiny probabilities by adding logs, as
  this library's `binomialProbability` does.
- **Exponential backoff:** `delay = base * pow(2, attempt)`, with jitter.
- **Decay:** an exponentially weighted moving average (EWMA) for latency or
  load, and cache TTL decay.
- **Information:** entropy $H = -\sum p_i\log_2 p_i$ bits, where $p_i$ is
  the probability of symbol $i$, gives the theoretical limit for compression
  and the strength of passwords. In code:
  `-ps.fold(0.0, (h, p) => h + (p > 0 ? p * log2(p) : 0))`.

```dart
double log2(num x) => math.log(x) / math.ln2;
log2(1e6).ceil();                           // 20 comparisons for binary search on 1M items
final delay = Duration(milliseconds: (100 * math.pow(2, attempt)).toInt());
// EWMA: alpha is the weight of the newest sample. For samples Δt apart and a
// time constant τ (tau): alpha = 1 - e^(-Δt/τ).
ewma = alpha * sample + (1 - alpha) * ewma;
```

## 4. Series

New to this? Start with
[where power series come from](series.md#where-power-series-come-from-the-intuition);
for "n choose k", see [binomial-from-scratch.md](binomial-from-scratch.md);
for what an infinite sum means, see [limits.md](limits.md).

A series is a sum of many terms that follow a pattern. In the table, $a$ is
the first term, $d$ the fixed step added each time, $r$ the fixed ratio each
term is multiplied by, and $n$ the number of terms. $S_n$ is the sum of the
first $n$ terms; $S_\infty$ is what the sum settles to if you keep adding
forever (only possible when $\lvert r\rvert < 1$, so terms shrink).
$f^{(k)}(0)$ is the $k$-th derivative of $f$ at 0 (how fast it changes,
then how fast *that* changes, and so on), and $k!$ is $1\cdot2\cdots k$.

| Series | Formula | Use |
|---|---|---|
| Arithmetic sum | $S_n = \tfrac n2\,(2a + (n-1)d)$ | nested-loop counts: $1 + 2 + \dots + n = \frac{n(n+1)}{2}$, so $O(n^2)$ |
| Geometric sum | $S_n = a\dfrac{1 - r^n}{1 - r}$, $S_\infty = \dfrac{a}{1-r}$ for $\lvert r\rvert<1$ | dynamic array growth gives amortised $O(1)$ append; total retry backoff time |
| Binomial | $(1+x)^n = \sum_{k=0}^{n}\binom nk x^k$ | see [binomial-theorem.md](binomial-theorem.md) |
| Maclaurin | $f(x) = \sum_{k=0}^{\infty} \dfrac{f^{(k)}(0)}{k!}x^k$ | how `sin`, `exp` and `log` are implemented in libm (after range reduction) |
| Taylor | $f(a + h) = f(a) + hf'(a) + \tfrac{h^2}{2}f''(a) + \dots$ | error analysis, finite differences, physics integrators |

Common expansions (each one is a recipe: keep adding terms until they are
too small to matter):
$e^x = \sum_{k=0}^{\infty}\frac{x^k}{k!}$,
$\sin x = x - \frac{x^3}{3!} + \frac{x^5}{5!} - \dots$,
$\cos x = 1 - \frac{x^2}{2!} + \dots$,
$\ln(1+x) = x - \frac{x^2}{2} + \frac{x^3}{3} - \dots$.

```dart
// Why doubling a growable list's capacity gives amortised O(1) appends:
// copies = 1 + 2 + 4 + ... + n = 2n - 1   (geometric series, n a power of 2)

double expSeries(double x, {int terms = 20}) {
  var term = 1.0, sum = 1.0;
  for (var k = 1; k < terms; k++) {
    term *= x / k;          // build x^k/k! incrementally: no pow, no factorial
    sum += term;
  }
  return sum;
}
```

## 5. Iterative root finding

Solving $f(x) = 0$ when no formula exists: find the input $x$ where the
function's output is zero (to hit a target $T$, solve $f(x) - T = 0$). See
also [Durand–Kerner](equations.md#polynomial-equations).

Each method makes a guess, improves it, and repeats. $x_n$ is the guess
after $n$ steps and $x_{n+1}$ the next one. $f'(x_n)$ is the slope of $f$
at the current guess (see [section 9](#9-differentiation)). New to slopes?
Start with [fundamental-theorem.md](fundamental-theorem.md#symbol-cheat-sheet).

| Method | Update | Converges | Needs |
|---|---|---|---|
| **Bisection** | halve the interval $[a, b]$ that contains a sign change | always, for a continuous $f$ (linear, 1 bit per step) | a bracket with $f(a)f(b) < 0$ (one end negative, the other positive) |
| **Newton–Raphson** | $x_{n+1} = x_n - \dfrac{f(x_n)}{f'(x_n)}$: follow the tangent line down to zero | quadratic (correct digits roughly double each step), when close | $f'$; a good starting guess |
| **Secant** | Newton with $f' \approx \dfrac{f(x_n) - f(x_{n-1})}{x_n - x_{n-1}}$ (slope estimated from the last two guesses) | superlinear (order ≈1.618) | two starting points |
| **Fixed-point** | $x_{n+1} = g(x_n)$ | if $\lvert g'\rvert < 1$ near the root | rearranging $f(x) = 0$ to $x = g(x)$ |

**Where you'll meet them:**

- **Bisection** is binary search on a continuous function. `git bisect` uses
  the same idea, as does finding the maximum load that meets an SLO.
- **Newton's method** powers `sqrt` implementations, the fast inverse square
  root, and solving for an IRR or interest rate.
- **Fixed-point iteration** underlies PageRank and solving for a steady
  state.

```dart
double bisect(double Function(double) f, double lo, double hi, {double tol = 1e-12}) {
  while (hi - lo > tol) {
    final mid = (lo + hi) / 2;
    if (f(lo) * f(mid) <= 0) { hi = mid; } else { lo = mid; }
  }
  return (lo + hi) / 2;
}

double newtonSqrt(double a) {
  var x = a > 1 ? a : 1.0;
  for (var i = 0; i < 60; i++) {
    final next = 0.5 * (x + a / x);          // Newton on f(x) = x² - a
    if ((next - x).abs() < 1e-15 * x) break;
    x = next;
  }
  return x;
}
```

## 6. Complex numbers

New to this? Start with [complex-numbers.md](complex-numbers.md), then
[euler-formula.md](euler-formula.md) for $e^{i\theta}$.

A complex number $z = a + bi$ is a 2D point $(a, b)$ with a multiply
operation; $i$ is the "imaginary unit", with $i\cdot i = -1$. The same
point can be written by length and angle: $r$ is its distance from 0 and
$\theta$ (theta) its angle from the x-axis in radians, so
$z = re^{i\theta}$. $\pi$ is half a turn, so $2\pi$ is a full turn.

| Formula | Use |
|---|---|
| $z = a + bi = re^{i\theta}$, $r = \sqrt{a^2+b^2}$, $\theta = \operatorname{atan2}(b, a)$ | 2D vectors with multiplication |
| $z_1z_2 = r_1r_2e^{i(\theta_1+\theta_2)}$: lengths multiply, angles add | rotation and scaling in one multiply |
| De Moivre: $(re^{i\theta})^n = r^ne^{in\theta}$ | powers and $n$-th roots |
| Euler: $e^{i\theta} = \cos\theta + i\sin\theta$, the point at angle $\theta$ on the unit circle | the bridge between FFTs and trigonometry |
| Roots of unity $e^{2\pi ik/n}$, for $k = 0, \dots, n-1$: $n$ points evenly spaced round the unit circle | FFT twiddle factors |

Full guide: [complex-numbers.md](complex-numbers.md). Library: `Complex`,
`binomial(1, 1, 0, n)`.

## 7. Vectors

New to this? Start with
[linear-algebra-from-scratch.md](linear-algebra-from-scratch.md).

A vector is a list of numbers, such as a position $(x, y, z)$ or an
embedding. Bold letters $\mathbf a$, $\mathbf b$ are vectors; $a_i$ is item
$i$ of $\mathbf a$ (`a[i]`). $\lvert\mathbf a\rvert$ is the vector's length,
$\theta$ is the angle between two vectors, and $\sum$ adds over every item.

| Operation | Formula | Use |
|---|---|---|
| Magnitude | $\lvert\mathbf a\rvert = \sqrt{\sum a_i^2}$ (Pythagoras in any number of dimensions) | distance, normalising direction vectors |
| Dot product | $\mathbf a\cdot\mathbf b = \sum a_ib_i = \lvert\mathbf a\rvert\lvert\mathbf b\rvert\cos\theta$ (multiply matching items, add up) | lighting (Lambert shading), projections, facing checks |
| **Cosine similarity** | $\dfrac{\mathbf a\cdot\mathbf b}{\lvert\mathbf a\rvert\lvert\mathbf b\rvert} = \cos\theta$: 1 = same direction, 0 = at right angles (unrelated), −1 = opposite | embeddings search, recommendations, RAG retrieval |
| Cross product (3D) | $\mathbf a\times\mathbf b = (a_2b_3 - a_3b_2,\ a_3b_1 - a_1b_3,\ a_1b_2 - a_2b_1)$, a vector at right angles to both | surface normals, back-face culling, polygon winding order |
| Projection | $\text{proj}_{\mathbf b}\mathbf a = \dfrac{\mathbf a\cdot\mathbf b}{\mathbf b\cdot\mathbf b}\mathbf b$, the "shadow" of $\mathbf a$ along $\mathbf b$ | collision response, sliding along walls |

```dart
double dot(List<double> a, List<double> b) =>
    [for (var i = 0; i < a.length; i++) a[i] * b[i]].fold(0.0, (s, x) => s + x);

double cosineSimilarity(List<double> a, List<double> b) =>
    dot(a, b) / (math.sqrt(dot(a, a)) * math.sqrt(dot(b, b)));
```

## 8. Matrices and determinants

New to this? Start with
[linear-algebra-from-scratch.md](linear-algebra-from-scratch.md).

A matrix is a grid of numbers (`List<List<double>>`). $A_{ij}$ is the entry
in row $i$, column $j$ (`a[i][j]`). $\begin{pmatrix}a&b\\c&d\end{pmatrix}$
is a 2×2 matrix written out. $A\mathbf x = \mathbf b$ is a set of linear
equations: find the unknown vector $\mathbf x$. $I$ is the identity matrix
(1s on the diagonal, 0s elsewhere: "do nothing"). $\lambda$ (lambda) is an
**eigenvalue**: a stretch factor.

| Concept | Formula | Use |
|---|---|---|
| Multiply | $(AB)_{ij} = \sum_k A_{ik}B_{kj}$ (row $i$ of $A$ dot column $j$ of $B$), $O(n^3)$ naive | composing transforms; neural network layers |
| 2×2 determinant | $\det\begin{pmatrix}a&b\\c&d\end{pmatrix} = ad - bc$ | signed area; orientation tests (is a point left of a line?) |
| 2×2 inverse | $\dfrac{1}{ad - bc}\begin{pmatrix}d&-b\\-c&a\end{pmatrix}$ (only exists when $ad - bc \ne 0$) | undoing a transform (screen to world coordinates) |
| Solve $A\mathbf x = \mathbf b$ | Gaussian elimination, $O(n^3)$; Cramer's rule only for tiny $n$ | least squares, circuit/constraint solvers, physics |
| Homogeneous coordinates | 3×3 (2D) or 4×4 (3D) matrices | translate, rotate and scale as one multiply in GPUs and CSS `matrix3d` |
| Eigenvalues | $A\mathbf v = \lambda\mathbf v$: $A$ only stretches $\mathbf v$ by $\lambda$, without turning it; solve $\det(A - \lambda I) = 0$ | PageRank, PCA, spectral clustering, stability of iterative algorithms |

**Techniques:**

- **Gaussian elimination with partial pivoting:** always pivot on the
  largest absolute value in the column to avoid dividing by tiny numbers.
- **Never invert to solve.** Factorise (LU) and back-substitute instead; it
  is faster and more accurate.
- **Power iteration** finds the dominant eigenvector (the direction $A$
  stretches most): repeat `v = normalise(A * v)`. PageRank is power
  iteration on the link matrix.

```dart
// 2D rotation matrix applied to (x, y)
(double, double) rotate(double x, double y, double t) =>
    (x * math.cos(t) - y * math.sin(t), x * math.sin(t) + y * math.cos(t));

// Orientation test used in convex hull, polygon winding, line intersection
double cross2(Point a, Point b, Point c) =>
    (b.x - a.x) * (c.y - a.y) - (b.y - a.y) * (c.x - a.x); // >0 left, <0 right
```

## 9. Differentiation

New to this? Start with [limits.md](limits.md) and
[fundamental-theorem.md](fundamental-theorem.md) (derivatives as
speedometer readings).

The derivative is the slope, or rate of change, of a function at one point:
how much the output moves per unit nudge of the input. $\frac{d}{dx}$ means
"the derivative with respect to $x$"; $f'$ ("f prime") and $u'$ are short
for the derivatives of $f$ and $u$, and $f''$ is the derivative of the
derivative (how the slope itself changes). In code:
`(f(x + h) - f(x - h)) / (2 * h)` for a small `h`.

| Rule | Formula |
|---|---|
| Power | $\frac{d}{dx}x^n = nx^{n-1}$ |
| Product | $(uv)' = u'v + uv'$ |
| Quotient | $(u/v)' = (u'v - uv')/v^2$ |
| **Chain** | $\frac{d}{dx}f(g(x)) = f'(g(x))\,g'(x)$: multiply the slopes of each stage. **This is backpropagation** |
| Standard | $(e^x)' = e^x$, $(\ln x)' = 1/x$, $(\sin x)' = \cos x$, $(\cos x)' = -\sin x$ |
| Sigmoid | $\sigma(x) = \frac{1}{1+e^{-x}}$ (here $\sigma$ names the S-shaped "squash to 0..1" function, not a standard deviation), $\sigma' = \sigma(1 - \sigma)$ |
| Partial / gradient | $\nabla f = \left(\frac{\partial f}{\partial x_1}, \dots, \frac{\partial f}{\partial x_n}\right)$ points uphill. $\frac{\partial f}{\partial x_1}$ ("partial f by partial x one") is the slope when only $x_1$ moves; $\nabla f$ ("grad f") lists all of them |
| Stationary points | $f' = 0$ (flat): max if $f'' < 0$, min if $f'' > 0$; if $f'' = 0$ the test is inconclusive |

**Where you'll meet it:** gradient descent and ML training (step against
$\nabla f$ to go downhill), optimising
cost/latency trade-offs (finding where $f' = 0$), physics engines
(velocity = d position / dt), and sensitivity analysis.

Numerical differentiation and its floating-point pitfalls:
[derivatives.md](derivatives.md). Symbolic differentiation, autodiff
(the chain rule as backpropagation), Taylor series and limits:
[calculus.md](calculus.md).

## 10. Integration and numerical integration

New to this? Start with [integration.md](integration.md) (integrals as
running totals) and [fundamental-theorem.md](fundamental-theorem.md).

$\int_a^b f(x)\,dx$ ("the integral of f from a to b") adds up $f(x)$ times
tiny widths $dx$ between $x = a$ and $x = b$: the area under the curve. In
the rules below, the range is cut into $n$ equal steps of width
$h = (b - a)/n$, and $f_i$ is $f$ at the $i$-th point, $f(a + ih)$. $O(h^2)$
means halving $h$ cuts the error about 4×; $O(h^4)$, about 16×.

| Concept | Formula | Use |
|---|---|---|
| Area under a curve | $\int_a^b f(x)\,dx$ | total requests from a rate graph; energy from a power graph |
| Mean value | $\bar f = \frac{1}{b - a}\int_a^b f\,dx$ (total divided by width) | average utilisation over a window |
| **Trapezoidal rule** | $\int_a^b f \approx h\left[\tfrac{f_0 + f_n}{2} + \sum_{i=1}^{n-1}f_i\right]$, error $O(h^2)$ | integrating sampled metrics (Prometheus-style) |
| **Simpson's rule** | $\int_a^b f \approx \frac h3\left[f_0 + 4f_1 + 2f_2 + 4f_3 + \dots + f_n\right]$, $n$ even, error $O(h^4)$ | accurate integrals of smooth functions |
| Monte Carlo | $\int_a^b f \approx (b - a)\cdot\text{mean}(f(x_{\text{random}}))$ over $N$ random points, error $O(1/\sqrt N)$ | high-dimensional integrals, path tracing, risk models |

```dart
// samples are f_0..f_n, taken h apart.
double trapezoid(List<double> samples, double h) =>
    h * (samples.first / 2 + samples.last / 2 +
        samples.sublist(1, samples.length - 1).fold(0.0, (s, y) => s + y));

double simpson(double Function(double) f, double a, double b, int n) {
  assert(n.isEven);
  final h = (b - a) / n;
  var sum = f(a) + f(b);
  for (var i = 1; i < n; i++) {
    sum += (i.isOdd ? 4 : 2) * f(a + i * h);
  }
  return sum * h / 3;
}
```

## 11. Differential equations, solved numerically

A differential equation describes how state changes: $\frac{dy}{dt} = f(t, y)$
says "the rate of change of the state $y$ at time $t$ is given by the
function $f$". Software usually **steps it forward in time**, which is
exactly what a game loop or simulation tick does. New to rates of change?
Start with [fundamental-theorem.md](fundamental-theorem.md).

In the table, $h$ is the time step (`dt`), $t_n$ and $y_n$ are the time and
state after $n$ steps, and $y_{n+1}$ is the next state.

| Method | Update | Error per unit time | Notes |
|---|---|---|---|
| **Euler** | $y_{n+1} = y_n + h\,f(t_n, y_n)$ | $O(h)$ | the naive `pos += vel * dt`; can blow up with large `dt` |
| **Semi-implicit Euler** | update velocity first, then position using the new velocity | $O(h)$, but far more stable for springs and orbits | the default in most game physics engines |
| **RK4** | weighted average of 4 slope samples | $O(h^4)$ | standard for accurate simulations |

```dart
// Classic Runge–Kutta 4 step: k1..k4 are slopes sampled at the start,
// twice at the midpoint, and at the end of the step.
double rk4(double Function(double t, double y) f, double t, double y, double h) {
  final k1 = f(t, y);
  final k2 = f(t + h / 2, y + h * k1 / 2);
  final k3 = f(t + h / 2, y + h * k2 / 2);
  final k4 = f(t + h, y + h * k3);
  return y + h / 6 * (k1 + 2 * k2 + 2 * k3 + k4);
}
```

**Where you'll meet them:** game physics, animation springs (Flutter's
`SpringSimulation`, CSS springs), epidemic/load/queue models, and control
loops (PID autoscalers).

**Technique — fixed timestep:** run physics at a constant `dt` and
accumulate leftover frame time, so the simulation stays stable and
deterministic regardless of frame rate.

## 12. Probability distributions

New to this? Start with
[statistics-from-scratch.md](statistics-from-scratch.md); for $\binom nk$,
see [binomial-from-scratch.md](binomial-from-scratch.md).

A distribution says how likely each outcome is. $P(\dots)$ is "the
probability of…", from 0 (never) to 1 (always). In the table: $p$ is the
chance of success in one trial; $\binom nk$ ("n choose k") counts the ways
to pick which $k$ of $n$ trials succeed; $\lambda$ (lambda) is the rate:
the average number of events per interval;
$\mu$ (mu) is the mean and $\sigma$ (sigma) the standard deviation;
$a$ and $b$ are the lowest and highest values. **Mean / variance** is the
average outcome and the spread (variance is the standard deviation
squared).

| Distribution | Formula | Mean / variance | Models |
|---|---|---|---|
| **Binomial** | $P(k) = \binom nk p^k(1-p)^{n-k}$: chance of exactly $k$ successes | $np$ / $np(1-p)$ | successes in $n$ trials: flaky tests, A/B conversions, quorums. In this library |
| **Poisson** | $P(k) = \dfrac{\lambda^ke^{-\lambda}}{k!}$: chance of exactly $k$ events | $\lambda$ / $\lambda$ | events per interval: requests/sec, errors/hour, arrivals at a queue |
| **Exponential** | $P(T > t) = e^{-\lambda t}$: chance of waiting longer than $t$ | $1/\lambda$ / $1/\lambda^2$ | time between events; memoryless timeouts; MTBF |
| **Normal** | $\dfrac{1}{\sigma\sqrt{2\pi}}e^{-(x-\mu)^2/(2\sigma^2)}$: the bell curve (a density, not a probability) | $\mu$ / $\sigma^2$ | sums of many effects; 68–95–99.7 rule; z-scores $(x - \mu)/\sigma$ for anomaly detection |
| **Uniform** | $1/(b - a)$ for $a \le x \le b$: every value equally likely | $\frac{a+b}{2}$ / $\frac{(b-a)^2}{12}$ | `Random().nextDouble()`, jitter, hashing |

**Key rules** ($P(A\mid B)$ reads "probability of A given B": how likely
$A$ is once you know $B$ happened):

- $P(A\text{ and }B) = P(A)P(B)$ if independent; $P(A\text{ or }B) = P(A) + P(B) - P(A\text{ and }B)$.
- **Bayes:** $P(A\mid B) = \dfrac{P(B\mid A)P(A)}{P(B)}$. Used by spam
  filters, alert precision when the base rate is low, and Bloom filter
  false-positive reasoning.
- **Poisson ≈ binomial** when $n$ is large and $p$ small: $\lambda = np$.
- **Normal ≈ binomial** when both $np > 5$ and $n(1-p) > 5$:
  $\mu = np$, $\sigma = \sqrt{np(1-p)}$.
- **Little's law** (queueing): $L = \lambda W$. Items in the system ($L$) =
  arrival rate ($\lambda$) × average time in the system ($W$). Use it to
  size thread pools and connection pools.

```dart
double poisson(int k, double lambda) =>
    math.exp(k * math.log(lambda) - lambda - logFactorial(k)); // log space

double logFactorial(int n) {
  var s = 0.0;
  for (var i = 2; i <= n; i++) s += math.log(i);
  return s;
}

// Little's law: 200 req/s × 0.05 s latency = 10 requests in flight -> pool ≥ 10
```

## 13. Statistics, correlation and regression

New to this? Start with
[statistics-from-scratch.md](statistics-from-scratch.md).

In the table, $x_i$ is sample number $i$ (`xs[i]`), $n$ is how many samples
there are, $\bar x$ ("x bar") is their mean, and $\sum$ adds over all
samples. $s$ is the sample standard deviation: the typical distance from the
mean. For paired data $(x_i, y_i)$, $r$ measures how closely the points
follow a straight line, and $a$, $b$ are the line's intercept and slope.

| Measure | Formula | Use |
|---|---|---|
| Mean | $\bar x = \frac1n\sum x_i$ | average latency (but averages hide tails) |
| Std deviation | $s = \sqrt{\frac{1}{n-1}\sum(x_i - \bar x)^2}$ (divide by $n - 1$, not $n$, for a sample) | variability, alert thresholds ($\bar x + 3s$) |
| Percentiles | value below which p% of samples fall | **p50/p95/p99 latency SLOs** |
| Pearson correlation | $r = \dfrac{\sum(x-\bar x)(y-\bar y)}{\sqrt{\sum(x-\bar x)^2\sum(y-\bar y)^2}}$, $-1 \le r \le 1$ (1 = rise together, 0 = no straight-line link, −1 = one falls as the other rises) | does memory use track request rate? |
| Least-squares line | $y = a + bx$, $b = \dfrac{n\sum xy - \sum x\sum y}{n\sum x^2 - (\sum x)^2}$, $a = \bar y - b\bar x$ | capacity forecasting, trend lines, benchmark scaling |
| Coefficient of determination | $R^2 = r^2$ for a straight-line fit (0 to 1) | how much of the variation the fit explains |

**Techniques:**

- **Welford's algorithm** computes mean and variance in one pass with $O(1)$
  memory. It is numerically stable for streaming metrics, unlike the
  textbook shortcut $\sum x^2 - n\bar x^2$, which subtracts two huge,
  nearly equal numbers.
- **Fit $O(n^k)$ empirically:** a log-log regression of time vs. input size
  (fit a line to $\log(\text{time})$ against $\log(n)$) gives slope ≈ $k$,
  the real complexity of your code.

```dart
class RunningStats {               // Welford
  int n = 0; double mean = 0, _m2 = 0; // _m2: running sum of squared deviations
  void add(double x) {
    n++;
    final d = x - mean;
    mean += d / n;
    _m2 += d * (x - mean);
  }
  double get variance => n > 1 ? _m2 / (n - 1) : 0;
}
```

## 14. Fourier series and transforms

New to this? Start with [fourier-series.md](fourier-series.md), then
[fourier-transform.md](fourier-transform.md). The $e^{i\theta}$ notation
is explained in [euler-formula.md](euler-formula.md).

Any well-behaved periodic signal is a sum of sines and cosines:

$$f(t) = a_0 + \sum_{n=1}^{\infty}\left(a_n\cos n\omega t + b_n\sin n\omega t\right)$$

Here $t$ is time, $\omega$ (omega) is the base frequency in radians per
second, $n\omega$ is the $n$-th harmonic (a whole-number multiple of it),
$a_0$ is the average level, and $a_n$, $b_n$ say how much of each cosine
and sine wave is in the mix.

The **Discrete Fourier Transform** of $N$ samples:

$$X_k = \sum_{n=0}^{N-1}x_n\,e^{-2\pi i kn/N}$$

In words: to measure how much of frequency $k$ (cycles per $N$ samples) is
in the samples $x_0 \dots x_{N-1}$, multiply each sample by a point that
spins $k$ times round the unit circle over the window, and add up. $X_k$ is
a complex number whose length is the strength of that frequency and whose
angle is its phase. The `dft` snippet below is this formula as two loops.

| Technique | Cost | Notes |
|---|---|---|
| Naive DFT | $O(N^2)$ | direct sum |
| **FFT** (Cooley–Tukey) | $O(N\log N)$ | split into even/odd halves recursively; requires $N = 2^m$ for radix-2 |

**Where you'll meet it:** audio (equalisers, pitch detection, Shazam-style
fingerprinting), image compression (JPEG uses the closely related DCT),
fast polynomial and big-integer multiplication, convolution in CNNs, and
detecting periodicity in metrics (daily or weekly cycles).

```dart
List<Complex> dft(List<num> x) {
  final n = x.length;
  return List.generate(n, (k) {
    var sum = const Complex(0);
    for (var t = 0; t < n; t++) {
      sum = sum + Complex(x[t]) * Complex.polar(1, -2 * math.pi * k * t / n);
    }
    return sum;
  });
}
```

## 15. Laplace and z-transforms

New to this? Start with [laplace-transform.md](laplace-transform.md).

Both transforms turn a signal over time into a function of a new variable
($s$ for Laplace, $z$ for the z-transform) where calculus becomes algebra.
$f(t)$ is a continuous signal and $e^{-st}$ a decaying weight; $x_n$ is
sample number $n$ of a discrete signal, and $z^{-n}$ marks "delayed by $n$
steps". $\int_0^\infty \dots dt$ adds over all time from 0 onwards;
$\sum_{n\ge0}$ adds over every sample.

| Transform | Definition | Turns… | Use |
|---|---|---|---|
| Laplace | $F(s) = \int_0^\infty f(t)e^{-st}dt$ | differential equations → algebra | analysing continuous control loops |
| z-transform | $X(z) = \sum_{n\ge0}x_nz^{-n}$ | difference equations → algebra | digital filters, recurrences |

**Key idea for developers:** stability is decided by where the **poles**
lie: the roots of the denominator of the system's transfer function
(output ÷ input, after transforming), i.e. the values of $z$ or $s$ that
make it zero. In the z-domain, a system is stable when every pole has
$\lvert z\rvert < 1$ (inside the unit circle). In the Laplace ($s$) domain,
the matching rule is that every pole has a negative real part. You can
find poles with this
library's `polynomial()` and check `root.modulus < 1`.

Applications:

- **Digital filters:** the EWMA $y_n = \alpha x_n + (1-\alpha)y_{n-1}$
  (new output = $\alpha$ × new input + $(1-\alpha)$ × previous output) has a
  single pole at $z = 1 - \alpha$, so it is stable for $0 < \alpha < 2$. In
  practice you use $0 < \alpha \le 1$; above 1 it overshoots and oscillates.
- **PID autoscalers** (e.g. Kubernetes HPA-style controllers): poorly tuned
  gains put poles outside the unit circle, and replica counts oscillate.
- **Solving recurrences:** $a_n = a_{n-1} + a_{n-2}$ (Fibonacci) has
  characteristic equation $z^2 - z - 1 = 0$ (try $a_n = z^n$ and divide
  through by $z^{n-2}$). Its roots $\varphi$ (phi, ≈1.618) and $\psi$ (psi,
  ≈−0.618) give the closed form $a_n = (\varphi^n - \psi^n)/\sqrt5$. The
  same method solves any linear recurrence with constant coefficients.
  Divide-and-conquer costs such as $T(n) = 2T(n/2) + n$ become one (with an
  extra known term) after substituting $n = 2^m$.

```dart
final (phi, psi) = quadratic(0, 1, -1, -1);    // Fibonacci characteristic roots
int fib(int n) => ((math.pow(phi.real, n) - math.pow(psi.real, n)) / math.sqrt(5)).round();

// Stability check of a recurrence / filter: all poles inside the unit circle
bool isStable(List<num> characteristic) =>
    polynomial(0, characteristic).every((p) => p.modulus < 1);
```

---

## Quick lookup: "I need to…"

| Task | Section |
|---|---|
| Count loop iterations or analyse complexity | [Series](#4-series), [Logarithms](#3-logarithms-and-exponentials) |
| Simplify a gnarly conditional | [Boolean algebra](#2-boolean-algebra-and-logic) |
| Find the input that hits a target (SLO, budget) | [Root finding](#5-iterative-root-finding), [equations.md](equations.md) |
| Rotate, project or collide things | [Vectors](#7-vectors), [Matrices](#8-matrices-and-determinants), [Complex](#6-complex-numbers) |
| Search embeddings | [Vectors: cosine similarity](#7-vectors) |
| Train or debug a model | [Differentiation](#9-differentiation), [derivatives.md](derivatives.md) |
| Total up a metric over time | [Integration](#10-integration-and-numerical-integration) |
| Write a physics or animation loop | [Differential equations](#11-differential-equations-solved-numerically) |
| Size pools, model traffic or failures | [Probability](#12-probability-distributions), [binomial-applications.md](binomial-applications.md) |
| Report latency or forecast capacity | [Statistics](#13-statistics-correlation-and-regression) |
| Analyse audio, images or periodic metrics | [Fourier](#14-fourier-series-and-transforms) |
| Make a controller or filter stable; solve a recurrence | [Laplace / z](#15-laplace-and-z-transforms) |
