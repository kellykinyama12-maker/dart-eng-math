# Derivative rules from scratch

Runnable companion: [bin/derivative_rules_intuition.dart](../bin/derivative_rules_intuition.dart)
(every number on this page is printed by it) ·
Before this: [limits.md](limits.md), [fundamental-theorem.md](fundamental-theorem.md) ·
Related: [calculus.md](calculus.md) (library API, the rules as a list),
[derivatives.md](derivatives.md) (numerical slopes),
[binomial-from-scratch.md](binomial-from-scratch.md),
[euler-formula.md](euler-formula.md), [series.md](series.md),
[hyperbolic-functions.md](hyperbolic-functions.md)

[calculus.md](calculus.md) lists the rules. This page shows **where each
one comes from**, assuming no maths beyond school algebra, and checks every
rule with a number the script prints.

```sh
dart run bin/derivative_rules_intuition.dart
```

## The one-line version

**Nudge the input by a tiny amount $h$, see how far the output moves, and
divide by $h$.** That ratio is the derivative. Each "rule" is that nudge
worked out once, for one common shape ($x^n$, $e^x$, $\sin x$, $u \cdot v$,
$f(g(x))$, …), so nobody has to redo it. The most important rule, the
chain rule, says **rates multiply**, and a program that applies it
mechanically is backpropagation.

| Shape | Rule | Where it comes from |
|---|---|---|
| constant $c$ | $0$ | a constant never moves |
| $x^n$ | $n x^{n-1}$ | expand $(x + h)^n$, keep the term with one $h$ |
| $e^x$ | $e^x$ | $e$ is *chosen* so this is true |
| $\ln x$ | $\frac{1}{x}$ | inverse of $e^x$: flip the slope |
| $\sin x$, $\cos x$ | $\cos x$, $-\sin x$ | small angles on the unit circle |
| $u v$ | $u v' + v u'$ | a growing rectangle |
| $\frac{u}{v}$ | $\frac{u'v - uv'}{v^2}$ | the product rule, rearranged |
| $f(g(x))$ | $f'(g(x)) \cdot g'(x)$ | gears: rates multiply |

## Symbol cheat sheet

| Symbol | Plain meaning | In code |
|---|---|---|
| $\Delta x$ ("delta x") | a change in $x$; $\Delta$ is Greek capital D, for **D**ifference | `x2 - x1` |
| $h$ | a small nudge to the input (just a conventional letter) | `h = 1e-5` |
| $\frac{\Delta y}{\Delta x}$ | slope between two points: rise over run | `(f(x + h) - f(x)) / h` |
| $\frac{dy}{dx}$ ("dee y by dee x") | the slope at one point: $\frac{\Delta y}{\Delta x}$ as $\Delta x$ shrinks to 0. Leibniz's notation: $d$ is a "tiny $\Delta$" | `slope(f, x)` |
| $f'(x)$ ("f prime of x") | the same derivative, written as a new function. Lagrange's notation | `e.derivative('x')` |
| $f''(x)$, $f'''(x)$ | the derivative of the derivative (second), and so on (third) | `e.derivative('x', 2)` |
| $f^{(n)}(x)$ | the $n$-th derivative (brackets so it isn't read as a power) | `e.derivative('x', n)` |
| $\frac{d^2y}{dx^2}$, $\frac{d^ny}{dx^n}$ | Leibniz's way to write the second and $n$-th derivatives: apply $\frac{d}{dx}$ twice, $n$ times | same |
| $\frac{d}{dx}$ | the *operation* "take the slope with respect to $x$": function in, function out | `.derivative('x')` |
| $\dot y$, $\ddot y$ ("y dot", "y double-dot") | Newton's notation: first and second derivative *with respect to time* | velocity, acceleration |
| $e$ | Euler's number, $2.71828\ldots$ | `math.e`, `math.exp` |
| $\ln x$ | natural logarithm: the power you raise $e$ to, to get $x$ | `math.log(x)` |
| $\arcsin$, $\arctan$ | inverse sine and tangent: "which angle has this sine/tangent?" | `math.asin`, `math.atan` |
| $\sinh$, $\cosh$, $\tanh$ | hyperbolic functions (built from $e^x$ and $e^{-x}$) | `Dual.tanh()` |
| $\approx$ | approximately equal | |

Why three notations? Newton and Leibniz invented calculus separately in the
late 1600s. Newton thought of quantities flowing in time and put a dot over
them. Leibniz thought of ratios of tiny changes and wrote $\frac{dy}{dx}$.
Lagrange, a century later, wanted something compact and used a prime mark.
All three mean the same thing; physicists still use Newton's dots for time.

## 1. Recap: a derivative is $\frac{\Delta y}{\Delta x}$ with a tiny $\Delta x$

Take $y = x^2$ at $x = 3$. Nudge $x$ by $h$, measure the change in $y$, and
divide by $h$:

```dart
double sq(double x) => x * x;
for (final h in [1.0, 0.1, 0.01, 0.001]) {
  final dy = sq(3 + h) - sq(3);
  print('h = $h  Δy/Δx = ${dy / h}');
}
```

```text
h = 1.0    Δy =  7.000000  Δy/Δx = 7.000000
h = 0.1    Δy =  0.610000  Δy/Δx = 6.100000
h = 0.01   Δy =  0.060100  Δy/Δx = 6.010000
h = 0.001  Δy =  0.006001  Δy/Δx = 6.001000
```

The ratio settles on $6$: the slope of $x^2$ at $x = 3$. "Settles on as $h$
shrinks" is a **limit** ([limits.md](limits.md#6-the-derivative-is-a-limit)):

$$\frac{dy}{dx} = \lim_{h \to 0} \frac{f(x + h) - f(x)}{h}$$

The derivative is the speedometer to the function's odometer (see
[fundamental-theorem.md](fundamental-theorem.md)). The script's numeric
checks use the more accurate *central* difference
$\frac{f(x + h) - f(x - h)}{2h}$ with $h = 10^{-5}$, in a helper called
`slope(f, x)`.

## 2. Notation: one function, all its derivatives

You can differentiate the result again. For $y = x^3$:

```dart
final cubic = Expr.parse('x^3');
cubic.derivative('x', 2); // the second derivative
```

```text
order 0: x^3     at x = 2: 8.0
order 1: 3*x^2   at x = 2: 12.0
order 2: 6*x     at x = 2: 12.0
order 3: 6       at x = 2: 6.0
order 4: 0       at x = 2: 0.0
```

In the three notations, line "order 2" reads $\frac{d^2y}{dx^2} = f''(x) =
6x$. The $d^2$ on top and $dx^2$ underneath are not squares of anything;
they record "$\frac{d}{dx}$ applied twice". If $x$ were time $t$, Newton
would write $\ddot y = 6t$.

## 3. Constant and sum rules

Four facts fall straight out of the nudge:

- **A constant** never moves when $x$ is nudged: $\frac{d}{dx}\,7 = 0$.
- **Adding a constant** lifts the whole graph but doesn't tilt it:
  $\frac{d}{dx}(x^2 + 100) = 2x$.
- **A constant multiplier** scales every $\Delta y$, so it scales the slope:
  $\frac{d}{dx}(5x^2) = 5 \cdot 2x$.
- **A sum**: $\Delta(f + g) = \Delta f + \Delta g$, so slopes add:
  $(f + g)' = f' + g'$.

```text
slope of 7          at x = 3: 0.0000
slope of x² + 100   at x = 3: 6.0000
slope of 5·x²       at x = 3: 30.0000
slope of x² + sin x at x = 3: 5.0100   = 6.0000 + (-0.9900)
```

These two rules are why a polynomial can be differentiated one term at a
time.

## 4. Power rule: $\frac{d}{dx}x^n = n x^{n-1}$

Expand $(x + h)^2$ and subtract $x^2$:

$$(x + h)^2 - x^2 = 2xh + h^2 \quad\Rightarrow\quad \frac{\Delta y}{h} = 2x + h \;\to\; 2x$$

Now $(x + h)^3$:

$$(x + h)^3 - x^3 = 3x^2h + 3xh^2 + h^3 \quad\Rightarrow\quad \frac{\Delta y}{h} = 3x^2 + 3xh + h^2 \;\to\; 3x^2$$

The pattern: only the term with **exactly one** $h$ survives. Terms with
$h^2$ or $h^3$ are a small number times a small number, and they vanish
when you divide by $h$ and shrink it. At $x = 3$, $h = 0.001$:

```text
(x+h)² pieces at x = 3, h = 0.001: 2xh = 0.006000  h² = 0.000001
(x+h)³ pieces: 3x²h = 0.027000  3xh² = 0.000009  h³ = 1e-9
```

For any whole $n$, the [binomial theorem](binomial-from-scratch.md#7-the-binomial-theorem-symbol-by-symbol)
says $(x + h)^n = x^n + n x^{n-1} h + (\text{terms with } h^2, h^3, \ldots)$.
There are $n$ ways to choose which bracket supplies the single $h$, which is
where the factor $n$ comes from. So:

$$\frac{d}{dx}x^n = n\,x^{n-1}$$

```text
d/dx x^2 = 2*x
d/dx x^3 = 3*x^2
d/dx x^4 = 4*x^3
d/dx x^5 = 5*x^4
```

The same rule holds for negative and fractional powers, such as
$\frac{1}{x} = x^{-1}$ and $\sqrt{x} = x^{0.5}$. The proof needs more
tools, but the numbers agree:

```text
n = -1.0  at x = 4: numeric -0.062500  n·xⁿ⁻¹ = -0.062500
n =  0.5  at x = 4: numeric 0.250000  n·xⁿ⁻¹ = 0.250000
n =  2.5  at x = 4: numeric 20.000000  n·xⁿ⁻¹ = 20.000000
```

## 5. $e^x$ is its own slope

Exponentials turn addition in the input into multiplication in the
output: $2^{x + h} = 2^x \cdot 2^h$. So for any base $b$:

$$\frac{b^{x + h} - b^x}{h} = b^x \cdot \frac{b^h - 1}{h}$$

The slope is the function itself times a fixed number $\frac{b^h - 1}{h}$
that depends only on the base. Watch that number as $h$ shrinks:

```text
h = 0.1     (2^h−1)/h = 0.71773  (e^h−1)/h = 1.05171  (3^h−1)/h = 1.16123
h = 0.01    (2^h−1)/h = 0.69556  (e^h−1)/h = 1.00502  (3^h−1)/h = 1.10467
h = 0.001   (2^h−1)/h = 0.69339  (e^h−1)/h = 1.00050  (3^h−1)/h = 1.09922
h = 0.0001  (2^h−1)/h = 0.69317  (e^h−1)/h = 1.00005  (3^h−1)/h = 1.09867
```

For base 2 it's about $0.693$, too small. For base 3 it's about $1.099$, too
big. Somewhere between sits the base where the factor is exactly 1. That
base is $e = 2.71828\ldots$, and for it the slope equals the value:

$$\frac{d}{dx}e^x = e^x$$

```text
x = 0.0  e^x = 1.0000  slope = 1.0000
x = 1.0  e^x = 2.7183  slope = 2.7183
x = 2.0  e^x = 7.3891  slope = 7.3891
```

(The numbers $0.693$ and $1.099$ are $\ln 2$ and $\ln 3$, so
$\frac{d}{dx}b^x = b^x \ln b$.) The power series
$e^x = 1 + x + \frac{x^2}{2!} + \frac{x^3}{3!} + \ldots$ shows the same
thing: differentiate term by term with the power rule and each term turns
into the one before it. See
[series.md](series.md#where-power-series-come-from-the-intuition) and
[euler-formula.md](euler-formula.md).

## 6. $\ln x$: the inverse of $e^x$ has slope $\frac{1}{x}$

$y = \ln x$ means exactly $x = e^y$. Swapping the roles of $x$ and $y$
mirrors the graph in the diagonal line $y = x$. A mirror swaps "rise" and
"run", so a slope $m$ becomes $\frac{1}{m}$.

The slope of $e^y$ is $e^y$, which is $x$. So:

$$\frac{d}{dx}\ln x = \frac{1}{x}$$

```text
x =  0.5  slope of ln = 2.0000  1/x = 2.0000
x =  1.0  slope of ln = 1.0000  1/x = 1.0000
x =  2.0  slope of ln = 0.5000  1/x = 0.5000
x = 10.0  slope of ln = 0.1000  1/x = 0.1000
```

That's why log-scaled metrics flatten out: each extra unit of $x$ adds
less and less to $\ln x$.

## 7. $\sin$ and $\cos$ from small angles

Angles here are in **radians**: an angle of $h$ radians cuts an arc of
length $h$ on a circle of radius 1. For a tiny angle, that arc is almost a
straight vertical line, so its height, $\sin h$, is almost $h$. The
horizontal position, $\cos h$, has hardly moved from 1:

$$\sin h \approx h, \qquad \cos h \approx 1 \quad (\text{more precisely } 1 - \tfrac{h^2}{2})$$

```text
h = 0.1    sin(h)/h = 0.998334  (cos h − 1)/h = -0.049958
h = 0.01   sin(h)/h = 0.999983  (cos h − 1)/h = -0.005000
h = 0.001  sin(h)/h = 1.000000  (cos h − 1)/h = -0.000500
```

Plug those into the angle-addition formula:

$$\sin(x + h) = \sin x \cos h + \cos x \sin h \approx \sin x + h\cos x$$

So $\Delta y \approx h \cos x$ and the slope of $\sin x$ is $\cos x$. The
same step with $\cos(x + h) = \cos x \cos h - \sin x \sin h$ gives
$\frac{d}{dx}\cos x = -\sin x$.

```text
x = 0.5  slope of sin = 0.8776 (cos = 0.8776)  slope of cos = -0.4794 (−sin = -0.4794)
x = 1.0  slope of sin = 0.5403 (cos = 0.5403)  slope of cos = -0.8415 (−sin = -0.8415)
x = 2.0  slope of sin = -0.4161 (cos = -0.4161)  slope of cos = -0.9093 (−sin = -0.9093)
```

Picture a point going round the circle: its velocity is always at right
angles to its position, which is why sin's slope is cos and cos's slope is
minus sin. In degrees every slope would carry an awkward extra factor
$\frac{\pi}{180}$; radians are chosen to make it 1.

## 8. Product rule: a growing rectangle

A resizable UI panel is $u$ wide and $v$ tall, so its area is $A = uv$.
Grow both a little:

$$(u + du)(v + dv) = uv + u\,dv + v\,du + du\,dv$$

```
 ┌───────────────┬──────┐
 │               │      │
 │      u·v      │ v·du │
 │               │      │
 ├───────────────┼──────┤
 │     u·dv      │du·dv │
 └───────────────┴──────┘
```

The new area is the old rectangle, two thin strips and a tiny corner. The
corner is tiny × tiny, so it vanishes faster than the strips. Let the
panel be 4 cm by 3 cm, with width growing at 0.5 cm/s and height at
0.2 cm/s:

```text
dt = 1.0   u·dv = 0.80000  v·du = 1.50000  du·dv = 0.10000  ΔA/dt = 2.40000
dt = 0.1   u·dv = 0.08000  v·du = 0.15000  du·dv = 0.00100  ΔA/dt = 2.31000
dt = 0.01  u·dv = 0.00800  v·du = 0.01500  du·dv = 0.00001  ΔA/dt = 2.30100
rule: u·v′ + v·u′ = 2.30000 cm²/s
```

$$\frac{d}{dx}(uv) = u\,\frac{dv}{dx} + v\,\frac{du}{dx}$$

```text
d/dx x^2*sin(x) = 2*x*sin(x) + x^2*cos(x)
```

## 9. Quotient rule: the product rule in disguise

If $q = \frac{u}{v}$ then $u = q\,v$. Apply the product rule to that:
$u' = q'v + qv'$. Solve for $q'$ and replace $q$ with $\frac{u}{v}$:

$$q' = \frac{u' - q\,v'}{v} = \frac{u'v - uv'}{v^2}$$

Example: a batch job finishes $t^2$ items in $t + 1$ seconds, so its
throughput is $q(t) = \frac{t^2}{t + 1}$. Here $u = t^2$, $u' = 2t$,
$v = t + 1$, $v' = 1$:

```text
q(t) = t²/(t + 1) at t = 3: numeric 0.9375  (u′v − uv′)/v² = 0.9375
d/dx x^2/(x + 1) = (2*x*(x + 1) - x^2)/(x + 1)^2
```

A memory aid: "low d-high minus high d-low, over low squared".

## 10. Chain rule: rates multiply

Three gears: B turns 3 times for each turn of A, and C turns 2 times for
each turn of B. Then C turns $3 \times 2 = 6$ times per turn of A. Units
work the same way. Cloud egress costs £0.09 per GB and a service sends
40 GB per hour:

```text
£/GB × GB/hour = 0.09 × 40.0 = 3.60 £/hour
```

That's the chain rule. If $y$ depends on $u$, and $u$ depends on $x$:

$$\frac{dy}{dx} = \frac{dy}{du}\cdot\frac{du}{dx}$$

Leibniz's notation makes it look like cancelling $du$, which is a good
memory aid (and the nudge argument shows why: a nudge $dx$ causes
$du \approx u'\,dx$, which causes $dy \approx y'\,du$).

Example: $y = \sin(x^2)$. Call the inside $u = x^2$. The outer function
$\sin u$ has slope $\cos u = \cos(x^2)$; the inner one has slope $2x$.

```text
y = sin(x²) at x = 1.5: dy/du = -0.6282  du/dx = 3.0000  product = -1.8845
numeric slope = -1.8845  Dual autodiff = -1.8845
d/dx sin(x^2) = 2*x*cos(x^2)
```

`Dual` (forward-mode autodiff, in `lib/autodiff.dart`) carries a value and
its slope together through every operation, applying the chain rule at
each step:

```dart
derivativeAt((x) => (x * x).sin(), 1.5); // -1.8845
```

## 11. Successive derivatives: velocity, acceleration, jerk

A sprite slides along a track; its position in pixels after $t$ seconds is
$s(t) = t^3 - 6t^2 + 9t$. Differentiate repeatedly:

| Derivative | Name | Leibniz | Newton |
|---|---|---|---|
| $s$ | position | $s$ | $s$ |
| $s'$ | velocity | $\frac{ds}{dt}$ | $\dot s$ |
| $s''$ | acceleration | $\frac{d^2s}{dt^2}$ | $\ddot s$ |
| $s'''$ | jerk | $\frac{d^3s}{dt^3}$ | |

```text
position     t^3 - 6*t^2 + 9*t    t=0..3: [0.0, 4.0, 2.0, 0.0]
velocity     3*t^2 - 12*t + 9     t=0..3: [9.0, 0.0, -3.0, 0.0]
acceleration 6*t - 12             t=0..3: [-12.0, -6.0, 0.0, 6.0]
jerk         6                    t=0..3: [6.0, 6.0, 6.0, 6.0]
```

At $t = 1$ the velocity is 0: the sprite stops and reverses. At $t = 2$
acceleration is 0: it stops speeding up backwards and starts braking.
Jerk is the rate of change of acceleration. Animation easing curves and
lift (elevator) controllers limit jerk because sudden changes in
acceleration feel harsh.

## 12. Implicit differentiation: the slope of a circle

A circular hit-box of radius 5 is $x^2 + y^2 = 25$. That isn't
"$y = \ldots$", and solving for $y$ gives two halves with a $\pm$. Instead,
differentiate **both sides** with respect to $x$, treating $y$ as some
unknown function of $x$. By the chain rule, $\frac{d}{dx}y^2 = 2y \cdot
\frac{dy}{dx}$:

$$2x + 2y\frac{dy}{dx} = 0 \quad\Rightarrow\quad \frac{dy}{dx} = -\frac{x}{y}$$

```text
at (3, 4): −x/y = -0.7500  numeric (top half) = -0.7500
at (0, 5): −x/y = 0.0000  (flat at the top)
```

The answer uses both $x$ and $y$, which is fine: you know the point you're
at. This is useful for collision normals and for any curve described by
an equation rather than a formula.

## 13. Parametric curves: a sprite's path

Game paths are often given as two functions of time, $x(t)$ and $y(t)$.
Take $x = t^2$, $y = t^3 - 3t$. The slope of the path is "how fast $y$
changes" divided by "how fast $x$ changes", because the $dt$ cancels:

$$\frac{dy}{dx} = \frac{dy/dt}{dx/dt} = \frac{3t^2 - 3}{2t}$$

```text
t = 1.0  point (1.0, -2.0)  (dy/dt)/(dx/dt) = 0.0000  Δy/Δx = 0.0000
t = 2.0  point (4.0, 2.0)  (dy/dt)/(dx/dt) = 2.2500  Δy/Δx = 2.2500
t = 3.0  point (9.0, 18.0)  (dy/dt)/(dx/dt) = 4.0000  Δy/Δx = 4.0000
```

The right-hand column measures the chord between two nearby points on
the path. The direction of travel at time $t$ is the vector
$(\frac{dx}{dt}, \frac{dy}{dt})$; that's what you'd use to rotate the
sprite to face where it's going.

## 14. Logarithmic differentiation: $x^x$

$y = x^x$ breaks both rules so far: the power rule needs a fixed exponent,
and the $e^x$ rule needs a fixed base. Take $\ln$ of both sides first, since
logs turn powers into products:

$$\ln y = x \ln x$$

Differentiate both sides (chain rule on the left, product rule on the
right):

$$\frac{1}{y}\frac{dy}{dx} = \ln x + 1 \quad\Rightarrow\quad \frac{dy}{dx} = x^x(\ln x + 1)$$

```text
x = 1.0  x^x = 1.0000  x^x(ln x + 1) = 1.0000  numeric = 1.0000  Dual = 1.0000
x = 2.0  x^x = 4.0000  x^x(ln x + 1) = 6.7726  numeric = 6.7726  Dual = 6.7726
x = 3.0  x^x = 27.0000  x^x(ln x + 1) = 56.6625  numeric = 56.6625  Dual = 56.6625
```

The same trick tidies up long products and quotients: the log turns them
into sums, which are easy to differentiate term by term.

## 15. Inverse functions and hyperbolic functions

Section 6 used the general fact: **the slope of an inverse is 1 over the
slope**. If $y = f(x)$ has slope $m$ at a point, the mirrored graph
$x = f^{-1}(y)$ has slope $\frac{1}{m}$ at the matching point.

- $y = \arcsin x$ means $x = \sin y$, whose slope is $\cos y =
  \sqrt{1 - \sin^2 y} = \sqrt{1 - x^2}$. Flip it:
  $\frac{d}{dx}\arcsin x = \frac{1}{\sqrt{1 - x^2}}$.
- $y = \arctan x$ means $x = \tan y$, whose slope is $1 + \tan^2 y =
  1 + x^2$. Flip it: $\frac{d}{dx}\arctan x = \frac{1}{1 + x^2}$.

```text
arcsin at 0.5: numeric 1.1547  1/√(1 − x²) = 1.1547
arctan at 0.5: numeric 0.8000  1/(1 + x²) = 0.8000
sin at y = asin(0.5): slope 0.8660  → inverse slope 1/that = 1.1547
```

The **hyperbolic functions** $\sinh x = \frac{e^x - e^{-x}}{2}$ and
$\cosh x = \frac{e^x + e^{-x}}{2}$ are built from $e^x$ and $e^{-x}$ (see
[hyperbolic-functions.md](hyperbolic-functions.md)). Since $e^x$ is its
own slope and $e^{-x}$ has slope $-e^{-x}$ (chain rule), the derivatives
swap with no minus sign: $\sinh' = \cosh$, $\cosh' = \sinh$. The quotient
rule then gives $\tanh' = 1 - \tanh^2$, the formula every neural-network
library uses for its tanh activation.

```text
sinh at 1: slope 1.5431  cosh = 1.5431
cosh at 1: slope 1.1752  sinh = 1.1752
tanh at 1: slope 0.4200  1 − tanh² = 0.4200  Dual = 0.4200
```

## 16. Applications

### Tangents and normals

The **tangent** at $x = a$ is the straight line that touches the curve
there with the same slope: $y = f(a) + f'(a)(x - a)$. The **normal** is
at right angles to it, with slope $-\frac{1}{f'(a)}$ (used for lighting,
reflections and bounces). For $f(x) = x^3 - 3x$ at $x = 2$:

```text
f(x) = x^3 - 3*x   f′(x) = 3*x^2 - 3   f″(x) = 6*x
at x = 2: f = 2.0  slope = 9.0  tangent y = 9x − 16  normal slope = -0.1111
```

### Turning points and the second-derivative test

At the top of a hill or the bottom of a valley the slope is 0. Solve
$f'(x) = 3x^2 - 3 = 0$ to get $x = \pm 1$. To tell hill from valley, look
at $f''$, the slope of the slope. If $f'' > 0$ the slope is increasing:
the curve bends upwards like a cup, so it's a **minimum**. If $f'' < 0$ it
bends down like a cap: a **maximum**.

```text
turning point x = -1.0: f′ = 0.0  f″ = -6.0  → maximum, f = 2.0
turning point x =  1.0: f′ = 0.0  f″ = 6.0  → minimum, f = -2.0
```

(If $f'' = 0$ the test can't decide; look at nearby values instead.)
Gradient descent is this idea run as a loop: step against the slope until
it's 0.

### Small changes and error propagation

Near a point a curve is almost its tangent, so

$$\Delta y \approx f'(x)\,\Delta x$$

A sensor measures a ball's radius as 5 cm, give or take 0.02 cm. How
uncertain is the volume $V = \frac{4}{3}\pi r^3$? With $V' = 4\pi r^2$:

```text
V = 4/3·πr³, r = 5 ± 0.02: ΔV ≈ 4πr²·Δr = 6.2832  exact = 6.3084  (1.20 % = 3 × 0.40 %)
```

A 0.4 % error in $r$ becomes a 1.2 % error in $V$: the power 3 triples the
relative error. That's the power rule turned into a rule of thumb.

## 17. Backprop is the chain rule, applied mechanically

One artificial neuron with weight $w$ and bias $b$ takes input $x = 2$,
should output $y = 1$, and is scored by a squared-error loss:

$$z = wx + b, \qquad p = \sigma(z) = \frac{1}{1 + e^{-z}}, \qquad L = (p - y)^2$$

Training needs $\frac{dL}{dw}$: how the loss reacts to nudging $w$. The
chain rule links the three steps:

$$\frac{dL}{dw} = \frac{dL}{dp}\cdot\frac{dp}{dz}\cdot\frac{dz}{dw} = 2(p - y)\cdot p(1 - p)\cdot x$$

```text
by hand: dL/dp = -0.7551  dp/dz = 0.2350  dz/dw = 2.0  dz/db = 1
by hand: dL/dw = -0.3549  dL/db = -0.1774
GradNode: loss = 0.1425  dL/dw = -0.3549  dL/db = -0.1774
```

`GradNode` (reverse-mode autodiff) records each operation and its local
slope while computing forwards, then `backward()` walks the record in
reverse, multiplying local slopes. That's backpropagation: no new maths,
just the chain rule done by a loop.

```dart
final g = gradientAt((v) {
  final p = (v[0] * 2.0 + v[1]).sigmoid(); // v = [w, b]
  return (p - 1.0).pow(2);
}, [0.3, -0.1]);
// g.gradient == [dL/dw, dL/db]
```

Finally, every rule on this page checked three independent ways at
$x = 1.2$: `Expr.derivative` (symbolic rules), `Dual` (forward autodiff)
and a central difference (pure nudging):

```text
f(x)            symbolic      Dual   numeric
x^4              6.91200   6.91200   6.91200
exp(x)           3.32012   3.32012   3.32012
ln(x)            0.83333   0.83333   0.83333
sin(x)           0.36236   0.36236   0.36236
cos(x)          -0.93204  -0.93204  -0.93204
x^2*exp(x)      12.74925  12.74925  12.74925
sin(x)/x        -0.34528  -0.34528  -0.34528
sqrt(1 + x^2)    0.76822   0.76822   0.76822
tanh(x)          0.30502   0.30502   0.30502
```

## Why developers care

| Where | Which rule does the work |
|---|---|
| Machine learning (PyTorch, JAX, TensorFlow) | backprop is the chain rule; activation slopes ($\sigma' = \sigma(1 - \sigma)$, $\tanh' = 1 - \tanh^2$) are precomputed rules |
| Game physics, animation | successive derivatives (velocity, acceleration, jerk); parametric slopes to orient sprites; normals for bounces |
| Graphics, CAD | tangents and normals of curves and surfaces for lighting; implicit differentiation for shapes given by equations |
| Optimisation, autoscaling, pricing | turning points and the second-derivative test find minimum cost and maximum throughput |
| Measurement, monitoring, finance | $\Delta y \approx f'(x)\Delta x$ propagates sensor or estimate errors into results |
| Computer algebra, compilers | symbolic differentiation is the rule table applied recursively over an expression tree, like `Expr.derivative` |

## Exercises

Try each by hand first, then check with the script's "Exercise answers"
section.

**1.** A request-cost model is $c(x) = 4x^3 - 2x + 7$. What is $c'(2)$?

<details><summary>Answer</summary>

Power rule term by term, constant rule for the 7: $c'(x) = 12x^2 - 2$, so
$c'(2) = 48 - 2 = 46$.

```text
E1  d/dx (4x³ − 2x + 7) at x = 2 = 46.0
```

</details>

**2.** Differentiate $f(x) = x^2 e^x$ and evaluate at $x = 1$.

<details><summary>Answer</summary>

Product rule with $u = x^2$, $v = e^x$: $f' = 2x\,e^x + x^2 e^x =
(2x + x^2)e^x$. At $x = 1$: $3e \approx 8.1548$.

```text
E2  d/dx (x²·e^x) at x = 1 = (2x + x²)e^x = 8.1548  Dual = 8.1548
```

</details>

**3.** A diagonal drag of $n$ pixels across and 1 pixel down has length
$L(n) = \sqrt{1 + n^2}$. How fast does $L$ grow with $n$ at $n = 3$?

<details><summary>Answer</summary>

Chain rule with $u = 1 + n^2$: $\frac{dL}{du} = \frac{1}{2\sqrt{u}}$ and
$\frac{du}{dn} = 2n$, so $L'(n) = \frac{n}{\sqrt{1 + n^2}}$. At $n = 3$:
$\frac{3}{\sqrt{10}} \approx 0.9487$.

```text
E3  d/dn √(1 + n²) at n = 3 = n/√(1 + n²) = 0.9487  Dual = 0.9487
```

</details>

**4.** Use the quotient rule on $f(x) = \frac{x}{1 + x^2}$ at $x = 2$.

<details><summary>Answer</summary>

$u = x$, $u' = 1$, $v = 1 + x^2$, $v' = 2x$:
$f' = \frac{(1 + x^2) - 2x^2}{(1 + x^2)^2} = \frac{1 - x^2}{(1 + x^2)^2}$.
At $x = 2$: $\frac{-3}{25} = -0.12$.

```text
E4  d/dx x/(1 + x²) at x = 2 = (1 − x²)/(1 + x²)² = -0.1200  numeric = -0.1200
```

</details>

**5.** Running $n$ servers costs $n$ units, and queueing delay costs
$\frac{400}{n}$ units, so $C(n) = n + \frac{400}{n}$. Which $n$ minimises
the total? Prove it's a minimum.

<details><summary>Answer</summary>

$C'(n) = 1 - \frac{400}{n^2} = 0$ gives $n^2 = 400$, $n = 20$.
$C''(n) = \frac{800}{n^3}$, which is $0.1 > 0$ at $n = 20$: a minimum.
The cost there is $20 + 20 = 40$.

```text
E5  C(n) = n + 400/n: C′ = 0 at n = 20.0  C″(20) = 0.10 > 0 (minimum)  C(20) = 40.0
```

</details>

**6.** An elliptical hit-box is $\frac{x^2}{16} + \frac{y^2}{9} = 1$. Find
the slope of its top edge at $x = 2$ without solving for $y$ first.

<details><summary>Answer</summary>

Differentiate both sides: $\frac{2x}{16} + \frac{2y}{9}\frac{dy}{dx} = 0$,
so $\frac{dy}{dx} = -\frac{9x}{16y}$. At $x = 2$ the top point has
$y = 3\sqrt{1 - \frac{4}{16}} \approx 2.5981$, so the slope is about
$-0.4330$.

```text
E6  x²/16 + y²/9 = 1 at x = 2: y = 2.5981  dy/dx = −9x/(16y) = -0.4330  numeric = -0.4330
```

</details>

**7.** A projectile in a game follows $x = 12t$, $y = 20t - 4.9t^2$. What
is the slope of its path at $t = 1$, and when does it reach the top?

<details><summary>Answer</summary>

$\frac{dy}{dx} = \frac{dy/dt}{dx/dt} = \frac{20 - 9.8t}{12}$. At $t = 1$:
$\frac{10.2}{12} = 0.85$. The top is where the path is flat,
$20 - 9.8t = 0$, so $t \approx 2.0408$ s.

```text
E7  x = 12t, y = 20t − 4.9t²: slope at t = 1 = (20 − 9.8)/12 = 0.8500  top at t = 2.0408 s
```

</details>

**8.** Where does $x^x$ (for $x > 0$) have its lowest value, and what is it?

<details><summary>Answer</summary>

From section 14, $\frac{d}{dx}x^x = x^x(\ln x + 1)$. Since $x^x > 0$, the
slope is 0 only when $\ln x = -1$, i.e. $x = \frac{1}{e} \approx 0.3679$.
The slope changes from negative to positive there, so it's a minimum:
$(1/e)^{1/e} \approx 0.6922$.

```text
E8  d/dx x^x = 0 when ln x = −1: x = 1/e = 0.3679  minimum x^x = 0.6922
```

</details>

## Recap

1. A derivative is $\frac{\Delta y}{\Delta x}$ with a tiny $\Delta x$.
   $\frac{dy}{dx}$ (Leibniz), $f'(x)$ (Lagrange) and $\dot y$ (Newton) are
   three spellings of it.
2. **Constants** have slope 0; **sums** differentiate term by term.
3. **Power rule** $n x^{n-1}$: only the single-$h$ term of $(x + h)^n$
   survives.
4. **$e^x$** is its own slope by the choice of $e$; **$\ln x$** has slope
   $\frac{1}{x}$ because inverses flip slopes.
5. **$\sin' = \cos$, $\cos' = -\sin$** from $\sin h \approx h$ and
   $\cos h \approx 1$ in radians.
6. **Product rule** from a growing rectangle; **quotient rule** from the
   product rule.
7. **Chain rule**: rates multiply. Implicit, parametric, logarithmic and
   inverse-function derivatives are all the chain rule in different
   clothes.
8. Uses: tangents and normals, turning points ($f' = 0$, sign of $f''$),
   error propagation ($\Delta y \approx f'\Delta x$), and backprop, which is
   the chain rule run by a loop.
