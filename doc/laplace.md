# Laplace transforms

Source: [lib/laplace.dart](../lib/laplace.dart) (transform table in
[lib/symbolic_laplace.dart](../lib/symbolic_laplace.dart)) ·
Tour: [bin/series_laplace_example.dart](../bin/series_laplace_example.dart) ·
Related: [calculus.md](calculus.md), [equations.md](equations.md) (finding
poles), [engineering-math-for-cs.md](engineering-math-for-cs.md#15-laplace-and-z-transforms)
(z-transforms) · New to transforms? Start with
[laplace-transform.md](laplace-transform.md), which builds $s$, poles and
the derivative rule from scratch.

## The idea: turn calculus into algebra

The Laplace transform converts a function of time $f(t)$ into a function
of a complex frequency $s$:

$$F(s) = \mathcal{L}\{f\}(s) = \int_0^\infty f(t)\,e^{-st}\,dt$$

Its value for programmers comes from one property: **differentiation
becomes multiplication by s**.

$$\mathcal{L}\{f'\} = sF(s) - f(0)$$

So a linear differential equation becomes a polynomial equation in $s$.
Solve that with algebra, then transform back. It's the same trick as
taking logarithms to turn multiplication into addition, or using the FFT to
turn convolution into multiplication: **change representation so the hard
operation becomes easy.**

## Where you'll meet it

Anything described by a linear differential equation with constant
coefficients:

| System | Equation |
|---|---|
| Animation springs (Flutter `SpringSimulation`, CSS spring easing, React Spring) | $m x'' + c x' + k x = 0$ |
| Feedback controllers: PID autoscalers, rate limiters, congestion control | error dynamics $e'' + K_p e' + K_i e = \dots$ |
| Smoothing filters (EWMA, low-pass) | $\tau y' + y = x(t)$ |
| RC circuits, thermal models, queues near equilibrium | first-order decay towards a target |

## Transforms as data: `RationalFunction`

Every function in the table transforms into a **ratio of polynomials** in
$s$, so the library represents transforms exactly, as numerator and
denominator coefficient lists:

```dart
Expr.parse('t*exp(-t)').laplace();      // (1)/(s^2 + 2s + 1)
Expr.parse('exp(-t)*sin(2t)').laplace(); // (2)/(s^2 + 2s + 5)
RationalFunction.fromCoefficients([1], [1, 3, 2]); // 1/(s² + 3s + 2)
```

### The table

| $f(t)$ | $F(s)$ | Rule in code |
|---|---|---|
| $1$ | $1/s$ | constant |
| $t^n$ | $n!/s^{n+1}$ | polynomials, term by term |
| $e^{at}$ | $1/(s - a)$ | |
| $\sin(at)$, $\cos(at)$ | $a/(s^2 + a^2)$, $s/(s^2 + a^2)$ | also with a phase $at + b$ |
| $c \cdot f + g$ | $cF + G$ | linearity |
| $e^{at}f(t)$ | $F(s - a)$ | **shift theorem**: `shift(a)` |
| $t^n f(t)$ | $(-1)^n F^{(n)}(s)$ | `derivative()` |

Rules compose, so $t e^{-t}\sin 2t$ works. Anything outside the table
(e.g. $\sin^2 t$, $e^{t^2}$) throws `UnsupportedError`. The tests check
every table entry against the integral definition, computed numerically
with `laplaceTransformNumeric`.

## Inverse transform: partial fractions (`inverseLaplace`)

Going back from $F(s)$ to $f(t)$ means splitting $F$ into simple pieces
(**partial fractions**), each of which has a known inverse:

$$\frac{1}{s^2 + 3s + 2} = \frac{1}{s+1} - \frac{1}{s+2}
\quad\Longrightarrow\quad f(t) = e^{-t} - e^{-2t}$$

The algorithm:

1. **Find the poles**, the roots of the denominator, with the
   [polynomial solver](equations.md#polynomial-equations), which also
   detects repeated roots.
2. For a pole $p$ with multiplicity $m$, the coefficients $A_1 \dots A_m$
   of $\frac{A_k}{(s-p)^k}$ are read off the **power series** of
   $(s - p)^m F(s)$ around $p$. That uses polynomial deflation, a Taylor
   shift by repeated synthetic division, and series division, all in
   complex arithmetic.
3. Each term inverts to $A_k\,\frac{t^{k-1}}{(k-1)!}\,e^{pt}$.
4. **Conjugate pairs** $\sigma \pm i\omega$ combine into real terms
   $e^{\sigma t}(a\cos\omega t + b\sin\omega t)$.
5. The result is an `Expr`, so you can print, evaluate, differentiate or
   compile it.

```dart
RationalFunction.fromCoefficients([1], [1, 2, 1]).inverseLaplace(); // t*exp(-t)
RationalFunction.fromCoefficients([1], [1, 0, 1]).inverseLaplace(); // sin(t)
```

`F` must be **strictly proper** (numerator degree < denominator degree).
Otherwise $f$ contains impulses $\delta(t)$, which can't be written as an
ordinary function, and the method throws.

### Reading the poles: the whole story in one list

The poles alone tell you how the system behaves, without solving anything:

| Pole $p = \sigma + i\omega$ | Term in $f(t)$ | Behaviour |
|---|---|---|
| real, $\sigma < 0$ | $e^{\sigma t}$ | decays smoothly; settling time ≈ $4/\lvert\sigma\rvert$ |
| complex, $\sigma < 0$ | $e^{\sigma t}\cos\omega t$ | **oscillates** at $\omega$ while decaying (overshoot) |
| $\sigma = 0$ | $\cos\omega t$ or a constant | never settles |
| $\sigma > 0$ | $e^{\sigma t}$ | **blows up**: unstable |
| repeated | extra factors of $t$ | slower decay |

```dart
RationalFunction.fromCoefficients([1], [1, 4, 13]).poles(); // −2 ± 3i
// a spring that decays like e^(−2t) and wobbles at 3 rad/s
```

`isStable` checks that every pole has a negative real part. That's the
same question as "will this autoscaler, retry loop or filter calm down?"

## Solving ODEs: `solveLinearOde`

```dart
// y'' + 3y' + 2y = 0, y(0) = 1, y'(0) = 0
solveLinearOde([1, 3, 2], [1, 0]);   // 2*exp(-t) - exp(-2*t)

// y'' + y = 1 (a unit step input), starting at rest
solveLinearOde([1, 0, 1], [0, 0], forcing: Expr.parse('1').laplace()); // 1 - cos(t)
```

How it works: transform both sides using
$\mathcal{L}\{y^{(k)}\} = s^kY - s^{k-1}y(0) - \dots - y^{(k-1)}(0)$, so
the initial conditions become a polynomial. Divide by the
**characteristic polynomial** $a_ns^n + \dots + a_0$ to get $Y(s)$, then
apply `inverseLaplace`. The result is exact: no step size, no accumulated
error, and it is valid for every $t$ at once. That's the advantage over
numerically stepping with RK4. The limitation is that the equation must be
linear with constant coefficients.

**Example: CSS and Flutter springs.** A spring animation solves
$x'' + cx' + kx = 0$. With $c = 4$, $k = 13$:
`solveLinearOde([1, 4, 13], [1, 0])` gives
`exp(-2*t)*(cos(3*t) + 0.667*sin(3*t))`, the exact curve an animation
library evaluates each frame. "Damping ratio" and "stiffness" settings
simply move the poles.

## Steady state without solving: initial and final value theorems

```dart
final response = RationalFunction.fromCoefficients([2], [1, 2]) *
    Expr.parse('1').laplace();  // system 2/(s+2) driven by a unit step
response.finalValue();   // lim t→∞ f(t) = lim s→0 sF(s) = 1
response.initialValue(); // f(0⁺) = lim s→∞ sF(s) = 0
```

- **Final value theorem:** where a stable system ends up, from a single
  evaluation at $s = 0$. For example, does a controller reach its target
  with zero error, or with a constant offset? It throws `StateError` if
  $f$ never settles, so you can't get a misleading answer for an
  oscillating or exploding system.
- **Initial value theorem:** the value immediately after the input is
  applied.

The tour uses this to check PI autoscaler gains: with integral action the
final error is 0, and with $K_p = 0$ the poles sit on the imaginary axis
and the replica count oscillates forever.

## Numerical transforms

| Function | Use when |
|---|---|
| `laplaceTransformNumeric(f, s)` | $f$ is arbitrary code or data; integrates $f(t)e^{-st}$ to ∞ |
| `inverseLaplaceNumeric(F, t)` | you can only evaluate $F(s)$ at real $s$; uses the Gaver–Stehfest formula (about 4–6 digits, good for smooth non-oscillating $f$) |

Gaver–Stehfest is a weighted sum of $F$ at a few points with huge
alternating weights. It cancels catastrophically for oscillating responses
or with more terms than double precision can support. Prefer the exact
`inverseLaplace` whenever $F$ is rational.

## From continuous to discrete: the z-transform

Software runs in discrete ticks: a control loop every second, a moving
average per sample. The **z-transform** is the discrete counterpart
($s \to z$, derivatives → delays). Stability then means poles inside the
unit circle, $|z| < 1$, instead of in the left half-plane. You can check it
with `polynomial()` and `Complex.modulus`, as shown in
[engineering-math-for-cs.md](engineering-math-for-cs.md#15-laplace-and-z-transforms).
