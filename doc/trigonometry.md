# Trigonometry from scratch

Runnable companion: [bin/trigonometry_intuition.dart](../bin/trigonometry_intuition.dart)
(every number on this page is printed by it) ·
Related: [euler-formula.md](euler-formula.md) (where the identities really
come from), [complex-numbers.md](complex-numbers.md) (rotation by
multiplication), [linear-algebra-from-scratch.md](linear-algebra-from-scratch.md)
(rotation matrices), [fourier-series.md](fourier-series.md) (building any
wave from sines)

No maths is assumed beyond arithmetic and square roots. By the end, these
lines should read like code:

$$x = r\cos\theta,\quad y = r\sin\theta,\qquad \theta = \operatorname{atan2}(y, x),\quad y(t) = A\sin(\omega t + \alpha)$$

```sh
dart run bin/trigonometry_intuition.dart
```

## The one-line version

Trigonometry converts between two ways of describing the same move:
**"turn this much and go this far"** (an angle and a distance) and **"go
this far across and this far up"** (an $x$ and a $y$). `cos` and `sin` go
from the first to the second; `atan2` and Pythagoras go back. Rotating
sprites, aiming turrets, animating wobbles, synthesising sound and
measuring GPS distances are all that one swap, reused.

| You have | You want | Use |
|---|---|---|
| angle $\theta$, distance $r$ | $(x, y)$ | $x = r\cos\theta$, $y = r\sin\theta$ |
| $(x, y)$ | distance | $r = \sqrt{x^2 + y^2}$ (Pythagoras) |
| $(x, y)$ | angle | $\theta = \operatorname{atan2}(y, x)$ |
| time $t$ | a smooth back-and-forth value | $A\sin(\omega t + \alpha)$ |

## Symbol cheat sheet

| Symbol | Plain meaning | In code |
|---|---|---|
| $\theta$ | "theta", a Greek letter used by habit for an angle | `theta` |
| $a, b, c$ | side lengths of a triangle; $c$ is usually the longest | `a`, `b`, `c` |
| $A, B, C$ | the angles opposite sides $a, b, c$ (same letter, capital) | `angleA` |
| $\sqrt{x}$ | square root: the number that times itself gives $x$ | `math.sqrt(x)` |
| $x^2$ | $x$ times $x$ ("squared": the area of a square of side $x$) | `x * x` |
| $\Delta x$ | "delta x": the change in $x$, $x_2 - x_1$ | `x2 - x1` |
| $\sin, \cos, \tan$ | sine, cosine, tangent: side ratios that depend only on the angle | `math.sin`, `math.cos`, `math.tan` |
| $\sin^2\theta$ | shorthand for $(\sin\theta)^2$, not sin of sin | `math.pow(math.sin(t), 2)` |
| $\sin^{-1}$, $\arcsin$ | the inverse: ratio in, angle out (not $1/\sin$) | `math.asin`, `math.acos`, `math.atan` |
| $\operatorname{atan2}(y, x)$ | the angle of the point $(x, y)$, in all four quadrants | `math.atan2(y, x)` |
| $\pi$ | "pi", 3.14159…: half a turn in radians | `math.pi` |
| rad | radian: an angle measured as arc length on a circle of radius 1 | Dart's trig functions use it |
| ° | degree: $\frac{1}{360}$ of a full turn | multiply by `math.pi / 180` |
| $r$ | radius, or the distance part of a polar point | `z.modulus` |
| $s$ | arc length: distance travelled along a circle | `r * theta` |
| $\omega$ | "omega": angular velocity, radians per second | `omega` |
| $f$, $T$ | frequency (cycles per second, Hz) and period (seconds per cycle) | `freq`, `1 / freq` |
| $A$ (in a wave) | amplitude: how far the wave swings from its middle | `amp` |
| $\alpha$ | "alpha": phase, a head start in radians | `phase` |
| $R$ | the amplitude of a combined wave | `math.sqrt(a*a + b*b)` |
| $k$ | any whole number $\dots,-1, 0, 1, 2,\dots$ (counts extra turns) | a loop counter |

**Where the names come from.** Indian astronomers called half of a bow's
string *jya* ("bowstring"), because the half-chord of a circle looks like a
drawn bow. Arabic writers spelled it *jiba*, written without vowels as
*jb*. A Latin translator read *jb* as *jaib*, meaning "fold" or "bosom", and
translated it as *sinus*, which means the same. So **sine** is a centuries-old
mistranslation. **Cosine** is short for *complementi sinus*, "the sine of
the complement": $\cos\theta = \sin(90° - \theta)$, the sine of the other
sharp angle. **Tangent** is Latin for "touching": on the unit circle, $\tan\theta$
is the length along the line that *touches* the circle at $(1, 0)$.

## 1. Pythagoras: the area picture

A **right triangle** has one 90° corner (a square corner, like a screen's).
Call the two short sides $a$ and $b$ and the long, slanted side $c$ (the
**hypotenuse**, Greek for "stretched under"). Pythagoras says

$$a^2 + b^2 = c^2$$

**Why, with a picture.** Draw a big square with side $a + b$. Inside it,
place four copies of the triangle, one in each corner, each turned a
quarter more than the last. Their long sides form a tilted square of side
$c$ in the middle. Now count the big square's area two ways:

$$(a + b)^2 = \underbrace{4\cdot\tfrac12 ab}_{\text{four triangles}} + \underbrace{c^2}_{\text{middle}}$$

Multiply out the left: $a^2 + 2ab + b^2$. The $2ab$ cancels the triangles,
leaving $a^2 + b^2 = c^2$. With $a = 3$, $b = 4$:

```text
big square (a+b)² = 49.0   four triangles = 24.0   middle square c² = 25.0
a² + b² = 25.0   so c = 5.0
```

### Distance between two points

Any two points on a screen form a right triangle with the grid: go across
$\Delta x$, then up $\Delta y$. The straight-line distance is the
hypotenuse:

$$d = \sqrt{\Delta x^2 + \Delta y^2}$$

```text
player (2.0, 1.0) -> enemy (7.0, 13.0): Δx = 5.0, Δy = 12.0, distance = √(Δx² + Δy²) = 13.0
in 3D add Δz = 4.0: distance = 13.6015
```

In 3D, just add $\Delta z^2$ under the root. (Tip: to compare distances,
compare $d^2$ and skip the square root. It's faster and the order is the
same.)

## 2. sin, cos, tan: ratios that depend only on the angle

Pick one of the two sharp corners of a right triangle and call its angle
$\theta$. Name the sides from that corner's point of view:

- **hypotenuse**: the longest side, across from the square corner;
- **opposite**: the side across from $\theta$;
- **adjacent**: the side touching $\theta$ that isn't the hypotenuse.

$$\sin\theta = \frac{\text{opposite}}{\text{hypotenuse}},\qquad \cos\theta = \frac{\text{adjacent}}{\text{hypotenuse}},\qquad \tan\theta = \frac{\text{opposite}}{\text{adjacent}}$$

The memory hook is **SOH CAH TOA**: **S**in = **O**pp/**H**yp,
**C**os = **A**dj/**H**yp, **T**an = **O**pp/**A**dj.

**Why these are functions of the angle at all.** Make the triangle twice
as big and every side doubles, so every ratio stays the same. Only the
angle changes the ratios. Here are 30° ramps of three sizes:

```text
hyp =  1.0  opp =  0.5000  adj =  0.8660  opp/hyp = 0.5000  adj/hyp = 0.8660  opp/adj = 0.5774
hyp =  2.0  opp =  1.0000  adj =  1.7321  opp/hyp = 0.5000  adj/hyp = 0.8660  opp/adj = 0.5774
hyp = 10.0  opp =  5.0000  adj =  8.6603  opp/hyp = 0.5000  adj/hyp = 0.8660  opp/adj = 0.5774
math.sin(30°) = 0.5000  math.cos(30°) = 0.8660  math.tan(30°) = 0.5774
```

So `math.sin` is a lookup: "for this angle, how tall is the triangle per
unit of slanted side?" Turned around, it's the most useful sentence in
game code:

```dart
final x = distance * math.cos(theta); // how far across
final y = distance * math.sin(theta); // how far up
```

Also note $\tan\theta = \sin\theta / \cos\theta$ (divide both by the
hypotenuse), so `tan` is "slope": rise over run.

## 3. Going backwards: asin, acos, atan, and why atan2 exists

Often you know the sides and want the angle. The **inverse** functions do
that: ratio in, angle out. A ramp that rises 3 over a run of 4 has
hypotenuse 5 (section 1), and all three inverses agree:

```text
ramp rising 3 over a run of 4: atan(3/4) = 36.87°  asin(3/5) = 36.87°  acos(4/5) = 36.87°
```

(Maths books write $\sin^{-1}$ for `asin`. The $-1$ means "inverse
function", not "one over".)

### The quadrant problem

A turret at the origin wants to **face a target** at $(x, y)$. The obvious
code is `atan(y / x)`. But dividing throws away the signs: $(3, 3)$ and
$(-3, -3)$ both give $y/x = 1$, even though they're in opposite
directions. `atan2(y, x)` takes the two numbers separately, so it can see
which **quadrant** (quarter of the plane) the point is in:

```text
target ( 3.0,  3.0)  atan(y/x) =   45.0°  atan2(y, x) =   45.0°
target (-3.0,  3.0)  atan(y/x) =  -45.0°  atan2(y, x) =  135.0°
target (-3.0, -3.0)  atan(y/x) =   45.0°  atan2(y, x) = -135.0°
target ( 3.0, -3.0)  atan(y/x) =  -45.0°  atan2(y, x) =  -45.0°
```

Half the time, `atan` would point the turret straight away from the
target. `atan2` also copes with $x = 0$ (straight up or down) where
`y / x` divides by zero. **Rule: for "what direction is this vector?",
always use `atan2(dy, dx)`.** Note the order: $y$ first.

```dart
final angle = math.atan2(target.y - me.y, target.x - me.x);
```

## 4. Degrees vs radians

**Why 360?** It's inherited from Babylonian astronomers, who counted in
60s, and it's close to the number of days in a year. Its real strength is
that it splits evenly in many ways:

```text
360 has 24 divisors: 1, 2, 3, 4, 5, 6, 8, 9, 10, 12, 15, 18, 20, 24, 30, 36, 40, 45, 60, 72, 90, 120, 180, 360
```

**Why radians?** Degrees are a human convention. Radians measure an angle
by **the distance you walk round a circle of radius 1**. A full turn walks
the whole circumference, $2\pi \approx 6.2832$ ($\pi$ is just the name for
"circumference ÷ diameter", 3.14159…). So $360° = 2\pi$ rad and
$180° = \pi$ rad:

```text
 30° = 0.5236 rad  = π × 0.1667
 45° = 0.7854 rad  = π × 0.2500
 90° = 1.5708 rad  = π × 0.5000
180° = 3.1416 rad  = π × 1.0000
360° = 6.2832 rad  = π × 2.0000
1 rad = 57.2958°  (the angle whose arc equals the radius)
```

The pay-off is that formulas lose their conversion factors. Arc length is
$s = r\theta$ (section 7), and the slope of $\sin$ is exactly $\cos$ (see
[euler-formula.md](euler-formula.md#6-why-a-circle-velocity-at-right-angles-to-position)).
That's why `math.sin` and every other maths library take radians.
**The classic bug is passing degrees to `math.sin`**; convert at the edge:

```dart
double rad(num degrees) => degrees * math.pi / 180;
double deg(num radians) => radians * 180 / math.pi;
```

## 5. The unit circle: sin and cos for any angle

A triangle can't have a 150° corner *and* a right angle, so SOH CAH TOA
stops at 90°. The **unit circle** extends it. Take a circle of radius 1
centred on $(0, 0)$. Start at $(1, 0)$ and walk anticlockwise through
angle $\theta$. **Define** $\cos\theta$ and $\sin\theta$ as the $x$ and $y$
of where you stop:

$$(\cos\theta, \sin\theta) = \text{the point at angle } \theta \text{ on the unit circle}$$

For angles under 90°, this is the old triangle with hypotenuse 1, so
nothing changes. Past 90°, the signs report the quadrant. Negative angles
walk clockwise. Angles past 360° just go round again:

```text
θ =    0°  cos θ =  1.0000  sin θ =  0.0000  cos² + sin² = 1.0000
θ =   30°  cos θ =  0.8660  sin θ =  0.5000  cos² + sin² = 1.0000
θ =   90°  cos θ =  0.0000  sin θ =  1.0000  cos² + sin² = 1.0000
θ =  150°  cos θ = -0.8660  sin θ =  0.5000  cos² + sin² = 1.0000
θ =  210°  cos θ = -0.8660  sin θ = -0.5000  cos² + sin² = 1.0000
θ =  300°  cos θ =  0.5000  sin θ = -0.8660  cos² + sin² = 1.0000
θ =  360°  cos θ =  1.0000  sin θ =  0.0000  cos² + sin² = 1.0000
θ =  390°  cos θ =  0.8660  sin θ =  0.5000  cos² + sin² = 1.0000
θ =  -30°  cos θ =  0.8660  sin θ = -0.5000  cos² + sin² = 1.0000
```

Three facts to read off the table:

- $\cos^2\theta + \sin^2\theta = 1$ always. It's Pythagoras on the unit
  circle's radius.
- **Mirror images**: $\sin(-\theta) = -\sin\theta$ and
  $\cos(-\theta) = \cos\theta$ (flip the point below the $x$-axis).
- **Repetition**: adding 360° ($2\pi$) lands on the same point, so $\sin$
  and $\cos$ repeat forever. That's why they describe anything that
  cycles, and why trig equations have many answers (section 12).

## 6. Polar ↔ Cartesian: radar, joysticks, polar plots

A point can be stored two ways:

- **Cartesian** $(x, y)$: across and up, like pixels. (Named after
  Descartes, whose Latin name was Cartesius.)
- **Polar** $(r, \theta)$: how far, and in which direction, like a radar
  screen or a compass bearing.

$$x = r\cos\theta,\quad y = r\sin\theta \qquad\Longleftrightarrow\qquad r = \sqrt{x^2 + y^2},\quad \theta = \operatorname{atan2}(y, x)$$

The library's `Complex` type does both directions: `Complex.polar(r, theta)`
builds a point, and `.modulus` / `.argument` take it apart:

```text
radar blip r = 10.0 km at θ = 120.0°  ->  x = -5.0000 km, y = 8.6603 km
joystick (x = -0.6, y = 0.8)  ->  push r = 1.0000, direction θ = 126.87°
```

A joystick reports $(x, y)$, but games usually want "how hard" ($r$) and
"which way" ($\theta$). A dead zone is just `if (r < 0.15) ignore`.

A **polar plot** draws $r$ as a function of $\theta$. Microphone pickup
patterns are drawn this way. The "cardioid" (heart-shaped)
$r = 1 + \cos\theta$ hears the front fully and the back not at all:

```text
polar curve r = 1 + cos θ (a cardioid, mic pickup pattern):
  θ =   0°  r = 2.00  (x, y) = (2.00, 0.00)
  θ =  90°  r = 1.00  (x, y) = (0.00, 1.00)
  θ = 180°  r = 0.00  (x, y) = (0.00, 0.00)
  θ = 270°  r = 1.00  (x, y) = (0.00, -1.00)
```

## 7. Arcs, sectors and spinning things

Because radians *are* arc length on a radius-1 circle, scaling to radius
$r$ gives

$$s = r\theta \qquad\text{(arc length)},\qquad A = \tfrac12 r^2\theta \qquad\text{(sector area: a pizza slice)}$$

(The sector formula is the slice's share of the whole circle:
$\frac{\theta}{2\pi}\times\pi r^2$.) A loading spinner that draws a 270°
arc:

```text
loading spinner r = 24.0 px, 270° arc: length = 113.10 px, sector area = 1357.17 px²
```

That length is what you'd feed into an SVG `stroke-dasharray` to draw
three-quarters of the ring.

**Angular velocity** $\omega$ is "how fast the angle grows": radians per
second. Divide $s = r\theta$ by time and you get the speed of a point on
the rim:

$$v = \omega r$$

Engines and disks quote **rpm** (revolutions per minute). One revolution
is $2\pi$ rad and a minute is 60 s, so $\omega = \text{rpm}\times 2\pi/60$:

```text
wheel r = 0.35 m at 600.0 rpm: ω = 62.83 rad/s, v = ωr = 21.99 m/s = 79.17 km/h
disk at 7200.0 rpm, track radius 0.02 m: ω = 753.98 rad/s, v = 15.08 m/s
disk at 7200.0 rpm, track radius 0.045 m: ω = 753.98 rad/s, v = 33.93 m/s
```

Every track on a spinning disk has the same $\omega$, but outer tracks pass
under the head faster. That's why outer tracks of a hard disk read faster.

## 8. Triangles without a right angle

Real-world triangles (two waypoints and a base, two observers and a drone)
rarely have a square corner. Two rules cover them.

**The cosine rule** is Pythagoras with a correction for the angle $C$
between sides $a$ and $b$:

$$c^2 = a^2 + b^2 - 2ab\cos C$$

At $C = 90°$, $\cos C = 0$ and it *is* Pythagoras. A narrower angle makes
$c$ shorter; a wider one makes it longer. Use it when you know two sides
and the angle between them, e.g. the distance between two waypoints you
know only by range and bearing from base:

```text
waypoints 5.0 km and 8.0 km from base, 60.0° apart: distance between them = 7.0000 km
area of that triangle = ½·5.0·8.0·sin 60.0° = 17.3205 km²
```

**Area** is $\frac12 ab\sin C$. It's "half base times height", where the
height is $b\sin C$ (SOH again).

**The sine rule** says each side divided by the sine of the angle opposite
it gives the same number:

$$\frac{a}{\sin A} = \frac{b}{\sin B} = \frac{c}{\sin C}$$

Use it for **line of sight**: two observers a known distance apart each
measure the angle up to a drone. The three angles add to 180°, which gives
the third angle, and the rule gives the rest:

```text
observers 10.0 km apart see a drone at 50.0° and 60.0°: angle at drone = 70.0°
  distance from A = 9.2160 km, from B = 8.1521 km, height above baseline = 7.0599 km
```

Surveyors call this **triangulation** (measure angles). GPS does the
sister trick, **trilateration** (measure distances to several satellites
and find the one point that fits all of them).

On a globe the triangle's sides are curved, so navigation apps use the
**haversine formula**, the cosine rule rewritten for a sphere (and
arranged to stay accurate for short distances):

```text
haversine London (51.5074, -0.1278) -> Paris (48.8566, 2.3522) = 343.6 km
```

## 9. Waves: $A\sin(\omega t + \alpha)$ read like function parameters

Walk round the unit circle at a steady speed and plot only your height
against time: you get a **sine wave**. Every smooth repeating motion in
code is a call to this function:

$$y(t) = A\sin(\omega t + \alpha)$$

```dart
double wave(double t, {double amp = 1, double freq = 1, double phase = 0}) =>
    amp * math.sin(2 * math.pi * freq * t + phase);
```

| Parameter | Meaning | Change it and… |
|---|---|---|
| $A$, amplitude | how far it swings from the middle | the wobble gets bigger |
| $f$, frequency (Hz) | cycles per second; $\omega = 2\pi f$ | it wobbles faster |
| $T = 1/f$, period | seconds per cycle | |
| $\alpha$, phase | a head start, in radians | it starts at a different point in its cycle |

A "shake" animation on a button that's 8 px wide, twice a second,
starting at full swing ($\alpha = \pi/2$ turns a sine into a cosine):

```text
button wobble: A = 8.0 px, f = 2.0 Hz -> ω = 12.5664 rad/s, T = 0.5 s, α = π/2 (starts at the top)
  t = 0.0000 s  offset =   8.00 px
  t = 0.0625 s  offset =   5.66 px
  t = 0.1250 s  offset =   0.00 px
  t = 0.1875 s  offset =  -5.66 px
  t = 0.2500 s  offset =  -8.00 px
  t = 0.3125 s  offset =  -5.66 px
  t = 0.3750 s  offset =   0.00 px
  t = 0.4375 s  offset =   5.66 px
  t = 0.5000 s  offset =   8.00 px
```

The motion slows near the ends and is fastest in the middle, which looks
natural. That's why "sine" easing curves (`easeInOutSine`) exist. In audio,
a slow wave that moves another setting is an **LFO** (low-frequency
oscillator). Here it sweeps a filter's cutoff for a "wah" effect:

```text
LFO filter cutoff = 1000.0 + 300.0·sin(2π·0.5·t) Hz at t = 0, 0.5, 1, 1.5 s: 1000, 1300, 1000, 700
```

## 10. $a\sin + b\cos$ is one shifted wave

Add a sine and a cosine of the **same frequency** and you always get a
single sine of that frequency, just taller and shifted:

$$a\sin t + b\cos t = R\sin(t + \alpha),\qquad R = \sqrt{a^2 + b^2},\quad \alpha = \operatorname{atan2}(b, a)$$

**Why.** Treat $(a, b)$ as a point. Its distance is $R$ and its angle is
$\alpha$, so $a = R\cos\alpha$ and $b = R\sin\alpha$. Substitute, and the
left side becomes $R(\sin t\cos\alpha + \cos t\sin\alpha)$, which is
$R\sin(t + \alpha)$ by the compound angle formula of section 11. It's
section 6 again: Cartesian $(a, b)$ to polar $(R, \alpha)$.

```text
a = 3.0, b = 4.0  ->  R = 5.0, α = atan2(b, a) = 0.9273 rad (53.13°)
  t = 0.0  3 sin t + 4 cos t =  4.0000   5 sin(t + α) =  4.0000
  t = 1.0  3 sin t + 4 cos t =  4.6856   5 sin(t + α) =  4.6856
  t = 2.5  3 sin t + 4 cos t = -1.4092   5 sin(t + α) = -1.4092
  t = 4.0  3 sin t + 4 cos t = -4.8850   5 sin(t + α) = -4.8850
```

Practical use: the peak of the combined signal is $R$ (useful for
clipping checks), and it happens when $t + \alpha = \pi/2$. The
[Fourier pages](fourier-series.md) store waves as $(a, b)$ pairs for
exactly this reason.

## 11. Identities from rotation, not memory

Trig books list dozens of identities. You need to remember one picture:
**rotating by $a$ and then by $b$ is the same as rotating by $a + b$.**

With complex numbers, rotating by $a$ means multiplying by
$\cos a + i\sin a$ (see
[complex-numbers.md](complex-numbers.md#the-key-insight-multiplication--rotate--scale)).
Do two rotations and multiply out the brackets (using $i^2 = -1$):

$$(\cos a + i\sin a)(\cos b + i\sin b) = (\cos a\cos b - \sin a\sin b) + i(\sin a\cos b + \cos a\sin b)$$

The left side is the rotation by $a + b$, i.e. $\cos(a+b) + i\sin(a+b)$.
Match the real and imaginary parts:

$$\cos(a + b) = \cos a\cos b - \sin a\sin b,\qquad \sin(a + b) = \sin a\cos b + \cos a\sin b$$

[euler-formula.md](euler-formula.md#trig-identities-without-memorising)
shows the same thing via $e^{ia}e^{ib} = e^{i(a+b)}$. Set $b = a$ for the
**double angle** formulas:

$$\cos 2a = \cos^2 a - \sin^2 a,\qquad \sin 2a = 2\sin a\cos a$$

```text
rotate 40° then 25°: (0.4226, 0.9063)   rotate 65° once: (0.4226, 0.9063)
cos a cos b − sin a sin b = 0.4226   sin a cos b + cos a sin b = 0.9063
double angle, a = 40°: cos²a − sin²a = 0.1736  cos 80° = 0.1736   2 sin a cos a = 0.9848  sin 80° = 0.9848
```

The same multiplication gives the formula every graphics engine uses to
**rotate a point** $(x, y)$ by $\theta$ about the origin:

$$x' = x\cos\theta - y\sin\theta,\qquad y' = x\sin\theta + y\cos\theta$$

```dart
final rotated = Complex(x, y) * Complex.polar(1, theta);
```

```text
sprite corner (4.0, 1.0) rotated 30°: (2.9641, 2.8660)   via Complex: (2.9641, 2.8660)
```

To rotate about a pivot, subtract the pivot, rotate, add it back. As a
matrix this is the rotation matrix of
[linear-algebra-from-scratch.md](linear-algebra-from-scratch.md#6-a-matrix-is-a-function-that-moves-points).

## 12. Trig equations have many answers

`math.asin(0.5)` returns one angle, $\pi/6$ (30°). But section 5 showed
two things: $\sin$ is symmetric about 90° ($\sin(\pi - x) = \sin x$, so
150° works too), and it repeats every $2\pi$. So the **full** answer to
$\sin x = 0.5$ is

$$x = \frac{\pi}{6} + 2\pi k \quad\text{or}\quad x = \frac{5\pi}{6} + 2\pi k,\qquad k = \dots,-1, 0, 1, 2, \dots$$

In code: take the one answer the library gives, add its mirror partner,
then add whole turns until you leave the range:

```dart
List<double> solveSin(double c, double lo, double hi) {
  final base = math.asin(c);             // in [−π/2, π/2]
  return _allTurns([base, math.pi - base], lo, hi); // + 2πk, keep in range
}
// For cos the mirror partner is −acos(c) instead of π − asin(c).
```

```text
asin(0.5) = 0.5236 (one answer only)
sin x = 0.5 for x in [0, 4π]: 0.5236, 2.6180, 6.8068, 8.9012
  in degrees: 30.0, 150.0, 390.0, 510.0
  brute-force scan finds 4 crossings
```

The brute-force scan (step along, count sign changes of $\sin x - 0.5$)
agrees there are exactly four. For an equation like $\sin(\omega t + \alpha)
= c$, solve for the whole bracket $u = \omega t + \alpha$ first, then undo
it: $t = (u - \alpha)/\omega$. "When is the section 9 wobble at +4 px?"
means $8\sin(\omega t + \pi/2) = 4$:

```text
when is the wobble at +4 px in the first second? t = 0.0833, 0.4167, 0.5833, 0.9167 s
```

Twice per cycle, two cycles per second: four times. If your code finds only
one, it's missing the mirror partner or the extra turns.

## 13. Products to sums: beats and AM radio

Multiplying two waves gives a sum of two waves, at the **difference** and
the **sum** of their angles. Subtract the two compound angle formulas for
$\cos(a - b)$ and $\cos(a + b)$ and everything but the product cancels:

$$2\sin a\sin b = \cos(a - b) - \cos(a + b)$$

```text
2 sin 70° sin 20° = 0.6428   cos 50° − cos 90° = 0.6428
```

Read backwards, it turns a sum into a product:

$$\sin a + \sin b = 2\sin\frac{a + b}{2}\cos\frac{a - b}{2}$$

**Beats.** Play 440 Hz and 444 Hz together. The right side says you hear
one tone at the average, 442 Hz, whose loudness is shaped by a slow
$\cos$ at 2 Hz. The loudness peaks twice per cycle of that cos, so it
pulses 4 times a second. Musicians tune by turning a peg until the
pulsing stops.

```text
at t = 0.013 s: sin(2π·440.0·t) + sin(2π·444.0·t) = -1.9727   2 sin(2π·442.0·t) cos(2π·2.0·t) = -1.9727
tone at 442.0 Hz, loudness pulses 4.0 times a second
```

**AM radio** goes the other way: the transmitter multiplies the audio by a
fast carrier wave, which (by the product formula) puts copies of the
audio at carrier ± audio. That's why each station needs a band of
frequencies, not a single one:

```text
AM: carrier 1000.0 kHz × audio 5.0 kHz -> sidebands at 995.0 kHz and 1005.0 kHz
```

## Why developers care

| Where | What trigonometry does there |
|---|---|
| 2D/3D graphics | rotating sprites, cameras and models: $x\cos\theta - y\sin\theta$ |
| Games | aiming and steering with `atan2(dy, dx)`; moving at an angle with `cos`/`sin`; distance checks with Pythagoras |
| UI animation | wobble, pulse and `easeInOutSine` curves; circular progress arcs with $s = r\theta$ |
| Audio and synths | oscillators, LFOs, vibrato, beats, AM/FM synthesis |
| Signals and comms | $a\sin + b\cos$ as amplitude and phase; AM sidebands; [Fourier](fourier-series.md) |
| Maps and geolocation | haversine distance, bearings between coordinates, triangulation |
| Robotics and physics | wheel speed $v = \omega r$, joint angles, projectile paths |
| Input handling | joystick $(x, y)$ to strength and direction; touch gestures (rotate) |

## Exercises

Every numeric answer is printed in section 14 of the script.

1. A character walks in a straight line from $(1, 2)$ to $(9, 17)$. How
   far is that?

   <details><summary>Answer</summary>

   $\Delta x = 8$, $\Delta y = 15$, so $d = \sqrt{64 + 225} = \sqrt{289}$.

   ```text
   Ex 1: distance (1, 2) -> (9, 17) = 17.0
   ```

   </details>

2. An accessible ramp rises 0.5 m over a horizontal run of 6 m. What
   angle does it make with the ground, and how long is its sloping
   surface?

   <details><summary>Answer</summary>

   Rise over run is $\tan\theta$, so $\theta = \operatorname{atan}(0.5/6)$.
   The surface is the hypotenuse: $\sqrt{6^2 + 0.5^2}$.

   ```text
   Ex 2: ramp angle = 4.76°, surface length = 6.021 m
   ```

   </details>

3. A turret at $(10, 10)$ must face a target at $(4, 2)$. Which angle
   should it turn to? What would `atan(dy / dx)` have said, and where would
   that point?

   <details><summary>Answer</summary>

   $\Delta x = -6$, $\Delta y = -8$: the target is down and to the left.
   `atan2` gets the right quadrant; `atan` loses both minus signs and aims
   up and to the right, directly away from the target.

   ```text
   Ex 3: atan2(-8, -6) = -126.87° (= 233.13° going anticlockwise), atan(-8 / -6) = 53.13°
   ```

   </details>

4. A desk fan turns at 1200 rpm with blades 0.15 m long. What is its
   angular velocity in rad/s, and how fast do the blade tips move?

   <details><summary>Answer</summary>

   $\omega = 1200\times2\pi/60$, then $v = \omega r$.

   ```text
   Ex 4: ω = 125.66 rad/s, tip speed = 18.85 m/s
   ```

   </details>

5. A phone measures that it's 3 km from cell tower A and 5 km from tower
   B, and the angle between the two directions at the phone is 120°. How
   far apart are the towers, and what is the area of the triangle?

   <details><summary>Answer</summary>

   Cosine rule: $c^2 = 9 + 25 - 2\cdot3\cdot5\cos120° = 34 + 15 = 49$
   ($\cos 120° = -0.5$; a wide angle makes the far side longer). Area is
   $\frac12\cdot3\cdot5\sin120°$.

   ```text
   Ex 5: tower distance = 7.0000 km, triangle area = 6.4952 km²
   ```

   </details>

6. Write $5\sin t + 12\cos t$ as a single wave $R\sin(t + \alpha)$. At
   what first time $t \ge 0$ does it peak?

   <details><summary>Answer</summary>

   $R = \sqrt{25 + 144} = 13$ and $\alpha = \operatorname{atan2}(12, 5)$.
   The peak is when $t + \alpha = \pi/2$.

   ```text
   Ex 6: R = 13.0, α = 1.1760 rad (67.38°), peak at t = π/2 − α = 0.3948
   ```

   </details>

7. Find every $x$ in $[0, 2\pi]$ with $\cos x = -0.5$.

   <details><summary>Answer</summary>

   `acos(-0.5)` gives $2\pi/3$. The mirror partner is $-2\pi/3$, which
   becomes $4\pi/3$ after adding one turn.

   ```text
   Ex 7: cos x = -0.5 in [0, 2π]: 2.0944, 4.1888
         in degrees: 120.0, 240.0
   ```

   </details>

8. Find every $x$ in $[0, 2\pi)$ with $\sin 2x = 0.5$. How many are there,
   and why twice as many as for $\sin x = 0.5$?

   <details><summary>Answer</summary>

   Let $u = 2x$. As $x$ runs over $[0, 2\pi)$, $u$ runs over
   $[0, 4\pi)$: two full turns, so four answers for $u$
   (section 12). Halve each one.

   ```text
   Ex 8: sin 2x = 0.5 in [0, 2π): 0.2618, 1.3090, 3.4034, 4.4506
         in degrees: 15.0, 75.0, 195.0, 255.0
   ```

   </details>

## Recap

1. **Pythagoras**: $a^2 + b^2 = c^2$ (count a square's area two ways).
   Distance is $\sqrt{\Delta x^2 + \Delta y^2}$.
2. **sin, cos, tan** are side ratios that depend only on the angle:
   SOH CAH TOA. Inverses go from ratio back to angle; **use `atan2(dy, dx)`**
   for directions.
3. **Radians** measure angle as arc length on a radius-1 circle: $2\pi$
   per turn, $s = r\theta$, $v = \omega r$. Dart's trig takes radians.
4. The **unit circle** defines $(\cos\theta, \sin\theta)$ for every angle,
   so sin and cos repeat every $2\pi$ and trig equations have many
   answers.
5. **Polar ↔ Cartesian** is the core swap: $x = r\cos\theta$,
   $y = r\sin\theta$ and back with Pythagoras and `atan2`.
6. **Cosine rule**, **sine rule** and $\frac12 ab\sin C$ handle any
   triangle; haversine does it on a sphere.
7. **Waves** $A\sin(\omega t + \alpha)$ have amplitude, frequency and
   phase like function parameters; $a\sin + b\cos = R\sin(t + \alpha)$.
8. **Identities come from rotation**: rotate by $a$ then $b$ equals rotate
   by $a + b$. Products of waves become sums (beats, AM).
