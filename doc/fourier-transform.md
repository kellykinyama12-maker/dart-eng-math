# The Fourier transform from scratch

Runnable companion: [bin/fourier_transform_intuition.dart](../bin/fourier_transform_intuition.dart)
(every number on this page is printed by it) ·
Before this: [fourier-series.md](fourier-series.md) ·
After this: [laplace-transform.md](laplace-transform.md),
[fourier.md](fourier.md) (DFT/FFT API and uses)

This page assumes only what [fourier-series.md](fourier-series.md) builds up:
waves as spinning dots, $\omega$ as "seconds → radians", and "multiply by a
probe wave and add up" to measure how much of that wave a signal contains.
By the end, this line should read like code:

$$F(\omega) = \int_{-\infty}^{\infty} f(t)\,e^{-i\omega t}\,dt$$

```sh
dart run bin/fourier_transform_intuition.dart
```

## The one-line version

A Fourier **series** describes a signal that *repeats*, using waves at 1×,
2×, 3× the repeat rate. Most signals never repeat: a single click, one burst
of traffic, one network packet. Pretend the repeat period $T$ is infinitely
long. The harmonics crowd together until **every** frequency is allowed,
and the list of coefficients $c_n$ becomes a smooth function $F(\omega)$.
That function is the Fourier transform.

| | Fourier series | Fourier transform |
|---|---|---|
| Input | a signal repeating every $T$ | any signal that dies down |
| Frequencies allowed | $n\omega_0$ for whole $n$ (a list) | every real $\omega$ (a curve) |
| Output | `List<Complex> c` | `Complex Function(double w) F` |
| Probe-and-combine | **average** over one period | **total** over all time |

## Symbol cheat sheet

| Symbol | Plain meaning | In code |
|---|---|---|
| $f(t)$ | the signal, defined for all time | `double Function(double t) f` |
| $\omega$ | **any** angular frequency you want to probe, in rad/s. No longer tied to a period | function argument `w` |
| $\omega_0 = 2\pi/T$ | spacing between harmonics in a series; shrinks to 0 as $T\to\infty$ | `2 * pi / period` |
| $e^{-i\omega t}$ | a probe dot spinning *backwards* at $\omega$: $\cos\omega t - i\sin\omega t$ | `Complex.polar(1, -w * t)` |
| $\int_{-\infty}^{\infty}\dots dt$ | add up `value * dt` over all time (in practice: wherever $f$ isn't ~0) | `gaussLegendre(…, a, b)` |
| $F(\omega)$, $\hat f(\omega)$, $\mathcal{F}\{f\}$ | the transform: three common notations for the same thing | a function returning `Complex` |
| $\lvert F(\omega)\rvert$ | how much of frequency $\omega$ is present (**magnitude spectrum**) | `F(w).modulus` |
| $\arg F(\omega)$ | the timing (phase) of that frequency | `F(w).argument` |
| $\mathcal{F}^{-1}$ | the inverse transform: back from spectrum to signal | |
| $d\omega$ | a tiny step in frequency (the inverse adds up over frequencies) | |
| $\frac{1}{2\pi}$ | conversion factor in the inverse transform; see section 3 | |
| $f * g$ | **convolution**: slide one signal over the other and add up overlaps | `convolve(a, b)` |
| $\operatorname{sinc}(x)$ | $\sin(x)/x$, the transform of a rectangular pulse | `sinc` in the script |
| $\xi$ or $f$ (Hz) | some books use ordinary frequency instead of $\omega$; see [conventions](#conventions-the-same-idea-in-three-notations) | |

## 1. Stretching the period until it disappears

Take a rectangular pulse: 1 for half a second either side of $t = 0$, and
0 otherwise. Repeat it every $T$ seconds and compute its Fourier series
coefficients $c_n$ (from [fourier-series.md](fourier-series.md#7-the-complex-form-where-i-and-e-come-from)):

$$c_n = \frac{1}{T}\int_{-T/2}^{T/2} f(t)\,e^{-in\omega_0 t}\,dt,\qquad \omega_0 = \frac{2\pi}{T}$$

Now make $T$ bigger. Two things happen:

1. **The frequencies $n\omega_0$ get closer together**, since the spacing
   $\omega_0 = 2\pi/T$ shrinks.
2. **Each $c_n$ shrinks like $1/T$.** The pulse is a smaller and smaller
   fraction of each period, so its *average* contribution fades to 0.

Fix (2) by looking at $T\cdot c_n$ instead. This cancels the $\frac1T$ and
turns "average" into "total". The result always lands on the same curve:

```text
T =  2  spacing ω₀ = 3.142
   n=1  ω= 3.142  cₙ =  0.3183  T·cₙ =  0.6366  sinc(ω/2) =  0.6366
T =  4  spacing ω₀ = 1.571
   n=1  ω= 1.571  cₙ =  0.2251  T·cₙ =  0.9003  sinc(ω/2) =  0.9003
   n=2  ω= 3.142  cₙ =  0.1592  T·cₙ =  0.6366  sinc(ω/2) =  0.6366
T = 16  spacing ω₀ = 0.393
   n=1  ω= 0.393  cₙ =  0.0621  T·cₙ =  0.9936  sinc(ω/2) =  0.9936
   n=2  ω= 0.785  cₙ =  0.0609  T·cₙ =  0.9745  sinc(ω/2) =  0.9745
```

Each $T$ gives dots on one curve, and a bigger $T$ gives denser dots. In
the limit $T \to \infty$ the dots fill in the whole curve. That curve is
$F(\omega)$:

$$\underbrace{T\cdot c_n}_{\text{dots}} \;\xrightarrow{\;T\to\infty\;}\; F(\omega) = \int_{-\infty}^{\infty} f(t)\,e^{-i\omega t}\,dt$$

**Where the "funny variables" went:**

- $T$ is gone: there is no period any more.
- $n\omega_0$ became a single continuous $\omega$, because the gaps between
  harmonics closed up.
- $\frac{1}{T}\int_{-T/2}^{T/2}$ (average over a period) became
  $\int_{-\infty}^{\infty}$ (total over all time). We multiplied by $T$.
- The integral runs from $-\infty$ to $\infty$ because the stretched period
  now covers all of time.

## 2. The definition, as a loop

$$F(\omega) = \int_{-\infty}^{\infty} f(t)\,e^{-i\omega t}\,dt$$

Read it exactly like the series coefficient: **multiply the signal by a
backwards-spinning probe at frequency $\omega$, and add up**. If the signal
contains a component spinning forward at $\omega$, the probe cancels its
spin, and it adds up to something big. Everything else keeps spinning and
cancels out.

```dart
Complex fourierTransform(double Function(double t) f, double w, double a, double b) {
  // e^(−iωt) = cos(ωt) − i·sin(ωt), so it's two ordinary integrals.
  final re = gaussLegendre((t) =>  f(t) * cos(w * t), a, b, panels: 2000);
  final im = gaussLegendre((t) => -f(t) * sin(w * t), a, b, panels: 2000);
  return Complex(re, im);
}
```

`a` and `b` replace $\pm\infty$. Outside the region where $f$ is non-zero,
the integrand is 0 anyway. For the width-1 pulse, the loop agrees with the
known answer $F(\omega) = \operatorname{sinc}(\omega/2) = \frac{\sin(\omega/2)}{\omega/2}$:

```text
ω =  0.000  numeric F =  1.0000 + 0.0000i   formula sinc(ω/2) =  1.0000
ω =  3.142  numeric F =  0.6366 + 0.0000i   formula sinc(ω/2) =  0.6366
ω =  6.283  numeric F =  0.0000 + 0.0000i   formula sinc(ω/2) =  0.0000
ω =  9.425  numeric F = -0.2122 + 0.0000i   formula sinc(ω/2) = -0.2122
```

Notes for reading it:

- $F(0) = \int f(t)\,dt$ is the **total area** of the signal (the probe
  doesn't spin at $\omega = 0$). For the pulse, that's $1 \times 1 = 1$.
- $F(\omega)$ is a **density**, not an amount. In the series, $c_n$ was the
  amount of harmonic $n$. Here any single exact frequency has zero share,
  just as any single exact value of a continuous random variable has
  probability 0. $\lvert F(\omega)\rvert$ says how densely packed the signal's
  content is near $\omega$. (Units: signal units × seconds.)
- $F$ is complex for the same reason as before: magnitude = how much,
  angle = timing. The pulse is symmetric around $t = 0$, so its $F$ happens
  to be real.
- **The integral must settle.** $f$ has to die down for $t \to \pm\infty$
  (technically, $\int\lvert f\rvert\,dt$ must be finite). [Section 8](#8-where-it-breaks-and-why-laplace-exists)
  shows what happens when it doesn't.

## 3. The inverse, and where 1/(2π) comes from

In the series, the signal was rebuilt by adding up the waves:
$f(t) = \sum_n c_n e^{in\omega_0 t}$. Substitute $c_n = F(n\omega_0)/T$ and
use $\frac1T = \frac{\omega_0}{2\pi}$:

$$f(t) = \sum_n \frac{F(n\omega_0)}{T}\,e^{in\omega_0 t} = \frac{1}{2\pi}\sum_n F(n\omega_0)\,e^{in\omega_0 t}\,\omega_0 \;\xrightarrow{\;T\to\infty\;}\; \frac{1}{2\pi}\int_{-\infty}^{\infty} F(\omega)\,e^{i\omega t}\,d\omega$$

The sum over harmonics with step $\omega_0$ is a Riemann sum (a
`total += value * step` loop), so it becomes an integral over $\omega$ with
step $d\omega$. **The $\frac{1}{2\pi}$ is left over from $\frac1T =
\frac{\omega_0}{2\pi}$**: it converts between "cycles" and "radians".
Notice that the inverse uses $e^{+i\omega t}$ (forward spin). Analysing
unspins; rebuilding spins back up.

### Conventions: the same idea in three notations

Where to put the $2\pi$ is a matter of taste, and textbooks, libraries and
fields disagree. Always check which one a formula uses:

| Convention | Forward | Inverse | Common in |
|---|---|---|---|
| angular $\omega$ (this page) | $\int f\,e^{-i\omega t}dt$ | $\frac{1}{2\pi}\int F\,e^{i\omega t}d\omega$ | physics, control, maths |
| symmetric | $\frac{1}{\sqrt{2\pi}}\int f\,e^{-i\omega t}dt$ | $\frac{1}{\sqrt{2\pi}}\int F\,e^{i\omega t}d\omega$ | maths, quantum mechanics |
| ordinary frequency $\xi$ in Hz | $\int f\,e^{-2\pi i\xi t}dt$ | $\int F\,e^{2\pi i\xi t}d\xi$ | signal processing, the DFT |

In the Hz convention the $2\pi$ moves into the exponent ($\omega = 2\pi\xi$)
and no stray factors are left. That's why the DFT formula
$X_k = \sum x_t\,e^{-2\pi i\,kt/N}$ has $2\pi$ inside. Engineers also write
$j$ for $i$.

## 4. Narrow in time ↔ wide in frequency

The first zero of a pulse's transform is at $\omega = 2\pi/\text{width}$.
Squeeze the pulse and its spectrum spreads out by the same factor:

```text
width  4.0  first zero of F at ω ≈  1.571  width × ω = 6.283  (2π = 6.283)
width  1.0  first zero of F at ω ≈  6.283  width × ω = 6.283  (2π = 6.283)
width 0.25  first zero of F at ω ≈ 25.133  width × ω = 6.283  (2π = 6.283)
```

Width in time × width in frequency is fixed. This is the
**time–bandwidth trade-off** (the *uncertainty principle* in physics).
Consequences you've met:

- Short, sharp signals (a click, a fast clock edge, a 1-ns network symbol)
  occupy **lots of bandwidth**. Faster data rates need wider channels.
- To tell two close frequencies apart, you must **listen for longer**. With
  the FFT, resolution = sampleRate / N, as noted in
  [fourier.md](fourier.md#finding-cycles-in-metrics-dominantfrequency).
- A spectrogram (audio, speech ML features) must choose between sharp
  timing and sharp pitch. It can't have both.

## 5. The properties that make it useful

Each of these turns an awkward operation on signals into a simple one on
spectra. The script checks each one numerically.

| Do this to $f(t)$ | Happens to $F(\omega)$ | Why |
|---|---|---|
| add, scale: $af + bg$ | $aF + bG$ | the integral is a sum; sums distribute |
| **delay** by $t_0$: $f(t - t_0)$ | $e^{-i\omega t_0}F(\omega)$: rotate, same $\lvert F\rvert$ | every wave is shifted by $t_0$, i.e. turned by angle $\omega t_0$ |
| **differentiate**: $f'(t)$ | $i\omega\,F(\omega)$ | $\frac{d}{dt}e^{i\omega t} = i\omega\,e^{i\omega t}$ |
| **convolve**: $f * g$ | $F\cdot G$ | see below |
| stretch in time by $a$ | squash $F$ by $a$ | section 4 |

Delay, derivative and convolution, from sections 4, 5 and 6 of the script's
output:

```text
ω=1.0  |F| = 0.9589 -> 0.9589   phase 0.000 -> -3.000  (expected −ω·t₀ = -3.000)
ω=1.3  F{f′} = 0.0000 + 1.3998i   iω·F{f} = 0.0000 + 1.3998i
ω=2.5  F{triangle} = 0.5764   F{pulse}² = 0.5764
```

**Delay → phase only.** Shifting a recording in time doesn't change which
frequencies it contains. That's why audio fingerprinting (Shazam) and
seasonality detection look at $\lvert F\rvert$ and ignore the phase.

**Derivative → multiply by $i\omega$.** Differentiation is now just a
multiplication. It also shows why derivatives amplify noise: high
frequencies get multiplied by a big $\omega$. This is the seed of the
Laplace transform's "calculus becomes algebra".

**Convolution → multiplication.** Convolution means sliding one signal
across another and summing the overlap at each offset. Blurs, moving
averages, echoes, filters and polynomial multiplication are all
convolutions, and computing one directly costs $O(n^2)$. In the frequency
domain it's an element-wise multiply, which together with the FFT gives
$O(n\log n)$. Two width-1 pulses convolve into a triangle, and the
triangle's transform is $\operatorname{sinc}^2$. See
[fourier.md](fourier.md#convolution-fast-polynomial-and-big-number-multiplication)
for `convolve` and big-number multiplication.

## 6. Filters: shaping the spectrum

Because convolution becomes multiplication, **filtering is just multiplying
the spectrum by a mask** $H(\omega)$:

$$Y(\omega) = H(\omega)\,X(\omega)$$

- Low-pass ($H \approx 1$ at low $\omega$, $\approx 0$ at high): smoothing,
  denoising, anti-aliasing before downsampling.
- High-pass: edge detection, removing slow drift from a metric.
- Band-pass: picking out one radio channel or one Wi-Fi subcarrier.

$H(\omega)$ is called the **frequency response**. The next section
computes one.

## 7. A one-sided decay: $e^{-at}$ for $t \ge 0$

A signal that starts at $t = 0$ and fades exponentially. This is the
response of an RC circuit, a cooling object, or an exponential moving
average to a single kick. Its transform is:

$$F(\omega) = \int_0^\infty e^{-at}e^{-i\omega t}\,dt = \frac{1}{a + i\omega},\qquad \lvert F(\omega)\rvert = \frac{1}{\sqrt{a^2+\omega^2}}$$

```text
ω= 0.0  numeric 0.5000 + 0.0000i   formula 0.5000 + 0.0000i   |F| = 0.5000
ω= 2.0  numeric 0.2500 - 0.2500i   formula 0.2500 - 0.2500i   |F| = 0.3536
ω=20.0  numeric 0.0050 - 0.0495i   formula 0.0050 - 0.0495i   |F| = 0.0498
```

It's flat for $\omega \ll a$ and falls like $1/\omega$ for $\omega \gg a$:
the classic **low-pass** shape. Anything whose impulse response is
$e^{-at}$ lets slow changes through and smooths out fast ones. Look at the
denominator $a + i\omega$. It will reappear as $s + a$ in Laplace, with
$s$ in place of $i\omega$.

## 8. Where it breaks, and why Laplace exists

Try $f(t) = e^{t}$ (unbounded growth: a runaway retry storm, compound
interest), or a step $f(t) = 1$ for $t \ge 0$ (a switch turned on and left
on):

```text
integrate to t=10:  e^t -> |F| =   1.56e+4   step -> -0.5440 - 1.8391i
integrate to t=20:  e^t -> |F| =   3.43e+8   step -> 0.9129 - 0.5919i
integrate to t=40:  e^t -> |F| =  1.66e+17   step -> 0.7451 - 1.6669i
```

The first explodes. The second never settles; it keeps swinging as you
integrate further. Neither has a Fourier transform. Yet steps and growth
are exactly what control systems, autoscalers and differential equations
deal with. The fix is to multiply in an extra decay $e^{-\sigma t}$ before
transforming. That gives the
**[Laplace transform](laplace-transform.md)**.

## 9. From the continuous transform to the FFT

You'll almost never evaluate the integral; you'll run an FFT on samples.
The two are linked: sample $f$ every $\Delta t$ seconds for $N$ samples,
then

$$\omega_k = \frac{2\pi k}{N\,\Delta t},\qquad F(\omega_k) \approx \Delta t \cdot X_k$$

- $\Delta t$ plays the role of $dt$: the DFT sum is the integral's
  `value * dt` loop without the `* dt`.
- Bin $k$ is frequency $\omega_k$. The spacing $\frac{2\pi}{N\Delta t}$ is
  $\omega_0$ for a "period" equal to the recording length. The FFT quietly
  treats your recording as one period of a repeating signal (a series
  again!). That's why the jump between the end and the start of the
  recording causes **spectral leakage**.

For a bell curve $e^{-t^2/2}$ (exact transform $\sqrt{2\pi}e^{-\omega^2/2}$),
256 samples over $[-8, 8)$:

```text
k=0  ω=0.000  Δt·|X_k| = 2.5066   |F(ω)| = 2.5066
k=1  ω=0.393  Δt·|X_k| = 2.3206   |F(ω)| = 2.3206
k=2  ω=0.785  Δt·|X_k| = 1.8414   |F(ω)| = 1.8414
```

(The bell curve is its own transform, up to scaling. It's the one shape
that is equally compact in time and frequency.)

## The Fourier family at a glance

| Signal is… | Tool | Frequencies | In this library |
|---|---|---|---|
| continuous, periodic | Fourier series | discrete list $n\omega_0$ | `fourierSeries` ([fourier-series.md](fourier-series.md)) |
| continuous, dies down | Fourier transform | continuous $\omega$ | numerical, as in the script |
| continuous, starts at 0, may grow | Laplace transform | complex $s = \sigma + i\omega$ | `Expr.laplace`, `RationalFunction` ([laplace-transform.md](laplace-transform.md)) |
| $N$ samples (treated as periodic) | DFT / FFT | $N$ bins | `dft`, `fft` ([fourier.md](fourier.md)) |
| samples, may grow | z-transform | complex $z$ | [engineering-math-for-cs.md](engineering-math-for-cs.md#15-laplace-and-z-transforms) |

## Why developers care

| Where | What the Fourier transform does there |
|---|---|
| Audio fingerprinting (Shazam-style search) | matches peaks of $\lvert F\rvert$, which a time delay can't change (section 5) |
| Spectrograms, speech and music ML | short windowed transforms show which frequencies are present over time; window length trades timing against pitch (section 4) |
| Filters, equalisers, denoising | multiply the spectrum by a mask $H(\omega)$ instead of convolving in time (section 6) |
| Networking, radio, clock design | time–bandwidth: shorter symbols and sharper edges need wider channels (section 4) |
| Image blur, big-number and polynomial multiplication | convolution becomes element-wise multiplication, $O(n\log n)$ with the FFT (section 5) |
| Compression (MP3, AAC, JPEG) | keep the strong frequency components and drop the weak or inaudible ones |

## Exercises

Every numeric answer is printed in section 10 ("Exercise answers") of the
script.

1. A serial link sends each bit as a rectangular pulse 2 ms wide. Where is
   the first zero of its spectrum, in rad/s and in Hz?

   <details><summary>Answer</summary>

   Section 4: the first zero sits at $\omega = 2\pi/\text{width}$. Divide
   by $2\pi$ for Hz, which gives $1/\text{width}$. The script also
   evaluates the transform numerically at that frequency.

   ```text
   Ex 1: first zero at ω = 3141.59 rad/s = 500.0 Hz; numeric |F| there = 0.000000
   ```

   </details>

2. A traffic spike ramps from 0 to 200 requests/s over 2 s, then back to
   0 over the next 2 s (a triangle). What is $F(0)$ and what does it mean?

   <details><summary>Answer</summary>

   At $\omega = 0$ the probe doesn't spin, so $F(0) = \int f\,dt$: the
   area under the rate curve, i.e. the total number of requests. A
   triangle of base 4 and height 200 has area $\frac12\cdot4\cdot200$.

   ```text
   Ex 2: F(0) = 400.0000 requests
   ```

   </details>

3. A recording is replayed 0.25 s late. What happens to its 3 Hz
   component? Check it numerically on a short blip.

   <details><summary>Answer</summary>

   3 Hz is $\omega = 6\pi$. A delay of $t_0$ multiplies $F$ by
   $e^{-i\omega t_0}$: the magnitude stays the same and the angle turns by
   $-\omega t_0 = -1.5\pi$, which is the same direction as $+\pi/2$. The
   ratio of delayed to original transforms shows exactly that.

   ```text
   Ex 3: ω = 18.850 rad/s, −ω·t₀ = -4.7124 rad (wrapped 1.5708); numeric: |ratio| = 1.0000, angle = 1.5708
   ```

   </details>

4. A tuner app records 2 s of audio at 8 kHz. How finely can it resolve
   frequency, and how long must it listen to tell 440 Hz from 440.3 Hz?
   What does `dominantFrequency` report for a pure 440 Hz tone?

   <details><summary>Answer</summary>

   A recording of length $T$ has bin spacing $1/T$ Hz (section 9), so
   separating tones 0.3 Hz apart needs $T \ge 1/0.3$ s. `dominantFrequency`
   zero-pads 16000 samples to 16384, so its bins are $8000/16384$ Hz apart
   and it returns the nearest bin, not exactly 440.

   ```text
   Ex 4: 16000 samples, bin spacing 1/T = 0.5000 Hz; to split 0.3 Hz need T ≥ 3.3333 s; dominantFrequency = 439.9414 Hz
   ```

   </details>

5. A latency metric has a slow 0.01 Hz trend plus 0.5 Hz jitter with 1%
   of the trend's amplitude. An alert fires on the *rate of change*. After
   differentiating, how big is the jitter relative to the trend?

   <details><summary>Answer</summary>

   Differentiation multiplies each component by $i\omega$ (section 5), so
   the ratio grows by $0.5/0.01$. Jitter that was 1% of the signal becomes
   half of it: smooth before you differentiate.

   ```text
   Ex 5: noise/trend before = 0.0100, after d/dt = 0.5000 (×50)
   ```

   </details>

6. An exponential moving average has impulse response $e^{-2t}$ for
   $t \ge 0$. At what $\omega$ does its gain fall to half the DC gain?

   <details><summary>Answer</summary>

   From section 7, $\lvert F\rvert = 1/\sqrt{a^2 + \omega^2}$. Half of
   $1/a$ means $a^2 + \omega^2 = 4a^2$, so $\omega = a\sqrt3$. The
   numeric transform agrees.

   ```text
   Ex 6: |F| halves at ω = a√3 = 3.4641 rad/s; numeric |F(0)| = 0.5000, |F(3.4641)| = 0.2500
   ```

   </details>

7. Smooth the metric `[4, 8, 6, 10, 2]` with a 3-point moving average
   using `convolve` (FFT-based). What comes out, and which values are full
   averages?

   <details><summary>Answer</summary>

   Convolving with `[1/3, 1/3, 1/3]` gives $5 + 3 - 1 = 7$ outputs. The
   middle three, where the window fully overlaps the data, are the real
   averages: $(4+8+6)/3$, $(8+6+10)/3$, $(6+10+2)/3$. The ends are
   partial overlaps (edge effects).

   ```text
   Ex 7: 1.3333, 4.0000, 6.0000, 8.0000, 6.0000, 4.0000, 0.6667
   ```

   </details>

8. A spectrogram uses a Gaussian window $e^{-t^2/(2\sigma^2)}$. Its
   transform is another Gaussian, $\sigma\sqrt{2\pi}\,e^{-\sigma^2\omega^2/2}$.
   At what $\omega$ does the window's spectrum fall to half its peak for
   $\sigma = 0.05$ s and for $\sigma = 0.5$ s?

   <details><summary>Answer</summary>

   Solve $e^{-\sigma^2\omega^2/2} = \frac12$: $\omega = \sqrt{2\ln2}/\sigma$.
   A window 10× longer gives a spectrum 10× narrower, sharper pitch at
   the cost of blurrier timing (section 4).

   ```text
   Ex 8: σ = 0.05 s  |F| halves at ω = 23.5482 rad/s (3.7478 Hz)  numeric ratio = 0.5000
   Ex 8: σ = 0.5  s  |F| halves at ω =  2.3548 rad/s (0.3748 Hz)  numeric ratio = 0.5000
   ```

   </details>

## Recap

1. The transform is a Fourier series with the period stretched to infinity.
   The harmonic list becomes a curve, and "average over a period" becomes
   "total over all time".
2. $F(\omega) = \int f(t)e^{-i\omega t}dt$: multiply by a backwards-spinning
   probe, add up. $\omega$ is now any frequency you like.
3. The inverse has $\frac{1}{2\pi}$ because $\frac1T = \frac{\omega_0}{2\pi}$;
   other conventions move the $2\pi$ elsewhere.
4. Narrow in time ↔ wide in frequency.
5. Delay → rotation, derivative → $\times i\omega$, convolution → $\times$.
   Filters are spectrum masks.
6. It fails for signals that grow or never die down. Adding a decay factor
   gives the Laplace transform.
