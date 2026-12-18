# Integration techniques and applications from scratch

Runnable companion: [bin/integration_applications_intuition.dart](../bin/integration_applications_intuition.dart)
(every number on this page is printed by it) ·
Before this: [integration.md](integration.md) (integrals as running
totals) → [fundamental-theorem.md](fundamental-theorem.md) (why
$F(b) - F(a)$ works) ·
Related: [calculus.md](calculus.md#4-integrals-totals-from-rates) (library
API), [laplace.md](laplace.md) (partial fractions),
[derivatives.md](derivatives.md)

No maths background is assumed beyond those two pages. By the end, these
lines should read like code:

$$\bar{f} = \frac{1}{b-a}\int_a^b f\,dx \qquad f_{\text{rms}} = \sqrt{\frac{1}{b-a}\int_a^b f^2\,dx} \qquad V = \pi\int_a^b f(x)^2\,dx \qquad \bar{x} = \frac{\int x\,dA}{\int dA}$$

```sh
dart run bin/integration_applications_intuition.dart
```

## The one-line version

**Every application is the same loop: chop the thing into thin strips,
work out what one strip contributes, and add the strips up.** Only the
"what one strip contributes" line changes:

| Question | One strip contributes | Integral |
|---|---|---|
| Area between two curves | its height gap × width | $\int \lvert f - g\rvert\,dx$ |
| Average level | its height × width, then divide by the total width | $\frac{1}{b-a}\int f\,dx$ |
| Volume of a spun shape | a coin: $\pi r^2$ × thickness | $\pi\int f^2\,dx$ |
| Balance point (centroid) | its area × its position | $\frac{\int x\,dA}{\int dA}$ |
| Stiffness of a beam | its area × distance² | $\int y^2\,dA$ |

The **techniques** (substitution, by parts, partial fractions…) are how
you find the antiderivative $F$ so the loop becomes one subtraction. Each
one is a derivative rule run backwards. You never have to trust them:
differentiate the answer, or integrate numerically and compare.

## Symbol cheat sheet

| Symbol | Plain meaning | In code |
|---|---|---|
| $\int_a^b f\,dx$ | add up $f(x)\times$ tiny width from $a$ to $b$ (see [integration.md](integration.md)) | `gaussLegendre(f, a, b)` |
| $\lvert x\rvert$ | absolute value: drop the minus sign | `x.abs()` |
| $\bar f$, $\bar x$ | "f bar": an average. The bar is a long-standing habit for "mean" | `meanValue(f, a, b)` |
| $f_{\text{rms}}$ | root-mean-square: square, average, square-root | `rmsValue(f, a, b)` |
| $dA$ | a tiny piece of area (a thin strip) | `f(x) * dx` |
| $dV$ | a tiny piece of volume (a thin coin) | `pi * r * r * dx` |
| $\bar x,\ \bar y$ | centroid: the area-weighted average position | `centroidOfRegion`, `polygonCentroid` |
| $I$ | second moment of area: $\int y^2\,dA$. $I$ for **inertia**, its physics twin | `secondMomentOfRectangle` |
| $I_c$ | the same, about an axis through the centroid | |
| $d$ (outside $\int$) | distance between two parallel axes | `distance` |
| $I_n$ | the $n$-th member of a family of integrals; the subscript is just an index, like `list[n]` | `sinPowerIntegral(n)` |
| $u,\ dv$ | names for the two parts in substitution and by parts | |
| $\sum$ | add up a list (Greek capital S, for **sum**) | `reduce((a, b) => a + b)` |
| $\pi$ | 3.14159…, circumference ÷ diameter of any circle | `math.pi` |

## 1. Area between two curves: when one plan beats another

Two cloud pricing plans, written as **cost rates** in £k per month ($t$ in
months):

- **on-demand** $d(t) = 2 + 0.5t$: cheap at first, grows with usage;
- **reserved** $r(t) = 5$: a flat commitment.

Where the on-demand line is below the reserved line, on-demand is cheaper.
The **area of the gap** over a stretch of months is the money saved there,
because area under a rate is a total.

```text
plans cost the same at month 6.0000
on-demand saves before it: ∫₀^6 (r − d) dt = 9.0000
reserved saves after it:   ∫6^12 (d − r) dt = 9.0000
signed ∫₀¹² (d − r) dt = 0.0000   areaBetween = 18.0000
check with Expr: ∫₀⁶ (5 − (2 + 0.5t)) dt = 9.0
```

Two different questions, two different answers:

- **"Which plan is cheaper for the whole year?"** The plain (signed)
  integral of the difference: 0. A tie.
- **"How much could I save by switching at the right moment?"** The
  **area between** the curves: the gap counts as positive on both sides of
  the crossing. Switching at month 6 saves £9k plus £9k compared with
  sticking to the wrong plan on each side.

The signed integral cancels because the gap changes sign. So
`areaBetween(f, g, a, b)` first finds the crossings (`curveCrossings`
scans $f - g$ for sign changes and refines each one by
[bisection](root-finding.md)), then integrates each piece separately and
adds up the sizes:

$$\text{area} = \int_a^b \lvert f(x) - g(x)\rvert\,dx = \sum_{\text{pieces}} \left\lvert \int_{\text{piece}} (f - g)\,dx \right\rvert$$

```dart
curveCrossings(onDemand, reserved, 0, 12); // [6.0]
areaBetween(onDemand, reserved, 0, 12);    // 18.0
```

## 2. Mean value: the fair flat level

The **mean value** of $f$ on $[a, b]$ is the height of the flat rectangle
with the same width and the same area:

$$\bar f = \frac{1}{b - a}\int_a^b f(x)\,dx$$

It's "total ÷ duration", the time-weighted average from
[integration.md](integration.md#5-averages-over-time-why-a-plain-mean-can-lie).
CPU load over an hour, $\text{cpu}(t) = 40 + 30\sin(\pi t/30)$ percent:

```text
mean CPU over minutes 0..60 = 40.0000 %
mean CPU over minutes 0..30 = 59.0986 %   (exact 40 + 60/π = 59.0986)
mean of 30 per-minute samples (midpoints) = 59.1073 %
```

Over the full hour the busy bump and the quiet dip cancel. Over the busy
half the average is higher. Evenly spaced samples get close, because their
plain mean *is* a Riemann sum divided by the width.

## 3. RMS: square, average, square-root

The mean of a signal that swings both ways is useless as a size: mains
voltage averages to 0 V, yet it can certainly power a kettle.
**RMS** (root-mean-square) fixes this. Read the name **right to left**,
like nested function calls `sqrt(mean(square(f)))`:

1. **square** every value (negatives become positive, big values count
   much more);
2. take the **mean** of the squares;
3. take the square **root** to get back to the original units.

$$f_{\text{rms}} = \sqrt{\frac{1}{b-a}\int_a^b f(x)^2\,dx}$$

```text
mean of mains over one cycle = 0.0000 V
mean of |mains| = 206.9014 V   (2A/π = 206.9014)
RMS of mains = 229.8097 V   (A/√2 = 229.8097)
symbolic: ∫₀^2π sin²t dt = 3.1416 = π, so mean ½, RMS 1/√2 = 0.7071
```

UK mains peaks at about 325 V but is quoted as **230 V**: the quoted figure
is the RMS. Why RMS and not the mean of $\lvert f\rvert$? Because power in
a resistor is $V^2/R$, so the **average power** depends on the average of
$V^2$. A steady DC supply of $V_{\text{rms}}$ volts heats a resistor
exactly as much as the AC wave does.

**Why a sine gives $A/\sqrt2$.** $\sin^2$ swings between 0 and 1, and
because $\sin^2 + \cos^2 = 1$ and both look alike over a whole cycle, each
must average to ½. So the mean of $A^2\sin^2$ is $A^2/2$, and the square
root is $A/\sqrt2$. Section 9 confirms $\int_0^{\pi}\sin^2 = \pi/2$
symbolically.

The same recipe is the error metric **RMSE** in machine learning and
forecasting:

```text
prediction errors = [2.0, -3.0, 1.0, 0.0, -6.0, 2.0]
mean error = -0.6667   mean |error| = 2.3333   RMSE = 3.0000
```

The mean error hides a lot because the misses cancel. The mean absolute
error treats every miss equally. RMSE is pulled up by the one big miss of
−6, which is what you want when big misses hurt most. Noise levels, audio
loudness and a standard deviation ([statistics-from-scratch.md](statistics-from-scratch.md))
are RMS values too.

```dart
rmsValue((t) => 325 * math.sin(2 * math.pi * 50 * t), 0, 1 / 50); // 229.81
```

## 4. Areas of irregular shapes from samples

Real shapes rarely come with a formula. You get **measurements**. A lidar
scanner measures the width of a car park every metre along its 8 m length
(here generated from $6\sin(\pi x/8)$, so we can grade the methods):

```text
widths = [0.00, 2.30, 4.24, 5.54, 6.00, 5.54, 4.24, 2.30, 0.00]
trapezoidalSamples = 30.1640 m²
Simpson on samples = 30.5619 m²
exact 96/π         = 30.5577 m²
```

Area is $\int \text{width}\,dx$, so any integration rule from
[integration.md](integration.md#2-better-shapes-beat-more-steps) works on
the samples. Trapezoids (`trapezoidalSamples(widths, 1)`) join the dots
with straight lines. Simpson's rule fits parabolas through each group of
three and needs an **odd number of samples** (an even number of gaps). It
weights the samples 1, 4, 2, 4, …, 2, 4, 1 and multiplies by $h/3$; the
script's `simpsonSamples` is eight lines.

If you have the **outline** (corner points) instead of slices, use the
**shoelace formula**. Walk round the polygon, add up the cross products of
consecutive corners, and halve:

$$A = \tfrac12\left\lvert\sum_i (x_i\,y_{i+1} - x_{i+1}\,y_i)\right\rvert$$

```text
geofence [(0.0, 0.0), (40.0, 0.0), (40.0, 30.0), (10.0, 50.0)] area (shoelace) = 1450.0 m²
```

Each term is twice the signed area of the triangle formed by the origin and
one edge. Triangles outside the shape are counted once forwards and once
backwards, so they cancel. It's exact for straight edges and works for
any simple polygon (one whose edges don't cross), clockwise or not.

## 5. Volumes: a stack of coins

Spin the curve $y = f(x)$ round the $x$-axis and it sweeps out a solid,
like clay on a potter's wheel or a part on a lathe. Slice it across: every
slice is a **coin** of radius $f(x)$ and thickness $dx$, with volume
$\pi f(x)^2\,dx$. Stack the coins:

$$V = \pi\int_a^b f(x)^2\,dx \qquad\text{(the disc method)}$$

A cone of radius 3 and height 10 is the line $y = 0.3x$ spun round:

```text
10 coins   -> 94.0122
100 coins  -> 94.2454
1000 coins -> 94.2478
volumeOfRevolution -> 94.2478
exact 30π          -> 94.2478
vase r(x) = 2 + sin x, 0..2π cm: V = 88.8264 cm³   (exact 9π² = 88.8264)   ≈ 110.1 g of PLA
```

That's also how a slicer for a 3D printer thinks: the model becomes a stack
of thin layers, and material use is the sum of layer areas × layer height.
CAD tools report volume and mass the same way. The vase line multiplies by
PLA's density, 1.24 g/cm³.

```dart
volumeOfRevolution((x) => 0.3 * x, 0, 10); // 94.2478 = 30π
```

## 6. Centroids: the weighted average position

The **centroid** is the balance point of a flat shape: where you could rest
it on a pin. It's a **weighted average of positions**, weighted by how much
stuff sits at each position:

$$\bar x = \frac{\sum \text{weight}_i \cdot x_i}{\sum \text{weight}_i}$$

Start with a UI layout. Three cards sit at $x = 100, 300, 500$ px, but the
first is four times bigger:

```text
UI cards at x = 100, 300, 500 with areas 4000, 1000, 1000
plain mean x = 300.0   area-weighted balance point x̄ = 200.0
```

The visual "weight" of the layout leans left. Designers balance layouts by
eye; physics engines need the number, because a body falls and spins about
its **centre of mass** (the centroid when the material is uniform).

For a polygon, the shoelace formula has a weighted version:
`polygonCentroid`. An L-shaped bracket, a 4×1 bar plus a 1×3 post:

```text
L-shape: area = 7.0, centroid = (1.3571, 1.3571)  <- in the notch, outside the shape
```

The balance point needn't be on the shape at all. Think of a boomerang or a
ring. Game engines that place a "pivot" at the centroid of a sprite's
outline hit exactly this case.

For the region under a curve, chop it into vertical strips. A strip at $x$
has area $f(x)\,dx$, and its own centre is halfway up, at $f(x)/2$:

$$A = \int_a^b f\,dx,\qquad \bar x = \frac{1}{A}\int_a^b x\,f(x)\,dx,\qquad \bar y = \frac{1}{A}\int_a^b \tfrac12 f(x)^2\,dx$$

```text
half-disc r = 2: centroid = (0.0000, 0.8488)   exact ȳ = 4r/(3π) = 0.8488
triangle under y = x/2, 0..6: centroid = (4.0000, 1.0000)   corners mean = (4.0000, 1.0000)
```

The half-disc's centroid is at $x = 0$ by symmetry, and a bit below halfway
up, because the wide part is at the bottom. For any triangle the centroid
is simply the mean of the three corners.

```dart
centroidOfRegion((x) => math.sqrt(4 - x * x), -2, 2); // (x: 0, y: 0.8488)
polygonCentroid([(0.0, 0.0), (6.0, 0.0), (0.0, 3.0)]); // (x: 2, y: 1)
```

## 7. Second moment of area: why beams are I-shaped

Bend a plank. The top gets squashed, the bottom gets stretched, and the
middle hardly notices. Material far from the middle (the **neutral axis**)
does most of the work of resisting the bend, and it counts by its
**distance squared**. Add that up over the cross-section:

$$I = \int y^2\,dA \qquad\text{rectangle: } I = \frac{b\,h^3}{12}$$

($b$ is the width, $h$ the height.) The cube on $h$ is the point: double the
depth and the beam is 8× stiffer; double the width and it's only 2×.

```text
20×200 mm plank on edge: ∫ y²·b dy = 13333333   b·h³/12 = 13333333 mm⁴
same 4000 mm² of steel, bending stiffness I:
  plank lying flat  200×20 :     133333 mm⁴
  plank on edge     20×200 :   13333333 mm⁴
  I-beam 175 deep          :   19348958 mm⁴
```

Same amount of steel, a 145× range in stiffness. The I-beam beats even the
deeper plank on edge, because it moves most of its metal into the two
flanges, as far from the middle as possible. (It also doesn't topple
sideways like a thin plank.)

To work out the flanges you need the **parallel axis theorem**: the second
moment about an axis $d$ away from the centroid is

$$I = I_c + A\,d^2$$

where $I_c$ is the value about the centroid and $A$ the area. It's the
same "distance squared" idea: the whole piece sits $d$ away, so it adds
$A d^2$.

The physics twin is the **moment of inertia**: mass × distance² from the
spin axis, which says how hard something is to spin up. Physics engines
store it for every body. A rod is easier to twirl about its middle than
about one end:

```text
rod 2 kg × 1.2 m: spin about centre mL²/12 = 0.2400 kg·m², about one end = 0.9600
```

```dart
secondMomentOfRectangle(20, 200);   // 13333333.3 mm⁴
parallelAxis(0.24, 2, 0.6);         // 0.96: I_c + m·d²
```

## 8. Pappus: area × distance travelled by the centroid

A shortcut that ties sections 5 and 6 together. Spin a flat region round
an axis it doesn't cross. Its centroid travels round a circle of length
$2\pi\bar y$, and

$$V = A \times 2\pi\bar y$$

That's **Pappus's theorem** (from Pappus of Alexandria, around 300 AD). It
works because every strip moves a distance proportional to its height, so
the average distance is the one travelled by the average position.

```text
cone profile: A = 15.0000, ȳ = 1.0000, A·2πȳ = 94.2478   disc method = 94.2478
torus R = 5, r = 1: π·1² × 2π·5 = 98.6960
```

The torus (a ring doughnut, an O-ring, a tyre) is a circle of radius 1
whose centre goes round a circle of radius 5. No integral needed once you
know the centroid.

## 9. Techniques: the derivative rules run backwards

Finding an antiderivative means asking "what did I differentiate to get
this?". Each derivative rule from [derivatives.md](derivatives.md) gives a
technique when read backwards:

| Derivative rule | Run backwards it becomes | Spot it when |
|---|---|---|
| chain rule: $(F(g(x)))' = F'(g(x))\,g'(x)$ | **substitution** | the integrand contains a function *and* the derivative of its inside |
| product rule: $(uv)' = u'v + uv'$ | **integration by parts** | the integrand is a product of two unrelated kinds of function |
| (algebra) split a fraction | **partial fractions** | a fraction of polynomials whose bottom factorises |
| (algebra) a trig identity | **rewrite first** | powers of sin or cos |

The script checks each one three ways: `Expr.antiderivative` for the
formula, `Expr.definiteIntegral` for $F(b) - F(a)$, and `gaussLegendre`,
which knows no rules at all. When all three agree, you can trust the
answer.

### Substitution = reverse chain rule

In $\int 2x\cos(x^2)\,dx$, the inside is $u = x^2$ and its derivative $2x$
is sitting right there. Rename: $du = 2x\,dx$, so the integral is
$\int\cos u\,du = \sin u = \sin(x^2)$.

```text
-- substitution (u = x², du = 2x dx)
∫ 2*x*cos(x^2) dx = sin(x^2)
    from 0.0000 to 1.2533: symbolic 1.000000   numerical 1.000000
```

### By parts = reverse product rule

Rearranging the product rule and integrating gives

$$\int u\,dv = u\,v - \int v\,du$$

You trade one integral for another, hopefully easier one. Pick $u$ as the
part that gets **simpler when differentiated**. The usual heuristic,
**LIATE**, ranks candidates for $u$: **L**ogarithms, **I**nverse trig,
**A**lgebraic ($x$, $x^2$), **T**rig, **E**xponentials. Take the earliest
one present.

```text
-- by parts (LIATE: u = x, dv = eˣ dx)
∫ x*exp(x) dx = x*exp(x) - exp(x)
    from 0.0000 to 1.0000: symbolic 1.000000   numerical 1.000000
-- by parts (LIATE: u = ln x, dv = x dx)
∫ x*ln(x) dx = 0.5*x^2*ln(x) - 0.25*x^2
    from 1.0000 to 2.7183: symbolic 2.097264   numerical 2.097264
```

In the second one, $\ln x$ comes before $x$ in LIATE. That's because $\ln x$
has no easy antiderivative but a very simple derivative, $1/x$.

### Partial fractions

$\frac{1}{(x+1)(x+2)}$ has no standard form, but it equals
$\frac{1}{x+1} - \frac{1}{x+2}$, and each of those integrates to a
logarithm. Finding that split is exactly what the inverse Laplace
transform does ([laplace.md](laplace.md#inverse-transform-partial-fractions-inverselaplace)):
each term $\frac{A}{s - p}$ turns into $A e^{pt}$, so the coefficients can
be read straight off its output.

```text
-- partial fractions
1/((x+1)*(x+2)) as written: antiderivative not found
inverseLaplace of 1/(s²+3s+2) = exp(-x) - exp(-2*x)  -> coefficients +1 at −1, −1 at −2
∫ 1/(x+1) - 1/(x+2) dx = ln(abs(x + 1)) - ln(abs(x + 2))
    from 0.0000 to 1.0000: symbolic 0.287682   numerical 0.287682
    exact ln(4/3) = 0.287682
```

### Trig identities: rewrite first

$\sin^2 x$ has no direct rule, but the identity
$\sin^2 x = \frac{1 - \cos 2x}{2}$ turns it into two easy pieces. (It
follows from $\cos 2x = \cos^2 x - \sin^2 x$, the angle-addition formula of
[euler-formula.md](euler-formula.md#trig-identities-without-memorising)
with $a = b = x$, plus $\cos^2 x = 1 - \sin^2 x$.)

```text
-- trig identity sin²x = (1 − cos 2x)/2
∫ sin(x)^2 dx = (x - sin(2*x)/2)/2
    from 0.0000 to 3.1416: symbolic 1.570796   numerical 1.570796
```

That's the $\pi/2$ behind "RMS of a sine is $A/\sqrt2$" in section 3.

## 10. Reduction formulae: recursion with memoisation

Some integrals come in families, such as
$I_n = \int_0^{\pi/2}\sin^n x\,dx$ for $n = 0, 1, 2, \dots$. One round of
integration by parts (then $\cos^2 = 1 - \sin^2$) links each member to the
one two steps down:

$$I_n = \frac{n-1}{n}\,I_{n-2},\qquad I_0 = \frac{\pi}{2},\quad I_1 = 1$$

That's a **recurrence**, which is a recursive function with base cases.
Cache the results (like memoised Fibonacci) and each value costs one
multiplication:

```dart
final _cache = <int, double>{0: math.pi / 2, 1: 1};
double sinPowerIntegral(int n) =>
    _cache[n] ??= (n - 1) / n * sinPowerIntegral(n - 2);
```

```text
I0 = 1.570796   numerical 1.570796
I1 = 1.000000   numerical 1.000000
I2 = 0.785398   numerical 0.785398
I3 = 0.666667   numerical 0.666667
I4 = 0.589049   numerical 0.589049
I5 = 0.533333   numerical 0.533333
I8 = 0.429515   numerical 0.429515
```

The same trick handles $\int x^n e^x\,dx$, $\int\cos^n x\,dx$ and many
others: integrate by parts once, get the problem for a smaller $n$, recurse.

## 11. The $t = \tan(\theta/2)$ trick

One more substitution, for any fraction built from $\sin\theta$ and
$\cos\theta$. Put $t = \tan(\theta/2)$. Then

$$\cos\theta = \frac{1 - t^2}{1 + t^2},\qquad \sin\theta = \frac{2t}{1 + t^2},\qquad d\theta = \frac{2\,dt}{1 + t^2}$$

and the trig disappears, leaving a fraction of polynomials in $t$ (which
partial fractions can finish). Example: $1 + \cos\theta$ becomes
$\frac{2}{1 + t^2}$, so

$$\int\frac{d\theta}{1 + \cos\theta} = \int\frac{1 + t^2}{2}\cdot\frac{2\,dt}{1 + t^2} = \int dt = t = \tan\frac{\theta}{2}$$

```text
1/(1+cos(x)): the library has no rule for it
tan(θ/2) trick: ∫₀^{π/2} dθ/(1 + cos θ) = tan(π/4) = 1.000000   numerical 1.000000
```

When neither the library nor a trick applies, remember the fallback: a
numerical integrator gives the number, which is usually all the
application needed anyway.

## Why developers care

| Where | What you compute | Section |
|---|---|---|
| Cloud and pricing decisions | break-even point and savings between cost curves | 1 |
| Dashboards, SLOs | time-weighted mean of a metric over a window | 2 |
| ML evaluation, forecasting | RMSE | 3 |
| Audio, signals, power | RMS loudness, noise level, AC voltage | 3 |
| Maps, GIS, geofencing | polygon area from GPS corners (shoelace) | 4 |
| Image processing | area of a blob from per-row pixel widths | 4 |
| 3D printing, CAD, games | volume and mass of a part; slicer layers | 5, 8 |
| UI layout | visual balance point of a set of elements | 6 |
| Physics engines | centre of mass, moment of inertia, parallel axis | 6, 7 |
| Structural and mechanical code | bending stiffness of a section | 7 |
| Computer algebra | integration rules as pattern matching plus recursion | 9, 10 |

## Exercises

Every numeric answer is printed in the script's final section, "Exercise
answers".

1. A batch job's memory use is $3t^2 + 2$ GB at time $t$ hours, for
   $0 \le t \le 2$. What is its mean memory use?

   <details><summary>Answer</summary>

   $\frac{1}{2}\int_0^2 (3t^2 + 2)\,dt = \frac12\big[t^3 + 2t\big]_0^2 = \frac{12}{2} = $ **6 GB**
   (`E1 ... = 6.0000`).

   </details>

2. A sawtooth signal ramps from 0 to 10 over each period, then drops back
   to 0. What is its RMS value?

   <details><summary>Answer</summary>

   One period is $f(t) = 10t$ on $[0, 1]$. Square: $100t^2$. Mean:
   $\int_0^1 100t^2\,dt = 100/3$. Root: $10/\sqrt3 \approx$ **5.7735**.
   Compare a sine of the same peak, $10/\sqrt2 \approx 7.0711$: the
   sawtooth spends more time near zero.

   </details>

3. A model's errors on four test cases are $1, -2, 2, -4$. What are the
   mean error and the RMSE?

   <details><summary>Answer</summary>

   Mean error $= -3/4 = -0.75$. Squares $1, 4, 4, 16$, mean $25/4$, root
   **2.5**. The −4 dominates the RMSE.

   </details>

4. Plan A costs a flat 4 units per hour; plan B costs $t$ units per hour
   at hour $t$. Over an 8-hour shift, when do they cost the same, and what
   is the area between the curves?

   <details><summary>Answer</summary>

   They cross at $t = 4$. Before that B saves $\int_0^4 (4 - t)\,dt = 8$;
   after it A saves $\int_4^8 (t - 4)\,dt = 8$. Area between = **16**,
   although the signed integral is 0.

   </details>

5. A nose cone is made by spinning $y = \sqrt x$, $0 \le x \le 4$ (cm),
   round the $x$-axis. What is its volume?

   <details><summary>Answer</summary>

   $\pi\int_0^4 (\sqrt x)^2\,dx = \pi\int_0^4 x\,dx = 8\pi \approx$
   **25.1327 cm³**. Squaring the radius cancelled the square root, which
   is why paraboloids are easy.

   </details>

6. A T-shaped icon is a 6×2 bar on top of a 2×4 stem: corners $(2,0)$,
   $(4,0)$, $(4,4)$, $(6,4)$, $(6,6)$, $(0,6)$, $(0,4)$, $(2,4)$. Find its
   area and centroid, first by splitting into rectangles, then with
   `polygonCentroid`.

   <details><summary>Answer</summary>

   Bar: area 12, centre $(3, 5)$. Stem: area 8, centre $(3, 2)$. Total
   area **20**. $\bar x = 3$ by symmetry,
   $\bar y = (12\cdot5 + 8\cdot2)/20 =$ **3.8**. The script prints
   `centroid = (3.0000, 3.8000)`.

   </details>

7. Use integration by parts to find $\int_0^\pi x\sin x\,dx$. Which part
   is $u$?

   <details><summary>Answer</summary>

   LIATE: $x$ (algebraic) beats $\sin x$ (trig), so $u = x$,
   $dv = \sin x\,dx$, $v = -\cos x$. Then
   $\int x\sin x\,dx = -x\cos x + \int\cos x\,dx = \sin x - x\cos x$.
   From 0 to $\pi$: $(0 + \pi) - 0 = \pi \approx$ **3.1416**.

   </details>

8. Use the reduction formula to find $I_6 = \int_0^{\pi/2}\sin^6 x\,dx$
   by hand. Then explain why the memoised version needs only three
   multiplications.

   <details><summary>Answer</summary>

   $I_6 = \frac56\cdot\frac34\cdot\frac12\cdot\frac\pi2 = \frac{15\pi}{96}
   \approx$ **0.490874**. The recursion visits $I_6 \to I_4 \to I_2 \to
   I_0$: three steps down, then the cached base case.

   </details>

## Recap

1. **Every application is one loop**: chop into strips, decide what one
   strip contributes, add them up.
2. **Area between curves** is $\int\lvert f - g\rvert$. Split at the
   crossings, or the two sides cancel. It measures savings between plans.
3. **Mean value** = area ÷ width. **RMS** = square, mean, root: the right
   size for power and for errors. A sine's RMS is $A/\sqrt2$.
4. **Measured shapes**: trapezoid or Simpson on width samples, the
   shoelace formula on corners.
5. **Volume** of a spun shape is a stack of coins, $\pi\int f^2\,dx$.
   **Pappus**: area × distance travelled by the centroid.
6. **Centroid** = weighted average position. It can lie outside the
   shape.
7. **Second moment** weights by distance², hence I-beams; the parallel
   axis theorem adds $A d^2$ when the axis moves.
8. **Techniques** are derivative rules backwards: substitution (chain
   rule), by parts (product rule, LIATE), plus algebra first (partial
   fractions, trig identities, $t = \tan\frac\theta2$). **Reduction
   formulae** are memoised recursion. Check every answer by
   differentiating or by integrating numerically.
