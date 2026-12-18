/// Extra Fourier-series tools: half-range series for data known only on
/// [0, L], and harmonic analysis of a table of equally spaced samples.
library;

import 'dart:math' as math;

import 'calculus.dart' show gaussLegendre;
import 'series.dart' show FourierSeries;

/// Half-range **cosine** series of [f], which is only known on
/// [0, [length]]. The data is mirrored evenly to [−L, L] and that even
/// signal is treated as repeating, so the result is a [FourierSeries] with
/// period 2L, every bₙ = 0 and
///
///     aₙ = (2/L)∫₀ᴸ f(x)·cos(nπx/L) dx,   n = 0, 1, …, [harmonics].
///
/// The even mirror has no jump at x = 0 or x = L, so the coefficients
/// usually shrink faster than those of a sine or full-range series (this is
/// the idea behind the DCT used by JPEG and MP3). Integrals use
/// Gauss–Legendre panels ([panels] defaults to max(64, 16·harmonics)).
FourierSeries halfRangeCosineSeries(
  double Function(double x) f,
  double length,
  int harmonics, {
  int? panels,
}) {
  _checkArgs(length, harmonics);
  final p = panels ?? math.max(64, 16 * harmonics);
  double coefficient(int n) =>
      2 /
      length *
      gaussLegendre(
        (x) => f(x) * math.cos(n * math.pi * x / length),
        0,
        length,
        panels: p,
      );
  return FourierSeries(2 * length, coefficient(0), [
    for (var n = 1; n <= harmonics; n++) coefficient(n),
  ], List.filled(harmonics, 0.0));
}

/// Half-range **sine** series of [f], which is only known on [0, [length]].
/// The data is mirrored oddly to [−L, L] and treated as repeating, so the
/// result is a [FourierSeries] with period 2L, a₀ = 0, every aₙ = 0 and
///
///     bₙ = (2/L)∫₀ᴸ f(x)·sin(nπx/L) dx,   n = 1, …, [harmonics].
///
/// Every term is 0 at x = 0 and x = L, which suits quantities pinned at
/// both ends, such as a string fixed at both ends. Integrals use
/// Gauss–Legendre panels ([panels] defaults to max(64, 16·harmonics)).
FourierSeries halfRangeSineSeries(
  double Function(double x) f,
  double length,
  int harmonics, {
  int? panels,
}) {
  _checkArgs(length, harmonics);
  final p = panels ?? math.max(64, 16 * harmonics);
  double coefficient(int n) =>
      2 /
      length *
      gaussLegendre(
        (x) => f(x) * math.sin(n * math.pi * x / length),
        0,
        length,
        panels: p,
      );
  return FourierSeries(2 * length, 0, List.filled(harmonics, 0.0), [
    for (var n = 1; n <= harmonics; n++) coefficient(n),
  ]);
}

void _checkArgs(double length, int harmonics) {
  if (!(length > 0)) {
    throw ArgumentError.value(length, 'length', 'must be > 0');
  }
  if (harmonics < 0) {
    throw ArgumentError.value(harmonics, 'harmonics', 'must be >= 0');
  }
}

/// Numerical harmonic analysis of a table of [samples] taken at equal steps
/// over exactly one period: sample k is at t = k·T/N (N = samples.length,
/// T = [period], default N so that t is the sample index). The last reading
/// must NOT repeat the first.
///
/// Uses the trapezoid rule, which for one full period reduces to plain sums:
///
///     aₙ = (2/N)·Σ yₖ·cos(2πnk/N),   bₙ = (2/N)·Σ yₖ·sin(2πnk/N)
///
/// for n = 0 … [harmonics]. These equal 2·Re(Xₙ)/N and −2·Im(Xₙ)/N from the
/// DFT. [harmonics] must be at most N ~/ 2 (the Nyquist limit). When N is
/// even and n = N/2, the factor is 1/N rather than 2/N, so that a
/// trigonometric polynomial of degree ≤ N/2 is recovered exactly and the
/// series passes through every sample when harmonics = N ~/ 2.
FourierSeries harmonicAnalysis(
  List<num> samples,
  int harmonics, {
  double? period,
}) {
  final n = samples.length;
  if (n == 0) {
    throw ArgumentError.value(samples, 'samples', 'must be non-empty');
  }
  if (harmonics < 0 || harmonics > n ~/ 2) {
    throw ArgumentError.value(
      harmonics,
      'harmonics',
      'must be between 0 and ${n ~/ 2} (samples.length ~/ 2)',
    );
  }
  if (period != null && !(period > 0)) {
    throw ArgumentError.value(period, 'period', 'must be > 0');
  }
  double sum(int m, double Function(double angle) wave) {
    var s = 0.0;
    for (var k = 0; k < n; k++) {
      s += samples[k] * wave(2 * math.pi * m * k / n);
    }
    return s;
  }

  double scale(int m) => n.isEven && 2 * m == n ? 1 / n : 2 / n;
  return FourierSeries(
    period ?? n.toDouble(),
    2 / n * sum(0, (_) => 1),
    [for (var m = 1; m <= harmonics; m++) scale(m) * sum(m, math.cos)],
    [for (var m = 1; m <= harmonics; m++) scale(m) * sum(m, math.sin)],
  );
}
