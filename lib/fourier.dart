import 'dart:math' as math;

import 'functions.dart' show Complex;

/// Discrete Fourier Transform, O(n²):
/// X_k = Σ x_t · e^(−2πi·k·t/n).
List<Complex> dft(List<num> samples) {
  final n = samples.length;
  return List.generate(n, (k) {
    var sum = const Complex(0);
    for (var t = 0; t < n; t++) {
      sum =
          sum +
          Complex(samples[t]) * Complex.polar(1, -2 * math.pi * k * t / n);
    }
    return sum;
  });
}

bool _isPowerOfTwo(int n) => n > 0 && (n & (n - 1)) == 0;

/// Fast Fourier Transform (recursive radix-2 Cooley–Tukey), O(n log n).
/// [input] length must be a power of two; see [zeroPad].
List<Complex> fft(List<Complex> input) {
  final n = input.length;
  if (!_isPowerOfTwo(n)) {
    throw ArgumentError('FFT length must be a power of two (got $n)');
  }
  if (n == 1) return [input[0]];

  final even = fft([for (var i = 0; i < n; i += 2) input[i]]);
  final odd = fft([for (var i = 1; i < n; i += 2) input[i]]);
  final out = List<Complex>.filled(n, const Complex(0));
  for (var k = 0; k < n ~/ 2; k++) {
    // Twiddle factor: an n-th root of unity.
    final t = Complex.polar(1, -2 * math.pi * k / n) * odd[k];
    out[k] = even[k] + t;
    out[k + n ~/ 2] = even[k] - t;
  }
  return out;
}

/// FFT of real-valued samples.
List<Complex> fftReal(List<num> samples) =>
    fft([for (final x in samples) Complex(x)]);

/// Inverse FFT: conj(FFT(conj(X))) / n.
List<Complex> inverseFft(List<Complex> spectrum) {
  final n = spectrum.length;
  Complex conj(Complex z) => Complex(z.real, -z.imaginary);
  return [
    for (final z in fft([for (final s in spectrum) conj(s)]))
      Complex(z.real / n, -z.imaginary / n),
  ];
}

/// Pads with zeros up to the next power of two.
List<num> zeroPad(List<num> samples) {
  var n = 1;
  while (n < samples.length) {
    n <<= 1;
  }
  return [...samples, ...List<num>.filled(n - samples.length, 0)];
}

/// |X_k| for each frequency bin.
List<double> magnitudeSpectrum(List<Complex> spectrum) => [
  for (final z in spectrum) z.modulus,
];

/// Frequency of the strongest non-DC component, in cycles per unit of
/// [sampleRate] (e.g. Hz if sampleRate is samples/second).
///
/// The mean is removed first: otherwise a constant offset plus zero-padding
/// creates a spurious low-frequency peak. Bin k corresponds to frequency
/// k·sampleRate/n; only bins up to n/2 (the Nyquist limit) are meaningful
/// for real input. Resolution is sampleRate/n, so longer inputs give more
/// precise answers.
double dominantFrequency(List<num> samples, double sampleRate) {
  final average = samples.fold<num>(0, (s, x) => s + x) / samples.length;
  final padded = zeroPad([for (final x in samples) x - average]);
  final mags = magnitudeSpectrum(fftReal(padded));
  var best = 1;
  for (var k = 2; k <= padded.length ~/ 2; k++) {
    if (mags[k] > mags[best]) best = k;
  }
  return best * sampleRate / padded.length;
}

/// Linear convolution of two sequences via FFT in O(n log n).
///
/// Because polynomial multiplication *is* convolution of coefficient lists,
/// this also multiplies polynomials (and, with carries, big integers).
List<double> convolve(List<num> a, List<num> b) {
  if (a.isEmpty || b.isEmpty) return [];
  final resultLength = a.length + b.length - 1;
  var n = 1;
  while (n < resultLength) {
    n <<= 1;
  }
  final fa = fftReal([...a, ...List<num>.filled(n - a.length, 0)]);
  final fb = fftReal([...b, ...List<num>.filled(n - b.length, 0)]);
  final product = [for (var i = 0; i < n; i++) fa[i] * fb[i]];
  return [
    for (final z in inverseFft(product).take(resultLength)) z.real.toDouble(),
  ];
}

/// Multiplies polynomials given as coefficient lists (either order, as long
/// as both use the same one). Results are rounded when inputs are integers.
List<num> multiplyPolynomials(List<num> a, List<num> b) {
  final product = convolve(a, b);
  final integral = [...a, ...b].every((c) => c is int);
  return integral ? [for (final c in product) c.round()] : product;
}
