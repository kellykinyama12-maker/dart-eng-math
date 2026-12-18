# Euler's formula from scratch

Runnable companion: [bin/euler_formula_intuition.dart](../bin/euler_formula_intuition.dart)
(every number on this page is printed by it) ·
Before this: [Where power series come from](series.md#where-power-series-come-from-the-intuition)
and [complex-numbers.md](complex-numbers.md) ·
After this: [fourier-series.md](fourier-series.md),
[fourier-transform.md](fourier-transform.md),
[laplace-transform.md](laplace-transform.md)

$$e^{i\theta} = \cos\theta + i\sin\theta$$

This one line is behind the FFT, the Fourier and Laplace transforms, 2D
rotation with complex numbers, and the roots-of-unity solver. It looks like
it glues together three unrelated things: the growth constant $e$, the
"imaginary" $i$, and the triangle functions $\cos$ and $\sin$. This page
derives it twice, assuming only the power series intuition from
[series.md](series.md#where-power-series-come-from-the-intuition):

1. **By series** (sections 2–4): plug $i\theta$ into the series for $e^x$
   and sort the terms.
2. **By compounding** (sections 5–6): repeated tiny nudges sideways trace
   out a circle.

```sh
dart run bin/euler_formula_intuition.dart
```

## The one-line version

$e^{i\theta}$ is simply **the point you reach after turning by angle
$\theta$ round a circle of radius 1**: its x is $\cos\theta$ and its y is
$\sin\theta$. Raising $e$ to an imaginary power means "spin", not "grow".
That single fact turns rotations into multiplications, which is why
rotating sprites, mixing audio phases and running an FFT all reuse it.

## Symbol cheat sheet

| Symbol | Plain meaning | In code |
|---|---|---|
| $e$ | 2.71828…, the base where "growth rate = current value" (see [series.md](series.md#4-three-worked-examples)) | `math.e` |
| $e^x$ | for real $x$: $e$ multiplied by itself $x$ times; in general, *defined* by its power series | `math.exp(x)` |
| $i$ | a number with $i\cdot i = -1$; as a 2D vector, the unit step "up" | `Complex(0, 1)` |
| $\theta$ | theta: an angle in radians (a full turn is $2\pi$) | `theta` |
| $z$ | a complex number $a + bi$, i.e. a 2D point $(a, b)$ | `Complex(a, b)` |
| $\lvert z\rvert$, $r$ | length of $z$ (distance from 0) | `z.modulus` |
| $\arg z$ | angle of $z$ from the +x axis | `z.argument` |
| $n!$ | $1\cdot2\cdot3\cdots n$, with $0! = 1$ | a running product |
| $\sum_{n=0}^{\infty}$ | a `for` loop that keeps adding terms | `for (n = 0; …) sum += …` |
| $\cos\theta, \sin\theta$ | x and y of the point at angle $\theta$ on the unit circle | `math.cos`, `math.sin` |
| $e^{i\theta}$ | the point at angle $\theta$ on the unit circle, as one complex number | `Complex.polar(1, theta)` |
| $re^{i\theta}$ | polar form: length $r$, angle $\theta$ | `Complex.polar(r, theta)` |

## 1. The problem: what could $e^{i\theta}$ even mean?

For a whole number, $e^3 = e\cdot e\cdot e$. That reading breaks for
$e^{i}$: you can't multiply $e$ by itself "$i$ times". We need a
definition of $e^x$ that never asks how many times to multiply.

The power series gives one. From
[series.md](series.md#4-three-worked-examples), matching derivatives at 0
gives

$$e^x = 1 + x + \frac{x^2}{2!} + \frac{x^3}{3!} + \frac{x^4}{4!} + \dots = \sum_{n=0}^{\infty}\frac{x^n}{n!}$$

This recipe uses only **add, multiply and divide by a whole number**.
`Complex` supports all three (see
[complex-numbers.md](complex-numbers.md#operations)). So the same loop that
computes $e^x$ for a `double` runs unchanged on a `Complex`:

```dart
Complex expSeries(Complex x, int terms) {
  var term = const Complex(1), sum = const Complex(0);
  for (var n = 0; n < terms; n++) {
    sum = sum + term;
    term = term * x / Complex(n + 1); // next term = previous × x / (n+1)
  }
  return sum;
}
```

**That is the definition of $e^{i\theta}$:** run this loop with
$x = i\theta$. Nothing more mysterious is going on. It's the programmer's
move of making a generic function work for a new type that supports the
same operations. The rest of this page works out what the loop returns.

## 2. Powers of $i$ go round in a cycle of four

Each term contains $(i\theta)^n = i^n\theta^n$, so we need the powers of
$i$. Start from $i\cdot i = -1$ and keep multiplying:

```text
i^0 =   1 + 0i
i^1 =   0 + 1i
i^2 =  -1 + 0i
i^3 =   0 - 1i
i^4 =   1 + 0i      <- back to the start
i^5 =   0 + 1i
```

The pattern $1, i, -1, -i$ repeats forever. As 2D points that's right, up,
left, down: **multiplying by $i$ is a quarter turn** (90°) anticlockwise.
Keep that in mind for section 6.

Compare the derivatives of $\sin$ in
[series.md](series.md#4-three-worked-examples), which also cycle with
period four: $\sin, \cos, -\sin, -\cos$. That shared "cycle of four" is the
whole reason the formula works.

## 3. Run the loop with $x = i\theta$

With $\theta = 1$, every term is the previous term $\times\, i\theta/n$.
Because of the cycle, the terms alternate between purely real and purely
imaginary:

```text
n= 0  term =  1.000000 + 0.000000i   running sum =  1.000000 + 0.000000i
n= 1  term =  0.000000 + 1.000000i   running sum =  1.000000 + 1.000000i
n= 2  term = -0.500000 + 0.000000i   running sum =  0.500000 + 1.000000i
n= 3  term =  0.000000 - 0.166667i   running sum =  0.500000 + 0.833333i
n= 4  term =  0.041667 + 0.000000i   running sum =  0.541667 + 0.833333i
n= 5  term =  0.000000 + 0.008333i   running sum =  0.541667 + 0.841667i
n= 6  term = -0.001389 + 0.000000i   running sum =  0.540278 + 0.841667i
n= 7  term =  0.000000 - 0.000198i   running sum =  0.540278 + 0.841468i
n= 8  term =  0.000025 + 0.000000i   running sum =  0.540303 + 0.841468i
n= 9  term =  0.000000 + 0.000003i   running sum =  0.540303 + 0.841471i
n=10  term =  0.000000 + 0.000000i   running sum =  0.540302 + 0.841471i
cos θ + i·sin θ          =  0.540302 + 0.841471i
```

The sum homes in on $\cos 1 + i\sin 1$. Plotted, the running sums zig-zag
right, up, left, down with shrinking steps, a squared-off spiral closing in
on the point at angle 1 on the unit circle. The factorials make the steps
shrink fast, so the series converges for every $\theta$.

## 4. Sort the terms: the derivation

Write out the series with $x = i\theta$ and replace each $i^n$ using the
cycle:

$$e^{i\theta} = 1 + i\theta + \frac{(i\theta)^2}{2!} + \frac{(i\theta)^3}{3!} + \frac{(i\theta)^4}{4!} + \frac{(i\theta)^5}{5!} + \dots$$

$$= 1 + i\theta - \frac{\theta^2}{2!} - i\frac{\theta^3}{3!} + \frac{\theta^4}{4!} + i\frac{\theta^5}{5!} - \dots$$

Now `groupBy` whether a term has an $i$ in it. Even $n$ give real terms and
odd $n$ give imaginary terms:

$$e^{i\theta} = \underbrace{\left(1 - \frac{\theta^2}{2!} + \frac{\theta^4}{4!} - \dots\right)}_{\text{even }n\text{: real part}} + i\underbrace{\left(\theta - \frac{\theta^3}{3!} + \frac{\theta^5}{5!} - \dots\right)}_{\text{odd }n\text{: imaginary part}}$$

The second bracket is exactly the series for $\sin\theta$ derived in
[series.md](series.md#4-three-worked-examples). The first is the series for
$\cos\theta$: the derivatives of $\cos$ at 0 cycle $1, 0, -1, 0$, which
keeps the even powers with alternating signs. So

$$\boxed{e^{i\theta} = \cos\theta + i\sin\theta}$$

The script checks both brackets numerically:

```text
even terms: 1 − θ²/2! + θ⁴/4! − … = 0.5403023059   cos(1) = 0.5403023059
odd terms:  θ − θ³/3! + θ⁵/5! − … = 0.8414709848   sin(1) = 0.8414709848
```

**Where the "funny" pieces came from:**

- **$e$** contributed the recipe $\sum x^n/n!$: every coefficient is
  $1/n!$ because $e^x$ is its own derivative.
- **$i$** contributed the cycle $1, i, -1, -i$. It splits the terms into
  two piles (real, imaginary) and supplies the alternating signs.
- **$\cos$ and $\sin$** turned up because their series are exactly
  "$1/n!$ with a cycle-of-four sign pattern", split into even and odd.
- **$\theta$** is just the input, and the result shows it acts as an
  angle in radians.

## 5. Second derivation: compound interest goes round a circle

There's another definition of $e^x$ that doesn't use series. It's the
compound interest limit:

$$e^x = \lim_{n\to\infty}\left(1 + \frac{x}{n}\right)^n$$

Read it as code: split the growth into $n$ tiny steps, and at each step
multiply by $(1 + x/n)$. With real $x$, every step grows the value a
little. With $x = i\theta$, every step multiplies by $1 + i\theta/n$: "keep
what you have, plus a tiny bit of it **turned 90°**". That's a tiny
rotation. $n$ tiny rotations of $\theta/n$ each add up to a rotation by
$\theta$. With $\theta = \pi$ (half a turn) you should end up at $-1$:

```text
n=      1  (1 + iπ/n)ⁿ =  1.000000 + 3.141593i   |z| = 3.296908
n=      4  (1 + iπ/n)ⁿ = -2.320597 + 1.203700i   |z| = 2.614205
n=     10  (1 + iπ/n)ⁿ = -1.593362 + 0.156064i   |z| = 1.600987
n=    100  (1 + iπ/n)ⁿ = -1.050560 + 0.001085i   |z| = 1.050560
n=1000000  (1 + iπ/n)ⁿ = -1.000005 + 0.000000i   |z| = 1.000005
```

The angle is right almost immediately, but the length drifts above 1. Each
nudge goes along the tangent, which leaves the circle slightly (each step
has length $\sqrt{1 + \theta^2/n^2} > 1$). As $n$ grows the error per step
shrinks faster than the number of steps grows, and the walk hugs the
circle. If you've read [numerical-calculus.md](numerical-calculus.md), this
is literally **Euler's method** stepping the equation $z' = iz$, with the
same "smaller step, smaller drift" behaviour as a game physics loop.

## 6. Why a circle: velocity at right angles to position

Section 5 suggests the cleanest argument of all. Define $z(\theta) =
e^{i\theta}$ and treat $\theta$ as time. Then:

- **Start:** $z(0) = e^0 = 1$, the point $(1, 0)$.
- **Velocity:** differentiating $e^{i\theta}$ gives $i\,e^{i\theta} = i\,z$.
  (The chain rule; or differentiate the series term by term.)
- **Multiplying by $i$ turns a vector 90° and keeps its length:**

```text
z =  0.9553 + 0.2955i  i·z = -0.2955 + 0.9553i  |z| = 1.0000  |i·z| = 1.0000  z·(i·z) = 0.0000
z =  0.5403 + 0.8415i  i·z = -0.8415 + 0.5403i  |z| = 1.0000  |i·z| = 1.0000  z·(i·z) = 0.0000
```

So the point always moves **at right angles to the line from the centre**,
at **speed 1**. Moving perpendicular to the radius never changes your
distance from the centre: that's circular motion, like a ball on a string.
The radius stays 1. After time $\theta$ at speed 1, the point has travelled
an arc of length $\theta$ round a circle of radius 1, and on such a circle
arc length *is* the angle in radians. So $e^{i\theta}$ is the point at angle
$\theta$, which by definition of cos and sin is
$(\cos\theta, \sin\theta) = \cos\theta + i\sin\theta$.

This also explains **why radians**: the formula only comes out this clean
when angle is measured as distance travelled round a unit circle.

## 7. What you get for free

### $e^{i\pi} = -1$

Half a turn round the unit circle lands on $(-1, 0)$:

```text
e^(iπ) = -1.000000 + 0.000000i   cleaned: -1.0   e^(iπ) + 1 = 0.0
```

Written as $e^{i\pi} + 1 = 0$, it's often called the most beautiful
equation in maths. Through Euler's formula, it just says "half a turn
points backwards".

### Polar form and rotation

Any complex number is a length times a direction:
$z = r\,e^{i\theta}$ (`Complex.polar(r, theta)`). Because exponents add
when you multiply, $e^{ia}\cdot e^{ib} = e^{i(a+b)}$:

**multiplying complex numbers multiplies lengths and adds angles.** So
rotating a 2D point is one multiplication:

```dart
Complex(3, 4) * Complex.polar(1, math.pi / 2); // -4.0000 + 3.0000i: (3,4) turned 90°
```

This is the rotation trick in
[complex-numbers.md](complex-numbers.md#the-key-insight-multiplication--rotate--scale),
now with its justification.

### Trig identities without memorising

Expand both sides of $e^{i(a+b)} = e^{ia}e^{ib}$ and match real and
imaginary parts:

$$\cos(a+b) + i\sin(a+b) = (\cos a + i\sin a)(\cos b + i\sin b)$$
$$= (\cos a\cos b - \sin a\sin b) + i(\sin a\cos b + \cos a\sin b)$$

```text
real part:  cos a·cos b − sin a·sin b = -0.227202   cos(a+b) = -0.227202
imag part:  sin a·cos b + cos a·sin b = 0.973848   sin(a+b) = 0.973848
```

Both angle-addition formulas fall out of one complex multiplication (FOIL
with $i^2 = -1$). De Moivre's theorem $(\cos\theta + i\sin\theta)^n =
\cos n\theta + i\sin n\theta$ is the same idea applied $n$ times.

### cos and sin are two opposite spins

Add or subtract $e^{i\theta}$ and $e^{-i\theta}$ (the same point mirrored
below the axis): the imaginary or real parts cancel.

$$\cos\theta = \frac{e^{i\theta} + e^{-i\theta}}{2},\qquad \sin\theta = \frac{e^{i\theta} - e^{-i\theta}}{2i}$$

```text
(e^(iθ) + e^(−iθ))/2  =  0.621610 + 0.000000i   cos θ = 0.621610
(e^(iθ) − e^(−iθ))/2i =  0.783327 + 0.000000i   sin θ = 0.783327
```

This is where the **negative frequencies** in the
[Fourier pages](fourier-series.md#7-the-complex-form-where-i-and-e-come-from)
come from: a real wave is one forward spin plus one backward spin.

### Roots of unity and the FFT

$e^{2\pi i k/n}$ for $k = 0 \dots n-1$ are $n$ points evenly spaced round
the circle. Each one, raised to the power $n$, goes round a whole number of
times and lands on 1, so they're the $n$ solutions of $z^n = 1$. Together
they cancel out:

```text
k=0  root =  1.0000 + 0.0000i   root⁸ =  1.0000 + 0.0000i
k=1  root =  0.7071 + 0.7071i   root⁸ =  1.0000 + 0.0000i
k=2  root =  0.0000 + 1.0000i   root⁸ =  1.0000 + 0.0000i
k=3  root = -0.7071 + 0.7071i   root⁸ =  1.0000 + 0.0000i
k=4  root = -1.0000 + 0.0000i   root⁸ =  1.0000 + 0.0000i
k=5  root = -0.7071 - 0.7071i   root⁸ =  1.0000 + 0.0000i
k=6  root =  0.0000 - 1.0000i   root⁸ =  1.0000 + 0.0000i
k=7  root =  0.7071 - 0.7071i   root⁸ =  1.0000 + 0.0000i
sum of all 8 roots = 0.0  (they cancel: FFT twiddles)
```

These are the **twiddle factors** of the [FFT](fourier.md#the-fft-divide-and-conquer)
and the roots returned by the [binomial equation solver](equations.md#binomial-equations).
The cancellation is the "different frequencies average to zero" fact
([orthogonality](fourier-series.md#4-the-trick-that-finds-the-recipe-multiply-and-average)).

### Spirals: the Laplace probe

Let the exponent have a real part too: $e^{(\sigma + i\omega)t} =
e^{\sigma t}\cdot e^{i\omega t}$, a length that grows or shrinks times a
point spinning round. That spiral is the probe of the
[Laplace transform](laplace-transform.md#2-the-probe-is-a-spiral-the-s-plane),
and the poles of a system are points where this kind of spiral appears in
the answer.

## 8. Why developers care

| Where | What Euler's formula does there |
|---|---|
| 2D graphics, games | rotation = one complex multiply; chaining rotations = multiplying |
| FFT, audio, Wi-Fi/5G (OFDM) | every twiddle factor and frequency bin is $e^{-2\pi ik/N}$ |
| Signal processing, filters | a sine wave is handled as a rotating complex number (a *phasor*), so delays become rotations and filters become multiplications |
| Control systems, animation springs | solutions $e^{pt}$ with complex $p$ are decaying oscillations; see [poles](laplace-transform.md#7-poles-the-denominator-tells-the-whole-story) |
| Quantum computing | qubit phases are $e^{i\theta}$ |
| Maths libraries | `sin`/`cos` and `exp` share one series, and identities replace memorised tables |

## Exercises

Every numeric answer is printed in section 7 ("Exercise answers") of the
script.

1. A sprite-animation loop advances a frame index and multiplies a
   direction by $i$ once per tick. After 2027 ticks, starting from $1$,
   which way does it point?

   <details><summary>Answer</summary>

   Powers of $i$ repeat every four (section 2), so only $2027 \bmod 4$
   matters. A remainder of 3 means three quarter turns: straight down.
   The script multiplies 2027 times to confirm.

   ```text
   Ex 1: i^2027 = 0 - 1i   (2027 mod 4 = 3)
   ```

   </details>

2. A 2D editor rotates the point $(2, 1)$ by 30° anticlockwise about the
   origin. Do it with one complex multiplication.

   <details><summary>Answer</summary>

   30° is $\pi/6$, so multiply $2 + i$ by $e^{i\pi/6} =
   \cos 30° + i\sin 30°$. Lengths multiply (by 1) and angles add.

   ```text
   Ex 2: (2 + 1i)·e^(iπ/6) = 1.2321 + 1.8660i
   ```

   </details>

3. A gamepad stick reports $(-3, 3)$. Write it in polar form
   $re^{i\theta}$: how hard is it pushed, and in which direction?

   <details><summary>Answer</summary>

   $r = \sqrt{9 + 9} = 3\sqrt2$, and the angle comes from `atan2(3, -3)`,
   which picks the upper-left quadrant correctly.

   ```text
   Ex 3: r = 4.2426, θ = 2.3562 rad (135.00°)
   ```

   </details>

4. An audio mixer adds two tones of the same frequency:
   $3\cos(\omega t)$ and $4\cos(\omega t + \pi/2)$. What is the amplitude
   and phase of the mix?

   <details><summary>Answer</summary>

   Represent each tone as a phasor (a fixed complex number that spins at
   $\omega$): $3e^{i0} = 3$ and $4e^{i\pi/2} = 4i$. Same-frequency spins
   add like vectors, so the mix is $3 + 4i$, a single wave of length 5 at
   angle $\operatorname{atan2}(4, 3)$. Sampling the sum over one cycle
   finds the same peak.

   ```text
   Ex 4: amplitude = 5.0000, phase = 0.9273 rad (53.13°), sampled peak = 5.0000
   ```

   </details>

5. A physics loop makes an orbiting object go round once in 360 frames by
   adding a 90°-turned copy of its position each frame, i.e. multiplying
   by $1 + i\cdot 2\pi/360$. How far from the centre is it after one lap?
   What if each frame multiplies by $e^{i\cdot 2\pi/360}$ instead?

   <details><summary>Answer</summary>

   This is the compounding walk from section 5 with $n = 360$. Each nudge
   has length $\sqrt{1 + (2\pi/360)^2} > 1$, and 360 of them compound.
   Multiplying by an exact unit-length rotation keeps the radius at 1
   (apart from rounding).

   ```text
   Ex 5: after 360 frames: naive |z| = 1.0564 (5.64% too far out), e^(iθ/n) steps |z| = 1.0000
   ```

   </details>

6. A tiny embedded maths library evaluates $e^{i\theta}$ with the series
   loop from section 1. How many terms does it need at $\theta = \pi$
   before the result is within $10^{-6}$ of $-1$?

   <details><summary>Answer</summary>

   Keep adding terms until the distance to the exact point $e^{i\pi}$
   drops below the tolerance. Bigger angles need more terms, because
   $\pi^n$ outgrows $n!$ for a while before the factorial wins. That is
   why real libraries first reduce the angle into a small range.

   ```text
   Ex 6: θ = π needs 17 terms (up to n = 16); error = 7.85e-7
   ```

   </details>

7. A three-phase power feed carries 10 A on each phase, at angles 0°,
   120° and 240°. The neutral wire carries the sum. What is it when the
   phases are balanced, and when phase B drops to 7 A?

   <details><summary>Answer</summary>

   Treat each current as $I e^{i\phi}$. Balanced, these are scaled cube
   roots of unity, which cancel exactly (section 7). With phase B at 7 A
   the cancellation is incomplete: the leftover equals 3 A pointing
   opposite phase B.

   ```text
   Ex 7: balanced neutral |I| = 0.0000 A; phase B at 7 A: I = 1.5000 - 2.5981i, |I| = 3.0000 A
   ```

   </details>

8. A UI spring animation follows $z(t) = e^{(-0.5 + 2i)t}$, and the
   on-screen offset is its real part. At $t = 3$ s, what are the offset
   and the envelope, how many turns has the spiral made, and when does
   the envelope drop below 1% so the animation can stop?

   <details><summary>Answer</summary>

   Split the exponent: $e^{-0.5t}$ is the shrinking length and $e^{2it}$
   the spin. At $t = 3$ the length is $e^{-1.5}$ and the angle is 6 rad,
   just under one turn. The envelope hits 0.01 when
   $e^{-0.5t} = 0.01$, i.e. $t = \ln(100)/0.5$.

   ```text
   Ex 8: z(3) = 0.2142 - 0.0623i, |z| = 0.2231, turns = 0.9549, |z| < 1% after t = 9.2103 s
   ```

   </details>

## Recap

1. $e^x$ is *defined* by its power series $\sum x^n/n!$, which only needs
   $+$ and $\times$, so it works for complex $x$.
2. Powers of $i$ cycle $1, i, -1, -i$. Plugging in $i\theta$ sorts the
   series into even (real) and odd (imaginary) terms with alternating signs:
   exactly the cos and sin series.
3. Independently: $(1 + i\theta/n)^n$ is $n$ tiny 90°-nudges, i.e. tiny
   rotations, adding up to a rotation by $\theta$.
4. Most directly: the velocity of $e^{i\theta}$ is $i$ times its position,
   at right angles, speed 1. That's motion round the unit circle, and
   $\theta$ is the arc length, i.e. the angle in radians.
5. Consequences: $e^{i\pi} = -1$, rotation by multiplication, trig identities,
   cos/sin as opposite spins, roots of unity and the FFT, and Laplace's
   spirals.
