# Partial differential equations from scratch

Runnable companion: [bin/pdes_intuition.dart](../bin/pdes_intuition.dart)
(every number on this page is printed by it) ·
Before this: [differential-equations.md](differential-equations.md) (ODEs),
[multivariable-calculus.md](multivariable-calculus.md) (the $\partial$ symbol) ·
Related: [fourier-series.md](fourier-series.md) (sine series),
[numerical-calculus.md](numerical-calculus.md)

No maths background is assumed. By the end, these three lines should read
like code:

$$u_t = k\,u_{xx}\qquad u_{tt} = c^2\,u_{xx}\qquad u_{xx} + u_{yy} = 0$$

```sh
dart run bin/pdes_intuition.dart
```

## The one-line version

An **ODE** (ordinary differential equation) describes **one number**
changing over time: the temperature of a cup of coffee. A **PDE** (partial
differential equation) describes a **whole array** of numbers changing over
time: the temperature at every point along a metal rod. The rule for each
cell depends on its **neighbours**. In code, almost every PDE on this page
becomes the same loop:

```dart
for (var i = 1; i < n - 1; i++) {
  next[i] = u[i] + r * (u[i - 1] - 2 * u[i] + u[i + 1]); // drift towards neighbours
}
```

| Everyday picture | Code | PDE name | Equation |
|---|---|---|---|
| heat spreading along a rod, a blur filter | each cell moves towards its neighbours' average | heat (diffusion) equation | $u_t = k\,u_{xx}$ |
| a guitar string, ripples on water | each cell *accelerates* towards its neighbours' average | wave equation | $u_{tt} = c^2 u_{xx}$ |
| the settled temperature of a plate | each cell *equals* its neighbours' average | Laplace's equation | $u_{xx} + u_{yy} = 0$ |

## Symbol cheat sheet

| Symbol | Read as | Plain meaning | In code |
|---|---|---|---|
| $u(x, t)$ | "u of x and t" | the value (e.g. temperature) at position $x$ and time $t$ | `u[i]` at time step `n` |
| $x$, $y$ | | position along the rod; second direction on a plate | `i * dx`, `j * dy` |
| $t$ | | time | `step * dt` |
| $\partial$ | "partial", a curly d | "change in one input, the others held still" (see [multivariable-calculus.md](multivariable-calculus.md)) | nudge one argument only |
| $\frac{\partial u}{\partial t}$, $u_t$ | "partial u by partial t", "u t" | how fast this spot is changing right now | `(u(x, t + h) - u(x, t - h)) / (2 * h)` |
| $\frac{\partial u}{\partial x}$, $u_x$ | "u x" | slope along the rod at this instant | `(u(x + h, t) - u(x - h, t)) / (2 * h)` |
| $\frac{\partial^2 u}{\partial x^2}$, $u_{xx}$ | "u x x" | slope of the slope: is this spot a dip (+) or a bump (−)? | `(u[i-1] - 2*u[i] + u[i+1]) / (dx*dx)` |
| $u_{tt}$ | "u t t" | acceleration of this spot | `(next - 2*now + old) / (dt*dt)` |
| $k$ | | diffusivity: how quickly heat spreads | a constant |
| $c$ | | wave speed | a constant |
| $\Delta x$, $dx$ | "delta x" | gap between grid points | `dx` |
| $\Delta t$, $dt$ | "delta t" | size of one time step | `dt` |
| $r = k\,\frac{\Delta t}{\Delta x^2}$ | | the heat loop's step factor; must be $\le \tfrac12$ | `r` |
| $X(x)$, $T(t)$ | | a guessed shape (depends on $x$ only) and a guessed size (depends on $t$ only) | two separate functions |
| $\sum$ | "sum" | add up the terms | a `for` loop with `+=` |
| $b_n$ | "b n" | the amount of the $n$th sine wave in the starting shape | `b[n]` |

Where the subscript notation comes from: writing $\frac{\partial^2 u}{\partial x^2}$
over and over is tiring, so people shortened it to $u_{xx}$: "differentiate
$u$ with respect to $x$, twice". Each letter in the subscript is one nudge.
The curly $\partial$ (instead of a plain $d$) is a warning: *this function
has more than one input, and only one of them is moving.*

## 1. From one input to several

An ODE has one input. Coffee temperature $T(t)$ depends on time only, so
"how fast is it changing?" has one answer: $\frac{dT}{dt}$ (see
[differential-equations.md](differential-equations.md)).

A rod's temperature $u(x, t)$ depends on **where** you measure and
**when**. Now "how fast is it changing?" has two answers, depending on which
input you nudge:

- nudge $t$, keep $x$ fixed: $u_t$, "is this spot cooling?";
- nudge $x$, keep $t$ fixed: $u_x$, "how steep is the rod right now?".

Each is an ordinary derivative with the other input frozen. Take the
made-up rod $u(x, t) = 100\sin(\pi x)\,e^{-k\pi^2 t}$ with $k = 0.5$ and
nudge each input by $h = 0.0001$:

```text
u(x, t) = 100·sin(πx)·e^(−kπ²t), k = 0.5, at x = 0.3, t = 0.1
u    = 49.3903
u_t  = -243.7315   (nudge t only: cooling at this spot)
u_x  = 112.7335   (nudge x only: slope along the rod)
u_xx = -487.46   (slope of the slope: a bump, so negative)
k·u_xx = -243.7315   equals u_t, so u_t = k·u_xx holds
```

The last line is the point. This $u$ obeys a rule linking two different
partial derivatives: $u_t = k\,u_{xx}$. An equation like that, between
partial derivatives, is a **PDE**. Freeze $x$ at one spot and you're back
to a single cooling curve, which is an ODE story.

## 2. Partial integration: the "+ C" grows up

Integration undoes differentiation. With one input, undoing
$\frac{dF}{dx} = 2x$ gives $F = x^2 + C$, where $C$ is any constant.

With two inputs, suppose $\frac{\partial u}{\partial x} = 2xt$. Integrate in
$x$ with $t$ frozen: $u = x^2 t + \text{"constant"}$. But "constant" here only
means *doesn't change when $x$ changes*. Anything built from $t$ alone
qualifies. So the honest answer is

$$u = x^2 t + g(t)\quad\text{for any function } g$$

```text
u = x²t           ∂u/∂x at (1.5, 2) = 6.0000   ∂u/∂t = 2.2500
u = x²t + sin(t)  ∂u/∂x at (1.5, 2) = 6.0000   ∂u/∂t = 1.8339
u = x²t + t³ − 7  ∂u/∂x at (1.5, 2) = 6.0000   ∂u/∂t = 14.2500
all agree with 2xt = 6.0000; only ∂u/∂t tells them apart
```

To pin $g$ down you need extra facts, such as the value of $u$ along one
edge. That's the job of boundary and initial conditions (section 5).

## 3. The second difference: how far from the neighbours' average?

On a grid with spacing $\Delta x$, the slope of the slope is

$$u_{xx} \approx \frac{u_{i-1} - 2u_i + u_{i+1}}{\Delta x^2}$$

It comes from taking two neighbouring slopes,
$(u_{i+1} - u_i)/\Delta x$ and $(u_i - u_{i-1})/\Delta x$, and subtracting
them. Now rearrange the top line:

$$u_{i-1} - 2u_i + u_{i+1} = 2\left(\frac{u_{i-1} + u_{i+1}}{2} - u_i\right)$$

It is twice the gap between **the neighbours' average** and **you**.

```text
cells = [20.0, 20.0, 80.0, 30.0, 40.0, 50.0]
i = 1  u = 20.0  neighbours' average = 50.0  second difference =   60.0 = 2 × (30.0)
i = 2  u = 80.0  neighbours' average = 25.0  second difference = -110.0 = 2 × (-55.0)
i = 3  u = 30.0  neighbours' average = 60.0  second difference =   60.0 = 2 × (30.0)
i = 4  u = 40.0  neighbours' average = 40.0  second difference =    0.0 = 2 × (0.0)
```

A spike (cell 2) gets a big negative value; a dip gets a positive one; a
straight-line stretch (cell 4) gets 0.

## 4. The heat equation: a grid and a loop

$u_t = k\,u_{xx}$ now reads: **each spot changes at a rate proportional to
how far it is from its neighbours' average.** Hot spots cool, cold spots
warm, and straight stretches stay put. Swap $u_t$ for
"(next − now) / $\Delta t$" and solve for next:

$$u_i^{\text{next}} = u_i + r\,(u_{i-1} - 2u_i + u_{i+1}),\qquad r = \frac{k\,\Delta t}{\Delta x^2}$$

This is the **explicit finite-difference** method: "finite" because the
gaps are real numbers instead of infinitely small, "explicit" because the
next value comes straight from the current ones.

```dart
List<double> heatStep(List<double> u, double r) {
  final next = List<double>.from(u); // the end cells are left untouched
  for (var i = 1; i < u.length - 1; i++) {
    next[i] = u[i] + r * (u[i - 1] - 2 * u[i] + u[i + 1]);
  }
  return next;
}
```

A 1 m rod with 21 points. The middle five start at 100 °C, the rest at 0,
and both ends are clamped in ice at 0. Each character is one cell, from
blank (cold) to `@` (100):

```text
dx = 0.05, k = 1.0, r = k·dt/dx² = 0.4, so dt = 0.0010
t = 0.000  |        @@@@@        |  centre = 100.00  total = 500.0
t = 0.010  |    .:-=++*++=-:.    |  centre =  61.82  total = 499.1
t = 0.050  |  ..::::-----::::..  |  centre =  30.15  total = 376.1
t = 0.100  |  ......:::::......  |  centre =  18.13  total = 230.3
t = 0.200  |       .......       |  centre =   6.74  total = 85.6
t = 0.400  |                     |  centre =   0.93  total = 11.8
```

The sharp block softens into a smooth hump, then sinks as heat leaks out
through the icy ends. The same loop, run over the pixels of an image in
two directions, is a **blur**. In a CPU heat-sink model it's the heat
flowing from the hot die into the fins.

## 5. Boundary and initial conditions: what's fixed at the edges and at the start

A PDE alone describes infinitely many possible stories (section 2 showed
why: every integration leaves a whole function free). To pick one you must
say:

- **Initial condition**: the whole array at $t = 0$ (the hot block above).
- **Boundary conditions**: what happens at the edges for all time.

Section 4 used **fixed ends** (the value is pinned: $u = 0$), so heat leaks
out and the total falls. The other common choice is **sealed ends**
(insulated: nothing crosses the edge, $u_x = 0$). In code, an end cell has
only one real neighbour, so it uses itself in place of the missing one.

Now relabel the cells as six servers in a row, each passing a quarter of
the difference in load to each neighbour every tick:

```text
tick  0   90.0  10.0  50.0   0.0  30.0  60.0   total = 240.0
tick 10   45.9  43.3  39.8  37.4  36.7  36.9   total = 240.0
tick 20   42.3  41.6  40.5  39.3  38.4  37.8   total = 240.0
tick 30   41.1  40.8  40.3  39.7  39.2  38.9   total = 240.0
tick 40   40.6  40.4  40.1  39.9  39.6  39.4   total = 240.0
mean load = 40.0
```

With sealed ends, no work is lost, so the total stays at 240 and every
server drifts towards the mean of 40. That's diffusion-based load balancing.
Same equation, different edges, different ending.

## 6. Stability: why $r$ must be at most ½

The loop only behaves if

$$r = \frac{k\,\Delta t}{\Delta x^2} \le \frac12$$

Why: with $r > \tfrac12$ a cell moves **past** its neighbours' average
instead of towards it. A spike overshoots into a dip, which overshoots into
a bigger spike, and the zig-zag grows every step:

```text
r = 0.4  max |u| at steps 0,20,40,60,80: 1.00e+2 4.65e+1 3.39e+1 2.71e+1 2.21e+1
r = 0.5  max |u| at steps 0,20,40,60,80: 1.00e+2 4.97e+1 3.58e+1 2.76e+1 2.15e+1
r = 0.6  max |u| at steps 0,20,40,60,80: 1.00e+2 6.76e+3 4.30e+6 2.88e+9 1.94e+12
r = 0.6 after 30 steps, middle cells: 158143, -165569, 168184, -165569, 158143
```

A rod that started between 0 and 100 °C can't reach 168 000 °C. The
alternating signs in the last line are the tell-tale zig-zag. It's the same
failure as a game physics engine with too big a time step, where a stiff
spring flings objects off to infinity.

The catch hides in the $\Delta x^2$: **halve the grid spacing and you must
quarter the time step.** Fine grids get expensive fast, which is why
serious solvers use *implicit* methods that solve for all the next values
at once.

## 7. Separation of variables: PDEs become ODEs, answers become sine series

There is also a pen-and-paper route. Guess that the answer is a **shape
times a size**:

$$u(x, t) = X(x)\,T(t)$$

Put that into $u_t = k\,u_{xx}$ and divide by $k\,X\,T$:

$$\frac{T'(t)}{k\,T(t)} = \frac{X''(x)}{X(x)}$$

The left side depends only on $t$, the right only on $x$. The only way two
such things can be equal for every $x$ and $t$ is if both are the same
constant. So one PDE splits into **two ODEs**, one per input. With the ends
held at 0 on a rod of length 1, the solutions are

- shapes $X = \sin(n\pi x)$ for $n = 1, 2, 3, \dots$ (they're 0 at both ends);
- sizes $T = e^{-k n^2 \pi^2 t}$ (each shape just fades).

Add them up, each with its own amount $b_n$:

$$u(x, t) = \sum_{n=1}^{\infty} b_n \sin(n\pi x)\,e^{-k n^2 \pi^2 t}$$

At $t = 0$ this is a **Fourier sine series** of the starting shape: the
half-range sine series from [fourier-series.md](fourier-series.md#11-half-range-series-you-only-have-data-on-0-l), with
$b_n = 2\int_0^1 f(x)\sin(n\pi x)\,dx$. Notice the $n^2$: wiggly
shapes fade much faster than smooth ones. That's why the hot block in
section 4 became a smooth hump so quickly.

Check it against the grid loop. Start from a tent, $f(x) = 1 - |2x - 1|$,
and compare at $t = 0.02$:

```text
b_1..b_5 = 0.8106, 0.0000, -0.0901, 0.0000, 0.0324
grid: dx = 0.02, dt = 0.0001, 200 steps → t = 0.02
x = 0.10  grid = 0.19357  series (3 terms) = 0.19328  series (40 terms) = 0.19351
x = 0.30  grid = 0.53351  series (3 terms) = 0.53359  series (40 terms) = 0.53335
x = 0.50  grid = 0.68105  series (3 terms) = 0.68061  series (40 terms) = 0.68085
```

Two completely different methods (a loop over an array, and a formula built
from sine waves) agree to about 3 decimal places. The even $b_n$ are 0
because the tent is symmetric about the middle, and even sine waves aren't.

## 8. The wave equation: a plucked string

The heat equation says *speed* follows the neighbours. The wave equation
says *acceleration* does:

$$u_{tt} = c^2\,u_{xx}$$

A string bent upwards is pulled back down by its neighbours, overshoots,
and swings back: that's a wave. With $u_{tt} \approx (\text{next} - 2\,\text{now} + \text{old}) / \Delta t^2$,
the loop keeps **two** time levels:

```dart
next[i] = 2 * now[i] - old[i] + C * C * (now[i - 1] - 2 * now[i] + now[i + 1]);
```

Here $C = c\,\Delta t / \Delta x$ is the **Courant number**, and this time
the stability rule is $C \le 1$: in one step a wave mustn't travel further
than one grid cell. A string of length 1, wave speed $c = 1$, pulled up to
height 1 in the middle and released:

```text
C = c·dt/dx = 0.5, dt = 0.0125
t = 0.00
+1.0 |                *********                |
+0.5 |      *********           *********      |
 0.0 |*****                               *****|
-0.5 |                                         |
-1.0 |                                         |
t = 0.25
+1.0 |                                         |
+0.5 |      *****************************      |
 0.0 |******                             ******|
-0.5 |                                         |
-1.0 |                                         |
t = 0.50
+1.0 |                                         |
+0.5 |                                         |
 0.0 |*****************************************|
-0.5 |                                         |
-1.0 |                                         |
t = 0.75
+1.0 |                                         |
+0.5 |                                         |
 0.0 |******                             ******|
-0.5 |      *****************************      |
-1.0 |                                         |
t = 1.00
+1.0 |                                         |
+0.5 |                                         |
 0.0 |*****                               *****|
-0.5 |     ***********         ***********     |
-1.0 |                *********                |
with C = 1.1 instead, max |u| after 200 steps = 3.40e+73
```

Unlike heat, nothing fades: the tent flattens, passes through flat, and
reappears upside down. The same two-level loop on a 2D grid is the classic
"game water" ripple effect. Break the Courant rule and it explodes.

## 9. Standing waves

Separation of variables works here too, giving shapes $\sin(n\pi x)$ whose
sizes swing as $\cos(n\pi c t)$ instead of fading. Start the string as
exactly one such shape, $\sin(2\pi x)$, and it never changes shape; it only
breathes in and out. The midpoint $x = 0.5$ never moves at all: it's a
**node**.

```text
t = 0.000  u(0.25) grid =  1.0000  exact cos(2πt) =  1.0000  u(0.5) = 0.0000
t = 0.125  u(0.25) grid =  0.7075  exact cos(2πt) =  0.7071  u(0.5) = 0.0000
t = 0.250  u(0.25) grid =  0.0012  exact cos(2πt) =  0.0000  u(0.5) = 0.0000
t = 0.375  u(0.25) grid = -0.7058  exact cos(2πt) = -0.7071  u(0.5) = 0.0000
t = 0.500  u(0.25) grid = -1.0000  exact cos(2πt) = -1.0000  u(0.5) = 0.0000
t = 0.750  u(0.25) grid = -0.0036  exact cos(2πt) = -0.0000  u(0.5) = 0.0000
t = 1.000  u(0.25) grid =  1.0000  exact cos(2πt) =  1.0000  u(0.5) = 0.0000
```

On a guitar these shapes are the **harmonics**. Shape $n$ swings $n$ times
as often as shape 1, with frequency $f_n = n\,c / (2L)$ for a string of
length $L$. A real pluck is a mix of them, and the mix is the instrument's
tone.

## 10. Laplace's equation: everyone equals their neighbours' average

Leave the heat equation running long enough and things stop changing:
$u_t = 0$. In two directions that leaves

$$u_{xx} + u_{yy} = 0$$

which is **Laplace's equation**. With equal spacing, the 2D second
differences add up to zero exactly when **each point equals the average of
its four neighbours**. No time, no initial condition: only the edges matter.

**Jacobi iteration** turns that sentence into a loop: replace every
interior point by the average of its neighbours, and repeat until nothing
moves.

```dart
next[i][j] = (plate[i - 1][j] + plate[i + 1][j] + plate[i][j - 1] + plate[i][j + 1]) / 4;
```

A 9×9 metal plate with its top edge held at 100 °C and the other three
edges at 0 °C:

```text
converged after 190 sweeps (largest change < 1e-6)
   0 100 100 100 100 100 100 100   0   | @@@@@@@ |
   0  48  66  73  75  73  66  48   0   | =*###*= |
   0  27  43  51  54  51  43  27   0   | :=+++=: |
   0  16  28  35  37  35  28  16   0   | .-----. |
   0  10  18  23  25  23  18  10   0   | .:::::. |
   0   6  12  15  16  15  12   6   0   | ....... |
   0   4   7   9  10   9   7   4   0   |  .....  |
   0   2   3   4   4   4   3   2   0   |         |
   0   0   0   0   0   0   0   0   0   |         |
centre = 25.0000  (symmetry says exactly 25)
largest |point − neighbours' average| = 9.2e-7
```

Why exactly 25 in the centre? Heat each of the four edges to 100 in turn
and add the four answers: you get a plate with every edge at 100, which
settles at 100 everywhere. By symmetry each edge contributes the same share
to the centre, so one edge gives 100 / 4 = 25.

Laplace's equation is also the smoothest possible way to **fill a gap**:
fix the known values, let the unknown ones become their neighbours'
average, and you get a smooth fill with no bumps. Image editors use this
idea for **inpainting** (erasing a scratch or an object), and mesh tools
use it to smooth surfaces.

## Why developers care

| Where | PDE | What the loop does |
|---|---|---|
| Image blur, depth-of-field effects | heat | each pixel drifts to its neighbours' average |
| Image inpainting, smooth interpolation of missing data | Laplace | each unknown pixel equals its neighbours' average |
| Load balancing on a ring or grid of servers | heat with sealed ends | work flows from busy to idle; total conserved |
| CPU and data-centre thermal models | heat | heat spreads from hot spots to heat sinks |
| Game water, cloth, string sounds | wave | each cell accelerates towards its neighbours |
| Physics engines | any | time step too big ⇒ blow-up (sections 6 and 8) |
| Graph algorithms (PageRank-like smoothing, label spreading) | heat on a graph | "neighbours" become graph edges |

The lesson that transfers everywhere: **a local averaging rule, repeated,
produces global behaviour**, and the step size has a hard limit.

## Exercises

All numbers below are printed in the script's "Exercise answers" section.

**1. Partial derivatives.** For $u(x, t) = x^2 t + 3t$, find $u_x$ and
$u_t$ at $x = 2$, $t = 1$.

<details><summary>Answer</summary>

$u_x$: freeze $t$, so $3t$ is a constant and $x^2 t$ gives $2xt = 4$.
$u_t$: freeze $x$, so $u = (x^2 + 3)\,t$ and $u_t = x^2 + 3 = 7$.

```text
E1  u_x = 4.000  u_t = 7.000
```

</details>

**2. One heat step by hand.** Three cells hold `[4, 10, 7]`. Find the
second difference at the middle, the neighbours' average, and the new
middle value after one step with $r = 0.25$.

<details><summary>Answer</summary>

$4 - 20 + 7 = -9$; average $= 5.5$, and $2 \times (5.5 - 10) = -9$ as
expected. New middle $= 10 + 0.25 \times (-9) = 7.75$: it moved towards 5.5.

```text
E2  second difference = -9.0  neighbours' average = 5.5  new middle = 7.75
```

</details>

**3. Time-step budget.** A simulation uses $k = 2$ and $\Delta x = 0.1$.
What is the largest stable $\Delta t$? What if you refine to
$\Delta x = 0.05$?

<details><summary>Answer</summary>

$\Delta t \le \tfrac12 \Delta x^2 / k$. Halving $\Delta x$ quarters the
allowed step, so the run needs 4 times as many steps *and* twice as many
cells: 8 times the work.

```text
E3  dt_max (dx = 0.1) = 0.002500  dt_max (dx = 0.05) = 0.000625
```

</details>

**4. Partial integration with a condition.** You know $\partial u / \partial t = 6tx$
and that $u(x, 0) = x + 1$. Find $u$, then $u(2, 1)$.

<details><summary>Answer</summary>

Integrating in $t$ with $x$ frozen: $u = 3t^2 x + g(x)$. At $t = 0$ this is
$g(x)$, so $g(x) = x + 1$ and $u = 3t^2 x + x + 1$. Then
$u(2, 1) = 6 + 2 + 1 = 9$, and the check $6tx = 12$ matches.

```text
E4  u(2, 1) = 9.0  check ∂u/∂t at (2, 1) = 12.000
```

</details>

**5. Laplace in 1D.** Five cells in a row; the ends are fixed at 20 and 80.
Run Jacobi ("each interior cell becomes the average of its two
neighbours") until it settles. What do you get, and why?

<details><summary>Answer</summary>

A straight line. In 1D, Laplace's equation is $u_{xx} = 0$: zero slope of
slope, so the slope is constant. Equal steps of 15.

```text
E5  20.00, 35.00, 50.00, 65.00, 80.00
```

</details>

**6. Which wiggles die first?** With $k = 1$ on a rod of length 1, the
shape $\sin(n\pi x)$ fades as $e^{-n^2\pi^2 t}$. How long does it take to
halve for $n = 1$ and for $n = 3$?

<details><summary>Answer</summary>

Solve $e^{-n^2\pi^2 t} = \tfrac12$: $t = \ln 2 / (n^2 \pi^2)$. The $n = 3$
shape halves $3^2 = 9$ times faster. This is why diffusion smooths things:
fine detail goes first.

```text
E6  half-life n = 1: 0.07023  n = 3: 0.00780  ratio = 9.0
```

</details>

**7. Tuning a string.** A guitar string is 0.65 m long and waves travel
along it at 286 m/s. Using $f_n = n\,c / (2L)$, what are its first two
harmonics?

<details><summary>Answer</summary>

$f_1 = 286 / 1.3 = 220$ Hz (the note A3) and $f_2 = 440$ Hz (A4, one octave
up): the standing wave with a node in the middle.

```text
E7  f_1 = 220.0 Hz  f_2 = 440.0 Hz
```

</details>

## Recap

1. A **PDE** links partial derivatives of a function of several inputs,
   such as $u(x, t)$. A partial derivative nudges one input and freezes the
   rest: $u_t$, $u_x$, $u_{xx}$.
2. **Partial integration** leaves a free *function* of the other inputs,
   not just a constant. Boundary and initial conditions pin it down.
3. The **second difference** $u_{i-1} - 2u_i + u_{i+1}$ is twice the gap
   between your neighbours' average and you.
4. **Heat**, $u_t = k\,u_{xx}$: move towards the neighbours' average. One
   loop: `u + r*(left - 2u + right)`. Stable only if
   $r = k\Delta t/\Delta x^2 \le \tfrac12$.
5. **Edges matter**: fixed ends leak, sealed ends conserve the total.
6. **Separation of variables**, $u = X(x)T(t)$, turns a PDE into ODEs; the
   answer is a Fourier sine series, and it matches the grid.
7. **Waves**, $u_{tt} = c^2 u_{xx}$: accelerate towards the average.
   Two time levels, Courant number $\le 1$, standing waves with fixed nodes.
8. **Laplace**, $u_{xx} + u_{yy} = 0$: each point *is* the average. Jacobi
   iteration solves it, and it fills gaps smoothly.
