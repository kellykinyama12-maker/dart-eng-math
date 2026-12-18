# Multivariable calculus from scratch

Runnable companion: [bin/multivariable_intuition.dart](../bin/multivariable_intuition.dart)
(every number on this page is printed by it) ·
Before this: [derivatives.md](derivatives.md),
[integration.md](integration.md),
[fundamental-theorem.md](fundamental-theorem.md) ·
Related: [calculus.md](calculus.md) (library API: `doubleIntegral`,
`gradientAt`, `hessianAt`), [numerical-calculus.md](numerical-calculus.md)
(`gradient`, `gradientDescent`),
[linear-algebra-from-scratch.md](linear-algebra-from-scratch.md)

You need one-input calculus (slopes and running totals) and nothing else.
By the end, these lines should read like code:

$$\frac{\partial f}{\partial x},\qquad df \approx f_x\,dx + f_y\,dy,\qquad \nabla f = \left(\frac{\partial f}{\partial x}, \frac{\partial f}{\partial y}\right),\qquad \iint_R f\,dA$$

```sh
dart run bin/multivariable_intuition.dart
```

## The one-line version

Real systems have many knobs. Latency depends on replicas **and** traffic;
a model's loss depends on thousands of weights. A function with several
inputs is a **height map**: pick a spot on the map, read off a height.
To learn how one knob matters, **freeze every other knob and nudge that
one**. The slope you measure is a **partial derivative**. Put all the
partial slopes into one arrow and you get the **gradient**, which points
straight uphill. Flat spots are valley floors, hilltops or mountain
passes. And adding something up over an area or a volume is just a loop
inside a loop.

| Idea | One input | Several inputs |
|---|---|---|
| The function | a curve $y = f(x)$ | a height map $z = f(x, y)$ |
| Slope | $\frac{dy}{dx}$ | one slope per input: $\frac{\partial f}{\partial x}$, $\frac{\partial f}{\partial y}$ |
| Which way is up | left or right | the gradient arrow $\nabla f$ |
| Flat spot | min, max or inflection | min, max or **saddle** |
| Curvature | $f''$, one number | the Hessian, a table of numbers |
| Total | $\int_a^b f\,dx$, one loop | $\iint_R f\,dA$, two nested loops |

## Symbol cheat sheet

| Symbol | Plain meaning | In code |
|---|---|---|
| $f(x, y)$ | a function of two inputs: one number out for each pair in | `double f(double x, double y)` or `double f(List<double> p)` |
| $\partial$ | "partial", also read "del" or "dee". A rounded **d** that warns you the other inputs are being held still. Legendre used it in the 1780s; Jacobi revived it in the 1840s and it stuck | |
| $\frac{\partial f}{\partial x}$ | slope of $f$ when only $x$ moves | `partialDerivative(f, p, 0)` |
| $f_x$ | short for $\frac{\partial f}{\partial x}$ (the subscript names the input that moves) | same |
| $f_{xx}$, $\frac{\partial^2 f}{\partial x^2}$ | the slope of $f_x$ when $x$ moves again: curvature along $x$ | `numericalHessian(f, p)[0][0]` |
| $f_{xy}$, $\frac{\partial^2 f}{\partial y\,\partial x}$ | differentiate by $x$, then by $y$: a **mixed** partial | `numericalHessian(f, p)[0][1]` |
| $dx$, $dy$ | small nudges to each input | `deltas` |
| $df$ | the resulting small change in $f$ (the **total differential**) | `totalDifferential(f, p, deltas)` |
| $\nabla$ | "nabla" or "del". An upside-down triangle; the name is the Greek word for a harp of that shape. Hamilton brought the symbol in during the 1800s | |
| $\nabla f$ | the **gradient**: the list of all partial slopes, an arrow pointing uphill | `gradient(f, p)`, `Expr.gradient()`, `gradientAt` |
| $\lvert\nabla f\rvert$ | length of that arrow: the steepest slope available | `sqrt(g[0]*g[0] + g[1]*g[1])` |
| $H$ | the **Hessian**: the table of all second partials (named after Otto Hesse) | `numericalHessian`, `hessianAt` |
| $D$ | $f_{xx}f_{yy} - f_{xy}^2$, the 2D Hessian determinant | `h[0][0]*h[1][1] - h[0][1]*h[0][1]` |
| $\eta$ | "eta", the learning rate: how big a step to take | `learningRate` |
| $\iint_R f\,dA$ | add up $f \times$ (tiny area) over a region $R$ | `doubleIntegral` |
| $dA$ | a tiny patch of area, $dx\,dy$ | `dx * dy` |
| $\iiint_V f\,dV$ | add up $f \times$ (tiny volume) over a solid $V$ | `tripleIntegral` |

The new library code for this page lives in
[lib/multivariable.dart](../lib/multivariable.dart). Until it is exported
from the main library file, import it directly:

```dart
import 'package:dart_eng_math/dart_eng_math.dart';
import 'package:dart_eng_math/multivariable.dart';
```

## 1. Two inputs, one output: a height map

Here is a simple model of a web service. Each replica can serve 100
requests per second. With $r$ replicas sharing $q$ requests per second,
the mean latency in milliseconds is

$$L(r, q) = \frac{1000}{100 - q/r}$$

(This is the textbook formula for a single queue, $\frac{1}{\mu - \lambda}$
seconds, applied to each replica.) Two numbers go in; one comes out. So the
whole function fits in a table, which you can colour as a heat map:

```text
replicas r \ rate q      100    200    300    400    500
r = 2                   20.0   over   over   over   over
r = 3                   15.0   30.0   over   over   over
r = 4                   13.3   20.0   40.0   over   over
r = 5                   12.5   16.7   25.0   50.0   over
r = 6                   12.0   15.0   20.0   30.0   60.0
```

"over" means each replica gets 100 or more requests a second, so the queue
grows without limit. Picture the numbers as heights: a landscape that
rises towards the top-right cliff. A neural network's loss as a function
of two weights is the same kind of object, just with different labels.

## 2. Partial derivatives: freeze one input, nudge the other

At $r = 4$, $q = 300$, how sensitive is latency to traffic? Freeze $r$ at
4, nudge $q$ by a small $h$ and measure the slope
$\frac{\Delta L}{\Delta q}$. Then do the same for $r$, holding $q$ at 300
(pretend you can run a fraction of a replica):

```text
L(4, 300) = 40.0000 ms
nudge q by 10.0  ΔL/Δq =   0.4444    nudge r by 0.1     ΔL/Δr =  -27.2727
nudge q by 1.0   ΔL/Δq =   0.4040    nudge r by 0.01    ΔL/Δr =  -29.7030
nudge q by 0.1   ΔL/Δq =   0.4004    nudge r by 0.001   ΔL/Δr =  -29.9700
nudge q by 0.001 ΔL/Δq =   0.4000    nudge r by 0.00001 ΔL/Δr =  -29.9997
partialDerivative: ∂L/∂r = -30.0000   ∂L/∂q = 0.4000
```

The slopes settle to two numbers:

- $\frac{\partial L}{\partial q} = 0.4$: each extra request per second adds
  0.4 ms.
- $\frac{\partial L}{\partial r} = -30$: one more replica cuts about 30 ms.

That is all a partial derivative is: **an ordinary derivative taken while
everything else is frozen**. The curly $\partial$ is a reminder that other
inputs exist and are being held still. In code, "freeze the others" means
"copy the point and change one entry":

```dart
double partialDerivative(f, List<double> point, int index) {
  final plus = List.of(point)..[index] += h;   // nudge one input up
  final minus = List.of(point)..[index] -= h;  // and down
  return (f(plus) - f(minus)) / (2 * h);       // central difference
}
```

The library version picks a safe `h` for you (big enough to dodge rounding
error, small enough to be accurate). The symbolic engine gives the exact
formulas:

```dart
Expr.parse('1000/(100 - q/r)').gradient(); // one partial per variable
```

```text
symbolic ∂L/∂q = 1000*r^-1/(100 - q/r)^2
symbolic ∂L/∂r = -1000*q/r^2/(100 - q/r)^2
evaluated at (4, 300): ∂L/∂r = -30.0000   ∂L/∂q = 0.4000
```

Reading the formula as "treat $r$ as a constant, differentiate by $q$" is
exactly how you'd work it by hand: every rule from one-input calculus
still applies, with the frozen inputs behaving like plain numbers.

## 3. Second-order partials, and why the order doesn't matter

A partial derivative is itself a function of all the inputs, so you can
differentiate it again. With two inputs there are four second partials:

| Symbol | Recipe | Meaning |
|---|---|---|
| $f_{xx}$ | nudge $x$, then $x$ again | curvature along $x$ |
| $f_{yy}$ | nudge $y$, then $y$ again | curvature along $y$ |
| $f_{xy}$ | nudge $x$, then $y$ | how the $x$-slope changes as $y$ moves |
| $f_{yx}$ | nudge $y$, then $x$ | how the $y$-slope changes as $x$ moves |

For any smooth function the two mixed ones are **equal** (a result known
as Schwarz's or Clairaut's theorem). That's not obvious, so check it for
$f(x, y) = x^3y^2 + e^{xy}$ at $(1, 0.5)$, numerically and symbolically:

```text
nudge x, then y: f_xy ≈ 5.4731   nudge y, then x: f_yx ≈ 5.4731
symbolic f_xy = 6*x^2*y + exp(x*y) + y*x*exp(x*y)
symbolic f_yx = 6*x^2*y + exp(x*y) + x*y*exp(x*y)
both evaluate to 5.4731 and 5.4731
numericalHessian = [(1.9122, 5.4731), (5.4731, 3.6487)]
```

The symbolic results differ only in the order of a product. The table of
all second partials is the **Hessian**, and because of this symmetry it is
always mirror-symmetric across its diagonal:

$$H = \begin{pmatrix} f_{xx} & f_{xy} \\ f_{yx} & f_{yy} \end{pmatrix}$$

```dart
numericalHessian(f, [1, 0.5]); // only needs values of f
hessianAt(f, [1, 0.5]);        // from autodiff, if f is built from GradNodes
```

## 4. The total differential: add up each input's contribution

If every input moves a little at once, how much does the output move? Add
up each input's share, where a share is *sensitivity × nudge*:

$$df \approx \frac{\partial f}{\partial x}\,dx + \frac{\partial f}{\partial y}\,dy$$

This is the workhorse of **error propagation**. Say you measure current
$I = 2.0 \pm 0.05$ A and resistance $R = 50 \pm 1\ \Omega$, and compute
power $P = I^2 R$. How far off could $P$ be?

```text
P = 200.0 W   ∂P/∂I = 200.0 W per A   ∂P/∂R = 4.0 W per Ω
contributions: from I 10.00 W, from R 4.00 W
worst case dP = 14.00 W   actual P(2.05, 51) − P(2, 50) = 14.3275 W
root-sum-square (independent errors) = 10.77 W
```

Two lessons fall out:

1. **The breakdown tells you where to spend effort.** The current
   measurement causes 10 W of the 14 W. A better ammeter helps far more
   than a better ohmmeter.
2. **Worst case vs typical.** Adding the contributions assumes every error
   pushes the same way. If the errors are independent and random, they
   partly cancel, and the usual estimate is the **root-sum-square**
   $\sqrt{10^2 + 4^2} \approx 10.77$. Mechanical engineers use exactly this
   choice when they **stack tolerances** on parts that bolt together.

The same sum predicts a cloud bill
$C = \text{instances} \times \text{hours} \times \text{price}$ when you add
an instance, run 10 fewer hours and the price rises by half a cent:

```text
bill = 12 × 720 h × $0.10 = $864.00   dC ≈ $103.20   actual change = $105.15
```

The estimate is close but not exact: the total differential is a
**linear** (straight-line) estimate, so it ignores the small cross terms
such as "the extra instance also pays the higher price". The smaller the
nudges, the better it gets.

```dart
totalDifferential((p) => p[0] * p[0] * p[1], [2, 50], [0.05, 1]); // 14.0
```

## 5. The chain rule: when every input moves over time

Now let the inputs drift. Traffic ramps up by 20 requests per second each
minute, $q(t) = 300 + 20t$, and the autoscaler adds a tenth of a replica
each minute, $r(t) = 4 + 0.1t$. Is latency rising or falling? Divide the
total differential by $dt$:

$$\frac{dL}{dt} = \frac{\partial L}{\partial r}\frac{dr}{dt} + \frac{\partial L}{\partial q}\frac{dq}{dt}$$

Each term is "how much the input matters" times "how fast the input is
moving":

```text
L_r·dr/dt = -30.0000 × 0.1 = -3.0000   L_q·dq/dt = 0.4000 × 20 = 8.0000
chain rule total dL/dt = 5.0000 ms per minute
direct check: slope of L(r(t), q(t)) at t = 0 = 5.0000 ms per minute
break-even replica rate: dr/dt = 8.0000 / 30.0000 = 0.2667 replicas per minute
```

The autoscaler is too slow: latency still climbs by 5 ms per minute. To
break even it must add replicas fast enough that $-30 \cdot \frac{dr}{dt}$
cancels the $+8$, i.e. about 0.27 replicas per minute (last line). This sum over paths
is also the heart of **backpropagation**: when a value feeds into several
places, the contributions from each path add up.

## 6. The gradient: the steepest-uphill arrow

Put all the partial slopes into one list and call it the **gradient**:

$$\nabla f = \left(\frac{\partial f}{\partial x}, \frac{\partial f}{\partial y}\right)$$

Read it as an arrow on the height map. Take a training loss with two
weights, $\text{loss}(w_1, w_2) = (w_1 - 3)^2 + 4(w_2 + 1)^2$. Stand at
$(0, 0)$, step a tiny distance in several compass directions and measure
the slope in each:

```text
loss(0, 0) = 13.0   ∇loss = (-6.00, 8.00)   |∇loss| = 10.00
direction   0.00°  slope =  -6.00
direction  45.00°  slope =   1.41
direction  90.00°  slope =   8.00
direction 126.87°  slope =  10.00   <- direction of ∇loss
direction 135.00°  slope =   9.90
direction 180.00°  slope =   6.00
direction 270.00°  slope =  -8.00
symbolic ∇loss = {w1: 2*(w1 - 3), w2: 8*(w2 + 1)}
```

No direction beats the gradient's own: its slope is the arrow's length,
$\lvert\nabla f\rvert = \sqrt{6^2 + 8^2} = 10$. So:

- $\nabla f$ points **straight uphill**.
- $-\nabla f$ points **straight downhill**.
- $\lvert\nabla f\rvert$ is **how steep** the hill is there.
- At right angles to $\nabla f$, the slope is 0: you walk along a contour
  line, keeping the same height.

## 7. Gradient descent: walk downhill

To minimise a loss, repeatedly step against the arrow:

$$w \leftarrow w - \eta\,\nabla \text{loss}(w)$$

where $\eta$ ("eta") is the **learning rate**, the step size. With
$\eta = 0.1$:

```text
step  0: w = (0.0000, 0.0000)   loss = 13.000000
step  1: w = (0.6000, -0.8000)   loss = 5.920000
step  2: w = (1.0800, -0.9600)   loss = 3.692800
step  3: w = (1.4640, -0.9920)   loss = 2.359552
step  5: w = (2.0170, -0.9997)   loss = 0.966368
step 10: w = (2.6779, -1.0000)   loss = 0.103763
step 20: w = (2.9654, -1.0000)   loss = 0.001196
step 40: w = (2.9996, -1.0000)   loss = 0.000000
gradientDescent: w = (3.0000, -1.0000) after 102 iterations
```

$w_2$ settles almost at once and $w_1$ takes much longer. The valley is
steep across $w_2$ (the factor 4) and gentle along $w_1$, so one learning
rate can't suit both. This mismatch is why optimisers such as Adam keep a
separate step size for each weight.

```dart
gradientDescent(loss, [0, 0], learningRate: 0.1); // uses gradient() inside
```

## 8. Stationary points: minimum, maximum or saddle

Where $\nabla f = 0$ the ground is flat: a **stationary point**. With one
input, a flat spot is a minimum, a maximum or a flat step. With two inputs
there's a new kind:

- **Minimum**: a bowl. Curves up in every direction.
- **Maximum**: a dome. Curves down in every direction.
- **Saddle**: curves up one way and down the other. Think of a Pringles
  crisp, a horse's saddle, or a **mountain pass**: the lowest point of the
  ridge as you cross it, but the highest point of the road through the
  valley.

The gradient is zero at all three, so you need the second partials to tell
them apart. In 2D the **second-derivative test** uses

$$D = f_{xx}\,f_{yy} - f_{xy}^2$$

| $D$ | $f_{xx}$ | Kind | Why |
|---|---|---|---|
| $D > 0$ | $> 0$ | minimum | curves up in both directions |
| $D > 0$ | $< 0$ | maximum | curves down in both directions |
| $D < 0$ | any | saddle | the two directions disagree |
| $D = 0$ | any | inconclusive | too flat for curvature to decide |

Why does this work? When $f_{xy} = 0$, $D$ is just the product of the two
curvatures. A product is positive when both have the same sign (both up or
both down) and negative when they differ (a saddle). The $-f_{xy}^2$ term
handles a landscape that has been turned on the map, so its main
directions aren't lined up with $x$ and $y$. ($D$ is the **determinant**
of the Hessian, which multiplies its two eigenvalues, the curvatures along
the landscape's own main directions.)

Try $f(x, y) = x^3 - 3x - y^3 + 12y$. The gradient is zero at $x = \pm1$,
$y = \pm2$, which gives four stationary points:

```text
symbolic ∇f = {x: 3*x^2 - 3, y: 12 - 3*y^2}
point       f_xx     f_yy     f_xy        D   f      kind
( 1,  2)     6.00   -12.00     0.00    -72.0   14    saddle
( 1, -2)     6.00    12.00     0.00     72.0  -18    minimum
(-1,  2)    -6.00   -12.00     0.00     72.0   18    maximum
(-1, -2)    -6.00    12.00     0.00    -72.0  -14    saddle
```

And the four classic shapes at the origin:

```text
x² + y²  (bowl)      at (0, 0): D =  4.0000  minimum
−x² − y² (dome)      at (0, 0): D =  4.0000  maximum
x² − y²  (Pringle)   at (0, 0): D = -4.0000  saddle
x⁴ + y⁴  (flat bowl) at (0, 0): D =  0.0000  inconclusive
3D: x² + y² − z² + xy at (0, 0, 0): saddle
```

$x^4 + y^4$ really is a minimum, but it is so flat at the bottom that every
second derivative is 0, so the test gives up. You'd have to look at the
function itself. With more than two inputs, `classifyStationaryPoint` uses
**Sylvester's criterion**: the determinants of the top-left $1\times1$,
$2\times2$, … corners of the Hessian are all positive for a minimum, and
alternate $-, +, -, \dots$ for a maximum.

```dart
classifyStationaryPoint((p) => p[0] * p[0] - p[1] * p[1], [0, 0]); // saddle
classifyHessian(hessianAt(f, point)); // if you already have the Hessian
```

## 9. Why saddle points matter for machine learning

A network with a million weights has a million directions. For a flat spot
to be a minimum, *every one* of them has to curve upwards. That almost
never happens by chance, so the flat spots a training run meets are mostly
saddles. Near a saddle the gradient is tiny, and gradient descent crawls.

The loss $x^2 + \frac{y^4}{4} - \frac{y^2}{2}$ has a saddle at $(0, 0)$
and valleys at $y = \pm 1$. Start at $x = 1$, closer and closer to the
ridge line $y = 0$:

```text
(0, 0) is a saddle
start y = 0.1      steps to reach the valley =  42   |∇| at step 30 = 1.8e-1
start y = 0.001    steps to reach the valley =  90   |∇| at step 30 = 1.8e-2
start y = 0.000001 steps to reach the valley = 163   |∇| at step 30 = 2.5e-3
```

From near the ridge, the run spends a long time on a plateau with an
almost-zero gradient. A loss curve that flattens out may be stuck at a
saddle rather than finished. That's one reason training uses random
initial weights, mini-batch noise and momentum: they all help to roll off
a ridge.

## 10. Double integrals as nested loops

One-input integration adds up $f(x)\,dx$ along a line. Two-input
integration adds up $f(x, y)\,dA$ over a region, where $dA = dx\,dy$ is a
tiny patch of area:

$$\iint_R f(x, y)\,dA \;\approx\; \sum_i \sum_j f(x_i, y_j)\,\Delta x\,\Delta y$$

That is a loop inside a loop. A metal plate 2 m by 1 m has temperature
$T(x, y) = 20 + 5x + 3y^2$ °C. Cut it into an $n \times n$ grid, add up
temperature times cell area, then divide by the plate's area (2 m²) to get
the **average temperature**:

```dart
for (var i = 0; i < n; i++) {
  for (var j = 0; j < n; j++) {
    sum += temp((i + 0.5) * dx, (j + 0.5) * dy) * dx * dy;
  }
}
```

```text
   2 × 2    cells: ∬ T dA = 51.875000   average = 25.937500 °C
  10 × 10   cells: ∬ T dA = 51.995000   average = 25.997500 °C
 100 × 100  cells: ∬ T dA = 51.999950   average = 25.999975 °C
1000 × 1000 cells: ∬ T dA = 52.000000   average = 26.000000 °C
doubleIntegral: ∬ T dA = 52.000000   average = 26.000000 °C
```

The grid needs a million cells; the library's `doubleIntegral` places a
few well-chosen sample points (Gauss–Legendre) instead. The same tool gives
the **total load** over an area. If a city 4 km by 3 km has
$\rho(x, y) = 50 + 100xy$ users per km², the total is

```text
users over the 4 km × 3 km city = 4200.0000
```

```dart
doubleIntegral((x, y) => 50 + 100 * x * y, 0, 4, (_) => 0, (_) => 3);
```

## 11. Order of integration

The two loops can run either way round, as long as the bounds describe
the same region. Take the triangle where $0 \le y \le x \le 1$ (think "the
second timestamp comes after the first") and add up $xy$:

$$\int_0^1\!\!\int_0^x xy\,dy\,dx \;=\; \int_0^1\!\!\int_y^1 xy\,dx\,dy$$

On the left the inner loop runs over $y$ from 0 up to the current $x$. On
the right the inner loop runs over $x$ from the current $y$ up to 1.

```text
y inside, x outside: 0.1250000000
x inside, y outside: 0.1250000000
exact 1/8          = 0.1250000000
```

```dart
doubleIntegral((x, y) => x * y, 0, 1, (_) => 0, (x) => x); // y inside
doubleIntegral((y, x) => x * y, 0, 1, (y) => y, (_) => 1); // x inside
```

Same region, same total. Swapping the order is worth doing by hand when
one order gives an inner integral you can't solve but the other doesn't.

## 12. Triple integrals: the mass of a volume

Add a third loop and you can sum over a solid. A coolant tank 2 m by 1 m,
3 m deep, holds liquid whose density rises with depth $z$:
$\rho = 1000 + 50z$ kg/m³. Then

$$\text{volume} = \iiint_V 1\,dV,\qquad \text{mass} = \iiint_V \rho\,dV$$

```text
volume = 6.000000 m³   mass = 6450.000000 kg   average density = 1075.000000 kg/m³
```

```dart
tripleIntegral((x, y, z) => 1000 + 50 * z, 0, 2, 0, 1, 0, 3); // 6450 kg
```

The cost grows fast: a grid with 100 points per axis is 10,000 points in
2D but a million in 3D. Beyond three or four dimensions, people switch to
random sampling (`monteCarloIntegrate`, see [calculus.md](calculus.md)).

## Why developers care

| Where | Multivariable idea | What it does |
|---|---|---|
| Capacity planning | partial derivatives | "one more replica saves 30 ms; 10 more req/s costs 4 ms" |
| Measurement, SLOs, budgets | total differential, root-sum-square | how input uncertainty turns into output uncertainty |
| Autoscaling, control loops | multivariable chain rule | is the metric rising or falling as several inputs drift? |
| Machine learning | gradient, gradient descent | the update step in every training loop |
| Optimiser design | Hessian, saddle points | why training plateaus; why momentum and Adam help |
| Hyperparameter tuning | stationary-point test | is this setting a real optimum or a ridge? |
| Graphics, games | gradient of a height map or distance field | surface normals for lighting, slopes for physics |
| Physics, IoT sensors | double and triple integrals | totals and averages over plates, rooms, tanks |

## Exercises

Every answer is printed in section 13 of the script.

**1.** A batch job costs $C(n, h) = 0.12\,n\,h$ dollars for $n$ machines
running $h$ hours. At $n = 10$, $h = 500$, find
$\frac{\partial C}{\partial n}$ and $\frac{\partial C}{\partial h}$, and
say what each means.

<details><summary>Answer</summary>

Freeze $h$: $\frac{\partial C}{\partial n} = 0.12h = 60$ dollars per extra
machine. Freeze $n$: $\frac{\partial C}{\partial h} = 0.12n = 1.2$ dollars
per extra hour.

```text
E1  ∂C/∂n = 60.0000   ∂C/∂h = 1.2000
```

</details>

**2.** For $f(x, y) = x^2y + 3y$, find $f_x$, $f_y$, $f_{xy}$ and
$f_{yx}$ at $(2, 1)$.

<details><summary>Answer</summary>

$f_x = 2xy = 4$, $f_y = x^2 + 3 = 7$, and both mixed partials are
$2x = 4$, as section 3 promised.

```text
E2  f_x = 4.0000   f_y = 7.0000   f_xy = 4.0000   f_yx = 4.0000
```

</details>

**3.** A transfer moves $b = 1200 \pm 10$ MB in $s = 8 \pm 0.1$ seconds,
so throughput is $T = b/s$. Estimate the worst-case error in $T$.

<details><summary>Answer</summary>

$T = 150$ MB/s. $\frac{\partial T}{\partial b} = \frac{1}{s} = 0.125$ and
$\frac{\partial T}{\partial s} = -\frac{b}{s^2} = -18.75$. The worst case
is more bytes in less time: $0.125 \times 10 + 18.75 \times 0.1 = 3.125$
MB/s.

```text
E3  T = 150.0 MB/s   worst-case dT = 3.1250 MB/s
```

</details>

**4.** A browser window is being resized: width $w(t) = 800 + 40t$ and
height $h(t) = 600 + 30t$ pixels, with $t$ in seconds. How fast is its
area $A = wh$ growing at $t = 0$?

<details><summary>Answer</summary>

Chain rule: $\frac{dA}{dt} = h\frac{dw}{dt} + w\frac{dh}{dt}
= 600 \times 40 + 800 \times 30 = 48{,}000$ px² per second.

```text
E4  dA/dt at t = 0: chain rule = 48000 px²/s   direct = 48000.00 px²/s
```

</details>

**5.** For $f(x, y) = 3x + 4y^2$, find $\nabla f$ at $(1, 1)$ and the
steepest slope available there.

<details><summary>Answer</summary>

$\nabla f = (3, 8y) = (3, 8)$. The steepest slope is its length,
$\sqrt{9 + 64} = \sqrt{73} \approx 8.544$.

```text
E5  ∇f(1, 1) = (3.0000, 8.0000)   steepest slope |∇f| = 8.5440
```

</details>

**6.** Find and classify the stationary point of
$f(x, y) = x^2 + xy + y^2 - 3x$.

<details><summary>Answer</summary>

$f_x = 2x + y - 3 = 0$ and $f_y = x + 2y = 0$ give $x = 2$, $y = -1$.
$f_{xx} = 2$, $f_{yy} = 2$, $f_{xy} = 1$, so $D = 4 - 1 = 3 > 0$ with
$f_{xx} > 0$: a minimum, with $f(2, -1) = -3$.

```text
E6  stationary point (2.0000, -1.0000)   f = -3.0000   minimum
```

</details>

**7.** Classify the stationary point of $g(x, y) = xy + 2$ at the origin.
Which directions go up and which go down?

<details><summary>Answer</summary>

$g_{xx} = g_{yy} = 0$ and $g_{xy} = 1$, so $D = 0 - 1 = -1 < 0$: a saddle.
Along the line $y = x$, $g = x^2 + 2$ rises; along $y = -x$,
$g = -x^2 + 2$ falls. It's the Pringle from section 8, turned by 45°.

```text
E7  D = -1.0000   saddle
```

</details>

**8.** (a) Find the average of $f(x, y) = xy$ over the rectangle
$0 \le x \le 2$, $0 \le y \le 3$. (b) A 2 m cube $[0, 2]^3$ has density
$1 + xyz$ kg/m³. What is its mass?

<details><summary>Answer</summary>

(a) $\iint xy\,dA = \left(\int_0^2 x\,dx\right)\left(\int_0^3 y\,dy\right)
= 2 \times 4.5 = 9$. The area is 6, so the average is 1.5.
(b) $\iiint 1\,dV = 8$ and $\iiint xyz\,dV = 2 \times 2 \times 2 = 8$, so
the mass is 16 kg.

```text
E8  ∬ xy dA = 9.0000   average = 1.5000   mass of the cube = 16.0000 kg
```

</details>

## Recap

1. A function of several inputs is a **height map**; a table or heat map
   shows it.
2. A **partial derivative** $\frac{\partial f}{\partial x}$ is an ordinary
   slope with every other input frozen. The curly $\partial$ means "others
   held still".
3. Second partials measure **curvature**; the mixed ones agree,
   $f_{xy} = f_{yx}$, so the **Hessian** is symmetric.
4. The **total differential** $df \approx f_x\,dx + f_y\,dy$ adds up each
   input's contribution. Use it for error propagation and tolerance
   stacking (worst case: add; independent errors: root-sum-square).
5. The **chain rule** $\frac{dz}{dt} = f_x\frac{dx}{dt} + f_y\frac{dy}{dt}$
   sums sensitivity × speed over every input.
6. The **gradient** $\nabla f$ points straight uphill, and its length is
   the steepest slope. Gradient descent steps the other way.
7. Flat spots are minima, maxima or **saddles**; the Hessian test
   $D = f_{xx}f_{yy} - f_{xy}^2$ tells them apart. In high dimensions,
   saddles are the common case and slow training down.
8. **Double and triple integrals** are nested loops of
   $f \times$ (tiny area or volume): totals, averages and masses.
