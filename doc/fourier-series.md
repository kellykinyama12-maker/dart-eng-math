# Fourier series from scratch

Runnable companion: [bin/fourier_series_intuition.dart](../bin/fourier_series_intuition.dart)
(every number on this page is printed by it) ·
Source: `fourierSeries` in [lib/series.dart](../lib/series.dart), `fft` in
[lib/fourier.dart](../lib/fourier.dart), half-range series and
`harmonicAnalysis` in [lib/fourier_extras.dart](../lib/fourier_extras.dart) ·
Next: [fourier-transform.md](fourier-transform.md) (non-repeating signals),
[series.md](series.md#fourier-series-fourierseries) (API reference),
[fourier.md](fourier.md) (DFT, FFT, real-world uses)

This page assumes **no prior knowledge** beyond basic programming. It
explains the Fourier series formula one symbol at a time, so that by the end
this line should read like ordinary code:

$$f(t) = \frac{a_0}{2} + \sum_{n=1}^{\infty}\left(a_n\cos n\omega t + b_n\sin n\omega t\right),\qquad a_n = \frac{2}{T}\int_0^T f(t)\cos(n\omega t)\,dt$$

```sh
dart run bin/fourier_series_intuition.dart
```

## The one-line version

Any signal that **repeats** can be rebuilt by adding up plain waves whose
frequencies are 1×, 2×, 3×, … the repeat rate. A Fourier series is the list
of *how much of each wave* you need. It is a recipe, in the same way that
`(r, g, b)` is a recipe for a colour or the notes in a chord are a recipe
for a sound.

```dart
// The whole idea, as code. The coefficient lists ARE the Fourier series.
double rebuild(double t, double average, List<double> a, List<double> b, double w) {
  var sum = average;
  for (var n = 1; n <= a.length; n++) {
    sum += a[n - 1] * cos(n * w * t) + b[n - 1] * sin(n * w * t);
  }
  return sum;
}
```

The rest of this page explains where `w`, `n`, `a` and `b` come from and how
to compute `a` and `b` from a signal.

## Symbol cheat sheet

Come back to this table whenever a symbol looks strange. Each one is
explained properly in the sections below.

| Symbol | Name | Plain meaning | In code |
|---|---|---|---|
| $t$ | time | where you are along the signal | `double t` |
| $f(t)$ | the signal | value of the signal at time $t$ | `double Function(double t) f` |
| $T$ | period | how long until the signal repeats | `period` |
| $f$ (as a number) | frequency | repeats per second, $1/T$ (Hz). Not the same $f$ as $f(t)$; maths reuses letters | `1 / period` |
| $\pi$ | pi | 3.14159…; a full circle is $2\pi$ radians | `math.pi` |
| $\omega$ | omega, angular frequency | converts seconds into angle: $2\pi/T$ radians per second | `w = 2 * pi / period` |
| $n$ | harmonic number | "this wave fits $n$ times into one period" | loop variable `n` |
| $\cos, \sin$ | cosine, sine | the basic smooth wave shapes | `math.cos`, `math.sin` |
| $a_n, b_n$ | Fourier coefficients | how much $\cos(n\omega t)$ and $\sin(n\omega t)$ the signal contains | `List<double> a, b` |
| $a_0/2$ | DC term, offset | the signal's average value | `average` |
| $A_n, \varphi_n$ | amplitude, phase | size and time-shift of harmonic $n$: $\sqrt{a_n^2+b_n^2}$ and `atan2(b, a)` | `amplitudes` |
| $\sum_{n=1}^{\infty}$ | sum | a `for` loop over $n$ (in practice, stop after enough terms) | `for (n = 1; …; n++) sum += …` |
| $\int_0^T \dots dt$ | integral | the sum of `value * dt` over tiny steps from 0 to $T$ | see [integration.md](integration.md) |
| $\frac{1}{T}\int_0^T$ | average over a period | integral divided by length = the mean value | `averageOverPeriod` |
| $i$ (or $j$) | imaginary unit | $\sqrt{-1}$; engineers write $j$ because $i$ means current | `Complex(0, 1)` |
| $e^{i\theta}$ | complex exponential | a point on the unit circle at angle $\theta$: $\cos\theta + i\sin\theta$ | `Complex.polar(1, theta)` |
| $c_n$ | complex coefficient | $a_n$ and $b_n$ packed into one complex number | `Complex` |
| $x_t$, $N$ | samples, sample count | the measured array and its length | `List<num> samples` |
| $k$ | frequency bin | the discrete version of $n$ | index into the FFT output |
| $X_k$ | DFT output | the discrete version of $c_k$ (times $N$) | `fft(samples)[k]` |

## 1. Waves are angles in disguise

### Radians and $2\pi$

`math.cos` and `math.sin` take an **angle**, measured in **radians**. Walk
around a circle of radius 1 and measure the distance you walked: that
distance *is* the angle in radians. The full circumference is $2\pi$, so

- a full turn is $2\pi \approx 6.283$ radians (360°),
- half a turn is $\pi$ (180°), a quarter turn is $\pi/2$ (90°).

That is the only reason $2\pi$ appears everywhere in Fourier formulas: it
means **"one full cycle"**.

### Where cos and sin come from

Put a dot on that circle and spin it at a steady speed. At every moment:

- `cos(angle)` is the dot's **x** coordinate (left–right),
- `sin(angle)` is the dot's **y** coordinate (up–down).

Plot either coordinate against time and you get a smooth wave between −1
and +1. sin is the same wave as cos, just a quarter turn later. So **a wave
is a spinning dot viewed from the side**. Keep that picture; it explains
everything else on this page, including the complex numbers at the end.

### $T$, $f$ and $\omega$: turning time into angle

A signal repeats every $T$ seconds: its **period**. For daily web traffic,
$T = 24$ hours. To draw one wave per period, we need an angle that grows
from 0 to $2\pi$ while time goes from 0 to $T$:

$$\text{angle} = 2\pi\cdot\frac{t}{T}$$

`t / T` is "what fraction of the period has passed" (0.0 to 1.0); times
$2\pi$ turns that fraction into an angle. Two shorthands are common:

- **frequency** $f = 1/T$: cycles per second (hertz, Hz) or per hour, etc.
- **angular frequency** $\omega = 2\pi/T = 2\pi f$: radians per second.

So $\omega t$ is simply "the angle at time $t$". **$\omega$ is a unit
conversion factor, seconds → radians**, nothing more. From section 1 of the
companion script, with $T = 24$ h:

```text
T = 24.0 h, f = 1/T = 0.0417 cycles/h, ω = 2π/T = 0.2618 rad/h
t =  0 h  angle ωt = 0.000 rad  cos(ωt) = 1.000
t =  6 h  angle ωt = 1.571 rad  cos(ωt) = 0.000
t = 12 h  angle ωt = 3.142 rad  cos(ωt) = -1.000
t = 24 h  angle ωt = 6.283 rad  cos(ωt) = 1.000    <- back to the start
```

## 2. Harmonics: why $n$ must be a whole number

$\cos(n\omega t)$ spins $n$ times faster, so it completes $n$ cycles per
period. These are called **harmonics** ($n=1$ is the *fundamental*, $n=2$ the
*second harmonic*, …), the same word musicians use for the overtones that
make a violin sound different from a flute playing the same note.

Why only $n = 1, 2, 3, \dots$? Our signal repeats every $T$, so every
ingredient must also be back where it started at $t = T$. Only whole numbers
of cycles fit exactly; $n = 1.5$ would end halfway through a cycle and leave
a seam at the period boundary:

```text
n = 1.0: cos at t=0 is 1.000, at t=T is 1.000  repeats
n = 2.0: cos at t=0 is 1.000, at t=T is 1.000  repeats
n = 1.5: cos at t=0 is 1.000, at t=T is -1.000  SEAM
```

This is also why the frequencies in a Fourier series are **discrete**
(1×, 2×, 3× the base frequency) rather than every possible value.

## 3. Why both $\cos$ and $\sin$: amplitude and phase

A real-world wave has two properties besides its frequency:

- **amplitude** $A$: how tall it is,
- **phase** $\varphi$ (phi): how far it is shifted in time (does traffic peak
  at noon or at 3 pm?).

That wave is $A\cos(n\omega t - \varphi)$. A trigonometry identity rewrites it
as a mix of an unshifted cos and an unshifted sin:

$$A\cos(n\omega t - \varphi) = \underbrace{A\cos\varphi}_{a_n}\cos(n\omega t) + \underbrace{A\sin\varphi}_{b_n}\sin(n\omega t)$$

So **$(a_n, b_n)$ is just (amplitude, phase) stored as x/y coordinates
instead of polar coordinates**, exactly like storing a 2D vector as `(x, y)`
instead of `(length, angle)`. Convert back with:

$$A_n = \sqrt{a_n^2 + b_n^2},\qquad \varphi_n = \operatorname{atan2}(b_n, a_n)$$

Why bother? Because $a_n$ and $b_n$ can each be measured with one simple
average (next section), whereas $A$ and $\varphi$ cannot. The script checks
the identity numerically:

```text
A = 3.0, φ = 0.7  ->  a = 2.2945, b = 1.9327
max |A·cos(ωt−φ) − (a·cos + b·sin)| = 1.1e-15
back: A = √(a²+b²) = 3.0000, φ = atan2(b, a) = 0.7000
```

`FourierSeries.amplitudes` in the library returns $A_n$ for each harmonic.

### The odd one out: $a_0/2$

A signal can also be shifted up or down as a whole: traffic oscillates around
100 requests/hour, not around 0. That constant is the **average** of the
signal, called the **DC term** (from "direct current", a current that doesn't
alternate). It's the $n = 0$ "harmonic": $\cos(0\cdot\omega t) = 1$ is a flat
line.

The `/2` is bookkeeping. Section 4 shows that the formula for $a_n$
contains a factor of 2. Applying that same formula at $n = 0$ gives
twice the average, so the series writes $a_0/2$ to get the average back.
That way one formula covers every $n$.

> **Convention warning.** Some books (including the summary in
> [engineering-math-for-cs.md](engineering-math-for-cs.md#14-fourier-series-and-transforms))
> write plain $a_0$ and define it as the average directly. Same idea,
> different bookkeeping. Always check which convention a source uses.

## 4. The trick that finds the recipe: multiply and average

We have a signal $f(t)$ and want its coefficients. The key fact is called
**orthogonality**. Over one full period:

| Average over one period of… | Result |
|---|---|
| $\cos(m\omega t)\cdot\cos(n\omega t)$ | $\tfrac12$ if $m = n$, otherwise $0$ |
| $\sin(m\omega t)\cdot\sin(n\omega t)$ | $\tfrac12$ if $m = n$, otherwise $0$ |
| $\cos(m\omega t)\cdot\sin(n\omega t)$ | $0$ always |

From the script:

```text
m=1 n=1  avg(cos·cos) =  0.5000  avg(cos·sin) =  0.0000
m=1 n=2  avg(cos·cos) =  0.0000  avg(cos·sin) =  0.0000
m=3 n=3  avg(cos·cos) =  0.5000  avg(cos·sin) =  0.0000
```

Intuition: multiply two *different* waves and the product is positive about
as often as negative, so the average cancels to zero. Multiply a wave by
*itself* and you get $\cos^2$, which is never negative. It swings between
0 and 1, so it averages $\tfrac12$.

Now take a signal made of several waves and multiply it by $\cos(3\omega t)$.
Distribute the multiplication over the sum: every ingredient except
$a_3\cos(3\omega t)$ averages to 0, and that one averages to $a_3 \cdot
\tfrac12$. So

$$\text{average}\big(f(t)\cdot\cos(3\omega t)\big) = \tfrac12 a_3 \quad\Longrightarrow\quad a_3 = 2\cdot\text{average}\big(f(t)\cos(3\omega t)\big)$$

**That is where the factor 2 comes from.** It undoes the $\tfrac12$.

### Programmer's view: it's a dot product

If you've used embeddings or 3D graphics, this is familiar. To get the x
component of a vector, take its dot product with the unit x axis; the y and z
parts contribute nothing because the axes are perpendicular (orthogonal).

Here the "vector" is the whole signal (think: a very long array of samples),
the "axes" are the waves $\cos(n\omega t)$ and $\sin(n\omega t)$, and the dot
product is "multiply element-wise, then average". A Fourier series is just
**the signal written in a different coordinate system**, one where the axes
are waves instead of time steps. See
[linear-algebra.md](linear-algebra.md) for dot products and cosine similarity.

### Where the integral comes from

"Average over one period" written as code is a loop:

```dart
double averageOverPeriod(double Function(double t) g, double T, {int steps = 10000}) {
  final dt = T / steps;
  var sum = 0.0;
  for (var i = 0; i < steps; i++) sum += g((i + 0.5) * dt);
  return sum / steps; // equivalently (1/T) * Σ g(t)·dt
}
```

Maths writes the same thing as $\frac{1}{T}\int_0^T g(t)\,dt$. The $\int$ is
a stretched "S" for **sum**, and $dt$ is the tiny step size; the integral is
what this loop approaches as `steps` grows. (Full explanation:
[integration.md](integration.md).) Putting it together:

| Formula | Read as |
|---|---|
| $\dfrac{a_0}{2} = \dfrac{1}{T}\displaystyle\int_0^T f(t)\,dt$ | average of the signal |
| $a_n = \dfrac{2}{T}\displaystyle\int_0^T f(t)\cos(n\omega t)\,dt$ | 2 × average of (signal × cos probe) |
| $b_n = \dfrac{2}{T}\displaystyle\int_0^T f(t)\sin(n\omega t)\,dt$ | 2 × average of (signal × sin probe) |

The $\frac{2}{T}$ is the "2×" and the "divide by length to get an average"
combined.

## 5. Try it: recovering a hidden recipe

Section 5 of the script hides a recipe inside a daily traffic signal:

$$\text{traffic}(t) = 100 + 30\cos(\omega t) + 10\sin(2\omega t) - 5\cos(3\omega t)$$

It then recovers it using only the "multiply and average" loop above, which
never sees the formula, only the function's values:

```text
a0/2 (average) = 100.000
n=1  a1 =  30.000  b1 =   0.000
n=2  a2 =   0.000  b2 =  10.000
n=3  a3 =  -5.000  b3 =   0.000
n=4  a4 =   0.000  b4 =   0.000
```

The library does the same with a more accurate integrator (Gauss–Legendre
panels):

```dart
final s = fourierSeries(traffic, 24, 4); // signal, period T, number of harmonics
s.a0 / 2;      // 100: average
s.a;           // [30, 0, -5, 0]
s.b;           // [0, 10, 0, 0]
s.amplitudes;  // [30, 10, 5, 0]: strength per harmonic
s(13.5);       // rebuild the signal at t = 13.5 from the recipe
```

In real data you won't know the recipe in advance. Reading the
coefficients tells you things like "there's a strong daily cycle plus a
smaller twice-a-day (morning and evening) peak".

## 6. A square wave: sharp edges cost many harmonics

A clock signal is +1 for the first half of each period and −1 for the
second half. It has no smooth curves at all, yet it still has a Fourier
series:

$$b_n = \frac{4}{n\pi}\ \text{for odd } n,\qquad b_n = 0\ \text{for even } n,\qquad a_n = 0$$

```text
n=1  b1 =  1.2732   4/(nπ) for odd n =  1.2732
n=2  b2 =  0.0000   4/(nπ) for odd n =  0.0000
n=3  b3 =  0.4244   4/(nπ) for odd n =  0.4244
n=5  b5 =  0.2546   4/(nπ) for odd n =  0.2546
```

Why this pattern, without heavy calculus:

- **All $a_n = 0$.** The square wave is "upside-down symmetric" around the
  middle of the period, exactly like sin and unlike cos, so the cos probes
  find nothing.
- **Even $n$ vanish.** For even $n$, each half of the period holds a whole
  number of complete sin cycles. In the first half the signal is a constant
  +1, so each up-and-down cycle averages to 0; same in the second half. For
  odd $n$, each half holds one extra unmatched hump, which doesn't cancel.
- **Shrinks like $1/n$.** Higher harmonics have narrower humps, so each hump
  has proportionally less area left over.

<details>
<summary>The exact calculation (optional)</summary>

With $T = 1$, $\omega = 2\pi$. The area under $\sin(2\pi n t)$ from $0$ to
$\tfrac12$ is $\frac{1 - \cos(n\pi)}{2\pi n}$. The second half has the
negative of that area, and the signal is −1 there, so it adds the same
amount again. Total area $= \frac{1-\cos(n\pi)}{\pi n}$, and
$b_n = \frac{2}{T}\cdot$ area $= \frac{2(1-\cos n\pi)}{n\pi}$. Since
$\cos(n\pi) = -1$ for odd $n$ and $+1$ for even $n$, this gives $4/(n\pi)$
or $0$.

</details>

### Partial sums and the Gibbs overshoot

You can only add finitely many terms. That's the "$\sum$ up to ∞" in
practice: stop the loop after $N$ harmonics.

```text
1 harmonics:  value at t=0.25 = 1.2732, peak near the jump = 1.2732
3 harmonics:  value at t=0.25 = 0.8488, peak near the jump = 1.2004
9 harmonics:  value at t=0.25 = 1.0631, peak near the jump = 1.1823
49 harmonics: value at t=0.25 = 1.0127, peak near the jump = 1.1791
```

Away from the jump, more terms get closer to the true value 1. But right
next to the jump the peak stays at about 1.179: an overshoot of roughly
**9% of the jump height** (0.179 out of a jump of 2) that never goes away.
This is the **Gibbs phenomenon**. It's the ringing halo you see around
sharp edges in heavily compressed JPEGs, and it's why sharp digital edges
need a lot of bandwidth.

## 7. The complex form: where $i$ and $e$ come from

Fourier formulas are often written with complex numbers instead of separate
cos and sin terms. Nothing new is added; it's a more compact encoding.

**Euler's formula** says

$$e^{i\theta} = \cos\theta + i\sin\theta$$

Read it as: **$e^{i\theta}$ is the spinning dot from section 1, at angle
$\theta$, stored as one complex number** (x = real part = cos, y = imaginary
part = sin). $i = \sqrt{-1}$ is the marker that separates the y coordinate
from the x coordinate; in Dart this is `Complex.polar(1, theta)`. See
[complex-numbers.md](complex-numbers.md) for why multiplying by $e^{i\theta}$
rotates by $\theta$, and [euler-formula.md](euler-formula.md) for where the
formula itself comes from (derived from the power series of $e^x$).

So $e^{in\omega t}$ is a dot spinning **counter-clockwise** $n$ times per
period, and $e^{-in\omega t}$ spins **clockwise**. The series becomes

$$f(t) = \sum_{n=-\infty}^{\infty} c_n\,e^{in\omega t},\qquad c_n = \frac{1}{T}\int_0^T f(t)\,e^{-in\omega t}\,dt$$

The new symbols:

- **$c_n$** packs $a_n$ and $b_n$ into one number: $c_n = \tfrac12(a_n - i\,b_n)$
  for $n > 0$, and $c_0 = a_0/2$ (the average).
- **Negative $n$** ("negative frequencies") are the same spin in the
  opposite direction. For a real signal $c_{-n}$ is the mirror image
  (complex conjugate) of $c_n$, and the two imaginary parts cancel, leaving a
  real wave. They're there for bookkeeping, not physics.
- **The minus sign in $e^{-in\omega t}$** is the probe from section 4. If the
  signal contains a component spinning forward at speed $n$, multiplying by a
  backward spin at speed $n$ *stops it spinning*. It becomes a constant, and
  it survives the averaging. Every other speed keeps spinning and averages
  to 0.
- **No factor 2** here, because the energy of each real wave is split between
  $c_n$ and $c_{-n}$.

## 8. From formulas to arrays: the DFT

Real data isn't a formula; it's an array of $N$ measurements
$x_0, x_1, \dots, x_{N-1}$ taken at regular intervals. Replace each continuous
piece with its discrete twin:

| Fourier series (continuous) | DFT (discrete) |
|---|---|
| time $t$ (seconds) | sample index $t = 0 \dots N-1$ |
| period $T$ | $N$ samples (the whole array is treated as one period) |
| harmonic $n$ | frequency bin $k$ |
| angle $n\omega t = 2\pi n t / T$ | angle $2\pi k t / N$ |
| $\frac{1}{T}\int_0^T \dots dt$ | $\frac{1}{N}\sum_{t=0}^{N-1}$ |
| $c_n$ | $X_k / N$ |

which gives the **Discrete Fourier Transform**:

$$X_k = \sum_{t=0}^{N-1} x_t\,e^{-2\pi i\,kt/N}$$

Every symbol in it is now familiar: $2\pi$ is one full turn, $t/N$ is the
fraction of the array passed so far, $k$ is how many turns the probe makes
across the array, the minus sign makes it a backwards-spinning probe, and
the sum is the "multiply and average" loop, minus the final divide by $N$
(by convention the DFT leaves that to the reader). As code, this is
`dft` in [lib/fourier.dart](../lib/fourier.dart):

```dart
for (var t = 0; t < n; t++) {
  sum = sum + Complex(samples[t]) * Complex.polar(1, -2 * math.pi * k * t / n);
}
```

To get the familiar real coefficients back from the DFT:

$$\frac{a_0}{2} = \frac{X_0}{N},\qquad a_k = \frac{2\,\mathrm{Re}(X_k)}{N},\qquad b_k = -\frac{2\,\mathrm{Im}(X_k)}{N}$$

The script samples the traffic signal 64 times and recovers the same recipe
with `fftReal`:

```text
average = X0/N = 100.000
k=1  a1 =  30.000  b1 =   0.000
k=2  a2 =   0.000  b2 =  10.000
k=3  a3 =  -5.000  b3 =   0.000
```

Two new practical limits come from sampling:

- **Bin $k$ means $k \cdot \text{sampleRate}/N$ cycles per unit time.** More
  samples give finer frequency resolution.
- **Nyquist limit:** only bins up to $k = N/2$ are meaningful. A wave that
  completes more than one cycle per two samples can't be told apart from a
  slower one (**aliasing**). This is why audio is sampled at 44.1 kHz to
  capture sounds up to ~22 kHz.

The FFT is the same calculation done in $O(N\log N)$ instead of $O(N^2)$;
see [fourier.md](fourier.md#the-fft-divide-and-conquer).

## 9. Even and odd signals: symmetry gives free zeros

Before computing a single integral, look at the shape of the signal on
either side of $t = 0$.

- **Even**: $f(-t) = f(t)$. The left half is a mirror image of the right
  half. $\cos$ is even.
- **Odd**: $f(-t) = -f(t)$. The left half is the right half mirrored *and*
  turned upside down. $\sin$ is odd.

Products follow the same rules as multiplying signs: even × even and
odd × odd are even, while even × odd is odd. An odd function's left half
exactly cancels its right half, so its average over a range centred on 0 is
zero. Now apply the probes from section 4:

| Signal | $f\cdot\cos$ probe | $f\cdot\sin$ probe | Series contains |
|---|---|---|---|
| even | even, can be non-zero | odd, so every $b_n = 0$ | cosines only (plus $a_0/2$) |
| odd | odd, so every $a_n = 0$ (and $a_0 = 0$) | even, can be non-zero | sines only |

Section 8 of the script tests the symmetry with a loop (compare $g(-t)$
with $g(t)$ and $-g(t)$ at a few points), then computes three harmonics
over the window $[-T/2, T/2)$:

```text
triangle |t| even    a = [-0.2026, 0.0000, -0.0225]  b = [0.0000, 0.0000, 0.0000]
sawtooth t   odd     a = [0.0000, 0.0000, 0.0000]  b = [0.3183, -0.1592, 0.1061]
square wave  odd     a = [0.0000, 0.0000, 0.0000]  b = [1.2732, 0.0000, 0.4244]
traffic      neither a = [30.0000, 0.0000, -5.0000]  b = [0.0000, 10.0000, 0.0000]
```

The triangle wave ($|t|$ for $-\tfrac12 \le t < \tfrac12$, repeated) has
cosine terms only. The sawtooth ($t$ itself, reset every period, like the
phase counter in a software synthesiser) and the square wave from section 6
have sine terms only. The traffic signal is neither, so it needs both. The
check costs one loop and halves the work. It also catches bugs: if a signal
you believe is even produces a large $b_n$, your time origin is probably
off by a sample.

**Every signal is an even part plus an odd part:**

$$f_\text{even}(t) = \frac{f(t) + f(-t)}{2},\qquad f_\text{odd}(t) = \frac{f(t) - f(-t)}{2}$$

Add the two and you get $f$ back. All the cosine terms of $f$ come from the
even part and all the sine terms from the odd part:

```text
traffic even part: a0/2 = 100.0, a = [30.0, 0.0, -5.0], b = [0.0, 0.0, 0.0]
traffic odd part:  a0/2 = 0.0, a = [0.0, 0.0, 0.0], b = [0.0, 10.0, 0.0]
```

Two cautions. Symmetry depends on where you put $t = 0$: slide an even
signal along in time and it usually becomes neither (that is just the phase
from section 3 changing). And there are other useful symmetries. The square
wave also satisfies $f(t + T/2) = -f(t)$ (the second half is the first half
upside down), and that is what removes its even harmonics in section 6.

## 10. Any period, and signals that don't repeat

Nothing in sections 4 to 6 needed a particular period: $\omega = 2\pi/T$
adapts the formulas to any $T$. Nor does it matter where the period starts.
A repeating signal looks the same through any window of length $T$, so
integrating over $[-T/2, T/2)$ gives the same coefficients as $[0, T)$.
Pick whichever window makes the symmetry obvious or puts a jump at the edge
(where numerical integration handles it best).

Now a signal that does **not** repeat. A service's memory use is logged
for 10 seconds and grows steadily from 200 MB to 400 MB:

$$m(t) = 200 + 20t,\qquad 0 \le t < 10$$

You can still run the formulas with $T = 10$. They have no way of knowing
the data doesn't repeat, so the series they produce describes **a signal
that pretends the window repeats**: copies of the 10-second ramp laid end
to end. Each copy finishes at 400 and the next starts again at 200, so that
pretend signal jumps by 200 at every seam. It is a sawtooth. Section 9 of
the script:

```text
window [0, 10):  a0/2 = 300.00
n=1  a1 =    0.00  b1 =  -63.66  -200/(nπ) =  -63.66
n=2  a2 =    0.00  b2 =  -31.83  -200/(nπ) =  -31.83
n=3  a3 =    0.00  b3 =  -21.22  -200/(nπ) =  -21.22
n=4  a4 =    0.00  b4 =  -15.92  -200/(nπ) =  -15.92
window [-5, 5): b1 = -63.66  (same signal, same period, same coefficients)
```

The $b_n$ shrink only like $1/n$, the fingerprint of a jump. Rebuild with
49 harmonics:

```text
49 harmonics: at t=2.5 series = 249.36 (true 250.00)
49 harmonics: at the seam t=0 series = 300.00 (data jumps from 400 to 200)
49 harmonics: peak just before the seam = 415.89 (true maximum 400)
```

- Inside the window the series follows the data, and more terms bring it
  closer.
- At the seam it lands on the **midpoint of the jump**, $(400 + 200)/2 =
  300$. A Fourier series always does this at a jump.
- Next to the seam the Gibbs overshoot from section 6 appears: the series
  climbs to almost 416 although the data never passes 400.

The seam is an artefact of the "pretend it repeats" step, not a feature of
your data. The same effect shows up as **spectral leakage** when you FFT a
recording that doesn't hold a whole number of cycles: the jump at the edges
smears energy into every bin. Window functions (tapering both ends to zero)
are the usual fix; the next section shows another.

## 11. Half-range series: you only have data on $[0, L]$

Often the data covers one stretch $[0, L]$ and nothing else: a block of 8
pixel values, a frame of audio samples, the shape of a rope pinned at both
ends. Section 10 repeated it as it is. The other option is to **invent the
missing left half** $[-L, 0)$ first and then repeat the result, which is
$2L$ long. Two inventions are natural:

- **Even mirror**, $f(-x) = f(x)$: a plain reflection. The result is even,
  so by section 9 it has cosines only. This is the **half-range cosine
  series**.
- **Odd mirror**, $f(-x) = -f(x)$: reflect and flip. Sines only: the
  **half-range sine series**.

Here $x$ is a position rather than a time, and $L$ is the length of the
data. The new period is $T = 2L$, so $\omega = 2\pi/(2L) = \pi/L$ and harmonic
$n$ is $\cos(n\pi x/L)$ or $\sin(n\pi x/L)$. Because the mirrored signal is
symmetric, its integral over $[-L, L]$ is twice the integral over $[0, L]$,
and the formulas only touch the data you actually have:

$$a_n = \frac{2}{L}\int_0^L f(x)\cos\frac{n\pi x}{L}\,dx,\qquad b_n = \frac{2}{L}\int_0^L f(x)\sin\frac{n\pi x}{L}\,dx$$

In the library ([lib/fourier_extras.dart](../lib/fourier_extras.dart)):

```dart
final cosine = halfRangeCosineSeries(memory, 10, 8); // f, L, harmonics: every b is 0
final sine = halfRangeSineSeries(memory, 10, 8);     // every a is 0, and a0 is 0
cosine.period; // 20, which is 2L
cosine(3.0);   // close to memory(3.0) anywhere in [0, L]
```

Section 10 of the script compares the three choices on the memory ramp.
Harmonic $n$ is a different frequency in the first column (period $L$) than
in the other two (period $2L$), so judge them mainly by the error lines,
which measure how well each rebuilds the data on $[0, 10]$:

```text
n   |repeat as is|  |cosine aₙ|  |sine bₙ|
1          63.66       81.06    381.97
2          31.83        0.00     63.66
3          21.22        9.01    127.32
4          15.92        0.00     31.83
5          12.73        3.24     76.39
6          10.61        0.00     21.22
7           9.09        1.65     54.57
8           7.96        0.00     15.92
RMS error on [0, 10] with 4 harmonics: repeat 21.18, cosine 2.77, sine 98.71
RMS error on [0, 10] with 16 harmonics: repeat 11.08, cosine 0.36, sine 50.15
RMS error on [0, 10] with 64 harmonics: repeat 5.60, cosine 0.05, sine 25.13
```

(RMS, root mean square, is the typical size of the error: square every
error, average, take the square root.)

- **Even mirror:** the ramp goes up to 400 and the mirror comes straight
  back down. The joins are corners, not jumps. Corners cost coefficients
  falling like $1/n^2$ (81.06, 9.01, 3.24, …, odd $n$ only), so 4 terms
  already beat 64 terms of the other two.
- **Odd mirror:** at $x = 0$ the data jumps from −200 to +200, and at
  $x = L$ from +400 to −400. Two jumps, so $1/n$ decay with large
  coefficients. On this data it is the worst choice.

This is the reason **JPEG uses the DCT** (discrete cosine transform), which
is the sampled form of the half-range cosine series. The left and right
edges of an 8×8 pixel block rarely match. The even mirror doesn't invent an
edge, so the block's detail packs into a few large coefficients and the
encoder can round the many small ones to zero. MP3 and AAC use a close
relative, the modified DCT, for the same reason.

The sine series wins when the quantity really **is zero at both ends**,
because every $\sin(n\pi x/L)$ is zero at $x = 0$ and $x = L$. A string
fixed at both ends (a guitar string, or a rope in a physics animation) is
the classic case. Each sine term is one natural way the string can vibrate,
with $n$ half-waves along its length, and $b_n$ says how strongly that mode
is excited. Pull a string of length 1 up by 1 unit at its midpoint and let
go:

```text
plucked string n=1  b1 =  0.8106  8·sin(nπ/2)/(nπ)² =  0.8106
plucked string n=2  b2 =  0.0000  8·sin(nπ/2)/(nπ)² =  0.0000
plucked string n=3  b3 = -0.0901  8·sin(nπ/2)/(nπ)² = -0.0901
plucked string n=4  b4 =  0.0000  8·sin(nπ/2)/(nπ)² =  0.0000
plucked string n=5  b5 =  0.0324  8·sin(nπ/2)/(nπ)² =  0.0324
```

The pluck shape is already zero at both ends, so the odd mirror creates no
jump and the decay is $1/n^2$. The even modes are missing because each one
has a still point (a node) exactly where the string was pulled.

| Your data on $[0, L]$ | Choose |
|---|---|
| ends don't match, you want few coefficients (compression, smoothing) | cosine series (even mirror) |
| quantity is pinned to 0 at both ends | sine series (odd mirror) |
| data genuinely repeats with period $L$ | ordinary series (section 10) |

## 12. Harmonic analysis: coefficients from a table of readings

Often there is no formula at all, just a table of $N$ readings taken at
equal steps over one period. Reading $k$ is $y_k$, taken at
$t_k = kT/N$ for $k = 0, 1, \dots, N-1$. Here is a made-up table of an
API's p95 latency (the time 95% of requests beat), read every 2 hours
from midnight, so $N = 12$ and $T = 24$ h:

| hour | 0 | 2 | 4 | 6 | 8 | 10 | 12 | 14 | 16 | 18 | 20 | 22 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| ms | 118 | 104 | 97 | 101 | 126 | 171 | 214 | 236 | 229 | 203 | 172 | 141 |

The integral in $a_n$ has to become a sum. Use the **trapezoid rule**
([integration.md](integration.md#2-better-shapes-beat-more-steps)) with step
$h = T/N$:

$$\int_0^T g(t)\,dt \approx h\left[\tfrac12 g_0 + g_1 + \dots + g_{N-1} + \tfrac12 g_N\right]$$

For a repeating signal the reading at $t = T$ (next midnight) is the same
as the one at $t = 0$, so $g_N = g_0$ and the two halves add up to one
whole $g_0$. The rule collapses to a plain sum, $\frac{T}{N}\sum_{k=0}^{N-1}
g_k$. The angle at reading $k$ is $n\omega t_k = n\cdot\frac{2\pi}{T}\cdot
\frac{kT}{N} = \frac{2\pi nk}{N}$, so $T$ cancels as well:

$$a_n \approx \frac{2}{N}\sum_{k=0}^{N-1} y_k\cos\frac{2\pi nk}{N},\qquad b_n \approx \frac{2}{N}\sum_{k=0}^{N-1} y_k\sin\frac{2\pi nk}{N},\qquad \frac{a_0}{2} = \text{mean of the } y_k$$

As code it is the loop from section 4 with the readings in place of a
function:

```dart
var aSum = 0.0, bSum = 0.0;
for (var k = 0; k < n; k++) {
  aSum += readings[k] * cos(2 * pi * harmonic * k / n);
  bSum += readings[k] * sin(2 * pi * harmonic * k / n);
}
final an = 2 * aSum / n, bn = 2 * bSum / n;
```

The library wraps it as `harmonicAnalysis(readings, harmonics, period: 24)`,
which returns a `FourierSeries`. Section 11 of the script:

```text
plain sums: a1 = (2/N)Σ y·cos = -46.549, b1 = (2/N)Σ y·sin = -51.192
harmonicAnalysis: a0/2 = 159.333
n=1  a1 =  -46.549  b1 =  -51.192  A1 =  69.192
n=2  a2 =    7.000  b2 =    8.083  A2 =  10.693
n=3  a3 =   -1.667  b3 =    0.000  A3 =   1.667
daily (n=1) wave peaks at 15.18 h
```

Read as a report: the latency averages 159 ms, swings about ±69 ms over the
day with the peak of that daily wave at about 15:11 ($\varphi_1/\omega$,
using section 3's phase), and has a smaller twice-a-day ripple of about
11 ms.

Now compare the sums with the DFT recipe in section 8: $a_k =
2\,\mathrm{Re}(X_k)/N$ and $b_k = -2\,\mathrm{Im}(X_k)/N$. Since
$e^{-i\theta} = \cos\theta - i\sin\theta$, the real part of $X_k$ is
$\sum y_k\cos$ and the imaginary part is $-\sum y_k\sin$. They are the
**same sums**. **The DFT is harmonic analysis on a table**, and the FFT is
a fast way to do it:

```text
max |harmonicAnalysis − DFT| over n = 0..5: 5.7e-14
with all 6 harmonics the series hits every reading: max error 1.7e-13
64 traffic samples: max |harmonicAnalysis − fftReal| = 2.5e-14
```

Practical rules:

- **Don't repeat the first reading at the end.** Midnight-to-midnight
  inclusive would count midnight twice.
- **At most $N/2$ harmonics** (the Nyquist limit from section 8). When $N$
  is even, the top harmonic $n = N/2$ uses $\frac{1}{N}$ instead of
  $\frac{2}{N}$: there $\cos(\pi k) = \pm1$, whose square averages 1, not
  ½, and $\sin(\pi k)$ is always 0. `harmonicAnalysis` handles that.
- **$N$ readings in, $N$ numbers out.** With 12 readings and all 6
  harmonics you get $a_0, a_1..a_6, b_1..b_5$ (12 numbers, since $b_6$ is
  always 0), and the series passes through every reading exactly.
- **The sums are exact, not just approximate,** for any signal made only of
  harmonics below $N/2$: orthogonality holds for these sums too. That is
  why section 8 recovered the traffic recipe perfectly.
- `fftReal` needs a power-of-two length, so the 12-reading check above
  uses the plain `dft`. The 64-sample line uses `fftReal`.

## 13. Why developers care

| You want to… | Fourier view |
|---|---|
| Detect daily/weekly seasonality in metrics | find the largest $A_n$; `dominantFrequency` in [fourier.md](fourier.md#finding-cycles-in-metrics-dominantfrequency) |
| Compress audio, images, video | keep the big coefficients, drop the tiny ones (MP3, JPEG's DCT); mirror blocks evenly so their edges don't cost coefficients (section 11) |
| Remove noise | zero out high-frequency coefficients, then rebuild |
| Understand why sharp edges are expensive | square waves need every odd harmonic, falling only as $1/n$ |
| Multiply huge integers or polynomials fast | convolution becomes element-wise multiply; see [fourier.md](fourier.md#convolution-fast-polynomial-and-big-number-multiplication) |
| Send data over Wi-Fi/4G/5G | OFDM puts separate data on separate frequency bins |

## Exercises

Each answer is printed in the "12. Exercise answers" section of the script.

1. A signal with period 2 equals $t^2$ for $-1 \le t < 1$ (a cost that grows
   with the square of the distance from a target). Is it even, odd or
   neither? Which coefficients must be zero? Find $a_0/2$.

   <details><summary>Answer</summary>

   Even, since $(-t)^2 = t^2$, so every $b_n = 0$. $a_0/2$ is the average of
   $t^2$ over $[-1, 1]$, which is $\tfrac13$. The script prints
   `E1: t² is even; a0/2 = 0.3333, a = [-0.4053, 0.1013, -0.0450], max |bₙ| = 0.0000`.
   The exact values are $a_n = 4(-1)^n/(n\pi)^2$.

   </details>

2. Same period and window, now $t^3 - t$. Which coefficients vanish?

   <details><summary>Answer</summary>

   $(-t)^3 - (-t) = -(t^3 - t)$, so it is odd: $a_0$ and every $a_n$ are 0
   and only sines remain. Script:
   `E2: t³ − t is odd; max |aₙ| (a0 included) = 0.0000, b = [-0.3870, 0.0484, -0.0143]`.

   </details>

3. Mains hum repeats every $T = 0.02$ s. Find $f$, $\omega$, and the
   frequency of the 3rd harmonic (the one a cheap power supply leaks into
   an audio recording).

   <details><summary>Answer</summary>

   $f = 1/T = 50$ Hz, $\omega = 2\pi/T \approx 314.16$ rad/s, and harmonic 3
   is $3f = 150$ Hz ($3\omega \approx 942.48$ rad/s). Script:
   `E3: ω = 2π/T = 314.16 rad/s, f = 50.0 Hz, 3rd harmonic = 150.0 Hz (942.48 rad/s)`.

   </details>

4. A progress bar's position is $f(x) = x$ for $0 \le x \le 2$. Find the
   half-range cosine series coefficients $a_0/2$ and $a_1$. Why is no
   jump created?

   <details><summary>Answer</summary>

   With $L = 2$: $a_0/2$ is the average, 1, and $a_n = -4L/(n\pi)^2$ for odd
   $n$ (0 for even $n$), so $a_1 = -8/\pi^2 \approx -0.8106$. The even
   mirror of a ramp is a triangle wave, which has corners but no jumps.
   Script: `E4: a0/2 = 1.0000, a = [-0.8106, 0.0000, -0.0901], -8/π² = -0.8106`.

   </details>

5. Find the first five half-range sine coefficients of $f(x) = 1$ on
   $[0, \pi]$. Which earlier signal has the same coefficients, and why?

   <details><summary>Answer</summary>

   $b_n = 4/(n\pi)$ for odd $n$ and 0 for even $n$:
   `E5: b = [1.2732, 0.0000, 0.4244, 0.0000, 0.2546]`. The odd mirror of a
   constant 1 is −1 on $[-\pi, 0)$ and +1 on $[0, \pi)$: the square wave
   from section 6, stretched to period $2\pi$.

   </details>

6. A queue's depth is read every 15 minutes over a one-hour cycle:
   4, 1, 0, 1. Using harmonic analysis with $N = 4$, find $a_0/2$, $a_1$,
   $b_1$ and $a_2$ (remember the rule for $n = N/2$). Check that the series
   gives back the readings.

   <details><summary>Answer</summary>

   $a_0/2 = 6/4 = 1.5$. $a_1 = \tfrac24(4\cdot1 + 1\cdot0 + 0\cdot(-1) +
   1\cdot0) = 2$. $b_1 = \tfrac24(0 + 1 + 0 - 1) = 0$. $a_2 = \tfrac14(4 - 1 +
   0 - 1) = 0.5$. Script:
   `E6: a0/2 = 1.5000, a = [2.0000, 0.5000], b = [0.0000, 0.0000]`.
   Check at $k = 1$: $1.5 + 2\cos(\pi/2) + 0.5\cos(\pi) = 1$.

   </details>

7. A batch job's completion fraction climbs from 0 to 1 over each run, then
   resets: $f(t) = t$ for $0 \le t < 1$, repeated. How big is the seam's
   jump? What does a 49-harmonic series give at $t = 0$, and roughly how
   high does it peak just before the seam?

   <details><summary>Answer</summary>

   The jump is 1 (from 1 back to 0). At the seam the series gives the
   midpoint, 0.5. Just before it, Gibbs pushes the series to about 1.08,
   above the data's maximum of 1. Script:
   `E7: jump = 1.000, series at the seam = 0.5000, peak before the seam = 1.0795`.

   </details>

## Recap

1. $2\pi$ = one full turn; $\omega = 2\pi/T$ converts time into angle.
2. $n$ = number of cycles per period; must be whole so every wave repeats
   with the signal.
3. $a_n, b_n$ = amplitude and phase of harmonic $n$ in x/y form;
   $a_0/2$ = the average.
4. Different harmonics are orthogonal, so **multiply by a probe wave and
   average** isolates one coefficient. The $\frac{2}{T}\int$ is exactly
   that, and the 2 cancels the ½ from averaging $\cos^2$.
5. $e^{i\theta}$ packs cos and sin into one spinning number; $c_n$ packs
   $a_n, b_n$.
6. With samples instead of a formula, integrals become sums and you get the
   DFT; the FFT computes it fast.
7. Even signals have cosines only, odd signals sines only; check the
   symmetry before you compute.
8. A series over a finite window pretends the window repeats. Mismatched
   ends become a jump, with $1/n$ decay, a midpoint value and Gibbs.
9. Data on $[0, L]$ only: mirror it evenly (cosine series, no jump, the
   idea behind the DCT) or oddly (sine series, zero at both ends).
10. Harmonic analysis of a table is plain sums from the trapezoid rule, and
    those sums are exactly the DFT.
