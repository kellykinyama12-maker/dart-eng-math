# Differential equations from scratch

Runnable companion: [bin/differential_equations_intuition.dart](../bin/differential_equations_intuition.dart)
(every number on this page is printed by it) ·
Before this: [derivatives.md](derivatives.md),
[integration.md](integration.md),
[fundamental-theorem.md](fundamental-theorem.md) ·
Related: [laplace-transform.md](laplace-transform.md) (solving them with
algebra), [numerical-calculus.md](numerical-calculus.md) (`eulerStep`,
`rk4Step`, `solveOde`), [laplace.md](laplace.md) (`solveLinearOde`)

No maths beyond "a derivative is a slope" is assumed. By the end, this line
should read like code:

$$\frac{dT}{dt} = -0.1\,(T - 20),\qquad T(0) = 35 \quad\Longrightarrow\quad T(t) = 20 + 15e^{-0.1t}$$

```sh
dart run bin/differential_equations_intuition.dart
```

## The one-line version

A differential equation is the **update rule of a game loop, written
without the loop**: *"given the state right now, this is how fast it is
changing."* Solving one means finding the whole history that obeys the
rule from a known starting value. When algebra can do that, you get a
formula. When it can't, you run the loop with small steps.

| Game loop | Differential equation | Symbol |
|---|---|---|
| `state` | the unknown function | $y$, $y(t)$ |
| `velocity(state)` | the rule for the rate of change | $\frac{dy}{dt} = f(t, y)$ |
| `state += velocity * dt` | Euler's method | $y_{n+1} = y_n + h\,f(t_n, y_n)$ |
| the value you spawn with | initial condition | $y(0) = y_0$ |
| the whole recorded run | the solution | $y(t)$ for every $t$ |

## Symbol cheat sheet

| Symbol | Plain meaning | In code |
|---|---|---|
| $t$ (or $x$) | the independent variable: usually time, the loop counter | `t` |
| $y$, $y(t)$ | the unknown: the state you are tracking (temperature, queue length) | `y` |
| $\frac{dy}{dt}$ | "dee y by dee t": how fast $y$ changes per unit of $t$; Leibniz's notation, a ratio of tiny changes | `(y(t + h) - y(t)) / h`, small `h` |
| $y'$ | "y prime": the same rate, Lagrange's shorter notation | `dy` |
| $y''$ | "y double prime": the rate of the rate (acceleration) | `ddy` |
| $\dot y$ | "y dot": Newton's notation for $\frac{dy}{dt}$, common in physics | `dy` |
| order | the highest derivative in the equation ($y''$ → order 2) | how many state variables the loop needs |
| $y(0) = y_0$ | initial condition: the value at the start | the spawn value |
| $f(t, y)$ | the right-hand side: the rule | `OdeFunction`, `(t, y) => …` |
| $h$ | step size of a numerical method | `dt` |
| $C$, $A$, $B$ | unknown constants that integration leaves behind; initial conditions fix them | |
| $\ln$ | natural logarithm, the inverse of $e^x$ | `math.log` |
| $e^{rt}$ | exponential growth ($r > 0$) or decay ($r < 0$) | `math.exp(r * t)` |
| $y_p$ | a **particular** solution: one answer that handles the input | |
| $\tau$ | "tau": time constant, how long a filter takes to catch up | `tau` |

Why the letter $d$? It is a small Latin "difference", the infinitely
small cousin of $\Delta$ (Greek capital delta, "change in"). Why "prime"?
Lagrange marked derived functions with a tick, and the name stuck.

## 1. A rule for change: the game-loop view

A server room is at 35 °C. The air conditioning holds the air around it at
20 °C. Each minute, the room loses about 10% of whatever heat it has above
20 °C. In maths:

$$\frac{dT}{dt} = -0.1\,(T - 20),\qquad T(0) = 35$$

Read it aloud: *"the rate of change of temperature is minus a tenth of the
excess heat."* It doesn't say what $T$ is at minute 7. It says how to get
from **now** to **a moment later**. That's exactly a game-loop update:

```dart
double coolingRate(double t, double temp) => -0.1 * (temp - 20);
var temp = 35.0;
for (var minute = 0; minute < 10; minute++) {
  temp += coolingRate(minute.toDouble(), temp) * 1.0; // next = now + rate·dt
}
```

```text
minute  0  T = 35.0000  rate = -1.5000 °C/min
minute  1  T = 33.5000  rate = -1.3500 °C/min
minute  2  T = 32.1500  rate = -1.2150 °C/min
minute  3  T = 30.9350  rate = -1.0935 °C/min
minute 10  T = 25.2302  rate = -0.5230 °C/min
```

The hotter the room, the faster it cools, so the curve flattens as it
nears 20 °C. Many systems in software follow the same rule: a cache warming
up, a smoothed metric catching up, a backlog draining in proportion to its
size.

## 2. Notation: dy/dx, y′, y″, order and initial conditions

- $\frac{dy}{dt}$, $y'$ and $\dot y$ all mean *the rate of change of $y$*.
  Three people invented three notations; use whichever is clearer.
- $y''$ is the rate of change of the rate: acceleration if $y$ is a
  position.
- The **order** of an equation is its highest derivative. $T' = -0.1(T-20)$
  is first order. A spring, $y'' + 2y' + 10y = 0$, is second order.
- An **ordinary** differential equation (ODE) has one independent variable
  (here, time). Equations with several, like heat spreading through a
  metal plate in $x$ and $y$, are *partial* differential equations; they
  are not on this page.
- An **initial condition** is the starting value. A first-order equation
  needs one (where you start). A second-order one needs two (where you
  start **and** how fast you are already moving), just as a physics engine
  needs a position and a velocity for each object.

**Checking an answer is just plugging it in.** Someone claims
$T(t) = 20 + 15e^{-0.1t}$. Measure its slope with a tiny difference and
compare with what the rule demands:

```text
t =  0  T = 35.0000  measured slope = -1.5000  rule −0.1(T − 20) = -1.5000
t =  5  T = 29.0980  measured slope = -0.9098  rule −0.1(T − 20) = -0.9098
t = 20  T = 22.0300  measured slope = -0.2030  rule −0.1(T − 20) = -0.2030
```

The slopes match everywhere and $T(0) = 35$, so the claim is right.
Verifying is easy; *finding* the formula is the work of the next sections.

## 3. Slope fields: arrows telling you which way to go

A first-order rule $y' = f(t, y)$ gives a slope at **every** point of the
$(t, y)$ plane, without solving anything. Draw a short arrow there and you
get a **slope field**: a map of "which way to go from here". Any solution
is a curve that follows the arrows, like a leaf floating on a stream.

Here is $y' = t - y$: a smoothed value $y$ chasing an input that ramps up
as $t$. (`-` flat, `/` rising, `\` falling, `|` steep.)

```text
y =  3.0 | | \ \ \ \ \ - / /
y =  2.5 | \ \ \ \ \ - / / /
y =  2.0 | \ \ \ \ - / / / /
y =  1.5 | \ \ \ - / / / / /
y =  1.0 | \ \ - / / / / / |
y =  0.5 | \ - / / / / / | |
y =  0.0 | - / / / / / | | |
y = -0.5 | / / / / / | | | |
y = -1.0 | / / / / | | | | |
         +------------------
       t = 0   1   2   3   4
```

Above the diagonal $y = t$ the output is ahead of the input and falls; below
it the output is behind and rises. Whatever height you start at, the arrows
herd you towards a line just under the diagonal. You can read the long-run
behaviour before doing any algebra.

## 4. Families of solutions: the initial condition picks one

Integration always leaves an unknown constant (the "$+C$" from
[fundamental-theorem.md](fundamental-theorem.md)). So an ODE has a whole
**family** of solutions, one curve per value of $C$. For the server room,
every

$$T(t) = 20 + C\,e^{-0.1t}$$

obeys the rule, whatever $C$ is:

```text
     C |  t=0      t=5      t=10     t=30
   -10 |  10.0000  13.9347  16.3212  19.5021
     0 |  20.0000  20.0000  20.0000  20.0000
    15 |  35.0000  29.0980  25.5182  20.7468
    30 |  50.0000  38.1959  31.0364  21.4936
initial condition T(0) = 35 → 20 + C = 35 → C = 15
```

$C$ is "how far from 20 °C you started". A room that starts cold ($C < 0$)
warms up; one that starts at 20 stays there. The rule alone can't tell
these apart. The **initial condition** picks the single curve that passes
through your starting point. In the slope field, that's choosing where to
drop the leaf.

## 5. Separable equations: separate and integrate

An equation is **separable** if the rule is "(something with $t$) times
(something with $y$)". Then you can move all the $y$ parts to one side and
all the $t$ parts to the other, and integrate each side on its own.

**Server room**, step by step:

1. Start: $\frac{dT}{dt} = -0.1\,(T - 20)$.
2. Treat $dT$ and $dt$ as tiny numbers and divide so that each variable
   sits alone: $\frac{dT}{T - 20} = -0.1\,dt$.
3. Integrate both sides. The left uses $\int \frac{1}{u}\,du = \ln|u|$:
   $\ln|T - 20| = -0.1t + c$. Only one constant is needed; two would merge.
4. Undo the $\ln$ with $e^{(\cdot)}$: $T - 20 = e^{c}\,e^{-0.1t}$. Call
   $e^{c}$ (with its sign) $C$: $T = 20 + Ce^{-0.1t}$.
5. Apply the initial condition $T(0) = 35$: $C = 15$.

Now questions become one-liners. When does the room reach 25 °C? Solve
$15e^{-0.1t} = 5$:

```text
cooling formula T(10) = 25.5182   1-minute loop from section 1 gave 25.2302
time to reach 25 °C: 15e^(−0.1t) = 5 → t = 10·ln 3 = 10.9861 min
```

The 1-minute loop was a little off. Section 8 measures that error.

**Draining a reservoir.** A water-cooling reservoir drains through a hole
at the bottom. Water leaves faster when the tank is full (more pressure):
$\frac{dV}{dt} = -2\sqrt V$, with $V(0) = 400$ litres.

1. Separate: $V^{-1/2}\,dV = -2\,dt$.
2. Integrate (power rule, $\int u^{-1/2}du = 2u^{1/2}$): $2\sqrt V = -2t + c$.
3. Initial condition: $2\sqrt{400} = c = 40$, so $\sqrt V = 20 - t$ and
   $V = (20 - t)^2$.

```text
t =  5  RK4 V = 225.0000   formula (20 − t)² = 225.0000
t = 10  RK4 V = 100.0000   formula (20 − t)² = 100.0000
t = 15  RK4 V = 25.0000   formula (20 − t)² = 25.0000
empty when √V = 0 → t = 20 (a finite time, unlike cooling)
```

Cooling never quite reaches 20 °C; this tank is truly empty at $t = 20$.
The shape of the rule decides which kind of ending you get.

## 6. Linear first-order equations and the integrating factor

Many systems have the shape

$$\frac{dy}{dt} + P(t)\,y = Q(t)$$

"output's rate, plus some multiple of the output, equals an input." It's
called **linear** because $y$ and $y'$ appear only to the first power and
are never multiplied together. It's usually *not* separable when the input
$Q$ depends on $t$.

**Example: an exponentially weighted moving average.** An EWMA (or an RC
low-pass filter in electronics) with time constant $\tau = 2$ s smooths a
request rate $x(t) = 10 + 2t$ that ramps up. The filter moves towards the
input at a speed proportional to the gap:

$$\frac{dy}{dt} = \frac{x - y}{\tau}\quad\Longrightarrow\quad \frac{dy}{dt} + 0.5\,y = 0.5\,(10 + 2t),\qquad y(0) = 10$$

**The trick.** Recall the product rule: $(y\,g)' = y'g + y\,g'$. If we
multiply the left side by a well-chosen $g$, it becomes $y'g + 0.5\,y\,g$.
That equals $(y\,g)'$ precisely when $g' = 0.5\,g$, that is when
$g = e^{0.5t}$. This $g$ is the **integrating factor**: it turns the left
side into the derivative of one product, which we can integrate in one go.
In general, $g = e^{\int P\,dt}$.

1. Multiply through by $e^{0.5t}$: $\big(y\,e^{0.5t}\big)' = (5 + t)\,e^{0.5t}$.
2. Integrate both sides (the right side by parts):
   $y\,e^{0.5t} = (6 + 2t)\,e^{0.5t} + C$.
3. Divide by $e^{0.5t}$: $y = 2t + 6 + Ce^{-0.5t}$.
4. Initial condition $y(0) = 10$: $6 + C = 10$, so $C = 4$.

$$y(t) = 2t + 6 + 4e^{-0.5t}$$

```text
t =  0  input 10.00  RK4 10.0000  formula 10.0000  lag 0.0000
t =  2  input 14.00  RK4 11.4715  formula 11.4715  lag 2.5285
t =  5  input 20.00  RK4 16.3283  formula 16.3283  lag 3.6717
t = 10  input 30.00  RK4 26.0270  formula 26.0270  lag 3.9730
```

The formula explains something every dashboard user has seen: a smoothed
metric **lags a steady ramp by slope × τ** (here $2 \times 2 = 4$). The
$4e^{-0.5t}$ part is the start-up transient, and it fades away.

## 7. Homogeneous first-order equations: substitute y = vx

Some rules depend only on the **ratio** $y/x$, for example

$$\frac{dy}{dx} = \frac{x + y}{x} = 1 + \frac{y}{x}$$

These are called *homogeneous* (the scale doesn't matter, only the ratio).
The trick is to give the ratio its own name, $v = y/x$, so $y = vx$. By the
product rule $y' = v + x\,v'$, and the equation becomes separable:

1. $v + x\,v' = 1 + v$, so $x\,v' = 1$ and $v' = \frac{1}{x}$.
2. Integrate: $v = \ln x + C$, so $y = x\ln x + Cx$.
3. With $y(1) = 2$: $C = 2$.

```text
x = 2.0  RK4 y = 5.3863   formula x·ln x + 2x = 5.3863
x = 3.0  RK4 y = 9.2958   formula x·ln x + 2x = 9.2958
```

You'll meet this type less often in software; the useful lesson is that a
clever change of variable can turn a hard equation into a familiar one.

## 8. Numerical solutions: Euler's loop and RK4

Most real equations (a queue with a time-varying arrival rate, anything
with a `min` or `if` inside) have no tidy formula. So you run the loop.
**Euler's method** is section 1's loop:

$$y_{n+1} = y_n + h\,f(t_n, y_n)$$

It assumes the slope stays fixed for the whole step. But the slope changes
during the step, so every step drifts a little. **RK4** (the classic
fourth-order Runge–Kutta method) samples the slope four times per step (at
the start, twice in the middle, at the end) and takes a weighted average.
Both are in the library:

```dart
double coolingRate(double t, double temp) => -0.1 * (temp - 20);
final euler = solveOde(coolingRate, 0, 35, h, steps, step: eulerStep);
final rk4 = solveOde(coolingRate, 0, 35, h, steps); // rk4Step is the default
```

Error at $t = 10$ for different step sizes:

```text
exact T(10) = 25.51819162
     h |   Euler error   RK4 error
   1.0 |     2.880e-1    4.999e-6
   0.5 |     1.409e-1    2.996e-7
  0.25 |     6.971e-2    1.834e-8
   0.1 |     2.771e-2   4.637e-10
```

Halve $h$ and Euler's error roughly halves: error $\propto h$ ("first
order"). Halve $h$ and RK4's error drops about 16 times: error $\propto h^4$.
RK4 costs four slope evaluations per step, yet with $h = 1$ it beats Euler
with $h = 0.1$ by a factor of over 5000. That's why RK4 is the default
workhorse. (Games often use a cheaper "semi-implicit Euler" instead, for
stability: `semiImplicitEuler` in
[numerical-calculus.md](numerical-calculus.md).)

## 9. Second-order equations: springs and wobbling autoscalers

A spring, a CSS spring animation, or an autoscaler that over-corrects all
follow

$$a\,y'' + b\,y' + c\,y = 0$$

$y$ is the displacement (extra replicas compared with the target, say),
$b\,y'$ is damping (how strongly it resists moving fast) and $c\,y$ is the
pull back to the target.

**The guess that always works.** Try $y = e^{rt}$. Each derivative just
multiplies it by $r$, so $y' = re^{rt}$ and $y'' = r^2e^{rt}$. Substituting:

$$(a r^2 + b r + c)\,e^{rt} = 0 \quad\Longrightarrow\quad a r^2 + b r + c = 0$$

$e^{rt}$ is never zero, so the bracket must be. That quadratic is the
**characteristic equation**, and its roots
$r = \frac{-b \pm \sqrt{b^2 - 4ac}}{2a}$ decide everything. The quantity
$b^2 - 4ac$ (the *discriminant*) picks one of three cases:

| $b^2 - 4ac$ | Roots | Solution | Behaviour |
|---|---|---|---|
| $> 0$ | real, $r_1 \ne r_2$ | $Ae^{r_1t} + Be^{r_2t}$ | sluggish, no overshoot (overdamped) |
| $= 0$ | one repeated root $r$ | $(A + Bt)\,e^{rt}$ | fastest without overshoot (critically damped) |
| $< 0$ | complex, $\alpha \pm i\beta$ | $e^{\alpha t}(A\cos\beta t + B\sin\beta t)$ | oscillates, decaying if $\alpha < 0$ (underdamped) |

In the repeated case, $e^{rt}$ gives only one solution, and a second-order
equation needs two (one per initial condition); $te^{rt}$ turns out to be
the second. In the complex case, [Euler's formula](euler-formula.md)
turns $e^{(\alpha + i\beta)t}$ into a decaying $e^{\alpha t}$ times a
rotation, which is the cos and sin.

Starting each case at $y(0) = 1$, $y'(0) = 0$ and fixing $A$, $B$ from those
two conditions gives the formulas below. `solveLinearOde` from
[laplace.md](laplace.md) solves the same equations by the Laplace transform
(see [laplace-transform.md § 6](laplace-transform.md#6-solving-a-differential-equation-with-algebra)),
so it's a free answer-checker:

```dart
final y = solveLinearOde([1, 2, 10], [1, 0]); // y″ + 2y′ + 10y = 0, y(0)=1, y′(0)=0
y.evaluate({'t': 1});
```

```text
real distinct: y″ + 5y′ + 6y = 0   b² − 4ac = 1   r = -2.0, -3.0
  solveLinearOde: y(t) = 3*exp(-2*t) - 2*exp(-3*t)
  y(1): formula 0.3064  library 0.3064
repeated: y″ + 4y′ + 4y = 0   b² − 4ac = 0   r = -2.0 (twice)
  solveLinearOde: y(t) = exp(-2*t) + 2*t*exp(-2*t)
  y(1): formula 0.4060  library 0.4060
complex: y″ + 2y′ + 10y = 0   b² − 4ac = -36   r = -1.0 ± 3.0i
  solveLinearOde: y(t) = exp(-t)*(cos(3*t) + 0.3333333333333333*sin(3*t))
  y(1): formula -0.3469  library -0.3469
```

The complex case is the autoscaler that overshoots: the real part $-1$ is
how fast the wobble dies ($e^{-t}$), the imaginary part $3$ is how fast it
wobbles (3 rad/s). The roots of the characteristic equation are exactly the
**poles** of [laplace-transform.md § 7](laplace-transform.md#7-poles-the-denominator-tells-the-whole-story).

## 10. Forcing: particular solutions for constant and sinusoidal inputs

Now push the system: $a\,y'' + b\,y' + c\,y = g(t)$, where $g$ is an input
(a constant load, a daily traffic wave). The answer splits in two:

$$y = \underbrace{y_h}_{\text{homogeneous part, from section 9}} + \underbrace{y_p}_{\text{any one particular solution}}$$

$y_h$ carries the constants $A$, $B$ that the initial conditions fix. If
the system is damped, $y_h$ dies away (the *transient*), and only $y_p$ (the
*steady state*) is left. To find $y_p$, guess something shaped like the
input:

- **Constant input** $g = 20$: try $y_p = K$. Then $y_p' = y_p'' = 0$, so
  $10K = 20$ and $K = 2$.
- **Sinusoidal input** $g = 10\sin t$: try $y_p = A\cos t + B\sin t$.
  Substitute into $y'' + 2y' + 10y$ and collect the cos and sin parts:
  $(9A + 2B)\cos t + (9B - 2A)\sin t = 10\sin t$. Match each part:
  $9A + 2B = 0$ and $9B - 2A = 10$, so $A = -\frac{4}{17}$,
  $B = \frac{18}{17}$.

Both for $y'' + 2y' + 10y = g$, starting from rest:

```text
constant push 20: y(t) = exp(-t)*(-2*cos(3*t) - 0.6666666666666666*sin(3*t)) + 2
  y(10) = 2.0000   particular y_p = 2
sinusoidal push 10·sin t:
  t =  1  full y = 0.6639  y_p = 0.7638
  t = 15  full y = 0.8673  y_p = 0.8673
  t = 20  full y = 0.8706  y_p = 0.8706
  steady amplitude √(A² + B²) = √340/17 = 1.0847
```

Early on, the transient is still visible (at $t = 1$ the full answer and
$y_p$ differ). Later they agree. A sinusoidal input produces a sinusoidal
output at the **same frequency**, with a new amplitude and a shift. That's
the frequency response from section 8 of
[laplace-transform.md](laplace-transform.md).

## 11. Simultaneous equations: a two-stage job pipeline

Real systems have several interacting states. Stage A of a pipeline holds
1000 jobs and hands them to stage B at rate $0.5A$ per second. B finishes
them at rate $0.2B$:

$$\frac{dA}{dt} = -0.5A,\qquad \frac{dB}{dt} = 0.5A - 0.2B,\qquad A(0) = 1000,\ B(0) = 0$$

B's rule depends on A: the equations are **coupled**. Numerically nothing
changes: the state becomes a list `[A, B]`, the rule returns a list of
rates, and RK4 combines lists exactly as it combined numbers:

```dart
List<double> pipeline(List<double> s) => [-0.5 * s[0], 0.5 * s[0] - 0.2 * s[1]];
final k1 = pipeline(state);
final k2 = pipeline(add(state, k1, h / 2)); // and so on, element by element
```

This system happens to have an exact answer to compare with,
$B = \frac{1000 \cdot 0.5}{0.3}\big(e^{-0.2t} - e^{-0.5t}\big)$:

```text
t =  2.5  A =  286.50  B =  533.38  exact B = 533.38
t =  5.0  A =   82.08  B =  476.32  exact B = 476.32
t =  7.5  A =   23.52  B =  332.69  exact B = 332.69
t = 10.0  A =    6.74  B =  214.33  exact B = 214.33
B peaks near t = 3.05 with 542.9 jobs; exact peak time ln(2.5)/0.3 = 3.0543
```

The peak in B tells you how big the second stage's buffer must be. The
same loop handles systems with no formula at all, such as predator–prey
models ($\text{prey}' = a\,\text{prey} - b\,\text{prey}\cdot\text{pred}$,
$\text{pred}' = c\,\text{prey}\cdot\text{pred} - d\,\text{pred}$), whose
populations cycle forever. Any $n$-th order equation can also be rewritten
as $n$ coupled first-order ones (position and velocity), which is how
simulators handle springs.

## Why developers care

| Situation | Equation shape | Section |
|---|---|---|
| Cache warm-up, cooling, retry back-off settling | $y' = k\,(\text{target} - y)$ | 1, 4, 5 |
| EWMA metrics, RC filters, load averages | $y' + y/\tau = x(t)/\tau$ | 6 |
| Physics engines, games, simulations | any $y' = f(t, y)$, run with Euler or RK4 | 8 |
| Spring animations, autoscalers, PID controllers | $ay'' + by' + cy = g(t)$ | 9, 10 |
| Choosing damping so a UI or controller doesn't overshoot | sign of $b^2 - 4ac$ | 9 |
| Multi-stage pipelines, epidemics in a cluster, compartments | coupled first-order systems | 11 |

## Exercises

1. What is the order of $y'' + 3y' = \sin t$, and how many initial
   conditions do you need to pin down one solution?

   <details><summary>Answer</summary>

   Order 2 (the highest derivative is $y''$), so two initial conditions:
   typically $y(0)$ and $y'(0)$.

   </details>

2. A cache's hit rate $h$ warms up by $h' = 0.2\,(1 - h)$ per second,
   starting from $h(0) = 0$. Solve by separating, then find when the hit
   rate reaches 0.9.

   <details><summary>Answer</summary>

   $\frac{dh}{1 - h} = 0.2\,dt$ gives $-\ln(1 - h) = 0.2t + c$; $h(0) = 0$
   gives $c = 0$, so $h = 1 - e^{-0.2t}$. Setting $e^{-0.2t} = 0.1$:
   $t = 5\ln 10$.

   ```text
   E2  cache warm-up h = 1 − e^(−0.2t) reaches 0.9 at t = 5·ln 10 = 11.5129 s
   ```

   </details>

3. Do two Euler steps by hand with $h = 1$ for $y' = -0.5y$, $y(0) = 8$.
   Compare with the exact $y(2) = 8e^{-1}$. Is Euler too high or too low
   here, and why?

   <details><summary>Answer</summary>

   $y_1 = 8 + 1 \cdot (-4) = 4$, $y_2 = 4 + 1 \cdot (-2) = 2$. Euler is too
   low: it uses the steep slope at the start of each step, but the real
   curve flattens during the step.

   ```text
   E3  Euler h = 1: y(1) = 4.0, y(2) = 2.0   exact y(2) = 8e^(−1) = 2.9430
   ```

   </details>

4. Solve $y' + 2y = e^{-t}$ with $y(0) = 0$ using an integrating factor.
   Find $y(1)$ and the time at which $y$ is largest.

   <details><summary>Answer</summary>

   Factor $e^{2t}$: $(y\,e^{2t})' = e^{t}$, so $y\,e^{2t} = e^{t} + C$ and
   $C = -1$. So $y = e^{-t} - e^{-2t}$. Its slope $-e^{-t} + 2e^{-2t}$ is
   zero when $e^{-t} = \frac{1}{2}$, at $t = \ln 2$.

   ```text
   E4  y = e^(−t) − e^(−2t): y(1) = 0.2325  (RK4 0.2325),  peak at t = ln 2 = 0.6931 with y = 0.2500
   ```

   </details>

5. An autoscaler's error obeys $y'' + 6y' + 25y = 0$. Find the roots of the
   characteristic equation. Does it oscillate? How fast does the wobble
   die, and what is its period?

   <details><summary>Answer</summary>

   $r^2 + 6r + 25 = 0$ gives $r = -3 \pm 4i$ ($b^2 - 4ac = -64$). It
   oscillates at 4 rad/s inside an $e^{-3t}$ envelope; period $2\pi/4$.

   ```text
   E5  r = −3 ± 4i: decay e^(−3t), period 2π/4 = 1.5708 s
   ```

   </details>

6. For $y'' + k\,y' + 16y = 0$, which damping $k > 0$ gives critical
   damping (the fastest settling with no overshoot)?

   <details><summary>Answer</summary>

   Critical damping is the repeated-root case: $k^2 - 4 \cdot 16 = 0$.

   ```text
   E6  repeated root when k² = 4·16 → k = 8.0
   ```

   </details>

7. Solve $y'' + 3y' + 2y = 10$ with $y(0) = 0$, $y'(0) = 0$: find $y_p$, the
   roots, the full solution and $y(1)$. Check with
   `solveLinearOde([1, 3, 2], [0, 0], forcing: Expr.parse('10').laplace())`.

   <details><summary>Answer</summary>

   $y_p = 5$ (since $2K = 10$). Roots of $r^2 + 3r + 2$: $-1, -2$. So
   $y = 5 + Ae^{-t} + Be^{-2t}$; $y(0) = 0$ and $y'(0) = 0$ give
   $A = -10$, $B = 5$.

   ```text
   E7  y(t) = -10*exp(-t) + 5*exp(-2*t) + 5   y(1) = 1.9979   y_p = 10/2 = 5
   ```

   </details>

8. In the pipeline of section 11, change the rates so that A hands over at
   $1 \cdot A$ and B finishes at $0.5 \cdot B$. When does B peak? (Hint: B
   is a difference of two exponentials; set its derivative to zero.)

   <details><summary>Answer</summary>

   $B \propto e^{-0.5t} - e^{-t}$. Its slope is zero when
   $0.5e^{-0.5t} = e^{-t}$, i.e. $e^{0.5t} = 2$.

   ```text
   E8  pipeline rates 1 and 0.5: B peaks at t = ln(1/0.5)/(1 − 0.5) = 1.3863
   ```

   </details>

## Recap

1. A differential equation is a rule for the rate of change given the
   current state: a game-loop update without the loop.
2. The rule fixes a slope at every point (the slope field). Solutions follow
   the arrows; there's a family of them, and initial conditions pick one.
   An order-$n$ equation needs $n$ initial conditions.
3. **Separable**: move each variable to its own side and integrate.
   **Linear first order**: multiply by $e^{\int P\,dt}$ so the left side
   becomes $(y\,e^{\int P\,dt})'$. **Homogeneous**: substitute $y = vx$.
4. With no formula, run the loop: Euler (error $\propto h$) or RK4 (error
   $\propto h^4$) via `solveOde`.
5. $ay'' + by' + cy = 0$: try $e^{rt}$, solve $ar^2 + br + c = 0$. Real,
   repeated or complex roots mean sluggish, critically damped or decaying
   oscillation.
6. With an input, answer = transient + particular solution shaped like the
   input. Check answers with `solveLinearOde`.
7. Coupled systems are the same loop over a list of states.
