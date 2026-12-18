# Calculus for programmers

Sources: [symbolic.dart](../lib/symbolic.dart),
[autodiff.dart](../lib/autodiff.dart), [calculus.dart](../lib/calculus.dart),
[numerical_calculus.dart](../lib/numerical_calculus.dart) ·
Tour: [bin/calculus_example.dart](../bin/calculus_example.dart) ·
Further reading: OpenStax *Calculus* Volumes 1 and 3, *Mathematics for
Machine Learning* (vector calculus chapter), in
[references/](../references/README.md)

Calculus is the maths of **change** (derivatives) and **accumulation**
(integrals). For developers it shows up as gradient descent and
backpropagation, physics and animation, totals from metric rates,
performance asymptotics, and every "find the best setting" problem.

There are three ways to get a derivative on a computer, and this library
implements all of them. Knowing when to use which is the core practical
skill:

| Approach | How | Accuracy | Cost | Use when |
|---|---|---|---|---|
| **Symbolic** (`Expr`) | apply rules to a syntax tree | exact formula | can blow up in size | you want the formula itself: to print, simplify or reuse |
| **Automatic** (`Dual`, `GradNode`) | run your code on special numbers that carry derivatives | exact to float precision | ~1–3× one evaluation | you have code, not a formula: ML, simulations, solvers |
| **Numerical** (`centralDifference`) | evaluate at nearby points | ~8–10 digits | 2 evaluations per input | black boxes: APIs, external programs |

## 1. Derivatives: rates of change

The derivative $f'(x)$ is the slope of $f$ at $x$, the limit of
$\frac{f(x+h)-f(x)}{h}$ as $h \to 0$. It answers "if I nudge the input, how
much does the output move?" That makes it the basis of sensitivity analysis
(how much does latency change per extra replica?), and the gradient tells an
optimiser which way is downhill.

### The rules are a recursive function over a syntax tree

Every differentiation rule maps a node to new nodes, so
`derivative` is just structural recursion, much like an interpreter or a
compiler pass:

| Node | Rule | Name |
|---|---|---|
| constant `c` | $0$ | |
| variable `x` | $1$ (or $0$ for other variables) | |
| `u + v` | $u' + v'$ | sum rule |
| `u * v` | $u'v + uv'$ | product rule |
| `u / v` | $(u'v - uv')/v^2$ | quotient rule |
| `u ^ n` | $n\,u^{n-1}\,u'$ | power rule |
| `a ^ u` | $a^u \ln a \cdot u'$ | exponential rule |
| `f(u)` | $f'(u) \cdot u'$ | **chain rule** |

```dart
final f = Expr.parse('x^2*sin(x)');
f.derivative('x');            // 2*x*sin(x) + x^2*cos(x)
f.derivative('x', 2);         // second derivative
Expr.parse('x^2*y + y^3').gradient(); // {x: 2*x*y, y: x^2 + 3*y^2}
```

The **chain rule** is the important one: the derivative of a composition is
the product of the derivatives of its parts. Neural networks are deep
compositions of simple functions, and backpropagation is the chain rule
applied mechanically, as section 2 shows.

### Simplification is the hard part

Raw rule application produces trees like `(2*x^(2-1))*1`. `simplify()`
rewrites the tree bottom-up with identities until a fixpoint is reached
(the same shape as an optimising compiler's constant folding and peephole
passes):

| Rule | Example |
|---|---|
| constant folding | `2 - 1` → `1` |
| identities | `x*1` → `x`, `x + 0` → `x`, `x^1` → `x`, `0*y` → `0` |
| like terms | `3x - x` → `2*x` |
| powers | `x*x*x` → `x^3`, `x^3/x` → `x^2`, `(x^2)^3` → `x^6` |
| inverse functions | `ln(exp(y))` → `y` |
| exact folding only | `sin(0)` → `0`, but `sin(1)` stays `sin(1)` |

Trees use structural equality (`==` compares whole subtrees), which is what
lets rules like `x - x → 0` work. Each pass returns a new immutable tree,
so expressions are safe to share.

**Integration is harder than differentiation.** Every derivative rule
produces a finite answer; integration has no such guarantee.
$\int e^{-x^2}dx$ has no closed form in elementary functions, and deciding
in general whether one exists needs heavy machinery (the Risch algorithm).
`antiderivative` therefore uses a table of techniques (section 4) and
reports `UnsupportedError` when none applies, rather than guessing.

### Parsing: a small recursive-descent parser

`Expr.parse` is a classic hand-written recursive-descent parser, one
function per precedence level:

```text
expr    := term (('+' | '-') term)*
term    := unary (('*' | '/') unary | <implicit> unary)*
unary   := '-' unary | power
power   := primary ('^' unary)?          // right-associative: 2^3^2 = 2^9
primary := number | name | fn '(' expr ')' | '(' expr ')'
```

It supports implicit multiplication (`2x`, `3(x + 1)`), `**` as an alias for
`^`, the constants `pi` and `e`, and the functions sin, cos, tan, exp, ln
(or log), sqrt, abs, and the hyperbolic functions sinh, cosh, tanh, asinh,
acosh and atanh (also written arsinh/arcsinh etc.; see
[hyperbolic-functions.md](hyperbolic-functions.md)). `toString()` prints with minimal parentheses,
and its output always parses back to the same value. The tests check this.

### Compiling expressions

`evaluate` walks the tree and looks variables up in a map on every call.
For hot loops (plotting, integration, optimisation), `compile` turns the
tree into nested closures **once**, with variables resolved to list
indices:

```dart
final f = Expr.parse('x^2 + sin(y)').compile(['x', 'y']);
f([1.5, 2.0]); // no parsing, no map lookups
Expr.parse('exp(-x^2)').toFunction('x'); // double Function(num)
```

### Taylor series: how `sin` is really computed

A smooth function near a point $a$ can be approximated by a polynomial built
from its derivatives:

$$f(x) \approx \sum_{k=0}^{n} \frac{f^{(k)}(a)}{k!}(x - a)^k$$

```dart
Expr.parse('sin(x)').taylor('x', 0, 7);
// x - 0.16666666666666666*x^3 + 0.008333333333333333*x^5 - …
```

The tour prints the error: about $10^{-15}$ at $x = 0.1$, but $0.05$ at
$x = 3$. Taylor polynomials are only good close to $a$. Math libraries
therefore first reduce the input into a small range (for sine, using
$\sin(x + 2\pi) = \sin x$ and symmetries), then evaluate a short polynomial.
The same idea gives the cheap approximations used in shaders and on
embedded devices, and the error analysis behind finite differences and ODE
solvers.

## 2. Automatic differentiation: derivatives of code

Symbolic differentiation needs a formula. Real programs have loops,
branches and function calls. Automatic differentiation (AD) differentiates
**the execution** instead: every arithmetic operation also computes its
local derivative, and the chain rule combines them.

### Forward mode: dual numbers (`Dual`)

A dual number $a + b\varepsilon$ with the rule $\varepsilon^2 = 0$ carries a
value and a derivative together. Multiplying two of them gives

$$(a + a'\varepsilon)(b + b'\varepsilon) = ab + (a'b + ab')\varepsilon$$

which is the product rule, for free. Write the function once with `Dual` in
place of `double`:

```dart
Dual smoothstep(Dual t) => t * t * (Dual(3) - t * 2);
derivativeAt(smoothstep, 0.5);  // 1.5, exact
jacobianAt((p) => [p[0] * p[1].cos(), p[0] * p[1].sin()], [2, 0.5]);
```

Cost: one pass computes the derivative with respect to **one** input. A
Jacobian with $n$ inputs needs $n$ passes, so forward mode suits few inputs
and many outputs.

**Dart detail:** `3 * x` doesn't compile, because `num`'s operator can't
accept a `Dual` (and extensions can't override built-in operators). Write
`x * 3` or `Dual(3) * x`.

### Reverse mode: backpropagation (`GradNode`)

Machine learning has the opposite shape: millions of inputs (weights) and
**one** output (the loss). Reverse mode handles that in one backward pass:

1. **Forward:** each operation creates a `GradNode` remembering its inputs
   and the local derivative with respect to each. This builds a
   computation graph (a DAG).
2. **Backward:** `backward()` sets the output's `grad` to 1, then visits
   nodes in reverse topological order, pushing `grad × local derivative`
   to each parent. Gradients from different paths **add up**, so a value
   used twice gets both contributions.

```dart
final r = gradientAt((p) => p[0] * p[1] + p[0].sin(), [2, 3]);
r.value;     // 6 + sin 2
r.gradient;  // [3 + cos 2, 2]: all partials in one backward pass
```

The tour trains a logistic-regression classifier this way. That's the same
loop PyTorch runs: forward, `backward()`, step the weights against the
gradient, repeat.

Implementation notes:

- **The topological sort is iterative.** A recursive DFS over a graph
  200,000 operations deep overflows the call stack; the tests run exactly
  that case.
- **Fan-out accumulates** with `+=`, never `=`. Forgetting this is the
  classic backprop bug.
- `GradNode.sum` adds many nodes as one node, keeping graphs shallow.
- `hessianAt` (second derivatives) takes central differences of the exact
  gradient: accurate to about 1e-8 and simple. Production frameworks
  compose forward and reverse mode instead.

| | Forward (`Dual`) | Reverse (`GradNode`) |
|---|---|---|
| One pass gives | derivative w.r.t. one input | gradient w.r.t. all inputs |
| Best for | few inputs, many outputs | many inputs, one output (losses) |
| Memory | constant | stores the whole graph |
| Used by | sensitivity analysis, Jacobians, JAX `jvp` | neural network training, JAX `grad`, PyTorch |

## 3. Limits: behaviour at the edge

> New to lim, ε and δ? Start with [limits.md](limits.md).

$\lim_{x\to a} f(x)$ is the value $f$ approaches near $a$, even if
$f(a)$ itself is undefined. For example, $\sin x / x$ is $0/0$ at 0 but
approaches 1.

```dart
limit((x) => math.sin(x) / x, 0);                       // 1
limit((x) => x * math.log(x), 0, side: LimitSide.right); // 0
limit((x) => 1 / (x * x), 0);                           // Infinity
limitAtInfinity((n) => math.pow(1 + 1 / n, n).toDouble()); // e
limit((x) => 1 / x, 0);  // throws: left −∞, right +∞
```

**How it works:** evaluating at a tiny $h$ isn't enough. Too small and
rounding destroys the answer, the same trap as finite differences. Instead
the function evaluates $f(a \pm h)$ for $h = 0.1, 0.05, \dots$ and
**extrapolates to $h = 0$** with Neville's algorithm (Richardson
extrapolation). For smooth cases that gives nearly full precision. If the
extrapolation isn't self-consistent (a jump, divergence or a non-smooth
function like $\sqrt x$), it falls back to evaluating directly at
$h = 10^{-3} \dots 10^{-12}$, detects growth towards $\pm\infty$, or throws
`StateError`.

**Where developers meet limits:**

| Question | Limit |
|---|---|
| Amortised cost of a doubling array | $\lim_{n\to\infty}(2n-1)/n = 2$ copies per element |
| Max speedup from parallelism (Amdahl's law) | $\lim_{p\to\infty} 1/(s + (1-s)/p) = 1/s$ (20× for 5% serial code) |
| Big-O comparisons | $f \in O(g)$ when $f(n)/g(n)$ stays bounded as $n \to \infty$ |
| Continuous compounding, growth rates | $\lim (1 + r/n)^n = e^r$ |
| Floating-point behaviour near 0 | why `sin(x)/x` needs special-casing at `x == 0` |

## 4. Integrals: totals from rates

> New to integration? Start with **[integration.md](integration.md)**, which
> builds the intuition from loops and prefix sums.

$\int_a^b f(x)\,dx$ is the accumulated total, the area under the curve. If
you have a **rate** (requests per second, bytes per second, watts, cost per
hour), the integral gives the **total**. The **fundamental theorem of
calculus** connects the two halves: integrating a rate recovers the total
change, $\int_a^b F'(x)\,dx = F(b) - F(a)$ (explained from scratch, with
odometers and Prometheus counters, in
[fundamental-theorem.md](fundamental-theorem.md)).

### Exact: polynomials

```dart
final p = Polynomial([3, 0, -2]);   // 3x² − 2
p.derivative();                     // 6x
p.integral();                       // x³ − 2x
p.definiteIntegral(0, 2);           // 4, exact
```

### Symbolic: integration techniques (`Expr.antiderivative`)

```dart
Expr.parse('x*sin(x)').antiderivative('x');   // sin(x) - x*cos(x)
Expr.parse('x*exp(x^2)').antiderivative('x'); // 0.5*exp(x^2)
Expr.parse('sin(x)').definiteIntegral('x', 0, math.pi); // 2
Expr.parse('exp(x^2)').antiderivative('x');   // throws UnsupportedError
```

Like `derivative`, it's a recursive function over the syntax tree, but
each node tries a list of techniques in order and moves on when one doesn't
fit (returns `null`). This is the classic calculus-course toolbox turned
into code:

| Technique | Pattern | Example |
|---|---|---|
| Linearity | $\int(af + bg) = a\int f + b\int g$ | constants and other variables pass through |
| Polynomials | expand, then $\int x^n = \frac{x^{n+1}}{n+1}$ | $(2x+1)^5$ |
| Standard forms of a **linear** argument $u = ax + b$ | $\int f(u)\,dx = F(u)/a$ | $\sin 2x$, $e^{3x+1}$, $\frac{1}{2x+1}$, $\ln x$, $\tan x$, $\sqrt x$, $2^x$ |
| Log rule | $\int \frac{k\,u'}{u} = k\ln\lvert u\rvert$ | $\frac{x}{x^2+1}$ |
| **Substitution** | $\int f(g(x))\,g'(x)\,dx = F(g(x))$ | $x e^{x^2}$, $\cos^2 x\sin x$, $\sin x\cos x$ |
| **Integration by parts** (tabular) | $\int P\,g = PG_1 - P'G_2 + P''G_3 - \dots$ for polynomial $P$ and $g \in \{e^u, \sin u, \cos u, a^u\}$ | $x\sin x$, $x^2e^x$ |
| By parts with a logarithm | $\int P\ln u = P_1\ln u - \int P_1\frac{u'}{u}$ | $x\ln x$, $x^2\ln(2x+1)$ |
| Power reduction | $\sin^2u = \frac{1-\cos 2u}{2}$ | $\sin^2 x$, $\cos^2 x$ |

**How substitution is detected:** for a product $A\cdot B$, look at the
"inner" part $g$ of $A$ (the argument of a function or the base of a
power). If $B/g'$ is constant, which is checked symbolically and then
numerically at a few sample points, the integral is
$\frac{B}{g'}\int A(u)\,du$ with $u = g$.

**Every answer is verified.** Before returning, the result is
differentiated and compared with the integrand at several points. A wrong
rule can therefore never return a silently wrong answer; it fails loudly
instead. The same "check by inverting" idea is a good pattern for any
algorithm whose output is easy to verify but hard to produce.

`definiteIntegral(v, a, b)` evaluates $F(b) - F(a)$, the fundamental
theorem of calculus. It is only valid if the integrand is continuous on
$[a, b]$: $\int_{-1}^{1}\frac{dx}{x}$ via $\ln\lvert x\rvert$ gives a
meaningless 0. For those, and for anything `antiderivative` can't do, use
the numerical methods below.

### Numerical: pick by situation

| Function | Method | Error | Use when |
|---|---|---|---|
| `riemannSum(f, a, b, n, rule:)` | sum of rectangles, the definition | $O(1/n)$ left/right, $O(1/n^2)$ midpoint | teaching, or data that is genuinely step-shaped |
| `trapezoidal`, `trapezoidalSamples` | straight lines between samples | $O(h^2)$ | sampled metrics ([numerical-calculus.md](numerical-calculus.md)) |
| `simpson` | parabolas through triples | $O(h^4)$ | smooth functions, fixed budget |
| `adaptiveSimpson(f, a, b)` | splits only where the error is large | to a tolerance | **default choice** for a function you can call |
| `gaussLegendre(f, a, b, panels:)` | optimal sample points and weights | exact for degree ≤ 9 per panel | smooth functions, few evaluations; never evaluates the endpoints |
| `improperIntegral(f, a, b)` | maps ±∞ onto a finite range | — | infinite bounds: expected values, tails of distributions |
| `monteCarloIntegrate` | random sampling | $O(1/\sqrt N)$ | many dimensions |
| `doubleIntegral(f, x0, x1, yLow, yHigh)` | nested Gauss–Legendre | — | 2D regions whose y-bounds depend on x (discs, triangles) |

**Adaptive Simpson is divide and conquer.** It compares Simpson's rule on
an interval against the two halves. If they agree, it's done. If not, it
recurses into each half with half the error budget. Effort goes where the
function is hard, like a spike in a latency curve, rather than being spread
evenly.

**Infinite ranges** use the substitution $x = a + t/(1-t)$, which maps
$t \in [0, 1)$ onto $[a, \infty)$. Gauss–Legendre never evaluates the
singular endpoint $t = 1$. The tour uses this to compute an expected
value, $E[T] = \int_0^\infty t\,p(t)\,dt$.

`arcLength(f, a, b)` integrates $\sqrt{1 + f'(x)^2}$. Use it for the length
of a path or curve: motion along a track, or spacing points evenly along a
Bézier ([interpolation.md](interpolation.md)).

## 5. Optimisation: where the derivative is zero

At a smooth maximum or minimum the slope is zero. That turns "find the best"
into "solve $f'(x) = 0$", and the second derivative classifies the
result:

| $f'(x)$ | $f''(x)$ | Point |
|---|---|---|
| 0 | > 0 | **minimum** (curving up) |
| 0 | < 0 | **maximum** (curving down) |
| 0 | 0 | check the sign change of $f'$: it may still be an extremum ($x^4$) or a flat inflection ($x^3$) |

```dart
Polynomial([1, -9, 24, 0]).stationaryPoints(); // max at 2, min at 4 (exact)
findExtrema(math.sin, 0, 4 * math.pi);         // any f: scan f' for sign changes
goldenSectionSearch(latencyMs, 1, 2000);       // best cache size, no derivatives
```

- `Polynomial.stationaryPoints` is exact: differentiate, find the roots of
  $p'$ with the polynomial solver, then classify. `inflectionPoints` finds
  where the curvature changes sign.
- `findExtrema` works on any function. It samples $f'$ on a grid, refines
  each sign change with bisection, and classifies by the sign change. It
  only finds points *inside* the interval, so compare the endpoint values
  yourself for a global answer.
- `goldenSectionSearch` needs no derivative and keeps one evaluation per
  step. It's ideal for tuning a single parameter (cache size, batch size,
  timeout) against a cost function, provided the function has a single dip.
- For many parameters, use `gradientDescent`
  ([numerical-calculus.md](numerical-calculus.md)) with an exact gradient
  from `gradientAt`.

## 6. Differential equations: change over time

A differential equation such as $\frac{dy}{dt} = f(t, y)$ describes how a
state changes, not the state itself. There are two ways to solve one:

- **Step it forward numerically**, as a game loop does. That works for any
  equation, including nonlinear ones. The steppers (Euler, RK4,
  semi-implicit Euler) are in
  [numerical-calculus.md](numerical-calculus.md#differential-equations-simulation-loops).
- **Solve it exactly** with the Laplace transform, for *linear*
  equations with constant coefficients (springs, RC circuits, feedback
  controllers): `solveLinearOde`. See [laplace.md](laplace.md).

## 7. Series

Power series (Maclaurin and Taylor), series arithmetic, generating
functions, summing infinite series and Fourier series are covered in
[series.md](series.md).

## Cheat sheet

| I want to… | Use |
|---|---|
| See the formula for a derivative | `Expr.parse(s).derivative('x')` |
| See the formula for an integral | `Expr.parse(s).antiderivative('x')` |
| Differentiate my existing code exactly | `derivativeAt` (one input) / `gradientAt` (many inputs) |
| Differentiate a black box | `centralDifference`, `gradient` |
| Train a model | `gradientAt` + an update loop, or `gradientDescent` with `grad:` |
| Approximate a function cheaply near a point | `Expr.taylor`, `maclaurinSeries` ([series.md](series.md)) |
| Evaluate an expression in a hot loop | `Expr.compile` |
| Find behaviour at a boundary or at ∞ | `limit`, `limitAtInfinity` |
| Total from a rate | `Expr.definiteIntegral`, `adaptiveSimpson`, `trapezoidalSamples`, `Polynomial.definiteIntegral` |
| Integrate to infinity | `improperIntegral` |
| Integrate over a 2D region | `doubleIntegral` |
| Find maxima and minima | `Polynomial.stationaryPoints`, `findExtrema`, `goldenSectionSearch` |
| Simulate change over time | `solveOde`, `rk4Step`, `semiImplicitEuler` |
| Solve a linear ODE exactly | `solveLinearOde` ([laplace.md](laplace.md)) |

From the command line (on Windows use `**`, since `cmd.exe` strips `^`):

```sh
dart run dart_eng_math diff "x**2*sin(x)"
dart run dart_eng_math integrate "exp(-x**2)" -inf inf
dart run dart_eng_math limit "sin(x)/x" 0
```
