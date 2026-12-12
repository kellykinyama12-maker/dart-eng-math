# Interpolation and curves

Source: [lib/interpolation.dart](../lib/interpolation.dart) ·
Tour: [bin/discrete_example.dart](../bin/discrete_example.dart) ·
Related: [binomial-theorem.md](binomial-theorem.md) (Bernstein weights),
[root-finding.md](root-finding.md) (inverting the easing curve)

Interpolation means **filling in values between known points**. It's behind
animations, chart smoothing, colour scales, resampling metrics and every
curve you draw in UI and graphics.

## Linear: `lerp`, `inverseLerp`, `remap`, `interpolateTable`

```dart
lerp(a, b, t)                // a + (b − a)·t: value at fraction t
inverseLerp(a, b, v)         // fraction t at which value v sits
remap(73, 0, 100, 0, 255)    // 186: CPU % onto a colour channel
interpolateTable(xs, ys, x)  // piecewise-linear lookup, clamped at the ends
```

`lerp` is the most-used function in graphics and animation code. Every
frame of a tween is `lerp(start, end, easing(elapsed / duration))`.
`interpolateTable` binary-searches the segment in $O(\log n)$. Use it for
gamma tables, resampling irregular metrics, or piecewise pricing.

## Bézier curves: `bezier`, `bezier2D`, `bernstein`

A Bézier curve blends control points with **Bernstein weights**
$\binom{n}{k}t^k(1-t)^{n-k}$, the terms of $(t + (1-t))^n$ from the
[binomial theorem](binomial-theorem.md). For a cubic they are $1, 3, 3, 1$
from Pascal's triangle.

The library evaluates curves with **de Casteljau's algorithm**: repeatedly
`lerp` between neighbouring control points until one point is left.

```dart
bezier2D([(0, 0), (50, 100), (100, 0)], 0.5); // (50.0, 50.0)
```

It's numerically stable for any degree, needs no powers or binomial
coefficients, and has a nice geometric reading: the intermediate points are
exactly how you'd split the curve in two. The tests check it against the
Bernstein formula.

Where you'll meet Béziers: SVG and canvas `path` commands, font glyph
outlines (TrueType uses quadratics, PostScript/OTF uses cubics), vector
design tools, and CSS easing.

## CSS easing: `cubicBezierEasing`

`transition-timing-function: cubic-bezier(x1, y1, x2, y2)` is a cubic Bézier
from (0,0) to (1,1). The browser knows the **elapsed-time fraction x** and
needs the **progress y**, but the curve is defined by a parameter $t$, so it
has to solve $x(t) = x$ first:

1. **Newton's method** for up to 8 steps (fast, since the curve is smooth).
2. **Bisection fallback** if the slope is too flat (guaranteed to work
   because $x(t)$ is monotonic for valid easing curves).
3. Return $y(t)$.

```dart
cubicBezierEasing(0.5, x1: 0.25, y1: 0.1, x2: 0.25, y2: 1); // 0.8024: CSS "ease"
cubicBezierEasing(0.5, x1: 0.42, y1: 0, x2: 0.58, y2: 1);   // 0.5: "ease-in-out"
```

This is the same strategy browsers use. CSS requires `x1` and `x2` in
$[0, 1]$, which keeps time moving forward, and the function enforces it. The
[cookbook](cs-examples.md#6-front-end-css-cubic-bezier-timing-functions)
solves the same problem with the general polynomial solver instead, which is
a good cross-check.

## Through all the points: `lagrange` vs `naturalCubicSpline`

| | `lagrange(xs, ys, x)` | `naturalCubicSpline(xs, ys)` |
|---|---|---|
| Shape | one polynomial of degree n−1 | a separate cubic per segment |
| Smoothness | infinitely smooth | continuous slope and curvature |
| With many points | **oscillates wildly** near the ends (Runge's phenomenon) | stays well-behaved |
| Cost | $O(n^2)$ per evaluation | $O(n)$ setup, $O(\log n)$ per evaluation |
| Use for | a few points; exact polynomial recovery | charts, smooth paths, motion |

The spline solves for the curvature at each point with a tridiagonal linear
system. The **Thomas algorithm** solves it in $O(n)$, a specialised form of
the Gaussian elimination in [linear-algebra.md](linear-algebra.md).
"Natural" means zero curvature at both ends.

**Charts caution:** smoothing can invent peaks that aren't in the data. In
the example, a spline through hourly request rates reads 228 req/s at 15:00
where linear interpolation reads 200. For metrics, prefer linear (honest) or
monotone splines, and keep cubic splines for visual paths and animation.
