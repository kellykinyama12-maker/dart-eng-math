# The Laplace transform from scratch

Runnable companion: [bin/laplace_intuition.dart](../bin/laplace_intuition.dart)
(every number on this page is printed by it) ·
Before this: [fourier-series.md](fourier-series.md) →
[fourier-transform.md](fourier-transform.md) ·
After this: [laplace.md](laplace.md) (library API: partial fractions,
`solveLinearOde`, stability)

This page builds on the Fourier transform. If $e^{-i\omega t}$ as a
"backwards-spinning probe" is unfamiliar, read
[fourier-transform.md](fourier-transform.md) first. By the end, this should
read like code:

$$F(s) = \mathcal{L}\{f\}(s) = \int_0^\infty f(t)\,e^{-st}\,dt,\qquad s = \sigma + i\omega$$

```sh
dart run bin/laplace_intuition.dart
```

## The one-line version

The Fourier transform asks *"how much of each spinning wave $e^{i\omega t}$
is in $f$?"* It fails for signals that grow or never die down: steps,
ramps, runaway feedback. The Laplace transform asks *"how much of each
spinning **and growing or shrinking** spiral $e^{st}$ is in $f$?"* The
extra growth/decay knob $\sigma$ makes the integral converge. And because
$\frac{d}{dt}e^{st} = s\,e^{st}$, **differentiation becomes multiplication
by $s$**: differential equations turn into algebra.

| | Fourier transform | Laplace transform |
|---|---|---|
| Probe | $e^{-i\omega t}$, a circle | $e^{-st} = e^{-\sigma t}e^{-i\omega t}$, a spiral |
| Variable | real $\omega$ | complex $s = \sigma + i\omega$ |
| Time range | $-\infty$ to $\infty$ | $0$ to $\infty$ (things start at $t = 0$) |
| Works for growing signals | no | yes, for large enough $\sigma$ |
| Main use | analysing frequencies | solving and analysing systems: springs, filters, controllers |

## Symbol cheat sheet

| Symbol | Plain meaning | In code |
|---|---|---|
| $t$ | time, starting at 0 | `t` |
| $f(t)$ | the signal or system response; ignored for $t < 0$ | `double Function(double t)` or `Expr` |
| $\mathcal{L}\{f\}$ | "the Laplace transform of $f$" (curly L) | `Expr.parse('…').laplace()` |
| $F(s)$ | the transform; by convention the capital letter of $f$ | `RationalFunction`, call it with `F(s)` |
| $s$ | the complex frequency $\sigma + i\omega$ | `Complex(sigma, w)` |
| $\sigma$ | sigma: **growth/decay rate** of the probe, per second | `s.real` |
| $\omega$ | omega: **spin rate** of the probe, rad/s (same as in Fourier) | `s.imaginary` |
| $e^{-st}$ | the probe spiral, run backwards | `Complex.polar(exp(-sigma*t), -w*t)` |
| $\int_0^\infty\dots dt$ | add up `value * dt` from 0 to "forever" | `laplaceTransformNumeric(f, s)` |
| $u(t)$, $\theta(t)$, $H(t)$ | unit step: 0 before $t = 0$, 1 after (a switch flipped on) | `Expr.parse('1')` (Laplace ignores $t<0$); `heaviside(t)` (section 11) |
| $\delta(t)$ | impulse: an instantaneous kick with total area 1 | transform is $1$ |
| $f(0)$, $f'(0)$ | initial conditions: where the system starts | `initialConditions` |
| $f(0^+)$, $f(0^-)$ | value just after / just before $t = 0$; differ if something jumps at 0 | `initialValue()` |
| $Y(s), X(s)$ | transforms of an output $y$ and input $x$ | |
| $H(s) = Y/X$ | **transfer function**: what a system does to any input | `RationalFunction` |
| pole | a value of $s$ where $F(s)$ blows up (denominator = 0) | `poles()` |
| zero | a value of $s$ where $F(s) = 0$ (numerator = 0) | `zeros()` |
| ROC | region of convergence: the $\sigma$ values where the integral settles | |
| $s$-plane | a 2D map with $\sigma$ across and $\omega$ up | |
| $\mathcal{L}^{-1}$ | inverse transform: back to $f(t)$ | `inverseLaplace()` |

## 1. Taming the integral: where $\sigma$ comes from

A step, a switch turned on at $t = 0$ and left on, has no Fourier
transform. The integral keeps swinging however far you take it. The fix is
to multiply by a decay $e^{-\sigma t}$ first, so late times stop
contributing. Then the integral settles:

```text
integrate to t=10  σ=0 (Fourier): -0.5440 - 1.8391i   σ=0.5: 0.3993 - 0.8060i
integrate to t=20  σ=0 (Fourier):  0.9129 - 0.5919i   σ=0.5: 0.4000 - 0.8000i
integrate to t=80  σ=0 (Fourier): -0.9939 - 1.1104i   σ=0.5: 0.4000 - 0.8000i
formula 1/s with s = 0.5 + 1i: 0.4000 - 0.8000i
```

Combine the decay with the Fourier probe and the two exponents add up:

$$\underbrace{e^{-\sigma t}}_{\text{tame}}\cdot\underbrace{e^{-i\omega t}}_{\text{Fourier probe}} = e^{-(\sigma + i\omega)t} = e^{-st}$$

**That is all $s$ is:** the two knobs, decay rate $\sigma$ and spin rate
$\omega$, packed into one complex number so the formula stays short.

**Why start at $t = 0$?** Two reasons. First, $e^{-\sigma t}$ tames late
times but *explodes* for very negative times, so the integral has to start
somewhere. Second, it matches how engineering problems are posed: "the
system is in state $f(0)$, we flip a switch at $t = 0$, what happens next?"
Starting at 0 is what lets initial conditions slot neatly into the
algebra (section 5).

## 2. The probe is a spiral: the $s$-plane

$e^{st} = e^{\sigma t}\cdot e^{i\omega t}$ is the spinning dot from the
Fourier pages, with a distance from the centre that changes like
$e^{\sigma t}$:

```text
s = −0.5 + 2i
t=0.0  e^(st) =  1.0000 + 0.0000i  size = 1.0000  angle = 0.0 rad
t=1.0  e^(st) = -0.2524 + 0.5515i  size = 0.6065  angle = 2.0 rad
t=2.0  e^(st) = -0.2405 - 0.2784i  size = 0.3679  angle = 4.0 rad
```

Every point $s$ on a 2D map stands for one kind of behaviour. This map is
the **$s$-plane**, and it is the main picture in control engineering:

```
              ω (spin rate)
              ↑
  decaying    |   growing
  wobble      |   wobble
   ●          |          ●          left  (σ < 0): dies out   → stable
──────────────┼──────────────→ σ    axis  (σ = 0): steady wave (pure Fourier)
   ●          |          ●          right (σ > 0): blows up   → unstable
  decaying    |   growing
  wobble      |   wobble
```

- Points on the horizontal axis ($\omega = 0$) are plain exponentials:
  $e^{\sigma t}$, no wobble.
- Points on the vertical axis ($\sigma = 0$) are plain Fourier waves. **The
  Fourier transform is the Laplace transform evaluated along this line**
  (section 8).
- Points come in mirror pairs $\sigma \pm i\omega$ for real signals,
  because $\cos\omega t$ is made of one forward and one backward spin.

## 3. A small table, and how entries are derived

$$F(s) = \int_0^\infty f(t)\,e^{-st}\,dt$$

**Example: the step $f(t) = 1$.** With real $s > 0$, $e^{-st}$ is a decay
with rate $s$. The total area under a decay with rate $s$ is $1/s$: a
decay that halves faster has proportionally less area. So
$\mathcal{L}\{1\} = 1/s$.

**Example: $f(t) = e^{at}$.** Then $e^{at}e^{-st} = e^{-(s-a)t}$: the same
decay as before, with rate $s - a$. So $\mathcal{L}\{e^{at}\} = \frac{1}{s-a}$.
This is the most important row: **an exponential becomes a single pole at
$s = a$**.

The library knows a table of these and composes them. Each one is checked
here against brute-force integration:

```text
1          F(s) = (1)/(s)                F(2) = 0.5000   numeric = 0.5000
t          F(s) = (1)/(s^2)              F(2) = 0.2500   numeric = 0.2500
exp(-t)    F(s) = (1)/(s + 1)            F(2) = 0.3333   numeric = 0.3333
sin(3*t)   F(s) = (3)/(s^2 + 9)          F(2) = 0.2308   numeric = 0.2308
t*exp(-t)  F(s) = (1)/(s^2 + 2s + 1)     F(2) = 0.1111   numeric = 0.1111
```

```dart
Expr.parse('sin(3*t)').laplace();                   // (3)/(s^2 + 9)
laplaceTransformNumeric((t) => math.sin(3 * t), 2); // 0.2308, by integration
```

Notice that every answer is a **ratio of polynomials in $s$**. That's
why the library stores transforms as `RationalFunction`: numerator and
denominator coefficient lists, exactly like `Polynomial`. The full table
is in [laplace.md](laplace.md#the-table).

## 4. Region of convergence: $\sigma$ must win

$e^{2t}e^{-\sigma t} = e^{(2-\sigma)t}$ only dies out when $\sigma > 2$:

```text
σ = 3.0: ∫ to t = 5, 10, 20 -> 0.99326, 0.99995, 1.0000   (1/(s−2) = 1.0000)
σ = 1.0: ∫ to t = 5, 10, 20 -> 147.41, 22025, 4.8517e+8   diverges
```

So the formula $\frac{1}{s-2}$ is only *backed by an integral* to the right
of $\sigma = 2$, its **region of convergence**. In practice you rarely
worry about it: you do algebra on the formulas and the theory guarantees
the result is right. It does explain *why* the Fourier transform of $e^{2t}$
fails: the Fourier line $\sigma = 0$ lies outside the region.

## 5. Why $s$: derivatives become multiplication

This is the reason Laplace transforms exist.

$e^{st}$ is the one function whose slope is a fixed multiple of itself:
$\frac{d}{dt}e^{st} = s\,e^{st}$. (In linear-algebra terms, it's an
*eigenfunction* of differentiation.) $F(s)$ describes $f$ as a mix of these
spirals, so differentiating $f$ multiplies the amount of each spiral by
$s$. There is one correction, because the integral starts at $t = 0$:

$$\mathcal{L}\{f'\} = s\,F(s) - f(0)$$

```text
t=1.0  slope of e^(1.5t) = 6.7225   1.5·e^(1.5t) = 6.7225
f = cos(2t) + 3:  L{f′}(1.5) = -0.6400   s·F(s) − f(0) = -0.6400
```

**Where $-f(0)$ comes from:** the transform only sees $t \ge 0$, so it can't
know how $f$ got to its starting value. The derivative rule has to be told
the starting value explicitly. That's how **initial conditions** enter
the algebra automatically, instead of being bolted on at the end as with
other solution methods.

<details>
<summary>The two-line derivation (optional)</summary>

Integration by parts (the product rule run backwards):

$$\int_0^\infty f'(t)e^{-st}dt = \Big[f(t)e^{-st}\Big]_0^\infty - \int_0^\infty f(t)\cdot(-s)e^{-st}dt = (0 - f(0)) + s\,F(s)$$

The bracket term is 0 at $\infty$ (the decay wins inside the ROC) and
$f(0)$ at $0$. Applying it twice gives
$\mathcal{L}\{f''\} = s^2F(s) - s\,f(0) - f'(0)$.

</details>

| Calculus on $f(t)$ | Algebra on $F(s)$ |
|---|---|
| $f'$ | $sF - f(0)$ |
| $f''$ | $s^2F - sf(0) - f'(0)$ |
| $\int_0^t f$ (running total) | $F/s$ |
| $e^{at}f(t)$ | $F(s-a)$ (shift) |
| delay by $\tau$ | $e^{-s\tau}F(s)$ |
| convolution $f * g$ | $F\cdot G$ |

## 6. Solving a differential equation with algebra

A spring animation (Flutter `SpringSimulation`, CSS spring easing) obeys

$$y'' + 4y' + 13y = 0,\qquad y(0) = 1,\ y'(0) = 0$$

"acceleration = −damping × velocity − stiffness × position". Three steps:

**1. Transform every term**, using the table above:

$$\big(s^2Y - s\cdot1 - 0\big) + 4\big(sY - 1\big) + 13Y = 0$$

**2. Solve for $Y$.** This is ordinary algebra, the step that would be
calculus without Laplace:

$$(s^2 + 4s + 13)\,Y = s + 4 \quad\Longrightarrow\quad Y(s) = \frac{s + 4}{s^2 + 4s + 13}$$

**3. Transform back.** Split $Y$ into table entries (partial fractions,
explained in [laplace.md](laplace.md#inverse-transform-partial-fractions-inverselaplace))
and read off $y(t)$:

```dart
solveLinearOde([1, 4, 13], [1, 0]); // exp(-2*t)*(cos(3*t) + 0.667*sin(3*t))
```

Compared with simulating the equation in tiny time steps, as a physics
engine would:

```text
t=0.5  formula 0.27066   simulation (dt=1e-5) 0.27065
t=1.0  formula -0.12125   simulation (dt=1e-5) -0.12125
t=2.0  formula 0.01417   simulation (dt=1e-5) 0.01417
```

The simulation needed 200,000 steps and still carries step-size error.
The Laplace answer is exact, valid for every $t$ at once, and costs one
`evaluate` call per frame. The catch: it only works for **linear**
equations with **constant** coefficients.

The polynomial $s^2 + 4s + 13$ is the **characteristic polynomial**: the
equation's coefficients `[1, 4, 13]` written as powers of $s$. It's the
same list you passed to `solveLinearOde`.

## 7. Poles: the denominator tells the whole story

Since $\frac{1}{s-p}$ is the transform of $e^{pt}$, every root $p$ of the
denominator, a **pole**, contributes a spiral $e^{pt}$ to the answer.
Write $p = \sigma + i\omega$:

- $\sigma$ (real part) = how fast that part grows ($> 0$) or decays ($< 0$).
- $\omega$ (imaginary part) = how fast it wobbles.

```text
spring  s²+4s+13    poles: -2.000 + 3.000i, -2.000 - 3.000i   stable: true
overdamped s²+3s+2  poles: -1.000 + 0.000i, -2.000 + 0.000i   stable: true
unstable s²−s+4     poles: 0.500 + 1.936i, 0.500 - 1.936i     stable: false
```

Read with no solving at all:

- **Spring:** decays like $e^{-2t}$ (settled within about $4/2 = 2$ s) while
  wobbling at 3 rad/s. That matches the solution in section 6.
- **Overdamped:** two real decays, so it creeps back with no overshoot.
- **Unstable:** positive $\sigma$, so the wobble *grows*. That's a
  feedback loop that rings louder and louder: an autoscaler flapping
  between 2 and 200 replicas, or a retry storm.

```dart
final system = RationalFunction.fromCoefficients([1], [1, 4, 13]);
system.poles();   // −2 ± 3i
system.isStable;  // true: every pole has σ < 0 (left half of the s-plane)
```

So **stability = all poles in the left half of the $s$-plane**. Tuning a
damping ratio, a PID gain or a smoothing factor is moving poles around that
map.

## 8. Back to Fourier: set $s = i\omega$

On the vertical axis, $\sigma = 0$, the Laplace probe is exactly the Fourier
probe. So for a stable system with transfer function $H(s)$:

$$H(i\omega) = \text{the Fourier frequency response},\qquad \lvert H(i\omega)\rvert = \text{gain at frequency }\omega$$

**Transfer function** means: transform the equation with zero initial
conditions, and $H(s) = Y(s)/X(s)$ is what the system multiplies any input
by. For a low-pass filter $y' = -y + x$ (an RC circuit, or the continuous
version of an exponential moving average): $sY = -Y + X$, so
$H(s) = \frac{1}{s+1}$. Drive it with a sine at frequency $\omega$ and
measure what comes out:

```text
ω= 0.1  simulated amplitude 0.9950   |H(iω)| = 1/√(1+ω²) = 0.9950
ω= 1.0  simulated amplitude 0.7071   |H(iω)| = 1/√(1+ω²) = 0.7071
ω=10.0  simulated amplitude 0.0995   |H(iω)| = 1/√(1+ω²) = 0.0995
```

Slow inputs pass through and fast ones are suppressed, which is exactly the
$\frac{1}{a + i\omega}$ shape from section 7 of
[fourier-transform.md](fourier-transform.md)
with $a = 1$. So the two transforms answer complementary questions:

- **Laplace** (whole $s$-plane): *will it settle, how fast, with how much
  overshoot?* (poles)
- **Fourier** (the $i\omega$ line): *which frequencies does it pass or
  block?* (frequency response)

## 9. Where does it end up? The final value theorem

Apply the derivative rule at $s = 0$, where the probe $e^{-0\cdot t} = 1$
doesn't weight anything:

$$\int_0^\infty f'(t)\,dt = f(\infty) - f(0) \quad\text{and}\quad \mathcal{L}\{f'\}(0) = \lim_{s\to0}\big(sF(s) - f(0)\big)$$

Setting these equal gives the **final value theorem**:

$$\lim_{t\to\infty} f(t) = \lim_{s\to0} s\,F(s)$$

It tells you where a system settles from one evaluation, without solving
anything. It's only valid if $f$ actually settles (all poles of $sF$ in the
left half-plane). The library checks that and throws otherwise:

```text
F(s) = (2)/(s^2 + 2s)   f(t) = 1 - exp(-2*t)
finalValue() = 1.0000   f(50) = 1.0000
```

Typical question: *"With this controller, does the replica count reach its
target, or settle 5% short?"*

## 10. Discrete time: the z-transform

Software runs in ticks, not continuous time. Sampling every $\Delta t$ seconds
turns the spiral $e^{st}$ into powers of $z = e^{s\Delta t}$, and the
Laplace transform becomes the **z-transform** $\sum_n x_n z^{-n}$.
Derivatives become one-step delays, and the left half of the $s$-plane
($\sigma < 0$) maps to the inside of the unit circle ($\lvert z\rvert < 1$).
So "stable" becomes "all poles have $\lvert z\rvert < 1$". See
[engineering-math-for-cs.md](engineering-math-for-cs.md#15-laplace-and-z-transforms).

## 11. Switching on later: the Heaviside step and delays

So far every input started at $t = 0$. Real inputs often start later: a
deploy at 14:00, a cron job, a feature flag flipped mid-test. The tool for
"nothing, then something" is the **unit step**

$$H(t - a) = \begin{cases}0 & t < a\\1 & t \ge a\end{cases}$$

It's named after Oliver Heaviside, a self-taught telegraph engineer who
used it to analyse signals on long cables. Read $H(t - a)$ as **"a switch
flipped at $t = a$"**. In code it's `t >= a ? 1 : 0`. (Some books write
$u(t - a)$; the value exactly at $t = a$ is a convention and never changes
an integral.)

```text
H(t − 5) at t = 4.9: 0.0
H(t − 5) at t = 5.0: 1.0
H(t − 5) at t = 6.0: 1.0
```

Multiply a signal by the switch and slide it along, and you get a delayed
copy: $f(t - a)\,H(t - a)$ is zero until $t = a$, then plays $f$ from its
start. Its transform is the original one times a simple factor:

$$\mathcal{L}\{f(t - a)\,H(t - a)\} = e^{-as}\,F(s)$$

**Why:** in $\int_a^\infty f(t - a)\,e^{-st}\,dt$, rename the clock so
$u = t - a$ starts at 0. Then $e^{-st} = e^{-as}\cdot e^{-su}$, and the
$e^{-as}$ doesn't depend on $u$, so it comes outside the integral. What is
left is exactly $F(s)$. This is the **shift theorem** (the "delay by $\tau$"
row of the table in section 5). A delay is a multiplication, just as a
derivative is.

### Example: a scale-up scheduled for $t = 5$

A deploy pipeline schedules 4 extra replicas for minute 5. New pods need
time to warm up, so ready capacity $y$ chases the target $x$ at a rate
proportional to the gap: $y' = (x - y)/2$. That's a low-pass filter with
$H(s) = \frac{0.5}{s + 0.5}$, as in section 8. The target is the switch
$x(t) = 4\,H(t - 5)$, with transform $e^{-5s}\cdot\frac{4}{s}$. So

$$Y(s) = e^{-5s}\,\underbrace{\frac{0.5}{s + 0.5}\cdot\frac{4}{s}}_{F(s)}$$

Invert $F$ as usual (partial fractions), then slide the answer 5 minutes
to the right:

```text
F(s) = (2)/(s^2 + 0.5s)   f(t) = 4 - 4*exp(-0.5*t)
Y(s) = e^(-5s)·(2)/(s^2 + 0.5s)
for t ≥ 5: y(t) = 4 - 4*exp(-0.5*(t - 5))
s = 0.5  e^(−5s)·F(s) = 0.328340   numeric ∫ y(t)e^(−st) dt = 0.328340
s = 1.0  e^(−5s)·F(s) = 0.008984   numeric ∫ y(t)e^(−st) dt = 0.008984
```

Checked against a step-by-step simulation:

```text
t= 3  formula 0.0000   simulation 0.0000
t= 5  formula 0.0000   simulation 0.0000
t= 6  formula 1.5739   simulation 1.5739
t= 8  formula 3.1075   simulation 3.1075
t=12  formula 3.8792   simulation 3.8792
```

Nothing happens before minute 5; after that, it's the usual curve that
creeps towards 4, about 63% of the way there two minutes after the switch.

$e^{-as}$ is not a ratio of polynomials, so it can't live inside a
`RationalFunction`. The library keeps the delay alongside it instead:

```dart
import 'package:dart_eng_math/heaviside.dart';

final y = laplaceOfDelayed(RationalFunction.fromCoefficients([2], [1, 0.5, 0]), 5);
y(0.5);                 // e^(−5s)·F(s) at s = 0.5
y.shiftedExpression();  // 4 - 4*exp(-0.5*(t - 5)), valid for t ≥ 5
y.inverse()(8);         // 3.1075: zero before t = 5, the shifted curve after
heaviside(t - 5);       // the switch itself
```

A **pulse** (on at $a$, off at $b$) is two switches: $H(t - a) - H(t - b)$,
with transform $\frac{e^{-as} - e^{-bs}}{s}$. Add delayed pieces together to
describe any schedule of step changes.

## Why developers care

| Where | What the Laplace transform does there |
|---|---|
| Spring animations | `y'' + c·y' + k·y = 0` solved once as a formula; evaluate it per frame instead of stepping a simulation (section 6) |
| Autoscalers, PID loops, rate limiters | stability read from the poles: every pole left of the vertical axis means the loop settles (section 7) |
| Filters and smoothing | $\lvert H(i\omega)\rvert$ says which frequencies a moving average or low-pass filter keeps (section 8) |
| Scheduled changes | a deploy, cron job or flag flip at $t = a$ is a factor $e^{-as}$ (section 11) |
| Steady-state checks | the final value theorem gives where a loop ends up, and how far short of target, from one evaluation (section 9) |
| Code running in ticks | the z-transform: same ideas, with the unit circle as the stability boundary (section 10) |

## Exercises

Every numeric answer is printed in section 12 of the script.

1. A job queue drains so its backlog is $f(t) = 50e^{-0.2t}$ items after
   $t$ minutes. What is $F(s)$, and what is $F(1)$?

   <details><summary>Answer</summary>

   An exponential $e^{at}$ becomes $\frac{1}{s-a}$; here $a = -0.2$ and the
   factor 50 rides along. So $F(s) = \frac{50}{s + 0.2}$ and
   $F(1) = 50/1.2$. Brute-force integration agrees:

   ```text
   Ex 1: F(s) = (50)/(s + 0.2)   F(1) = 41.6667   numeric = 41.6667
   ```

   </details>

2. Two tunings of an autoscaler's feedback loop give transfer functions
   $\frac{1}{s^2 + 2s + 5}$ ("tuned") and $\frac{1}{s^2 - 0.4s + 5}$
   ("aggressive"). Without solving anything, which one settles, and how does
   the other misbehave?

   <details><summary>Answer</summary>

   Find the roots of each denominator (the poles):

   ```text
   Ex 2: tuned      poles: -1.000 + 2.000i, -1.000 - 2.000i   stable: true
   Ex 2: aggressive poles: 0.200 + 2.227i, 0.200 - 2.227i   stable: false
   ```

   The tuned loop decays like $e^{-t}$ while wobbling at 2 rad/s, so it
   settles within roughly 4 time units. The aggressive one has $\sigma = +0.2$:
   its wobble grows, so replica counts swing further each cycle.

   </details>

3. A UI panel slides into place following
   $y'' + 6y' + 9y = 0$ with $y(0) = 1$ (one panel-width away) and
   $y'(0) = 0$. Find $y(t)$ and how far away it still is at $t = 1$ and
   $t = 2$.

   <details><summary>Answer</summary>

   Transforming gives $(s^2 + 6s + 9)Y = s + 6$, so
   $Y = \frac{s + 6}{(s + 3)^2}$: one repeated pole at $-3$. A repeated pole
   gives an extra factor of $t$, and no wobble, so the panel glides in with
   no overshoot (critical damping):

   ```text
   Ex 3: y(t) = exp(-3*t) + 3*t*exp(-3*t)   y(1) = 0.1991   y(2) = 0.0174
   ```

   </details>

4. A controller drives the replica count with transfer function
   $\frac{4}{s + 5}$, and the target jumps to 100 at $t = 0$. Where does the
   count settle? Then: why can't you use the final value theorem on
   $F(s) = \frac{1}{s^2 - s}$?

   <details><summary>Answer</summary>

   The input is $100/s$, so $F(s) = \frac{400}{s(s + 5)}$ and
   $sF(s) = \frac{400}{s + 5} \to 80$ as $s \to 0$. It settles 20 replicas
   short of target: the loop needs integral action (the "I" in PID) to close
   that gap. For the second one, $s^2 - s = s(s - 1)$ has a pole at $+1$, so
   $f(t)$ grows like $e^t$ and never settles; the library refuses:

   ```text
   Ex 4: F(s) = (400)/(s^2 + 5s)   finalValue() = 80.0000
         F(s) = (1)/(s^2 - s)   finalValue() throws: No final value: f(t) does not settle (pole at 1.0)
   ```

   </details>

5. A metrics smoother has $H(s) = \frac{2}{s + 2}$. How much of a
   fluctuation at 2 rad/s survives? And at 20 rad/s?

   <details><summary>Answer</summary>

   Put $s = i\omega$: $\lvert H(i\omega)\rvert = \frac{2}{\sqrt{4 + \omega^2}}$.
   At $\omega = 2$ that is $2/\sqrt 8 = 1/\sqrt 2$; at $\omega = 20$ it is
   about a tenth. Slow trends pass; fast jitter is cut tenfold:

   ```text
   Ex 5: H(s) = 2/(s + 2)  ω = 2  |H(iω)| = 0.7071
   Ex 5: H(s) = 2/(s + 2)  ω = 20  |H(iω)| = 0.0995
   ```

   </details>

6. A feature flag sends 10% of traffic to a new service at $t = 3$ minutes.
   Its connection pool fills with lag $\frac{1}{s + 1}$. Write $Y(s)$ and
   find the traffic actually served at $t = 2$, $4$ and $6$.

   <details><summary>Answer</summary>

   Undelayed, $F(s) = \frac{1}{s + 1}\cdot\frac{10}{s}$, whose inverse is
   $10 - 10e^{-t}$. The switch at $t = 3$ multiplies by $e^{-3s}$ and slides
   the curve right by 3:

   ```text
   Ex 6: Y(s) = e^(-3s)·(10)/(s^2 + s)   for t ≥ 3: 10 - 10*exp(3 - t)
         y(2) = 0.0000   y(4) = 6.3212   y(6) = 9.5021
   ```

   Nothing before the flip; 63% of the way one minute after; 95% after three.

   </details>

7. A control loop runs every $\Delta t = 0.1$ s. A continuous design has a
   pole at $s = -2$; a buggy one has a pole at $s = 0.5$. Map each to the
   z-plane with $z = e^{s\Delta t}$. Which is stable in discrete time?

   <details><summary>Answer</summary>

   Discrete stability means $\lvert z\rvert < 1$:

   ```text
   Ex 7: s-pole -2.0, Δt = 0.1 -> z = e^(sΔt) = 0.8187
   Ex 7: s-pole 0.5, Δt = 0.1 -> z = e^(sΔt) = 1.0513
   ```

   $0.8187 < 1$: each tick multiplies the error by 0.82, so it shrinks.
   $1.0513 > 1$: each tick grows it by about 5%. A left-half-plane pole
   always lands inside the unit circle, because $e^{\sigma\Delta t} < 1$ when
   $\sigma < 0$.

   </details>

## Recap

1. Laplace = Fourier with an extra decay $e^{-\sigma t}$, starting at $t = 0$.
   The decay makes steps and growing signals transformable.
2. $s = \sigma + i\omega$ packs decay rate and spin rate together; the
   probe $e^{st}$ is a spiral, and each point of the $s$-plane is one
   behaviour.
3. $\frac{d}{dt}e^{st} = se^{st}$, so derivatives become $\times s$ (minus
   the initial value). Differential equations become polynomial equations.
4. Answers are ratios of polynomials. The **poles** (denominator roots) are
   the exponentials in the answer: $\sigma$ = decay/growth, $\omega$ = wobble.
   Left half-plane = stable.
5. On the line $s = i\omega$ you're back to Fourier: the frequency response.
6. $\lim_{s\to0} sF(s)$ is where the system settles.
7. A switch flipped at $t = a$ is the Heaviside step $H(t - a)$. Delaying a
   signal by $a$ multiplies its transform by $e^{-as}$.
