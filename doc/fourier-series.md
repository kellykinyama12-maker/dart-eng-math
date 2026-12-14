# Fourier series from scratch

Runnable companion: [bin/fourier_series_intuition.dart](../bin/fourier_series_intuition.dart)
(every number on this page is printed by it) ·
Source: `fourierSeries` in [lib/series.dart](../lib/series.dart), `fft` in
[lib/fourier.dart](../lib/fourier.dart) ·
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

## 9. Why developers care

| You want to… | Fourier view |
|---|---|
| Detect daily/weekly seasonality in metrics | find the largest $A_n$; `dominantFrequency` in [fourier.md](fourier.md#finding-cycles-in-metrics-dominantfrequency) |
| Compress audio, images, video | keep the big coefficients, drop the tiny ones (MP3, JPEG's DCT) |
| Remove noise | zero out high-frequency coefficients, then rebuild |
| Understand why sharp edges are expensive | square waves need every odd harmonic, falling only as $1/n$ |
| Multiply huge integers or polynomials fast | convolution becomes element-wise multiply; see [fourier.md](fourier.md#convolution-fast-polynomial-and-big-number-multiplication) |
| Send data over Wi-Fi/4G/5G | OFDM puts separate data on separate frequency bins |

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
