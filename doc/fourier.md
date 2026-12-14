# Fourier analysis and the FFT

Source: [lib/fourier.dart](../lib/fourier.dart) ·
Tour: [bin/modules_example.dart](../bin/modules_example.dart) ·
Background: [complex-numbers.md](complex-numbers.md), roots of unity in
[equations.md](equations.md#binomial-equations), and
[fourier-series.md](fourier-series.md) and
[fourier-transform.md](fourier-transform.md) for a from-scratch explanation of
every symbol in the formula below

## The idea

Any signal of $n$ samples can be rewritten as a sum of $n$ sine/cosine waves
of different frequencies. The **Discrete Fourier Transform** finds how much
of each frequency is present:

$$X_k = \sum_{t=0}^{n-1} x_t\,e^{-2\pi i\,kt/n}$$

Each $X_k$ is a `Complex` number: its `modulus` is the strength of frequency
$k$ and its `argument` is the phase. Think of it as **changing basis** from
"value at each time" to "amount of each frequency". It is a matrix multiply
by the $n\times n$ matrix of [roots of unity](equations.md#binomial-equations).

| Function | Cost | Notes |
|---|---|---|
| `dft(samples)` | $O(n^2)$ | direct sum; the reference implementation for tests |
| `fft(complexSamples)`, `fftReal(samples)` | $O(n\log n)$ | length must be a power of two |
| `inverseFft(spectrum)` | $O(n\log n)$ | back to the time domain |
| `zeroPad(samples)` | | pads to the next power of two |
| `magnitudeSpectrum(spectrum)` | | $\lvert X_k\rvert$ per bin |
| `dominantFrequency(samples, sampleRate)` | | strongest periodic component |
| `convolve(a, b)`, `multiplyPolynomials(a, b)` | $O(n\log n)$ | via the convolution theorem |

## The FFT: divide and conquer

Cooley–Tukey splits the sum into even- and odd-indexed samples. Each half is
a DFT of size $n/2$, and the halves combine with one multiply per output:

```dart
final even = fft(evenSamples);
final odd  = fft(oddSamples);
for (var k = 0; k < n ~/ 2; k++) {
  final t = Complex.polar(1, -2 * pi * k / n) * odd[k]; // twiddle factor
  out[k]          = even[k] + t;
  out[k + n ~/ 2] = even[k] - t;                        // symmetry: reuse t
}
```

The recurrence $T(n) = 2T(n/2) + O(n)$ is the same as merge sort, so the
cost is $O(n\log n)$. For a million samples that is about 20 million
operations instead of 10¹², roughly 50,000× faster.

`dft` is kept as a **test oracle**: the tests assert `fft(x) ≈ dft(x)` and
`inverseFft(fft(x)) ≈ x`, which is property-based testing of a fast
algorithm against a slow, obviously correct one.

## Finding cycles in metrics: `dominantFrequency`

```dart
dominantFrequency(hourlyRequests, 1); // cycles per hour -> 1/f ≈ 24 h period
```

Uses: detecting daily or weekly seasonality before forecasting, finding the
period of a cron-driven load spike, and pitch detection in audio.

Details that matter:

- **Remove the mean first.** A constant offset becomes a huge bin-0 (DC)
  value. Combined with zero-padding it also leaks into the low bins and
  shows up as a fake, very long period. The function subtracts the mean for
  you.
- **Resolution = sampleRate / n.** 14 days of hourly data padded to 512
  samples resolves to 1/512 cycles per hour, so a 24 h cycle reads as
  24.4 h. More data gives sharper answers.
- **Nyquist limit:** with sample rate $f_s$ you can only detect frequencies
  up to $f_s/2$. Faster cycles **alias** into false slow ones. Scraping a
  metric every 60 s cannot see a 90 s oscillation correctly.

## Convolution: fast polynomial and big-number multiplication

Multiplying polynomials means convolving their coefficient lists. That is
$O(n^2)$ done directly. The **convolution theorem** says convolution in one
domain is element-wise multiplication in the other:

```text
convolve(a, b) = inverseFft( fft(a) ⊙ fft(b) )    // O(n log n)
```

```dart
multiplyPolynomials([1, 1], [1, -1]);   // (x+1)(x−1) = [1, 0, -1]
multiplyPolynomials([1, 2, 3], [4, 5, 6]); // digits of 123 × 456, before carrying
```

Treat a number's digits as polynomial coefficients, multiply, then propagate
carries, and you get 123 × 456 = 56088 (see the tour). Arbitrary-precision
libraries such as GMP multiply huge integers this way. Integer inputs are
rounded back to `int`, because the FFT works in floating point and returns
values like `21.999999999`.

## Where FFTs run in production

| Domain | Use |
|---|---|
| Audio | equalisers, noise cancellation, pitch detection, Shazam-style fingerprints |
| Images and video | JPEG/MPEG use the closely related DCT; blurring and sharpening as convolution |
| ML | fast convolutions in CNNs; spectrogram features for speech models |
| Networking | OFDM in Wi-Fi, 4G and 5G modulates data onto FFT frequency bins |
| Algorithms | big-integer multiplication, string matching with wildcards, fast polynomial evaluation |
| Observability | seasonality detection, anomaly detection on periodic metrics |
