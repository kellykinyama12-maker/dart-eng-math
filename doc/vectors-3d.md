# Vectors in 2D and 3D from scratch

Runnable companion: [bin/vectors_intuition.dart](../bin/vectors_intuition.dart)
(every number on this page is printed by it) ·
Related: [linear-algebra-from-scratch.md](linear-algebra-from-scratch.md)
(vectors as lists, dot product, matrices),
[trigonometry.md](trigonometry.md) (cos, sin, atan2),
[euler-formula.md](euler-formula.md#polar-form-and-rotation) (arrows as
complex numbers), [fourier-series.md](fourier-series.md) (waves built from
spinning arrows), [linear-algebra.md](linear-algebra.md) (library API)

No maths is assumed beyond "add, multiply, square root". This page is for
anyone writing games, graphics, physics or robot code. By the end, these
lines should read like code:

$$\mathbf{a}\cdot\mathbf{b} = |\mathbf{a}||\mathbf{b}|\cos\theta \qquad \mathbf{a}\times\mathbf{b}\perp\mathbf{a},\mathbf{b} \qquad \mathbf{r} = \mathbf{a} + t\,\mathbf{d}$$

```sh
dart run bin/vectors_intuition.dart
```

The code uses a small immutable class, `Vector3`, from
`lib/vector3.dart`:

```dart
import 'package:dart_eng_math/vector3.dart';

const me = Vector3(2, 1, 0);       // x, y, z
const flat = Vector3(3, 4);        // z defaults to 0 for 2D work
final d = (Vector3(10, 7, 0) - me).normalized();
```

## The one-line version

A **vector** is an arrow: a size *and* a direction, stored as three numbers
$(x, y, z)$. You add arrows tip to tail, and subtract them to get "the
arrow from here to there". Then there are two products. The **dot product**
answers "how much do these two arrows point the same way?" and gives a
number. The **cross product** builds "the arrow standing at right angles
to both" and gives a vector. Ray casting, lighting, hit tests, steering
and collision code are mostly these few operations.

| Idea | Game/graphics question | Operation |
|---|---|---|
| sum | where does wind push my drone? | $\mathbf{a} + \mathbf{b}$ |
| difference | where is the enemy from me? | $\mathbf{b} - \mathbf{a}$ |
| length | how far away? how fast? | $\lvert\mathbf{v}\rvert$ |
| unit vector | which way, ignoring distance? | $\hat{\mathbf{v}} = \mathbf{v}/\lvert\mathbf{v}\rvert$ |
| dot product | in front or behind? how bright? | $\mathbf{a}\cdot\mathbf{b}$ |
| cross product | which way is "out of" this triangle? | $\mathbf{a}\times\mathbf{b}$ |
| line | where is the bullet at time $t$? | $\mathbf{a} + t\,\mathbf{d}$ |

## Symbol cheat sheet

| Symbol | Plain meaning | In code |
|---|---|---|
| $\mathbf{v}$, $\vec v$ | a vector. Books use **bold**; on paper people draw a little arrow on top | `Vector3 v` |
| $(x, y, z)$ | the vector's components: how far along each axis | `v.x`, `v.y`, `v.z` |
| scalar | one plain number (speed, mass, time); the word comes from "scale", because multiplying by it stretches a vector | `double` |
| $\lvert\mathbf{v}\rvert$ | length (magnitude) of $\mathbf{v}$; the bars are borrowed from "absolute value" | `v.length` |
| $\hat{\mathbf{v}}$ | "v hat": the unit vector (length 1) pointing the same way | `v.normalized()` |
| $\mathbf{i}, \mathbf{j}, \mathbf{k}$ | unit arrows along x, y, z (named after Hamilton's quaternions, section 6) | `Vector3.i`, `.j`, `.k` |
| $\theta$ | theta: an angle | `theta` |
| $\cos, \sin$ | x and y of the point at angle $\theta$ on a circle of radius 1 | `math.cos`, `math.sin` |
| $\operatorname{atan2}(y, x)$ | the angle of the arrow $(x, y)$, in the right quarter of the circle | `math.atan2(y, x)` |
| $\mathbf{a}\cdot\mathbf{b}$ | "a dot b": dot product, a number | `a.dot(b)` |
| $\mathbf{a}\times\mathbf{b}$ | "a cross b": cross product, a vector | `a.cross(b)` |
| $\perp$ | "is at right angles to" (perpendicular) | `a.dot(b) == 0` |
| $\mathbf{a}\cdot(\mathbf{b}\times\mathbf{c})$ | scalar triple product: volume of a slanted box | `tripleProduct(a, b, c)` |
| $\mathbf{n}$ | a normal: an arrow sticking straight out of a surface | `normal` |
| $t$ | a parameter: "how many steps along the line" (often time) | `t` |
| $\omega$ | omega: angular speed in radians per second ($2\pi \times$ frequency) | `omega` |
| $\phi$ | phi: a phase, the starting angle of a spinning arrow | `phase` |

The dot and cross symbols were chosen by the American physicist Josiah
Willard Gibbs around 1880, when he trimmed Hamilton's quaternions down into
the "vector analysis" engineers use today.

## 1. Scalars and vectors: speed vs velocity

A **scalar** is one plain number: 5 m/s, 20 °C, 3 kg. A **vector** carries a
direction as well. "5 m/s" is a speed. "5 m/s heading north-east-ish" is a
velocity, written as components: how much east ($x$) and how much north
($y$) you move each second.

```text
velocity A = (3.0, 4.0) m/s   speed |A| = 5.0 m/s
velocity B = (-5.0, 0.0) m/s   speed |B| = 5.0 m/s   same speed, different velocity
```

The **length** of a vector comes from Pythagoras. The arrow $(3, 4)$ is
the long side of a right-angled triangle with sides 3 and 4:

$$\lvert\mathbf{v}\rvert = \sqrt{x^2 + y^2 + z^2}\qquad \lvert(3, 4)\rvert = \sqrt{9 + 16} = 5$$

Both velocities above have speed 5, but they send you to very different
places. That's why a game stores a velocity, not a speed.

## 2. Drawing arrows and adding them tip to tail

Draw a vector as an arrow. Its position on the page doesn't matter: only
its length and the way it points. To **add** two vectors, put the tail of
the second on the tip of the first. The sum is the arrow from the very
start to the very end. In code, you just add matching components:

$$\mathbf{a} + \mathbf{b} = (a_x + b_x,\ a_y + b_y,\ a_z + b_z)$$

A drone flies at 12 m/s east relative to the air, while the air itself
drifts north at 5 m/s. Over the ground it moves at the sum:

```text
drone through the air = (12.0, 0.0) m/s
wind                  = (0.0, 5.0) m/s
ground velocity       = (12.0, 5.0) m/s   ground speed = 13.0 m/s   heading = 22.62° north of east
order does not matter: wind + drone = (12.0, 5.0)
```

Two things to notice. The ground speed (13) is *not* 12 + 5, because the
arrows point different ways. And the order of addition doesn't matter:
walking "east then north" ends at the same spot as "north then east".

**Scaling** a vector by a number multiplies every component: `v * 2`
doubles its length, `v * -1` (or `-v`) flips it round.

## 3. Components with cos and sin, and back with atan2

Often you know an arrow as "length $r$ at angle $\theta$" (a ball kicked at
30 m/s, 40° up). Code wants $(x, y)$. [trigonometry.md](trigonometry.md)
explains that $\cos\theta$ and $\sin\theta$ are the x and y of the point
at angle $\theta$ on a circle of radius 1. Scale that circle up to radius
$r$:

$$x = r\cos\theta \qquad y = r\sin\theta$$

This is called **resolving** the vector into components. Going the other
way, the length is Pythagoras and the angle is $\operatorname{atan2}$:

$$r = \sqrt{x^2 + y^2} \qquad \theta = \operatorname{atan2}(y, x)$$

```text
ball launched at 30.0 m/s, 40.0° up: vx = 22.981  vy = 19.284
back again: length = 30.000  angle = atan2(vy, vx) = 40.000°
arrow (-3, -3): atan(y/x) = 45.0° (wrong quarter)   atan2(y, x) = -135.0° (correct)
```

Why `atan2` and not plain `atan(y / x)`? The division throws away the
signs: $(-3)/(-3) = 3/3$, so `atan` can't tell "down-left" from
"up-right". `atan2` takes $y$ and $x$ separately, checks both signs, and
returns an angle in the correct quarter (between $-180°$ and $180°$). It
also copes with $x = 0$. Always use `atan2` to turn a vector into a heading.

## 4. Subtraction: where is the enemy, and how fast are we closing?

Subtraction is addition of the flipped arrow: $\mathbf{b} - \mathbf{a} =
\mathbf{b} + (-\mathbf{a})$. The one fact worth memorising:

> **$\mathbf{b} - \mathbf{a}$ is the arrow from $\mathbf{a}$ to
> $\mathbf{b}$.** Target minus source.

The same works for velocities: enemy velocity minus my velocity is how the
enemy appears to move *from my seat*. This is **relative velocity**. The
**closing speed** is how fast the gap shrinks. It's the part of the
relative velocity pointing along the gap, with a minus sign so that
"getting closer" is positive (the dot product in section 8 measures "the
part along"):

$$\text{closing speed} = -\,\frac{(\mathbf{v}_\text{enemy} - \mathbf{v}_\text{me})\cdot(\mathbf{p}_\text{enemy} - \mathbf{p}_\text{me})}{\lvert\mathbf{p}_\text{enemy} - \mathbf{p}_\text{me}\rvert}$$

```text
enemy − me          = (8.0, 6.0, 0.0)   distance = 10.0
enemy vel − my vel  = (-4.0, -3.0, 0.0)
closing speed       = 5.0 m/s   time to contact ≈ 2.0 s
check at t = 2 s:   me (8.0, 1.0, 0.0)   enemy (8.0, 1.0, 0.0)
```

Here the relative velocity points straight back along the gap, so the two
really do meet after $10 / 5 = 2$ seconds. The last line checks it by
moving both of them forward 2 seconds. Collision prediction, homing
missiles and "will these two aircraft get too close?" alerts all start with
these two subtractions.

## 5. Unit vectors and normalisation

A **unit vector** has length exactly 1. It's pure direction: "which way",
with "how far" removed. To make one, divide by the length. This is called
**normalising**:

$$\hat{\mathbf{v}} = \frac{\mathbf{v}}{\lvert\mathbf{v}\rvert}$$

Multiply a unit vector by a speed and you get a velocity of exactly that
speed. That's how "chase the enemy at 4 m/s" is written:

```text
direction to enemy = (0.8, 0.6, 0.0)   length = 1.0
chase at 4 m/s     = (3.2, 2.4, 0.0)
keys right+up raw input (1, 1): speed × 1.414   normalised (0.707, 0.707): speed × 1.000
normalising (0, 0, 0): Cannot normalise the zero vector
```

The third line is a classic game bug. If "right" is $(1, 0)$ and "up" is
$(0, 1)$, holding both gives $(1, 1)$ with length $\sqrt2 \approx 1.414$:
diagonal movement is 41% faster. Normalise the input first.

The zero vector has no direction, so normalising it divides by zero.
`Vector3.normalized()` throws rather than quietly returning `NaN`s. In real
code, check `lengthSquared` against a small number before normalising
(e.g. when the player isn't pressing anything).

## 6. i, j, k: just names for the x, y, z axes

Physics books write vectors like $3\mathbf{i} - 2\mathbf{j} + 5\mathbf{k}$.
That's only another spelling of $(3, -2, 5)$. $\mathbf{i}$, $\mathbf{j}$
and $\mathbf{k}$ are the unit arrows along x, y and z, and any vector is
"so much of each":

```text
3i − 2j + 5k = (3, -2, 5)
i·j = 0.0   i×j = (0, 0, 1) = k   j×k = (1, 0, 0) = i   k×i = (0, 1, 0) = j
```

**Where the letters come from.** In 1843 William Rowan Hamilton was trying
to extend complex numbers ($a + bi$, a 2D arrow) to 3D. He found it only
works with *three* imaginary units, and invented **quaternions**,
$a + b\mathbf{i} + c\mathbf{j} + d\mathbf{k}$ with
$\mathbf{i}^2 = \mathbf{j}^2 = \mathbf{k}^2 = \mathbf{i}\mathbf{j}\mathbf{k} = -1$.
He carved that rule into a Dublin bridge. Later Gibbs and Heaviside kept
only the $\mathbf{i}, \mathbf{j}, \mathbf{k}$ part, renamed it "vectors",
and split Hamilton's multiplication into the dot and cross products.
Quaternions never went away, though: game engines use them to store 3D
rotations without gimbal lock.

## 7. Phasors: adding waves is adding spinning arrows

Alternating signals (mains current, audio tones, radio) are sine waves:
$A\sin(\omega t + \phi)$. Here $A$ is the **amplitude** (peak height),
$\omega$ the angular speed and $\phi$ the **phase** (a head start, as an
angle). Picture an arrow of length $A$ spinning anticlockwise at $\omega$
radians per second, starting at angle $\phi$. The wave is the arrow's
height (its y component) over time.
[fourier-series.md](fourier-series.md) builds every periodic signal out of
such spinning arrows.

Now add two waves with the **same** $\omega$. Both arrows spin at the same
rate, so the angle between them never changes. Their tip-to-tail sum is
one rigid arrow, spinning at that same $\omega$. And the height of a sum is
the sum of the heights. So:

> Two sine waves of the same frequency always add up to **one** sine wave
> of that frequency. Its amplitude and phase come from adding the arrows.

These frozen arrows are called **phasors**. Take $3\sin(\omega t)$ plus
$4\sin(\omega t + 60°)$. Resolve each arrow (section 3), add, convert back:

```text
wave 1: 3.0·sin(ωt + 0.0°)   arrow (3.000, 0.000)
wave 2: 4.0·sin(ωt + 60.0°)  arrow (2.000, 3.464)
by components: arrow (5.000, 3.464)   amplitude = 6.083   phase = 34.715°
by complex numbers: 3e^(i0°) + 4e^(i60°) = 5.000 + 3.464i   modulus = 6.083   argument = 34.715°
check at 1001 times over one 50 Hz cycle: largest difference = < 1e-12
```

The amplitude is 6.083, not $3 + 4 = 7$, because the peaks don't line up.
The second route does the same sum with complex numbers. As
[euler-formula.md](euler-formula.md#polar-form-and-rotation) shows,
$Ae^{i\phi}$ is exactly the arrow of length $A$ at angle $\phi$. Adding
complex numbers adds their real (x) and imaginary (y) parts, so it *is*
vector addition. That's why electrical engineers work with AC circuits in
complex numbers. The last line checks the claim: the original sum and the
single combined wave agree at 1001 moments across a cycle.

## 8. The dot product: "how much the same way?"

Multiply matching components and add:

$$\mathbf{a}\cdot\mathbf{b} = a_xb_x + a_yb_y + a_zb_z = \lvert\mathbf{a}\rvert\,\lvert\mathbf{b}\rvert\cos\theta$$

where $\theta$ is the angle between the arrows. The left form is how you
compute it; the right form is what it means. (Why the two are equal is
shown in [linear-algebra-from-scratch.md](linear-algebra-from-scratch.md#3-length-angle-and-cosine-similarity).)
Since $\cos\theta$ is positive below 90°, zero at 90° and negative beyond,
the **sign** of the dot product alone tells you a lot:

| $\mathbf{a}\cdot\mathbf{b}$ | angle | meaning |
|---|---|---|
| $> 0$ | under 90° | roughly the same way |
| $= 0$ | exactly 90° | at right angles |
| $< 0$ | over 90° | roughly opposite |

```text
a = (1, 0, 0)  b = (1, 1, 0)  a·b = 1.0  |a||b| = 1.414  angle = 45.0°
guard at origin facing +x, target (5, 2, 0): facing·target = 5.0 → in front, 21.8° off-centre, inside a 90° view cone: true
guard at origin facing +x, target (-3, 1, 0): facing·target = -3.0 → behind, 161.6° off-centre, inside a 90° view cone: false
push (10, 5, 0) N while the crate moves (4, 0, 0) m: work = 40.0 J (the sideways 5 N does nothing)
projection of (10, 5, 0) onto x = (10, 0, 0)
Lambert: light direction (0, 0, 1) → brightness 1.000
Lambert: light direction (1, 1, 1) → brightness 0.577
Lambert: light direction (1, 0, 0) → brightness 0.000
Lambert: light direction (0, 0, -1) → brightness 0.000
```

Line by line:

- **Angle between vectors**: $\theta = \arccos\frac{\mathbf{a}\cdot\mathbf{b}}{\lvert\mathbf{a}\rvert\lvert\mathbf{b}\rvert}$ (`a.angleTo(b)`).
- **Is the target in front of me?** Dot your facing direction with
  `target - me`. Positive means in front. No square roots, no angles. For a
  view cone, compare the angle (or, faster, the cosine) with half the cone
  width.
- **Work done** by a force is force · displacement. Only the part of the
  push along the motion counts; the sideways part does no work.
- **Projection**: the "shadow" of $\mathbf{a}$ along $\mathbf{b}$ is
  $\frac{\mathbf{a}\cdot\mathbf{b}}{\mathbf{b}\cdot\mathbf{b}}\mathbf{b}$
  (`a.projectOnto(b)`). Sliding along a wall is velocity minus its
  projection onto the wall's normal.
- **Lambert shading**: a surface facing the light head-on is brightest,
  one lit edge-on is dark. Brightness $= \max(0,\ \hat{\mathbf{n}}\cdot\hat{\mathbf{L}})$,
  with both arrows normalised. The `max` stops surfaces facing away from
  the light going negative. Every basic shader has this line.

## 9. The cross product: the arrow at right angles to both

The cross product only exists in 3D. It takes two arrows and builds a third
that stands at right angles to both:

$$\mathbf{a}\times\mathbf{b} = (a_yb_z - a_zb_y,\ \ a_zb_x - a_xb_z,\ \ a_xb_y - a_yb_x)$$

A memory trick for the pattern: the x part uses only y and z, the y part
only z and x, the z part only x and y, cycling $x \to y \to z \to x$.

```text
a = (2, 1, 0)  b = (1, 3, 0)
a × b = (0, 0, 5)   b × a = (0, 0, -5)   (a×b)·a = 0.0   (a×b)·b = 0.0
parallelogram area = |a × b| = 5.0   |a||b| sin θ = 5.0   triangle = 2.5
```

What it gives you:

1. **Perpendicular**: $(\mathbf{a}\times\mathbf{b})\cdot\mathbf{a} = 0$
   and likewise for $\mathbf{b}$.
2. **Direction by the right-hand rule**: point the fingers of your right
   hand along $\mathbf{a}$, curl them towards $\mathbf{b}$; your thumb
   points along $\mathbf{a}\times\mathbf{b}$. That is why
   $\mathbf{i}\times\mathbf{j} = \mathbf{k}$ (section 6).
3. **Order matters**: $\mathbf{b}\times\mathbf{a} = -(\mathbf{a}\times\mathbf{b})$
   (*anti-commutative*). Swap the inputs, flip the thumb.
4. **Length = area**: $\lvert\mathbf{a}\times\mathbf{b}\rvert =
   \lvert\mathbf{a}\rvert\lvert\mathbf{b}\rvert\sin\theta$, the area of the
   parallelogram with sides $\mathbf{a}$ and $\mathbf{b}$. Half of it is
   the triangle's area. Parallel arrows give the zero vector.

### Surface normals and winding order

A mesh triangle with corners $p_0, p_1, p_2$ has normal
$(p_1 - p_0)\times(p_2 - p_0)$. List the same corners in the other order
and the normal flips. Graphics APIs use this **winding order** to decide
which side of a triangle is the front. If the corners appear anticlockwise
from the camera, the normal points at the camera; if clockwise, the
triangle faces away and can be skipped (**backface culling**, roughly
halving the work for closed models):

```text
triangle p0 p1 p2 (anticlockwise seen from +z): normal (0, 0, 1)
same triangle listed p0 p2 p1 (clockwise):      normal (0, 0, -1)
camera at (0.2, 0.2, 5.0), order p0 p1 p2: normal·(camera − p0) = 5.0 → front face, draw
camera at (0.2, 0.2, 5.0), order p0 p2 p1: normal·(camera − p0) = -5.0 → back face, cull
```

Note how cross and dot work together: the cross product makes the normal,
the dot product asks "is the camera on its side?".

### Torque

Turning force (**torque**) is $\boldsymbol{\tau} = \mathbf{r}\times\mathbf{F}$,
where $\mathbf{r}$ runs from the pivot to where you push. Its length is
the twisting strength and its direction is the axis of the twist:

```text
spanner r = (0.25, 0.00, 0.00) m, force (0.0, 40.0, 0.0) N: torque r × F = (0.00, 0.00, 10.00) N·m
spanner r = (0.25, 0.00, 0.00) m, force (20.0, 34.6, 0.0) N: torque r × F = (0.00, 0.00, 8.66) N·m
```

The same 40 N pulled at 60° to the handle (instead of square on) gives
less twist: only the part of the force at right angles to the handle
counts ($\sin 60° \approx 0.866$). Physics engines compute this for every
contact to make boxes tumble.

### Left or right of a line, in 2D

Put two flat vectors (z = 0) into the cross product and only the z part
survives: $a_xb_y - a_yb_x$. Its sign says whether $\mathbf{b}$ turns left
(anticlockwise, positive) or right (clockwise, negative) from
$\mathbf{a}$. With $\mathbf{a}$ = the line's direction and $\mathbf{b}$ =
"line start to point", you get the most used test in 2D geometry:

```text
line (0, 0)→(4, 2), point (1, 3): z of cross =  10 → left
line (0, 0)→(4, 2), point (3, -1): z of cross = -10 → right
line (0, 0)→(4, 2), point (8, 4): z of cross =   0 → on the line
```

```dart
orientation2D(a, b, c); // 1 = left, -1 = right, 0 = collinear
```

Convex hulls, "do these segments cross?", "is the point inside this
triangle?" (same side of all three edges) and steering ("turn left or
right towards the target?") are all built from it.

## 10. The scalar triple product: volume and "are they flat?"

Combine both products: $\mathbf{a}\cdot(\mathbf{b}\times\mathbf{c})$.
$\mathbf{b}\times\mathbf{c}$ is an arrow whose length is the area of the
base spanned by $\mathbf{b}$ and $\mathbf{c}$, pointing straight out of it.
Dotting $\mathbf{a}$ with it keeps only $\mathbf{a}$'s height above that
base. Base area × height = **volume** of the slanted box
(*parallelepiped*) with edges $\mathbf{a}, \mathbf{b}, \mathbf{c}$:

```text
box (2,0,0), (0,3,0), (0,0,4): a·(b×c) = 24.0
slanted box (2,0,0), (1,3,0), (1,1,4): a·(b×c) = 24.0   (same base, same height)
quad corner check: q3 = (5.0, 5.0, 2.0) → volume 0.00 (flat)   q3 = (5.0, 5.0, 2.3) → volume 1.50 (bent)
```

If the volume is 0, the box is squashed flat: the three arrows lie in one
plane (**coplanar**). The last line uses this to check whether a mesh
quad's four corners $q_0..q_3$ are flat, using the edges from $q_0$. The
sign tells you the handedness (whether $\mathbf{a}$ is on the same side as
$\mathbf{b}\times\mathbf{c}$), which is again winding order. In the
[linear algebra page](linear-algebra-from-scratch.md#11-the-determinant-how-much-area-is-scaled),
this number is the determinant of the $3\times3$ matrix with rows
$\mathbf{a}, \mathbf{b}, \mathbf{c}$.

## 11. Lines: $\mathbf{r} = \mathbf{a} + t\,\mathbf{d}$

Every straight line is "start at point $\mathbf{a}$, walk $t$ lots of the
direction $\mathbf{d}$":

$$\mathbf{r}(t) = \mathbf{a} + t\,\mathbf{d}$$

As $t$ runs over all numbers you trace the whole line. If $t$ only runs
from 0 upwards you get a **ray** (a laser, a bullet path, a mouse click
cast into the scene). If $t$ is time and $\mathbf{d}$ a velocity, it's
straight-line movement:

```text
bullet r(t) = (0, 1, 0) + t·(2.0, 0.5, 0.0): t=0 (0.0, 1.0, 0.0)  t=1 (2.0, 1.5, 0.0)  t=2 (4.0, 2.0, 0.0)  t=3 (6.0, 2.5, 0.0)
```

**Closest point on a line.** Which point on the line is nearest to point
$\mathbf{p}$? Project $\mathbf{p} - \mathbf{a}$ onto $\mathbf{d}$ (section
8). That gives the best $t$:

$$t^* = \frac{(\mathbf{p} - \mathbf{a})\cdot\mathbf{d}}{\mathbf{d}\cdot\mathbf{d}}\qquad \text{closest} = \mathbf{a} + t^*\mathbf{d}$$

```text
line through (0, 0, 0) along (1, 2, 2), point (3, 3, 3): t* = 1.6667  closest = (1.667, 3.333, 3.333)
gap = (1.333, -0.333, -0.333)   distance = 1.4142   gap·d = 0.0000 (right angle)
```

The gap from the closest point to $\mathbf{p}$ is at right angles to the
line (its dot with $\mathbf{d}$ is 0): the shortest route always meets the
line square on. Use it for "how close does this bullet pass to the
player?", snapping to a guide line, or picking the nearest edge.

## 12. Planes and the ray–plane hit test

A plane (a floor, a wall, a mirror) is fixed by one point $\mathbf{p}_0$ on
it and a normal $\mathbf{n}$ sticking out of it. A point $\mathbf{r}$ lies
on the plane exactly when the arrow from $\mathbf{p}_0$ to $\mathbf{r}$
runs along the surface, i.e. at right angles to $\mathbf{n}$:

$$\mathbf{n}\cdot(\mathbf{r} - \mathbf{p}_0) = 0 \quad\Longleftrightarrow\quad ax + by + cz = d,\ \ (a, b, c) = \mathbf{n},\ d = \mathbf{n}\cdot\mathbf{p}_0$$

So the plane equation's coefficients **are** the normal. Plug any other
point in: $\mathbf{n}\cdot\mathbf{p} - d$ is positive on the side the normal
points to and negative on the other. Divided by $\lvert\mathbf{n}\rvert$,
it is the signed distance to the plane:

```text
normal (1, 2, 2) through (3, 0, 0): 1x + 2y + 2z = 3
point (1, 1, 3): n·p − d = 6.0   signed distance = 2.000
```

**Ray–plane hit.** Put the ray $\mathbf{o} + t\,\mathbf{d}$ into the plane
equation and solve for $t$:

$$t = \frac{\mathbf{n}\cdot(\mathbf{p}_0 - \mathbf{o})}{\mathbf{n}\cdot\mathbf{d}}$$

Two ways to miss: $\mathbf{n}\cdot\mathbf{d} = 0$ (the ray runs parallel
to the plane) or $t < 0$ (the plane is behind the ray's start).

```text
ray from (2, 8, -3) along (1, -2, 1) vs floor y = 0: hit at (6.0, 0.0, 1.0)
ray from (2, 8, -3) along (1, 0, 0) vs floor y = 0: no hit
ray from (2, 8, -3) along (0, 1, 0) vs floor y = 0: no hit
```

```dart
final hit = rayPlaneIntersection(eye, dir, Vector3.zero, Vector3.j);
if (hit != null) placeMarker(hit); // where the mouse ray meets the floor
```

This is how a strategy game turns a mouse click into a spot on the ground,
and the first step of ray–triangle tests (hit the triangle's plane, then
use cross products to check the point is inside).

## Why developers care

| You want to… | Vector tool |
|---|---|
| Move something at a fixed speed in any direction | normalise the direction, multiply by speed (section 5) |
| Fix "diagonal movement is faster" | normalise the input vector (section 5) |
| Turn a velocity into a heading for a sprite | `atan2(y, x)` (section 3) |
| Predict collisions, homing, closing speed | relative position and velocity by subtraction (section 4) |
| Mix two tones or AC signals of the same frequency | add phasors / complex numbers (section 7) |
| Field-of-view checks, "is it behind me?" | sign of the dot product (section 8) |
| Diffuse lighting in a shader | $\max(0, \hat{\mathbf{n}}\cdot\hat{\mathbf{L}})$ (section 8) |
| Mesh normals, backface culling | cross product + winding order (section 9) |
| Left/right turns, convex hulls, point-in-triangle | `orientation2D` (section 9) |
| Detect flat or degenerate geometry | triple product ≈ 0 (section 10) |
| Bullets, lasers, mouse picking | rays $\mathbf{a} + t\mathbf{d}$ and `rayPlaneIntersection` (sections 11–12) |

## Exercises

All numbers below are printed in the script's final section, "Exercise
answers".

**1. Boat in a current.** A boat moves at 8 m/s north relative to the
water. The river flows 1.5 m/s east. What is its speed over the ground,
and how many degrees east of north is it actually going?

<details><summary>Answer</summary>

Add tip to tail: $(1.5, 8)$. Speed $= \sqrt{1.5^2 + 8^2} \approx 8.14$ m/s.
Measured from north, the angle is $\operatorname{atan2}(\text{east}, \text{north})
= \operatorname{atan2}(1.5, 8) \approx 10.62°$.

```text
E1 ground speed = 8.14 m/s   angle east of north = 10.62°
```

</details>

**2. Resolve a pull.** A crane cable pulls with 50 N at 30° above the
horizontal. Split it into horizontal and vertical components.

<details><summary>Answer</summary>

$50\cos30° \approx 43.30$ N and $50\sin30° = 25.00$ N.

```text
E2 horizontal = 43.30 N   vertical = 25.00 N
```

</details>

**3. Normalise.** Find the length of $\mathbf{v} = 2\mathbf{i} - \mathbf{j} + 2\mathbf{k}$
and the unit vector pointing the same way.

<details><summary>Answer</summary>

$\lvert\mathbf{v}\rvert = \sqrt{4 + 1 + 4} = 3$, so
$\hat{\mathbf{v}} = (2/3, -1/3, 2/3)$.

```text
E3 |v| = 3.0   unit = (0.667, -0.333, 0.667)
```

</details>

**4. Angle between two arrows.** What is the angle between $(1, 2, 3)$ and
$(3, -1, 1)$? Are they closer to "the same way" or "opposite"?

<details><summary>Answer</summary>

Dot product $= 3 - 2 + 3 = 4$. Lengths are $\sqrt{14}$ and $\sqrt{11}$, so
$\cos\theta = 4/\sqrt{154} \approx 0.3223$ and $\theta \approx 71.20°$. The
dot is positive, so they lean the same way (under 90°).

```text
E4 a·b = 4.0   cos θ = 0.3223   θ = 71.20°
```

</details>

**5. Left or right?** A robot drives from $(0, 0)$ towards $(6, 2)$. For
each of the points $(2, 3)$, $(4, -1)$ and $(9, 3)$, is it to the robot's
left, its right, or dead ahead on the line?

<details><summary>Answer</summary>

Compute the z part of $(6, 2)\times(\text{point} - (0, 0))$, i.e.
$6y - 2x$: $14$ (left), $-14$ (right), $0$ (on the line).

```text
E5 point (2, 3): z of cross = 14.0 → left
E5 point (4, -1): z of cross = -14.0 → right
E5 point (9, 3): z of cross = 0.0 → on the line
```

</details>

**6. Triangle area and normal.** A triangle has corners $A = (1, 0, 0)$,
$B = (0, 2, 0)$ and $C = (0, 0, 3)$. Find its area and its unit normal
(using the order A, B, C).

<details><summary>Answer</summary>

$\overrightarrow{AB} = (-1, 2, 0)$ and $\overrightarrow{AC} = (-1, 0, 3)$.
Their cross product is $(6, 3, 2)$ with length $\sqrt{36 + 9 + 4} = 7$. The
area is half of that, $3.5$, and the unit normal is $(6, 3, 2)/7$.

```text
E6 AB×AC = (6, 3, 2)   |AB×AC| = 7.0   area = 3.5   unit normal = (0.857, 0.429, 0.286)
```

</details>

**7. Two equal waves.** Add $5\sin(\omega t)$ and $5\sin(\omega t + 120°)$.
What single wave do you get? (Hint: draw the two arrows.)

<details><summary>Answer</summary>

$5e^{i0°} + 5e^{i120°} = (5 - 2.5) + 4.33i$, which has length 5 and angle
60°. So the sum is $5\sin(\omega t + 60°)$: the same height as each input,
even though you added two of them. The arrows and their sum form an
equilateral triangle.

```text
E7 amplitude = 5.000   phase = 60.0°
```

</details>

**8. Ray meets plane.** A ray starts at the origin and travels along
$(1, 2, 3)$. Where does it hit the plane $x + y + z = 6$? What happens if
the ray travels along $(-1, -2, -3)$ instead?

<details><summary>Answer</summary>

The normal is $(1, 1, 1)$ and $(2, 2, 2)$ is on the plane.
$t = \frac{(1,1,1)\cdot(2,2,2)}{(1,1,1)\cdot(1,2,3)} = 6/6 = 1$, so the hit
is $(1, 2, 3)$. Reversed, $t = -1 < 0$: the plane is behind, so no hit.

```text
E8 hit at (1.0, 2.0, 3.0)
E8 reversed ray: no hit
```

</details>

## Recap

1. A **scalar** is a number; a **vector** is a size plus a direction,
   stored as $(x, y, z)$. Speed is the length of velocity.
2. **Add** tip to tail (add components). $\mathbf{b} - \mathbf{a}$ is the
   arrow **from a to b**; the same trick gives relative velocity.
3. **Resolve** with $x = r\cos\theta$, $y = r\sin\theta$; go back with
   Pythagoras and $\operatorname{atan2}(y, x)$.
4. **Normalise** ($\mathbf{v}/\lvert\mathbf{v}\rvert$) to keep the
   direction and drop the size. The zero vector can't be normalised.
5. $\mathbf{i}, \mathbf{j}, \mathbf{k}$ are the x, y, z unit arrows, a
   leftover from Hamilton's quaternions.
6. Same-frequency waves add like arrows (**phasors**), by components or
   as complex numbers.
7. **Dot**: a number, $\lvert\mathbf{a}\rvert\lvert\mathbf{b}\rvert\cos\theta$.
   Its sign says same way / right angles / opposite. Angles, "in front?",
   work, projection, lighting.
8. **Cross**: a vector at right angles to both, length = parallelogram
   area, direction by the right-hand rule, flips if you swap the inputs.
   Normals, winding, torque, left/right.
9. **Triple product** = volume; 0 means coplanar.
10. Lines are $\mathbf{a} + t\,\mathbf{d}$; planes are
    $\mathbf{n}\cdot(\mathbf{r} - \mathbf{p}_0) = 0$; a ray hits a plane at
    $t = \mathbf{n}\cdot(\mathbf{p}_0 - \mathbf{o}) / \mathbf{n}\cdot\mathbf{d}$.
