# The fundamental theorem of calculus from scratch

Runnable companion: [bin/fundamental_theorem_intuition.dart](../bin/fundamental_theorem_intuition.dart)
(every number on this page is printed by it) ·
Related: [integration.md](integration.md) (integration as running totals),
[derivatives.md](derivatives.md), [calculus.md](calculus.md) (library API)

No calculus is assumed. By the end, this line should read like code:

$$\int_a^b f(t)\,dt = F(b) - F(a)\quad\text{where } F'(t) = f(t)$$

```sh
dart run bin/fundamental_theorem_intuition.dart
```

## The one-line version

A car has two dials: the **speedometer** (a *rate*: metres per second) and
the **odometer** (a *running total*: metres so far). The fundamental
theorem of calculus says the two dials are tied together:

1. **The speedometer reads how fast the odometer is changing.**
2. **Distance on a trip = odometer at the end − odometer at the start.**

You already believe both statements. Everything else on this page is
notation for them, plus the reason they work. In programmer terms:
**differences and prefix sums undo each other.**

| Car | Code | Calculus name | Symbol |
|---|---|---|---|
| speedometer | `speed[k]`, a rate | derivative | $f$, $F'$, $\frac{dF}{dt}$ |
| odometer | `odometer[k]`, a prefix sum | integral, antiderivative | $F$, $\int f\,dt$ |
| trip distance | `odometer[j] - odometer[i]` | definite integral | $\int_a^b f(t)\,dt = F(b) - F(a)$ |

## Symbol cheat sheet

| Symbol | Read as | Plain meaning | In code |
|---|---|---|---|
| $\Delta$ | "delta", change in | difference between two readings: $\Delta x = x_2 - x_1$ | `x2 - x1` |
| $\frac{\Delta y}{\Delta x}$ | "change in y over change in x" | slope between two points | `(y2 - y1) / (x2 - x1)` |
| $d$ | a *tiny* $\Delta$ | a change so small it's shrunk towards 0 | a small `h` or `dt` |
| $\frac{dy}{dx}$ | "dee y by dee x" | the slope at a single point: the **derivative** | `(f(x + h) - f(x)) / h`, small `h` |
| $f'(x)$ | "f prime of x" | the same derivative, shorter notation | same |
| $\frac{d}{dx}$ | "the derivative of…" | an operation: function in, slope function out | `Expr.derivative('x')` |
| $\int$ | "integral", a stretched **S** for **Sum** | add up many tiny pieces | a `for` loop with `+=` |
| $dt$ (inside $\int$) | the width of each tiny piece | the loop's step size | `dt` |
| $\int_a^b \dots dt$ | "integral from a to b" | sum from $t = a$ to $t = b$ | `for (t = a; t < b; t += dt)` |
| $t$ inside $\int$ | a dummy variable | the loop variable; its name doesn't matter | `t` in `for (var t…)` |
| $F$ | capital of $f$ | the running total (odometer) of the rate $f$ | `odometer` |
| $F(b) - F(a)$ | | odometer at the end minus odometer at the start | `odometer[j] - odometer[i]` |
| $\big[F(t)\big]_a^b$ | "F evaluated from a to b" | shorthand for $F(b) - F(a)$ | |
| $+\,C$ | "plus a constant" | the odometer's starting reading; it cancels in subtractions | |
| $\lim_{h\to0}$ | "limit as h goes to 0" | what the answer settles to as $h$ shrinks | run with smaller `h` and watch |

Two notations for the derivative exist because two people invented calculus
at the same time. Leibniz wrote $\frac{dy}{dx}$ (a fraction of tiny
changes) and Newton wrote $\dot y$; Lagrange later wrote $f'$. They all mean
the same thing.

## 1. Arrays first: you already know the theorem

```dart
final speed = [3.0, 5.0, 8.0, 8.0, 6.0, 2.0, 0.0, 4.0]; // metres in each second
final odometer = [0.0];
for (final s in speed) odometer.add(odometer.last + s);  // running total
```

```text
speed      = [3.0, 5.0, 8.0, 8.0, 6.0, 2.0, 0.0, 4.0]
odometer   = [0.0, 3.0, 8.0, 16.0, 24.0, 30.0, 32.0, 32.0, 36.0]   (running total)
differences of odometer = [3.0, 5.0, 8.0, 8.0, 6.0, 2.0, 0.0, 4.0]   (speed again)
distance in seconds 2..5: loop over speeds = 24.0, odometer[6] − odometer[2] = 24.0
```

Both halves of the theorem are right there:

1. **Taking differences of the running total gives back the rate.** That
   will become "the derivative of the integral is the original function".
2. **A range total is one subtraction of two running totals.** That will
   become $\int_a^b f = F(b) - F(a)$. It's the prefix-sum trick from coding
   interviews: precompute once, then answer any range query in $O(1)$.

## 2. Why the subtraction works: the middle cancels

Write a trip's distance as the sum of each second's change in the odometer:

$$(F_1 - F_0) + (F_2 - F_1) + (F_3 - F_2) + \dots + (F_n - F_{n-1})$$

Every middle reading appears once with $+$ and once with $-$, so they all
cancel, leaving $F_n - F_0$. This is called a **telescoping sum** (it
collapses like a pocket telescope):

```text
F = [10.0, 13.0, 11.0, 20.0, 26.0]
steps F[k] − F[k−1] = [3.0, -2.0, 9.0, 6.0]
sum of steps = 16.0   last − first = 16.0
```

**That cancellation is the entire proof of the fundamental theorem.** The
rest is shrinking the steps from "one second" to "infinitely small".

## 3. Shrinking the steps: where $\frac{dy}{dx}$ comes from

Real speed changes continuously, not once per second. To handle that, shrink
the step. **Slope** is change in output divided by change in input,
$\frac{\Delta y}{\Delta x}$. For $y = x^3$ near $x = 2$:

```text
Δx = 1.0     Δy =  19.000000  Δy/Δx = 19.000000
Δx = 0.1     Δy =   1.261000  Δy/Δx = 12.610000
Δx = 0.01    Δy =   0.120601  Δy/Δx = 12.060100
Δx = 0.0001  Δy =   0.001200  Δy/Δx = 12.000600
```

As $\Delta x$ shrinks, the ratio settles to **12**. That settled value is
the **derivative**, the slope *at* the point. Leibniz wrote it with $d$
("a vanishingly small $\Delta$") in place of $\Delta$:

$$\frac{dy}{dx} = \lim_{\Delta x\to0}\frac{\Delta y}{\Delta x}$$

So $\frac{dy}{dx}$ isn't a mysterious symbol. It's literally "change in $y$
divided by change in $x$, with very small changes". (Shrinking too far in
floating point causes trouble; see [derivatives.md](derivatives.md).)

The same move turns the speed array into a **rate function** $f(t)$, and
the running-total loop into the **integral**:

$$\sum_k f(t_k)\,\Delta t \quad\xrightarrow{\;\Delta t\ \to\ 0\;}\quad \int_a^b f(t)\,dt$$

$\int$ is a tall **S** for **sum**, and $dt$ is the tiny step. Nothing else
changes. ([integration.md](integration.md) shows this loop converging.)

## 4. Part 1: the running total's slope is the rate

Define the running total up to $x$, the odometer reading at time $x$:

$$A(x) = \int_0^x f(t)\,dt$$

The letter $t$ is just the loop variable, the time of each tiny piece. $x$
is where the loop stops. They need different names for the same reason you
can't write `for (var x = 0; x < x; …)`.

Now nudge $x$ forward by a sliver $h$. The running total gains one more
thin piece of width $h$ and height about $f(x)$:

$$A(x + h) - A(x) \approx f(x)\cdot h \quad\Longrightarrow\quad \frac{A(x+h) - A(x)}{h} \approx f(x)$$

As $h$ shrinks the approximation becomes exact, so

$$\boxed{\frac{d}{dx}\int_0^x f(t)\,dt = f(x)}$$

"The odometer changes exactly as fast as the speedometer says." The script
builds $A$ with a 100,000-step loop for a traffic rate
$f(t) = 2 + \sin t$, then measures its slope:

```text
x = 1.0  A(x) = 2.4597  slope of A = 2.8415  rate r(x) = 2.8415
x = 2.0  A(x) = 5.4161  slope of A = 2.9093  rate r(x) = 2.9093
x = 4.0  A(x) = 9.6536  slope of A = 1.2432  rate r(x) = 1.2432
```

## 5. Part 2: any total is one subtraction

Suppose you know **any** function $F$ whose slope is the rate, $F' = f$. It
works as an odometer. Chop $[a, b]$ into tiny steps of $dt$. In each step,
$F$ changes by about $\text{slope} \times \text{step} = f(t)\,dt$. Add up
all the steps and the telescoping sum from section 2 collapses:

$$\int_a^b f(t)\,dt = \sum \underbrace{f(t)\,dt}_{\approx\ \text{change in }F} = \sum\big(F(t + dt) - F(t)\big) = F(b) - F(a)$$

$$\boxed{\int_a^b f(t)\,dt = F(b) - F(a)}$$

Example: the rate $f(t) = 3t^2$. Section 3 found that $t^3$ has slope 12 at
$t = 2$, which is $3\cdot2^2$. So $F(t) = t^3$ works, and the total from 1
to 2 is $2^3 - 1^3 = 7$:

```text
loop with dt = 0.1   -> 6.555000
loop with dt = 0.01  -> 6.955050
loop with dt = 0.001 -> 6.995500
F(2) − F(1)               -> 7.0
```

The loop creeps towards 7 with ever more work; the subtraction gets 7
exactly, in $O(1)$. **That's why the theorem matters: it replaces an
infinite sum with one subtraction**, just as prefix sums replace an $O(n)$
loop.

### Where "+ C" comes from

$t^3$ isn't the only function with slope $3t^2$; so are $t^3 + 100$ and
$t^3 - 42$. Adding a constant shifts the curve up without changing its
slope, like an odometer that didn't start at 0. Textbooks write the
antiderivative as $F(t) + C$ to say "any starting reading". For totals it
never matters, because it cancels:

```text
with C =   0.0: (F + C)(2) − (F + C)(1) = 7.0
with C = 100.0: (F + C)(2) − (F + C)(1) = 7.0
with C = -42.0: (F + C)(2) − (F + C)(1) = 7.0
```

### In the library

```dart
final r = Expr.parse('3*t^2');
r.antiderivative('t');           // t^3         (find an odometer F)
r.antiderivative('t').derivative('t'); // 3*t^2   (check: its slope is the rate)
r.definiteIntegral('t', 1, 2);   // 7.0         (F(2) − F(1))
```

Finding $F$ is the hard part: it's differentiation run backwards, and for
some rates (like the bell curve $e^{-t^2}$) no formula exists at all. Then
you fall back to the loop, or something smarter. See
[integration.md](integration.md#4-antiderivatives-undoing-differentiation).

## 6. You already use it

### Prometheus counters: `rate()` and `increase()`

A Prometheus **counter** such as `http_requests_total` is an odometer. It
only goes up, and it's scraped every so often. The query functions are the
two halves of the theorem:

| PromQL | Car | Theorem |
|---|---|---|
| `http_requests_total` | odometer | running total $F$ |
| `rate(http_requests_total[5m])` | speedometer | derivative $F' = f$, as $\frac{\Delta F}{\Delta t}$ |
| `increase(http_requests_total[1h])` | trip distance | $F(\text{now}) - F(\text{1h ago})$ |

```text
increase over minutes 15..45: counter[45] − counter[15] = 3360   summing per-minute events = 3360
rate at minute 30 ≈ (counter[31] − counter[29]) / 2 = 116.0 requests/min
```

That's why metrics systems store counters instead of individual events:
any window's total is one subtraction, and a missed scrape loses nothing.
The total is still in the next reading.

### Probability: CDF(b) − CDF(a)

A probability **density** says how likely each moment is: a rate. The
**CDF** (cumulative distribution function) is its running total, i.e. "the
probability it has happened by time $t$". So

$$P(a < T < b) = \int_a^b \text{density}(t)\,dt = \text{CDF}(b) - \text{CDF}(a)$$

For the time until the next request at 2 per second on average:

```text
area under the density from 0.25 to 1.0 = 0.471195   CDF(b) − CDF(a) = 0.471195
```

Every "percentage of requests between 100 ms and 300 ms" from a latency
histogram is this subtraction.

### More places

| Where | Running total | Rate | Range = subtraction |
|---|---|---|---|
| Image processing (summed-area tables, Viola–Jones face detection) | 2D prefix sums of pixels | pixel values | any rectangle's sum in 4 lookups |
| Databases, analytics | cumulative sums, window functions | per-row values | range aggregates in $O(1)$ |
| Physics engines | position | velocity | displacement $= x(t_2) - x(t_1)$ |
| Billing, energy meters | the meter reading | usage per hour | the bill $=$ reading now $-$ reading last month |
| Git, event sourcing | the state | the commits/events | diff between two snapshots |

## Recap

1. **Rate vs running total**: speedometer vs odometer, `speed[]` vs
   `prefix[]`, $f$ vs $F$.
2. **Differences and prefix sums undo each other.** That's the whole
   theorem for arrays, and the telescoping sum proves it.
3. $\frac{dy}{dx}$ is $\frac{\Delta y}{\Delta x}$ with tiny changes;
   $\int \dots dt$ is $\sum \dots \Delta t$ with tiny steps.
4. **Part 1**: the slope of the running total is the rate:
   $\frac{d}{dx}\int_0^x f(t)\,dt = f(x)$.
5. **Part 2**: any total is one subtraction: $\int_a^b f\,dt = F(b) - F(a)$
   for any $F$ with $F' = f$; the "$+C$" cancels.
6. You use it every time you query `increase()`, subtract two CDF values,
   or use a prefix sum.
