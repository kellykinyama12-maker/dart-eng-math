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

| Concept | Formula | Where you'll meet it |
|---|---|---|
| Positional value | $N = \sum_i d_i\,b^i$ | parsing and printing numbers, `int.parse(s, radix: b)` |
| Base conversion | repeatedly divide by $b$, collect remainders | `n.toRadixString(16)`, base64 and base58 IDs |
| Bits needed for $N$ values | $\lceil\log_2 N\rceil$ | ID widths, enum packing, bitfields |
| Two's complement | $-x = \lnot x + 1$ | signed ints, overflow behaviour |
| IEEE-754 double | $(-1)^s \cdot 1.f \cdot 2^{e-1023}$, 53-bit mantissa | why `0.1 + 0.2 != 0.3`; machine epsilon $2^{-52}$ |

```dart
int.parse('ff', radix: 16);       // 255
255.toRadixString(2);             // '11111111'
(1 << 10) - 1;                    // 1023: a 10-bit mask
(0.1 + 0.2 - 0.3).abs() < 1e-12;  // compare floats with a tolerance
```

## 2. Boolean algebra and logic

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

- **Truth tables** enumerate all $2^n$ input combinations, which is
  exhaustive testing of a predicate.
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

| Rule | Formula |
|---|---|
| Product / quotient / power | $\log(ab) = \log a + \log b$, $\log(a/b) = \log a - \log b$, $\log a^n = n\log a$ |
| Change of base | $\log_b x = \dfrac{\ln x}{\ln b}$ |
| Exponential growth/decay | $y = y_0e^{kt}$; doubling time $t_2 = \ln 2 / k$ |
| Rule of 72 | doubling time ≈ $72 / (\text{rate in \%})$ |

**Where you'll meet them:**

- **Complexity:** binary search and balanced trees take $\log_2 n$ steps,
  and sorting takes $n\log n$.
- **Log-space arithmetic:** multiply tiny probabilities by adding logs, as
  this library's `binomialProbability` does.
- **Exponential backoff:** `delay = base * pow(2, attempt)`, with jitter.
- **Decay:** an exponentially weighted moving average (EWMA) for latency or
  load, and cache TTL decay.
- **Information:** entropy $H = -\sum p_i\log_2 p_i$ bits gives the
  theoretical limit for compression and the strength of passwords.

```dart
double log2(num x) => math.log(x) / math.ln2;
log2(1e6).ceil();                           // 20 comparisons for binary search on 1M items
final delay = Duration(milliseconds: (100 * math.pow(2, attempt)).toInt());
ewma = alpha * sample + (1 - alpha) * ewma; // alpha = 1 - e^(-Δt/τ)
```

## 4. Series

| Series | Formula | Use |
|---|---|---|
| Arithmetic sum | $S_n = \tfrac n2\,(2a + (n-1)d)$ | nested-loop counts: $1 + 2 + \dots + n = \frac{n(n+1)}{2}$, so $O(n^2)$ |
| Geometric sum | $S_n = a\dfrac{1 - r^n}{1 - r}$, $S_\infty = \dfrac{a}{1-r}$ for $\lvert r\rvert<1$ | dynamic array growth gives amortised $O(1)$ append; total retry backoff time |
| Binomial | $(1+x)^n = \sum\binom nk x^k$ | see [binomial-theorem.md](binomial-theorem.md) |
| Maclaurin | $f(x) = \sum \dfrac{f^{(k)}(0)}{k!}x^k$ | how `sin`, `exp` and `log` are implemented in libm (after range reduction) |
| Taylor | $f(a + h) = f(a) + hf'(a) + \tfrac{h^2}{2}f''(a) + \dots$ | error analysis, finite differences, physics integrators |

Common expansions:
$e^x = \sum\frac{x^k}{k!}$,
$\sin x = x - \frac{x^3}{3!} + \frac{x^5}{5!} - \dots$,
$\cos x = 1 - \frac{x^2}{2!} + \dots$,
$\ln(1+x) = x - \frac{x^2}{2} + \frac{x^3}{3} - \dots$.

```dart
// Why doubling a growable list's capacity gives amortised O(1) appends:
// copies = 1 + 2 + 4 + ... + n = 2n - 1   (geometric series)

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

Solving $f(x) = 0$ when no formula exists. See also
[Durand–Kerner](equations.md#polynomial-equations).

| Method | Update | Converges | Needs |
|---|---|---|---|
| **Bisection** | halve the interval $[a, b]$ that contains a sign change | always (linear, 1 bit per step) | a bracket with $f(a)f(b) < 0$ |
| **Newton–Raphson** | $x_{n+1} = x_n - \dfrac{f(x_n)}{f'(x_n)}$ | quadratic, when close | $f'$; a good starting guess |
| **Secant** | Newton with $f' \approx \dfrac{f(x_n) - f(x_{n-1})}{x_n - x_{n-1}}$ | superlinear (≈1.618) | two starting points |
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

| Formula | Use |
|---|---|
| $z = a + bi = re^{i\theta}$, $r = \sqrt{a^2+b^2}$, $\theta = \operatorname{atan2}(b, a)$ | 2D vectors with multiplication |
| $z_1z_2 = r_1r_2e^{i(\theta_1+\theta_2)}$ | rotation and scaling in one multiply |
| De Moivre: $(re^{i\theta})^n = r^ne^{in\theta}$ | powers and $n$-th roots |
| Euler: $e^{i\theta} = \cos\theta + i\sin\theta$ | the bridge between FFTs and trigonometry |
| Roots of unity $e^{2\pi ik/n}$ | FFT twiddle factors |

Full guide: [complex-numbers.md](complex-numbers.md). Library: `Complex`,
`binomial(1, 1, 0, n)`.

## 7. Vectors

| Operation | Formula | Use |
|---|---|---|
| Magnitude | $\lvert\mathbf a\rvert = \sqrt{\sum a_i^2}$ | distance, normalising direction vectors |
| Dot product | $\mathbf a\cdot\mathbf b = \sum a_ib_i = \lvert\mathbf a\rvert\lvert\mathbf b\rvert\cos\theta$ | lighting (Lambert shading), projections, facing checks |
| **Cosine similarity** | $\dfrac{\mathbf a\cdot\mathbf b}{\lvert\mathbf a\rvert\lvert\mathbf b\rvert}$ | embeddings search, recommendations, RAG retrieval |
| Cross product (3D) | $\mathbf a\times\mathbf b = (a_2b_3 - a_3b_2,\ a_3b_1 - a_1b_3,\ a_1b_2 - a_2b_1)$ | surface normals, back-face culling, polygon winding order |
| Projection | $\text{proj}_{\mathbf b}\mathbf a = \dfrac{\mathbf a\cdot\mathbf b}{\mathbf b\cdot\mathbf b}\mathbf b$ | collision response, sliding along walls |

```dart
double dot(List<double> a, List<double> b) =>
    [for (var i = 0; i < a.length; i++) a[i] * b[i]].fold(0.0, (s, x) => s + x);

double cosineSimilarity(List<double> a, List<double> b) =>
    dot(a, b) / (math.sqrt(dot(a, a)) * math.sqrt(dot(b, b)));
```

## 8. Matrices and determinants

| Concept | Formula | Use |
|---|---|---|
| Multiply | $(AB)_{ij} = \sum_k A_{ik}B_{kj}$, $O(n^3)$ naive | composing transforms; neural network layers |
| 2×2 determinant | $\det\begin{pmatrix}a&b\\c&d\end{pmatrix} = ad - bc$ | signed area; orientation tests (is a point left of a line?) |
| 2×2 inverse | $\dfrac{1}{ad - bc}\begin{pmatrix}d&-b\\-c&a\end{pmatrix}$ | undoing a transform (screen to world coordinates) |
| Solve $A\mathbf x = \mathbf b$ | Gaussian elimination, $O(n^3)$; Cramer's rule only for tiny $n$ | least squares, circuit/constraint solvers, physics |
| Homogeneous coordinates | 3×3 (2D) or 4×4 (3D) matrices | translate, rotate and scale as one multiply in GPUs and CSS `matrix3d` |
| Eigenvalues | $A\mathbf v = \lambda\mathbf v$; solve $\det(A - \lambda I) = 0$ | PageRank, PCA, spectral clustering, stability of iterative algorithms |

**Techniques:**

- **Gaussian elimination with partial pivoting:** always pivot on the
  largest absolute value in the column to avoid dividing by tiny numbers.
- **Never invert to solve.** Factorise (LU) and back-substitute instead; it
  is faster and more accurate.
- **Power iteration** finds the dominant eigenvector: repeat
  `v = normalise(A * v)`. That is PageRank.

```dart
// 2D rotation matrix applied to (x, y)
(double, double) rotate(double x, double y, double t) =>
    (x * math.cos(t) - y * math.sin(t), x * math.sin(t) + y * math.cos(t));

// Orientation test used in convex hull, polygon winding, line intersection
double cross2(Point a, Point b, Point c) =>
    (b.x - a.x) * (c.y - a.y) - (b.y - a.y) * (c.x - a.x); // >0 left, <0 right
```

## 9. Differentiation

| Rule | Formula |
|---|---|
| Power | $\frac{d}{dx}x^n = nx^{n-1}$ |
| Product | $(uv)' = u'v + uv'$ |
| Quotient | $(u/v)' = (u'v - uv')/v^2$ |
| **Chain** | $\frac{d}{dx}f(g(x)) = f'(g(x))\,g'(x)$: **this is backpropagation** |
| Standard | $(e^x)' = e^x$, $(\ln x)' = 1/x$, $(\sin x)' = \cos x$, $(\cos x)' = -\sin x$ |
| Sigmoid | $\sigma(x) = \frac{1}{1+e^{-x}}$, $\sigma' = \sigma(1 - \sigma)$ |
| Partial / gradient | $\nabla f = \left(\frac{\partial f}{\partial x_1}, \dots, \frac{\partial f}{\partial x_n}\right)$ points uphill |
| Stationary points | $f' = 0$: max if $f'' < 0$, min if $f'' > 0$ |

**Where you'll meet it:** gradient descent and ML training, optimising
cost/latency trade-offs (finding where $f' = 0$), physics engines
(velocity = d position / dt), and sensitivity analysis.

Numerical differentiation and its floating-point pitfalls:
[derivatives.md](derivatives.md). Symbolic differentiation, autodiff
(the chain rule as backpropagation), Taylor series and limits:
[calculus.md](calculus.md).

## 10. Integration and numerical integration

| Concept | Formula | Use |
|---|---|---|
| Area under a curve | $\int_a^b f(x)\,dx$ | total requests from a rate graph; energy from a power graph |
| Mean value | $\bar f = \frac{1}{b - a}\int_a^b f\,dx$ | average utilisation over a window |
| **Trapezoidal rule** | $\int_a^b f \approx h\left[\tfrac{f_0 + f_n}{2} + \sum_{i=1}^{n-1}f_i\right]$, error $O(h^2)$ | integrating sampled metrics (Prometheus-style) |
| **Simpson's rule** | $\int_a^b f \approx \frac h3\left[f_0 + 4f_1 + 2f_2 + 4f_3 + \dots + f_n\right]$, $n$ even, error $O(h^4)$ | accurate integrals of smooth functions |
| Monte Carlo | $\int f \approx (b - a)\cdot\text{mean}(f(x_{\text{random}}))$, error $O(1/\sqrt N)$ | high-dimensional integrals, path tracing, risk models |

```dart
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

A differential equation describes how state changes: $\frac{dy}{dt} = f(t, y)$.
Software usually **steps it forward in time**, which is exactly what a game
loop or simulation tick does.

| Method | Update | Error per unit time | Notes |
|---|---|---|---|
| **Euler** | $y_{n+1} = y_n + h\,f(t_n, y_n)$ | $O(h)$ | the naive `pos += vel * dt`; can blow up with large `dt` |
| **Semi-implicit Euler** | update velocity first, then position using the new velocity | $O(h)$ but stable | the default in most game physics engines |
| **RK4** | weighted average of 4 slope samples | $O(h^4)$ | standard for accurate simulations |

```dart
// Classic Runge–Kutta 4 step.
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

| Distribution | Formula | Mean / variance | Models |
|---|---|---|---|
| **Binomial** | $\binom nk p^k(1-p)^{n-k}$ | $np$ / $np(1-p)$ | successes in $n$ trials: flaky tests, A/B conversions, quorums. In this library |
| **Poisson** | $P(k) = \dfrac{\lambda^ke^{-\lambda}}{k!}$ | $\lambda$ / $\lambda$ | events per interval: requests/sec, errors/hour, arrivals at a queue |
| **Exponential** | $P(T > t) = e^{-\lambda t}$ | $1/\lambda$ | time between events; memoryless timeouts; MTBF |
| **Normal** | $\dfrac{1}{\sigma\sqrt{2\pi}}e^{-(x-\mu)^2/2\sigma^2}$ | $\mu$ / $\sigma^2$ | sums of many effects; 68–95–99.7 rule; z-scores for anomaly detection |
| **Uniform** | $1/(b - a)$ | $\frac{a+b}{2}$ / $\frac{(b-a)^2}{12}$ | `Random().nextDouble()`, jitter, hashing |

**Key rules:**

- $P(A\text{ and }B) = P(A)P(B)$ if independent; $P(A\text{ or }B) = P(A) + P(B) - P(A\text{ and }B)$.
- **Bayes:** $P(A\mid B) = \dfrac{P(B\mid A)P(A)}{P(B)}$. Used by spam
  filters, alert precision when the base rate is low, and Bloom filter
  false-positive reasoning.
- **Poisson ≈ binomial** when $n$ is large and $p$ small: $\lambda = np$.
- **Normal ≈ binomial** when $np$ and $n(1-p) > 5$:
  $\mu = np$, $\sigma = \sqrt{np(1-p)}$.
- **Little's law** (queueing): $L = \lambda W$. Items in the system =
  arrival rate × time in the system. Use it to size thread pools and
  connection pools.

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

| Measure | Formula | Use |
|---|---|---|
| Mean | $\bar x = \frac1n\sum x_i$ | average latency (but averages hide tails) |
| Std deviation | $s = \sqrt{\frac{1}{n-1}\sum(x_i - \bar x)^2}$ | variability, alert thresholds ($\bar x + 3s$) |
| Percentiles | value below which p% of samples fall | **p50/p95/p99 latency SLOs** |
| Pearson correlation | $r = \dfrac{\sum(x-\bar x)(y-\bar y)}{\sqrt{\sum(x-\bar x)^2\sum(y-\bar y)^2}}$, $-1 \le r \le 1$ | does memory use track request rate? |
| Least-squares line | $y = a + bx$, $b = \dfrac{n\sum xy - \sum x\sum y}{n\sum x^2 - (\sum x)^2}$, $a = \bar y - b\bar x$ | capacity forecasting, trend lines, benchmark scaling |
| Coefficient of determination | $R^2 = r^2$ | how much of the variation the fit explains |

**Techniques:**

- **Welford's algorithm** computes mean and variance in one pass with $O(1)$
  memory. It is numerically stable for streaming metrics, unlike
  $\sum x^2 - n\bar x^2$.
- **Fit $O(n^k)$ empirically:** a log-log regression of time vs. input size
  gives slope ≈ $k$, the real complexity of your code.

```dart
class RunningStats {               // Welford
  int n = 0; double mean = 0, _m2 = 0;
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

Any periodic signal is a sum of sines and cosines:

$$f(t) = a_0 + \sum_{n=1}^{\infty}\left(a_n\cos n\omega t + b_n\sin n\omega t\right)$$

The **Discrete Fourier Transform** of $N$ samples:

$$X_k = \sum_{n=0}^{N-1}x_n\,e^{-2\pi i kn/N}$$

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

| Transform | Definition | Turns… | Use |
|---|---|---|---|
| Laplace | $F(s) = \int_0^\infty f(t)e^{-st}dt$ | differential equations → algebra | analysing continuous control loops |
| z-transform | $X(z) = \sum_{n\ge0}x_nz^{-n}$ | difference equations → algebra | digital filters, recurrences |

**Key idea for developers:** stability is decided by where the roots
(**poles**) of the denominator lie. In the z-domain, a system is stable when
every pole has $\lvert z\rvert < 1$. You can find poles with this library's
`polynomial()` and check `root.modulus < 1`.

Applications:

- **Digital filters:** the EWMA $y_n = \alpha x_n + (1-\alpha)y_{n-1}$ has a
  single pole at $z = 1 - \alpha$, so it is stable for $0 < \alpha < 2$.
- **PID autoscalers** (e.g. Kubernetes HPA-style controllers): poorly tuned
  gains put poles outside the unit circle, and replica counts oscillate.
- **Solving recurrences:** $a_n = a_{n-1} + a_{n-2}$ (Fibonacci) has
  characteristic equation $z^2 - z - 1 = 0$. Its roots $\varphi, \psi$ give
  the closed form $a_n = (\varphi^n - \psi^n)/\sqrt5$. The same method
  solves any linear recurrence, including the cost of divide-and-conquer
  algorithms.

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
