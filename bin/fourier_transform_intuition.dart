// The Fourier transform for programmers — an intuition-first walkthrough.
//
// Run with: dart run bin/fourier_transform_intuition.dart
// Longer write-up: doc/fourier-transform.md
// Prerequisite: doc/fourier-series.md (bin/fourier_series_intuition.dart)
//
// THE ONE-LINE VERSION
// A Fourier series describes a signal that REPEATS as a list of waves at
// 1×, 2×, 3× the repeat rate. Most signals never repeat (a click, a burst
// of traffic, a single packet). Let the period T grow to infinity: the
// harmonics crowd together until every frequency ω is allowed, and the list
// of coefficients becomes a function F(ω) — the Fourier transform.
//
// SECTIONS
//   1. Stretching the period: series coefficients turn into a curve.
//   2. The definition, as a loop: F(ω) = ∫ f(t)·e^(−iωt) dt.
//   3. Narrow in time = wide in frequency (the uncertainty trade-off).
//   4. Shifting in time only changes phase.
//   5. Derivatives become multiplication by iω.
//   6. Convolution becomes multiplication.
//   7. A one-sided decay e^(−at): the low-pass shape 1/(a + iω).
//   8. Where the transform breaks: growing signals (motivates Laplace).
//   9. The FFT approximates F(ω) from samples.
//  10. Exercise answers.
import 'dart:math' as math;

import 'package:dart_eng_math/dart_eng_math.dart';

void section(String title) => print('\n=== $title ===');

String fixed(num x, [int digits = 4]) {
  final s = x.toStringAsFixed(digits);
  return double.parse(s) == 0 ? s.replaceFirst('-', '') : s;
}

String complex(Complex z, [int digits = 4]) {
  final im = z.imaginary;
  final sign = im < 0 && fixed(im, digits) != fixed(0, digits) ? '-' : '+';
  return '${fixed(z.real, digits)} $sign ${fixed(im.abs(), digits)}i';
}

/// F(ω) = ∫ₐᵇ f(t)·e^(−iωt) dt, computed as two real integrals:
/// e^(−iωt) = cos(ωt) − i·sin(ωt).
Complex fourierTransform(
  double Function(double t) f,
  double w,
  double a,
  double b, {
  int panels = 2000,
}) {
  final re = gaussLegendre((t) => f(t) * math.cos(w * t), a, b, panels: panels);
  final im = gaussLegendre(
    (t) => -f(t) * math.sin(w * t),
    a,
    b,
    panels: panels,
  );
  return Complex(re, im);
}

/// sin(x)/x with the x = 0 gap filled in.
double sinc(double x) => x == 0 ? 1 : math.sin(x) / x;

/// A rectangular pulse: 1 for |t| < width/2, else 0.
double Function(double) pulse(double width) =>
    (t) => t.abs() < width / 2 ? 1 : 0;

void main() {
  // ---------------------------------------------------------------------
  // 1. STRETCHING THE PERIOD
  //
  // A pulse of width 1 that repeats every T seconds has series
  // coefficients cₙ at frequencies n·ω₀, with ω₀ = 2π/T.
  //   * As T grows, the frequencies n·ω₀ get closer together.
  //   * cₙ itself shrinks like 1/T (the pulse is a smaller fraction of
  //     each period), so we look at T·cₙ instead.
  // T·cₙ always lands on the same curve: F(ω) = sinc(ω/2). In the limit
  // T → ∞ the dots fill in the whole curve. That curve is the transform.
  // ---------------------------------------------------------------------
  section('1. Stretching the period: dots fill in a curve');
  final unitPulse = pulse(1);
  for (final period in [2.0, 4.0, 16.0]) {
    final w0 = 2 * math.pi / period;
    print(
      'T = ${period.toStringAsFixed(0).padLeft(2)}  spacing ω₀ = '
      '${fixed(w0, 3)}',
    );
    for (var n = 0; n <= 3; n++) {
      final cn =
          fourierTransform(
            unitPulse,
            n * w0,
            -period / 2,
            period / 2,
            panels: (period * 200).round(), // pulse edges on panel boundaries
          ) *
          Complex(1 / period);
      print(
        '   n=$n  ω=${fixed(n * w0, 3).padLeft(6)}  cₙ = '
        '${fixed(cn.real).padLeft(7)}  T·cₙ = '
        '${fixed(period * cn.real).padLeft(7)}  sinc(ω/2) = '
        '${fixed(sinc(n * w0 / 2)).padLeft(7)}',
      );
    }
  }

  // ---------------------------------------------------------------------
  // 2. THE DEFINITION AS A LOOP
  //
  //   F(ω) = ∫ f(t)·e^(−iωt) dt   over all time −∞ … ∞
  //
  // Same "multiply by a backwards-spinning probe and add up" as the series,
  // but (a) ω can be any real number, and (b) we add up instead of
  // averaging, because the average over infinite time would be 0.
  // ---------------------------------------------------------------------
  section('2. F(ω) for a width-1 pulse, by brute-force integration');
  for (final w in [0.0, 1.0, math.pi, 2 * math.pi, 3 * math.pi]) {
    final numeric = fourierTransform(unitPulse, w, -1, 1);
    print(
      'ω = ${fixed(w, 3).padLeft(6)}  numeric F = '
      '${complex(numeric).padLeft(17)}   formula sinc(ω/2) = '
      '${fixed(sinc(w / 2)).padLeft(7)}',
    );
  }

  // ---------------------------------------------------------------------
  // 3. NARROW IN TIME = WIDE IN FREQUENCY
  //
  // The first zero of F for a width-w pulse is at ω = 2π/w. Halve the
  // width and the spectrum doubles in width: width × bandwidth is fixed.
  // ---------------------------------------------------------------------
  section('3. Pulse width × spectrum width is constant');
  for (final width in [4.0, 1.0, 0.25]) {
    final f = pulse(width);
    double re(double w) =>
        fourierTransform(f, w, -width, width).real.toDouble();
    // Walk forward until F turns negative, then bisect (binary search).
    var lo = 0.0, hi = 0.5 / width;
    while (re(hi) > 0) {
      lo = hi;
      hi += 0.5 / width;
    }
    for (var i = 0; i < 40; i++) {
      final mid = (lo + hi) / 2;
      if (re(mid) > 0) {
        lo = mid;
      } else {
        hi = mid;
      }
    }
    final w = (lo + hi) / 2;
    print(
      'width ${width.toString().padLeft(4)}  first zero of F at ω ≈ '
      '${fixed(w, 3).padLeft(6)}  width × ω = ${fixed(width * w, 3)}'
      '  (2π = ${fixed(2 * math.pi, 3)})',
    );
  }

  // ---------------------------------------------------------------------
  // 4. TIME SHIFT → PHASE ONLY
  //
  // Delaying the pulse by t₀ multiplies F by e^(−iωt₀): a rotation. The
  // magnitude |F| (how much of each frequency) is unchanged.
  // ---------------------------------------------------------------------
  section('4. Delaying a signal rotates F but keeps |F|');
  const delay = 3.0;
  for (final w in [0.5, 1.0, 2.0]) {
    final original = fourierTransform(unitPulse, w, -1, 1);
    final shifted = fourierTransform((t) => unitPulse(t - delay), w, 2, 4);
    print(
      'ω=$w  |F| = ${fixed(original.modulus)} -> '
      '${fixed(shifted.modulus)}   phase ${fixed(original.argument, 3)} -> '
      '${fixed(shifted.argument, 3)}  (expected −ω·t₀ = '
      '${fixed(_wrap(-w * delay), 3)})',
    );
  }

  // ---------------------------------------------------------------------
  // 5. DERIVATIVE → MULTIPLY BY iω
  //
  // d/dt e^(iωt) = iω·e^(iωt), so differentiating every wave in the recipe
  // multiplies each coefficient by iω. Checked on a bell curve.
  // ---------------------------------------------------------------------
  section('5. Transform of f′ equals iω × transform of f');
  double bell(double t) => math.exp(-t * t / 2);
  double bellSlope(double t) => -t * math.exp(-t * t / 2);
  for (final w in [0.5, 1.3]) {
    final fPrime = fourierTransform(bellSlope, w, -12, 12);
    final iwF = Complex(0, w) * fourierTransform(bell, w, -12, 12);
    print('ω=$w  F{f′} = ${complex(fPrime)}   iω·F{f} = ${complex(iwF)}');
  }

  // ---------------------------------------------------------------------
  // 6. CONVOLUTION → MULTIPLICATION
  //
  // Sliding a width-1 pulse over another (convolution) gives a triangle.
  // Its transform is the product of the two pulse transforms.
  // ---------------------------------------------------------------------
  section('6. F{pulse * pulse} = F{pulse} × F{pulse}');
  double triangle(double t) => t.abs() < 1 ? 1 - t.abs() : 0;
  for (final w in [1.0, 2.5]) {
    final tri = fourierTransform(triangle, w, -1, 1);
    final p = fourierTransform(unitPulse, w, -1, 1);
    print(
      'ω=$w  F{triangle} = ${fixed(tri.real)}   F{pulse}² = '
      '${fixed((p * p).real)}',
    );
  }

  // ---------------------------------------------------------------------
  // 7. ONE-SIDED DECAY: f(t) = e^(−at) for t ≥ 0
  //
  // F(ω) = 1/(a + iω). |F| = 1/√(a² + ω²): flat for ω ≪ a, falling for
  // ω ≫ a. This is the frequency response of a first-order low-pass
  // filter (an RC circuit, an exponential moving average).
  // ---------------------------------------------------------------------
  section('7. e^(−at), t ≥ 0  ->  1/(a + iω)');
  const a = 2.0;
  for (final w in [0.0, 2.0, 20.0]) {
    final numeric = fourierTransform((t) => math.exp(-a * t), w, 0, 40);
    final formula = const Complex(1) / Complex(a, w);
    print(
      'ω=${w.toString().padLeft(4)}  numeric ${complex(numeric)}   '
      'formula ${complex(formula)}   |F| = ${fixed(formula.modulus)}',
    );
  }

  // ---------------------------------------------------------------------
  // 8. WHERE IT BREAKS
  //
  // For e^(+t) the integral never settles: integrating further only makes
  // it bigger. Same for a step (f = 1 forever): it keeps oscillating.
  // The Laplace transform fixes this with an extra decay factor.
  // ---------------------------------------------------------------------
  section('8. Growing signals have no Fourier transform');
  for (final upper in [10.0, 20.0, 40.0]) {
    final grow = fourierTransform(math.exp, 1, 0, upper);
    final step = fourierTransform((_) => 1, 1, 0, upper);
    print(
      'integrate to t=${upper.toStringAsFixed(0).padLeft(2)}:  e^t -> '
      '|F| = ${grow.modulus.toStringAsExponential(2).padLeft(9)}   '
      'step -> ${complex(step)}',
    );
  }

  // ---------------------------------------------------------------------
  // 9. THE FFT APPROXIMATES F(ω)
  //
  // Sample f every Δt for N samples. Then bin k is frequency
  // ωₖ = 2πk/(N·Δt) and Δt·|Xₖ| ≈ |F(ωₖ)|. For the bell curve,
  // F(ω) = √(2π)·e^(−ω²/2).
  // ---------------------------------------------------------------------
  section('9. FFT bins approximate the continuous transform');
  const n = 256, start = -8.0, dt = 16.0 / n;
  final samples = [for (var i = 0; i < n; i++) bell(start + i * dt)];
  final spectrum = fftReal(samples);
  for (var k = 0; k <= 4; k++) {
    final w = 2 * math.pi * k / (n * dt);
    print(
      'k=$k  ω=${fixed(w, 3)}  Δt·|X_k| = '
      '${fixed(dt * spectrum[k].modulus)}   |F(ω)| = '
      '${fixed(math.sqrt(2 * math.pi) * math.exp(-w * w / 2))}',
    );
  }

  // ---------------------------------------------------------------------
  // 10. EXERCISE ANSWERS (doc/fourier-transform.md, "Exercises")
  // ---------------------------------------------------------------------
  section('10. Exercise answers');
  const symbol = 0.002;
  final firstZero = 2 * math.pi / symbol;
  final atZero = fourierTransform(pulse(symbol), firstZero, -symbol, symbol);
  print(
    'Ex 1: first zero at ω = ${fixed(firstZero, 2)} rad/s = '
    '${fixed(firstZero / (2 * math.pi), 1)} Hz; '
    'numeric |F| there = ${fixed(atZero.modulus, 6)}',
  );

  double burst(double t) => t < 0 || t > 4 ? 0 : 200 * (1 - (t - 2).abs() / 2);
  print(
    'Ex 2: F(0) = ${fixed(fourierTransform(burst, 0, 0, 4).real)} requests',
  );

  const echo = 0.25, w3 = 2 * math.pi * 3;
  double blip(double t) => math.exp(-t * t / (2 * 0.1 * 0.1));
  final ratio =
      fourierTransform((t) => blip(t - echo), w3, -1.25, 1.75) /
      fourierTransform(blip, w3, -1.5, 1.5);
  print(
    'Ex 3: ω = ${fixed(w3, 3)} rad/s, −ω·t₀ = ${fixed(-w3 * echo)} rad '
    '(wrapped ${fixed(_wrap(-w3 * echo))}); numeric: |ratio| = '
    '${fixed(ratio.modulus)}, angle = ${fixed(ratio.argument)}',
  );

  const rate = 8000.0, seconds = 2.0;
  final tone = [
    for (var k = 0; k < rate * seconds; k++)
      math.sin(2 * math.pi * 440 * k / rate),
  ];
  print(
    'Ex 4: ${tone.length} samples, bin spacing 1/T = '
    '${fixed(1 / seconds, 4)} Hz; to split 0.3 Hz need T ≥ '
    '${fixed(1 / 0.3)} s; dominantFrequency = '
    '${fixed(dominantFrequency(tone, rate))} Hz',
  );

  const trendHz = 0.01, noiseHz = 0.5, before = 1 / 100;
  final after = before * (2 * math.pi * noiseHz) / (2 * math.pi * trendHz);
  print(
    'Ex 5: noise/trend before = ${fixed(before)}, after d/dt = '
    '${fixed(after)} (×${fixed(noiseHz / trendHz, 0)})',
  );

  const ema = 2.0;
  final halfW = ema * math.sqrt(3);
  double emaKick(double t) => math.exp(-ema * t);
  print(
    'Ex 6: |F| halves at ω = a√3 = ${fixed(halfW)} rad/s; numeric '
    '|F(0)| = ${fixed(fourierTransform(emaKick, 0, 0, 40).modulus)}, '
    '|F(${fixed(halfW)})| = '
    '${fixed(fourierTransform(emaKick, halfW, 0, 40).modulus)}',
  );

  final smoothed = convolve([4, 8, 6, 10, 2], [1 / 3, 1 / 3, 1 / 3]);
  print('Ex 7: ${[for (final v in smoothed) fixed(v)].join(', ')}');

  for (final sigma in [0.05, 0.5]) {
    final halfAt = math.sqrt(2 * math.log(2)) / sigma;
    double window(double t) => math.exp(-t * t / (2 * sigma * sigma));
    final f0 = fourierTransform(window, 0, -10 * sigma, 10 * sigma);
    final fHalf = fourierTransform(window, halfAt, -10 * sigma, 10 * sigma);
    print(
      'Ex 8: σ = ${sigma.toString().padRight(4)} s  |F| halves at ω = '
      '${fixed(halfAt).padLeft(7)} rad/s '
      '(${fixed(halfAt / (2 * math.pi)).padLeft(6)} Hz)  numeric ratio = '
      '${fixed(fHalf.modulus / f0.modulus)}',
    );
  }
}

/// Wraps an angle into (−π, π] so it can be compared with atan2.
double _wrap(double angle) {
  var a = angle % (2 * math.pi);
  if (a > math.pi) a -= 2 * math.pi;
  return a;
}
