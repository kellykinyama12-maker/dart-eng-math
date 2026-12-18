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
//   8. Even and odd signals: symmetry says which coefficients are zero.
//   9. Any period, any start, and non-repeating signals (the seam).
//  10. Half-range cosine and sine series: mirror data known on [0, L].
//  11. Harmonic analysis of a table of readings = the DFT.
//  12. Exercise answers.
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
      '${fixed(w * t, 3)} rad  cos(ωt) = ${fixed(math.cos(w * t), 3)}'
      '${t == period ? '    <- back to the start' : ''}',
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
      '${'$harmonics harmonics:'.padRight(13)} value at t=0.25 = ${fixed(s(0.25))}, '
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

  // ---------------------------------------------------------------------
  // 8. EVEN AND ODD SIGNALS
  //
  // even: g(−t) = g(t)   (a mirror image about t = 0, like cos)
  // odd:  g(−t) = −g(t)  (mirror AND flip upside down, like sin)
  //
  // even × odd is odd, and an odd function averages to 0 over a range
  // centred on 0. So an even signal has every bₙ = 0 (cosine-only series)
  // and an odd signal has every aₙ = 0, a₀ included (sine-only series).
  // Any signal splits into even part (g(t)+g(−t))/2 plus odd part
  // (g(t)−g(−t))/2: the cos terms come from the first, sin terms from the
  // second.
  // ---------------------------------------------------------------------
  section('8. Even and odd signals: symmetry predicts the zeros');
  // Position within the period, wrapped into [−½, ½) for a period of 1.
  double centred(double t) => t - (t + 0.5).floorToDouble();
  String symmetry(double Function(double t) g, double p) {
    var even = true, odd = true;
    for (var i = 1; i < 25; i++) {
      final t = p * i / 50;
      if ((g(-t) - g(t)).abs() > 1e-9) even = false;
      if ((g(-t) + g(t)).abs() > 1e-9) odd = false;
    }
    return even ? 'even' : (odd ? 'odd' : 'neither');
  }

  String list(List<double> xs, [int digits = 4]) =>
      '[${xs.map((x) => fixed(x, digits)).join(', ')}]';
  final shapes = <(String, double Function(double), double)>[
    ('triangle |t|', (t) => centred(t).abs(), 1),
    ('sawtooth t  ', centred, 1),
    ('square wave ', (t) => centred(t) >= 0 ? 1 : -1, 1),
    ('traffic     ', traffic, period),
  ];
  for (final (name, g, p) in shapes) {
    final s = fourierSeries(g, p, 3, start: -p / 2);
    print(
      '$name ${symmetry(g, p).padRight(7)} a = ${list(s.a)}  '
      'b = ${list(s.b)}',
    );
  }
  double evenPart(double t) => (traffic(t) + traffic(-t)) / 2;
  double oddPart(double t) => (traffic(t) - traffic(-t)) / 2;
  final evenSeries = fourierSeries(evenPart, period, 3);
  final oddSeries = fourierSeries(oddPart, period, 3);
  print(
    'traffic even part: a0/2 = ${fixed(evenSeries.a0 / 2, 1)}, '
    'a = ${list(evenSeries.a, 1)}, b = ${list(evenSeries.b, 1)}',
  );
  print(
    'traffic odd part:  a0/2 = ${fixed(oddSeries.a0 / 2, 1)}, '
    'a = ${list(oddSeries.a, 1)}, b = ${list(oddSeries.b, 1)}',
  );

  // ---------------------------------------------------------------------
  // 9. ANY PERIOD, ANY START, AND SIGNALS THAT DON'T REPEAT
  //
  // The formulas only need ω = 2π/T and one full period, wherever it
  // starts. A signal that does NOT repeat (10 s of memory growth, say) can
  // still be given a series over its interval: the series quietly pretends
  // the interval repeats forever. If the end value differs from the start
  // value, that creates a jump (a seam), and with it 1/n decay and Gibbs.
  // ---------------------------------------------------------------------
  section('9. A non-repeating signal: pretend it repeats');
  const window = 10.0; // seconds of data
  double memory(double t) => 200 + 20 * t; // MB, growing steadily
  double repeated(double t) =>
      memory(t - window * (t / window).floorToDouble());
  final fromZero = fourierSeries(repeated, window, 4);
  final fromMinus5 = fourierSeries(repeated, window, 4, start: -5);
  print('window [0, 10):  a0/2 = ${fixed(fromZero.a0 / 2, 2)}');
  for (var n = 1; n <= 4; n++) {
    print(
      'n=$n  a$n = ${fixed(fromZero.a[n - 1], 2).padLeft(7)}  '
      'b$n = ${fixed(fromZero.b[n - 1], 2).padLeft(7)}  '
      '-200/(nπ) = ${fixed(-200 / (n * math.pi), 2).padLeft(7)}',
    );
  }
  print(
    'window [-5, 5): b1 = ${fixed(fromMinus5.b[0], 2)}  '
    '(same signal, same period, same coefficients)',
  );
  final seam = fourierSeries(repeated, window, 49);
  var seamPeak = 0.0;
  for (var i = 1; i < 2000; i++) {
    seamPeak = math.max(seamPeak, seam(9 + i / 2000));
  }
  print(
    '49 harmonics: at t=2.5 series = ${fixed(seam(2.5), 2)} '
    '(true ${fixed(memory(2.5), 2)})',
  );
  print(
    '49 harmonics: at the seam t=0 series = ${fixed(seam(0), 2)} '
    '(data jumps from 400 to 200)',
  );
  print(
    '49 harmonics: peak just before the seam = ${fixed(seamPeak, 2)} '
    '(true maximum 400)',
  );

  // ---------------------------------------------------------------------
  // 10. HALF-RANGE SERIES: DATA ONLY ON [0, L]
  //
  // You choose what the "other half" [−L, 0] looks like:
  //   even mirror -> cosine series  aₙ = (2/L)∫₀ᴸ f(x)cos(nπx/L) dx
  //   odd mirror  -> sine series    bₙ = (2/L)∫₀ᴸ f(x)sin(nπx/L) dx
  // Either way the period becomes 2L. The even mirror joins up with no
  // jump, so its coefficients fall like 1/n² instead of 1/n. That is why
  // JPEG and MP3 use the DCT (the sampled cosine series). The odd mirror is
  // 0 at both ends, which suits a string pinned at x = 0 and x = L.
  // ---------------------------------------------------------------------
  section('10. Half-range series: mirror the data evenly or oddly');
  const halfRange = 8;
  final asIs = fourierSeries(memory, window, halfRange);
  final cosine = halfRangeCosineSeries(memory, window, halfRange);
  final sine = halfRangeSineSeries(memory, window, halfRange);
  print('n   |repeat as is|  |cosine aₙ|  |sine bₙ|');
  for (var n = 1; n <= halfRange; n++) {
    print(
      '$n   ${fixed(asIs.amplitudes[n - 1], 2).padLeft(12)}  '
      '${fixed(cosine.a[n - 1].abs(), 2).padLeft(10)}  '
      '${fixed(sine.b[n - 1].abs(), 2).padLeft(8)}',
    );
  }
  double rmsError(FourierSeries s) {
    var sum = 0.0;
    const steps = 2000;
    for (var i = 0; i < steps; i++) {
      final x = (i + 0.5) * window / steps;
      final e = s(x) - memory(x);
      sum += e * e;
    }
    return math.sqrt(sum / steps);
  }

  for (final harmonics in [4, 16, 64]) {
    print(
      'RMS error on [0, 10] with $harmonics harmonics: '
      'repeat ${fixed(rmsError(fourierSeries(memory, window, harmonics)), 2)}, '
      'cosine ${fixed(rmsError(halfRangeCosineSeries(memory, window, harmonics)), 2)}, '
      'sine ${fixed(rmsError(halfRangeSineSeries(memory, window, harmonics)), 2)}',
    );
  }
  // A string of length 1 pulled up by 1 unit at its midpoint.
  double pluck(double x) => x < 0.5 ? 2 * x : 2 * (1 - x);
  final string = halfRangeSineSeries(pluck, 1, 5);
  for (var n = 1; n <= 5; n++) {
    final exact = 8 * math.sin(n * math.pi / 2) / (n * n * math.pi * math.pi);
    print(
      'plucked string n=$n  b$n = ${fixed(string.b[n - 1]).padLeft(7)}  '
      '8·sin(nπ/2)/(nπ)² = ${fixed(exact).padLeft(7)}',
    );
  }

  // ---------------------------------------------------------------------
  // 11. HARMONIC ANALYSIS FROM A TABLE OF READINGS
  //
  // N readings y₀ … y_{N−1}, equally spaced over one period T, with the
  // reading at t = T NOT repeated (it equals y₀). The trapezoid rule for
  // aₙ = (2/T)∫ f·cos(nωt) dt then becomes a plain sum:
  //   aₙ ≈ (2/N)·Σ yₖ·cos(2πnk/N),   bₙ ≈ (2/N)·Σ yₖ·sin(2πnk/N)
  // which is exactly 2·Re(Xₙ)/N and −2·Im(Xₙ)/N from the DFT.
  // ---------------------------------------------------------------------
  section('11. Harmonic analysis of 12 readings');
  // p95 latency (ms) of an API, read every 2 hours from midnight.
  const readings = [118, 104, 97, 101, 126, 171, 214, 236, 229, 203, 172, 141];
  final nReadings = readings.length;
  var a1Sum = 0.0, b1Sum = 0.0;
  for (var k = 0; k < nReadings; k++) {
    a1Sum += readings[k] * math.cos(2 * math.pi * k / nReadings);
    b1Sum += readings[k] * math.sin(2 * math.pi * k / nReadings);
  }
  print(
    'plain sums: a1 = (2/N)Σ y·cos = ${fixed(2 * a1Sum / nReadings, 3)}, '
    'b1 = (2/N)Σ y·sin = ${fixed(2 * b1Sum / nReadings, 3)}',
  );
  final table = harmonicAnalysis(readings, 3, period: 24);
  print('harmonicAnalysis: a0/2 = ${fixed(table.a0 / 2, 3)}');
  for (var n = 1; n <= 3; n++) {
    print(
      'n=$n  a$n = ${fixed(table.a[n - 1], 3).padLeft(8)}  '
      'b$n = ${fixed(table.b[n - 1], 3).padLeft(8)}  '
      'A$n = ${fixed(table.amplitudes[n - 1], 3).padLeft(7)}',
    );
  }
  final phase1 = math.atan2(table.b[0], table.a[0]);
  final peakHour = (phase1 / w) % period;
  print('daily (n=1) wave peaks at ${fixed(peakHour, 2)} h');
  final full = harmonicAnalysis(readings, nReadings ~/ 2, period: 24);
  final x = dft(readings);
  var maxDftDiff = (full.a0 - 2 * x[0].real / nReadings).abs();
  for (var n = 1; n <= 5; n++) {
    maxDftDiff = math.max(
      maxDftDiff,
      (full.a[n - 1] - 2 * x[n].real / nReadings).abs(),
    );
    maxDftDiff = math.max(
      maxDftDiff,
      (full.b[n - 1] + 2 * x[n].imaginary / nReadings).abs(),
    );
  }
  print(
    'max |harmonicAnalysis − DFT| over n = 0..5: '
    '${maxDftDiff.toStringAsExponential(1)}',
  );
  var maxFit = 0.0;
  for (var k = 0; k < nReadings; k++) {
    maxFit = math.max(maxFit, (full(2.0 * k) - readings[k]).abs());
  }
  print(
    'with all 6 harmonics the series hits every reading: '
    'max error ${maxFit.toStringAsExponential(1)}',
  );
  final fromTable = harmonicAnalysis(samples, 4, period: period);
  var maxFftDiff = 0.0;
  for (var k = 1; k <= 4; k++) {
    maxFftDiff = math.max(
      maxFftDiff,
      (fromTable.a[k - 1] - 2 * spectrum[k].real / nSamples).abs(),
    );
    maxFftDiff = math.max(
      maxFftDiff,
      (fromTable.b[k - 1] + 2 * spectrum[k].imaginary / nSamples).abs(),
    );
  }
  print(
    '64 traffic samples: max |harmonicAnalysis − fftReal| = '
    '${maxFftDiff.toStringAsExponential(1)}',
  );

  // ---------------------------------------------------------------------
  // 12. EXERCISE ANSWERS (doc/fourier-series.md, "Exercises")
  // ---------------------------------------------------------------------
  section('12. Exercise answers');
  // Wrap t into [−1, 1) for signals with period 2.
  double centred2(double t) => t - 2 * ((t + 1) / 2).floorToDouble();
  double square2(double t) => math.pow(centred2(t), 2).toDouble();
  double cubic(double t) => (math.pow(centred2(t), 3) - centred2(t)).toDouble();
  final e1 = fourierSeries(square2, 2, 3, start: -1);
  print(
    'E1: t² is ${symmetry(square2, 2)}; a0/2 = ${fixed(e1.a0 / 2)}, '
    'a = ${list(e1.a)}, max |bₙ| = '
    '${fixed(e1.b.map((v) => v.abs()).reduce(math.max))}',
  );
  final e2 = fourierSeries(cubic, 2, 3, start: -1);
  print(
    'E2: t³ − t is ${symmetry(cubic, 2)}; max |aₙ| (a0 included) = '
    '${fixed([e2.a0, ...e2.a].map((v) => v.abs()).reduce(math.max))}, '
    'b = ${list(e2.b)}',
  );
  const mainsPeriod = 0.02;
  print(
    'E3: ω = 2π/T = ${fixed(2 * math.pi / mainsPeriod, 2)} rad/s, '
    'f = ${fixed(1 / mainsPeriod, 1)} Hz, 3rd harmonic = '
    '${fixed(3 / mainsPeriod, 1)} Hz (${fixed(3 * 2 * math.pi / mainsPeriod, 2)} rad/s)',
  );
  final e4 = halfRangeCosineSeries((x) => x, 2, 3);
  print(
    'E4: a0/2 = ${fixed(e4.a0 / 2)}, a = ${list(e4.a)}, '
    '-8/π² = ${fixed(-8 / (math.pi * math.pi))}',
  );
  final e5 = halfRangeSineSeries((_) => 1, math.pi, 5);
  print('E5: b = ${list(e5.b)}');
  final e6 = harmonicAnalysis([4, 1, 0, 1], 2);
  print('E6: a0/2 = ${fixed(e6.a0 / 2)}, a = ${list(e6.a)}, b = ${list(e6.b)}');
  double ramp(double t) => t - t.floorToDouble();
  final e7 = fourierSeries(ramp, 1, 49);
  var e7Peak = 0.0;
  for (var i = 1; i < 2000; i++) {
    e7Peak = math.max(e7Peak, e7(0.9 + i / 20000));
  }
  print(
    'E7: jump = ${fixed(ramp(0.999999) - ramp(0), 3)}, series at the seam = '
    '${fixed(e7(0))}, peak before the seam = ${fixed(e7Peak)}',
  );
}
