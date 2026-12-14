// Fourier series for programmers — an intuition-first walkthrough.
//
// Run with: dart run bin/fourier_series_intuition.dart
// Longer write-up: doc/fourier-series.md
//
// THE ONE-LINE VERSION
// Any signal that repeats can be rebuilt by adding up plain waves whose
// frequencies are 1×, 2×, 3×, … the repeat rate. A Fourier series is the
// list of "how much of each wave" — a recipe, like RGB values for a colour.
//
// SECTIONS
//   1. Turning time into an angle: where 2π, T, f and ω come from.
//   2. Harmonics: why only n = 1, 2, 3, … are allowed.
//   3. Why both cos AND sin: amplitude and phase from aₙ and bₙ.
//   4. The trick that finds the recipe: multiply and average (orthogonality).
//   5. Finding coefficients with a plain loop, then with fourierSeries.
//   6. A square wave: only odd harmonics, 4/(nπ), and the Gibbs overshoot.
//   7. From samples to the DFT: the same recipe, with sums instead of ∫.
import 'dart:math' as math;

import 'package:dart_eng_math/dart_eng_math.dart';

void section(String title) => print('\n=== $title ===');

String fixed(num x, [int digits = 4]) {
  final s = x.toStringAsFixed(digits);
  // Hide rounding noise like -0.0000.
  return double.parse(s) == 0 ? s.replaceFirst('-', '') : s;
}

/// Average of g over one period [0, period), using a plain loop of [steps]
/// samples. This is all the integral (1/T)∫g(t)dt means.
double averageOverPeriod(
  double Function(double t) g,
  double period, {
  int steps = 10000,
}) {
  final dt = period / steps;
  var sum = 0.0;
  for (var i = 0; i < steps; i++) {
    sum += g((i + 0.5) * dt);
  }
  return sum / steps;
}

void main() {
  // ---------------------------------------------------------------------
  // 1. TURNING TIME INTO AN ANGLE
  //
  // cos and sin take an ANGLE. One full turn of a circle is 2π radians
  // (≈ 6.283), because a circle of radius 1 has circumference 2π.
  //
  // A signal repeats every T seconds (the PERIOD). To make one full wave
  // per period, map time onto angle:
  //
  //     angle = 2π · t / T = 2π · f · t = ω · t
  //
  //   f = 1/T   frequency: cycles per second (Hz)
  //   ω = 2π/T  angular frequency: radians per second
  //
  // ω is just the conversion factor "seconds → radians". At t = T the
  // angle is exactly 2π, so the wave is back where it started.
  // ---------------------------------------------------------------------
  section('1. Time -> angle: T, f, ω');
  const period = 24.0; // hours: a daily traffic cycle
  const f = 1 / period;
  const w = 2 * math.pi / period;
  print(
    'T = $period h, f = 1/T = ${fixed(f)} cycles/h, '
    'ω = 2π/T = ${fixed(w)} rad/h',
  );
  for (final t in [0.0, 6.0, 12.0, 18.0, 24.0]) {
    print(
      't = ${t.toStringAsFixed(0).padLeft(2)} h  angle ωt = '
      '${fixed(w * t, 3)} rad  cos(ωt) = ${fixed(math.cos(w * t), 3)}',
    );
  }

  // ---------------------------------------------------------------------
  // 2. HARMONICS: n = 1, 2, 3, …
  //
  // cos(n·ω·t) completes n cycles per period. Only whole numbers n give a
  // wave that is ALSO back at its start when t = T, so only those can be
  // ingredients of a signal that repeats every T. Non-integer n would
  // leave a seam at the period boundary.
  // ---------------------------------------------------------------------
  section('2. Harmonics: only whole n repeat every T');
  for (final n in [1.0, 2.0, 3.0, 1.5]) {
    final start = math.cos(0);
    final end = math.cos(n * w * period);
    print(
      'n = $n: cos at t=0 is ${fixed(start, 3)}, at t=T is '
      '${fixed(end, 3)}  ${(start - end).abs() < 1e-9 ? "repeats" : "SEAM"}',
    );
  }

  // ---------------------------------------------------------------------
  // 3. WHY BOTH cos AND sin
  //
  // A real wave has a size (amplitude A) and a shift in time (phase φ):
  //     A·cos(nωt − φ)
  // The angle-difference identity rewrites this as
  //     a·cos(nωt) + b·sin(nωt)   with  a = A·cos φ,  b = A·sin φ
  // So the pair (aₙ, bₙ) is just (amplitude, phase) stored as x/y
  // coordinates instead of polar ones. Back again:
  //     A = √(a² + b²),  φ = atan2(b, a)
  // ---------------------------------------------------------------------
  section('3. a·cos + b·sin is a shifted wave');
  const amp = 3.0, phase = 0.7;
  final a = amp * math.cos(phase);
  final b = amp * math.sin(phase);
  var maxDiff = 0.0;
  for (var t = 0.0; t < period; t += 0.5) {
    final shifted = amp * math.cos(w * t - phase);
    final mixed = a * math.cos(w * t) + b * math.sin(w * t);
    maxDiff = math.max(maxDiff, (shifted - mixed).abs());
  }
  print('A = $amp, φ = $phase  ->  a = ${fixed(a)}, b = ${fixed(b)}');
  print(
    'max |A·cos(ωt−φ) − (a·cos + b·sin)| = ${maxDiff.toStringAsExponential(1)}',
  );
  print(
    'back: A = √(a²+b²) = ${fixed(math.sqrt(a * a + b * b))}, '
    'φ = atan2(b, a) = ${fixed(math.atan2(b, a))}',
  );

  // ---------------------------------------------------------------------
  // 4. MULTIPLY AND AVERAGE (ORTHOGONALITY)
  //
  // Over one full period:
  //   average of cos(mωt)·cos(nωt) = 1/2 if m == n, else 0
  //   average of sin(mωt)·sin(nωt) = 1/2 if m == n, else 0
  //   average of cos(mωt)·sin(nωt) = 0 always
  // The waves are like perpendicular axes: each one "can't see" the
  // others. So to measure how much cos(3ωt) is in a signal, multiply by
  // cos(3ωt) and average. Every other ingredient averages to 0. The 1/2
  // left over is why the coefficient formulas have a factor of 2.
  // ---------------------------------------------------------------------
  section('4. Orthogonality: average of products over one period');
  for (final (m, n) in [(1, 1), (1, 2), (3, 3), (2, 5)]) {
    final cc = averageOverPeriod(
      (t) => math.cos(m * w * t) * math.cos(n * w * t),
      period,
    );
    final cs = averageOverPeriod(
      (t) => math.cos(m * w * t) * math.sin(n * w * t),
      period,
    );
    print(
      'm=$m n=$n  avg(cos·cos) = ${fixed(cc).padLeft(7)}  '
      'avg(cos·sin) = ${fixed(cs).padLeft(7)}',
    );
  }

  // ---------------------------------------------------------------------
  // 5. FIND THE RECIPE WITH A LOOP
  //
  // Hidden recipe (requests/hour over a day):
  //   traffic(t) = 100 + 30·cos(ωt) + 10·sin(2ωt) − 5·cos(3ωt)
  //
  //   a₀ = 2 · average(f)               -> a₀/2 is the plain average
  //   aₙ = 2 · average(f · cos(nωt))    = (2/T)∫ f(t)cos(nωt) dt
  //   bₙ = 2 · average(f · sin(nωt))    = (2/T)∫ f(t)sin(nωt) dt
  // ---------------------------------------------------------------------
  section('5. Recovering a hidden recipe');
  double traffic(double t) =>
      100 +
      30 * math.cos(w * t) +
      10 * math.sin(2 * w * t) -
      5 * math.cos(3 * w * t);
  print('a0/2 (average) = ${fixed(averageOverPeriod(traffic, period), 3)}');
  for (var n = 1; n <= 4; n++) {
    final an =
        2 * averageOverPeriod((t) => traffic(t) * math.cos(n * w * t), period);
    final bn =
        2 * averageOverPeriod((t) => traffic(t) * math.sin(n * w * t), period);
    print(
      'n=$n  a$n = ${fixed(an, 3).padLeft(7)}  b$n = ${fixed(bn, 3).padLeft(7)}',
    );
  }
  final lib = fourierSeries(traffic, period, 4);
  print(
    'library fourierSeries: a0/2 = ${fixed(lib.a0 / 2, 3)}, '
    'a = ${lib.a.map((x) => fixed(x, 3)).toList()}, '
    'b = ${lib.b.map((x) => fixed(x, 3)).toList()}',
  );

  // ---------------------------------------------------------------------
  // 6. A SQUARE WAVE (a clock signal: +1 for half the period, −1 after)
  //
  // It is odd-symmetric, so all aₙ are 0. Working out bₙ by hand gives
  //   bₙ = 4/(nπ) for odd n, 0 for even n.
  // Sharp corners need infinitely many harmonics; the partial sums
  // overshoot the jump by about 9% no matter how many you add (Gibbs).
  // ---------------------------------------------------------------------
  section('6. Square wave: odd harmonics only, falling as 1/n');
  final square = fourierSeries((t) => t < 0.5 ? 1 : -1, 1, 7);
  for (var n = 1; n <= 7; n++) {
    final expected = n.isOdd ? 4 / (n * math.pi) : 0.0;
    print(
      'n=$n  b$n = ${fixed(square.b[n - 1]).padLeft(7)}   '
      '4/(nπ) for odd n = ${fixed(expected).padLeft(7)}',
    );
  }
  for (final harmonics in [1, 3, 9, 49]) {
    final s = fourierSeries((t) => t < 0.5 ? 1 : -1, 1, harmonics);
    var peak = 0.0;
    for (var i = 1; i < 5000; i++) {
      peak = math.max(peak, s(i / 10000));
    }
    print(
      '$harmonics harmonics: value at t=0.25 = ${fixed(s(0.25))}, '
      'peak near the jump = ${fixed(peak)}',
    );
  }

  // ---------------------------------------------------------------------
  // 7. FROM SAMPLES TO THE DFT
  //
  // Real data is samples x₀ … x_{N−1}, not a formula. Replace:
  //   time t        -> sample index t = 0 … N−1
  //   period T      -> N samples
  //   ωt = 2πt/T    -> 2π·k·t/N
  //   integral      -> sum
  //   cos − i·sin   -> e^(−iθ)  (Euler's formula packs both into one number)
  // giving X_k = Σ x_t · e^(−2πi·k·t/N). Then
  //   a_k = 2·Re(X_k)/N,   b_k = −2·Im(X_k)/N,   a₀/2 = X₀/N
  // ---------------------------------------------------------------------
  section('7. Same recipe from 64 samples via the FFT');
  const nSamples = 64;
  final samples = [
    for (var i = 0; i < nSamples; i++) traffic(i * period / nSamples),
  ];
  final spectrum = fftReal(samples);
  print('average = X0/N = ${fixed(spectrum[0].real / nSamples, 3)}');
  for (var k = 1; k <= 4; k++) {
    final ak = 2 * spectrum[k].real / nSamples;
    final bk = -2 * spectrum[k].imaginary / nSamples;
    print(
      'k=$k  a$k = ${fixed(ak, 3).padLeft(7)}  b$k = ${fixed(bk, 3).padLeft(7)}',
    );
  }
}
