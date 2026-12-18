// Integration techniques and applications for programmers.
//
// Run with: dart run bin/integration_applications_intuition.dart
// Longer write-up: doc/integration-applications.md
//
// THE ONE-LINE VERSION
// Every application of integration is the same loop: chop the thing into
// thin strips, work out what ONE strip contributes (its area, its volume,
// its weight × position, its weight × distance²), and add the strips up.
// The techniques (substitution, by parts, …) are the derivative rules run
// backwards, and every answer can be checked by differentiating it or by
// integrating numerically.
//
// SECTIONS
//   1. Area between two curves: where one pricing plan beats another.
//   2. Mean value: the fair flat level of a CPU curve.
//   3. RMS: square, average, square-root (mains voltage, RMSE).
//   4. Areas of irregular shapes from samples (trapezoid, Simpson, shoelace).
//   5. Volumes: a stack of coins (disc method, a 3D-printed vase).
//   6. Centroids: the weighted average position.
//   7. Second moment of area: why beams are I-shaped; parallel axis.
//   8. Pappus: volume = area × distance travelled by the centroid.
//   9. Techniques: the derivative rules run backwards.
//  10. Reduction formulae: a memoised recursion.
//  11. The t = tan(θ/2) trick.
//  12. Exercise answers.
import 'dart:math' as math;

import 'package:dart_eng_math/dart_eng_math.dart';

void section(String title) => print('\n=== $title ===');

String fixed(num x, [int digits = 4]) => x.toStringAsFixed(digits);

void main() {
  // ---------------------------------------------------------------------
  // 1. AREA BETWEEN TWO CURVES
  //
  // Two cloud plans, as cost RATES in £k per month over a year (t in
  // months):
  //   on-demand  d(t) = 2 + 0.5t   (cheap at first, grows with usage)
  //   reserved   r(t) = 5          (flat commitment)
  // The area between the curves on a stretch is the money one plan saves
  // over the other on that stretch. The signed integral ∫(d − r) mixes the
  // two stretches and can cancel to 0; the AREA splits at the crossing so
  // both savings count.
  // ---------------------------------------------------------------------
  section('1. Area between curves: on-demand vs reserved');
  double onDemand(double t) => 2 + 0.5 * t;
  double reserved(double t) => 5;
  final crossings = curveCrossings(onDemand, reserved, 0, 12);
  final cross = crossings.single;
  print('plans cost the same at month ${fixed(cross)}');
  print(
    'on-demand saves before it: ∫₀^${fixed(cross, 0)} (r − d) dt = '
    '${fixed(gaussLegendre((t) => reserved(t) - onDemand(t), 0, cross))}',
  );
  print(
    'reserved saves after it:   ∫${fixed(cross, 0)}^12 (d − r) dt = '
    '${fixed(gaussLegendre((t) => onDemand(t) - reserved(t), cross, 12))}',
  );
  print(
    'signed ∫₀¹² (d − r) dt = '
    '${fixed(gaussLegendre((t) => onDemand(t) - reserved(t), 0, 12))}'
    '   areaBetween = ${fixed(areaBetween(onDemand, reserved, 0, 12))}',
  );
  print(
    'check with Expr: ∫₀⁶ (5 − (2 + 0.5t)) dt = '
    '${Expr.parse('5 - (2 + 0.5*t)').definiteIntegral('t', 0, 6)}',
  );

  // ---------------------------------------------------------------------
  // 2. MEAN VALUE
  //
  // The mean value of f over [a, b] is the height of the rectangle with
  // the same area:  mean = (1/(b − a))·∫ₐᵇ f dt.
  // CPU load over an hour, cpu(t) = 40 + 30·sin(πt/30) percent, t in
  // minutes. Over the full hour the bump and dip cancel (mean 40); over the
  // busy first half it is 40 + 60/π.
  // ---------------------------------------------------------------------
  section('2. Mean value: the fair flat level');
  double cpu(double t) => 40 + 30 * math.sin(math.pi * t / 30);
  print('mean CPU over minutes 0..60 = ${fixed(meanValue(cpu, 0, 60))} %');
  print(
    'mean CPU over minutes 0..30 = ${fixed(meanValue(cpu, 0, 30))} %'
    '   (exact 40 + 60/π = ${fixed(40 + 60 / math.pi)})',
  );
  final samples = [for (var m = 0; m < 30; m++) cpu(m + 0.5)];
  print(
    'mean of 30 per-minute samples (midpoints) = '
    '${fixed(samples.reduce((a, b) => a + b) / samples.length)} %',
  );

  // ---------------------------------------------------------------------
  // 3. RMS = ROOT-MEAN-SQUARE
  //
  // Read the name right to left: SQUARE each value, take the MEAN, then the
  // square ROOT. Squaring makes negatives count and big values count more,
  // which matches power (P = V²/R) and penalises large errors (RMSE).
  // RMS of A·sin over whole periods is A/√2.
  // ---------------------------------------------------------------------
  section('3. RMS: square, mean, root');
  const peak = 325.0; // UK mains peak voltage
  double mains(double t) => peak * math.sin(2 * math.pi * 50 * t);
  const period = 1 / 50;
  print(
    'mean of mains over one cycle = '
    '${fixed(meanValue(mains, 0, period).abs())} V',
  );
  print(
    'mean of |mains| = ${fixed(meanValue((t) => mains(t).abs(), 0, period))} V'
    '   (2A/π = ${fixed(2 * peak / math.pi)})',
  );
  print(
    'RMS of mains = ${fixed(rmsValue(mains, 0, period))} V'
    '   (A/√2 = ${fixed(peak / math.sqrt2)})',
  );
  print(
    'symbolic: ∫₀^2π sin²t dt = '
    '${fixed(Expr.parse('sin(t)^2').definiteIntegral('t', 0, 2 * math.pi))}'
    ' = π, so mean ½, RMS 1/√2 = ${fixed(1 / math.sqrt2)}',
  );
  final errors = [2.0, -3.0, 1.0, 0.0, -6.0, 2.0];
  final meanError = errors.reduce((a, b) => a + b) / errors.length;
  final meanAbs = errors.map((e) => e.abs()).reduce((a, b) => a + b) / 6;
  final rmse = math.sqrt(errors.map((e) => e * e).reduce((a, b) => a + b) / 6);
  print('prediction errors = $errors');
  print(
    'mean error = ${fixed(meanError)}   mean |error| = ${fixed(meanAbs)}'
    '   RMSE = ${fixed(rmse)}',
  );

  // ---------------------------------------------------------------------
  // 4. IRREGULAR AREAS FROM SAMPLES
  //
  // A lidar scan measures the width of a car park every metre along its
  // 8 m length (9 readings). Area = ∫ width dx, estimated from samples.
  // The readings here come from width = 6·sin(πx/8) so we can grade the
  // methods (exact area 96/π). With the OUTLINE instead (corner points of
  // a geofence), the shoelace formula gives the area exactly.
  // ---------------------------------------------------------------------
  section('4. Irregular areas from samples');
  final widths = [for (var x = 0; x <= 8; x++) 6 * math.sin(math.pi * x / 8)];
  print('widths = ${widths.map((w) => fixed(w, 2)).toList()}');
  double simpsonSamples(List<double> y, double h) {
    var sum = y.first + y.last;
    for (var i = 1; i < y.length - 1; i++) {
      sum += (i.isOdd ? 4 : 2) * y[i];
    }
    return sum * h / 3;
  }

  print('trapezoidalSamples = ${fixed(trapezoidalSamples(widths, 1))} m²');
  print('Simpson on samples = ${fixed(simpsonSamples(widths, 1))} m²');
  print('exact 96/π         = ${fixed(96 / math.pi)} m²');
  final geofence = [(0.0, 0.0), (40.0, 0.0), (40.0, 30.0), (10.0, 50.0)];
  print('geofence $geofence area (shoelace) = ${polygonArea(geofence)} m²');

  // ---------------------------------------------------------------------
  // 5. VOLUMES: A STACK OF COINS
  //
  // Spin y = f(x) around the x-axis. Each thin slice is a coin of radius
  // f(x) and thickness dx, volume π·f(x)²·dx. Add the coins up:
  //   V = π·∫ₐᵇ f(x)² dx      (the disc method)
  // A cone of radius 3 and height 10 is the line y = 0.3x spun round;
  // exact V = πr²h/3 = 30π.
  // ---------------------------------------------------------------------
  section('5. Volume: a stack of coins');
  double cone(double x) => 0.3 * x;
  for (final n in [10, 100, 1000]) {
    final dx = 10 / n;
    var v = 0.0;
    for (var i = 0; i < n; i++) {
      final r = cone((i + 0.5) * dx);
      v += math.pi * r * r * dx;
    }
    print('${'$n coins'.padRight(10)} -> ${fixed(v)}');
  }
  print('volumeOfRevolution -> ${fixed(volumeOfRevolution(cone, 0, 10))}');
  print('exact 30π          -> ${fixed(30 * math.pi)}');
  double vase(double x) => 2 + math.sin(x);
  final vaseVolume = volumeOfRevolution(vase, 0, 2 * math.pi);
  print(
    'vase r(x) = 2 + sin x, 0..2π cm: V = ${fixed(vaseVolume)} cm³'
    '   (exact 9π² = ${fixed(9 * math.pi * math.pi)})'
    '   ≈ ${fixed(vaseVolume * 1.24, 1)} g of PLA',
  );

  // ---------------------------------------------------------------------
  // 6. CENTROIDS: THE WEIGHTED AVERAGE POSITION
  //
  // x̄ = Σ(weight · position) / Σ weight. For a shape, the weights are tiny
  // areas, so the sums become integrals. Start with UI cards, then a
  // polygon (shoelace), then regions under curves.
  // ---------------------------------------------------------------------
  section('6. Centroids: weighted average position');
  final cards = [
    (x: 100.0, area: 4000.0),
    (x: 300.0, area: 1000.0),
    (x: 500.0, area: 1000.0),
  ];
  final balance =
      cards.map((c) => c.x * c.area).reduce((a, b) => a + b) /
      cards.map((c) => c.area).reduce((a, b) => a + b);
  print('UI cards at x = 100, 300, 500 with areas 4000, 1000, 1000');
  print(
    'plain mean x = 300.0   area-weighted balance point x̄ = '
    '${fixed(balance, 1)}',
  );
  final lShape = [
    (0.0, 0.0),
    (4.0, 0.0),
    (4.0, 1.0),
    (1.0, 1.0),
    (1.0, 4.0),
    (0.0, 4.0),
  ];
  final lc = polygonCentroid(lShape);
  print(
    'L-shape: area = ${polygonArea(lShape)}, centroid = '
    '(${fixed(lc.x)}, ${fixed(lc.y)})  <- in the notch, outside the shape',
  );
  const radius = 2.0;
  final semi = centroidOfRegion(
    (x) => math.sqrt(math.max(0, radius * radius - x * x)),
    -radius,
    radius,
    panels: 2000,
  );
  print(
    'half-disc r = 2: centroid = (${fixed(semi.x)}, ${fixed(semi.y)})'
    '   exact ȳ = 4r/(3π) = ${fixed(4 * radius / (3 * math.pi))}',
  );
  final tri = centroidOfRegion((x) => 0.5 * x, 0, 6);
  print(
    'triangle under y = x/2, 0..6: centroid = (${fixed(tri.x)}, '
    '${fixed(tri.y)})   corners mean = (4.0000, 1.0000)',
  );

  // ---------------------------------------------------------------------
  // 7. SECOND MOMENT OF AREA
  //
  // Like the centroid, but each strip is weighted by distance SQUARED from
  // the axis: I = ∫ y² dA. Material far from the middle counts most, which
  // is why beams are I-shaped. For a rectangle, I = b·h³/12. The parallel
  // axis theorem moves the axis: I = I_c + A·d².
  // ---------------------------------------------------------------------
  section('7. Second moment of area: why I-beams');
  final numeric = gaussLegendre((y) => y * y * 20, -100, 100);
  print(
    '20×200 mm plank on edge: ∫ y²·b dy = ${fixed(numeric, 0)}   '
    'b·h³/12 = ${fixed(secondMomentOfRectangle(20, 200), 0)} mm⁴',
  );
  final flat = secondMomentOfRectangle(200, 20);
  final onEdge = secondMomentOfRectangle(20, 200);
  final flange = parallelAxis(secondMomentOfRectangle(100, 12.5), 1250, 81.25);
  final iBeam = secondMomentOfRectangle(10, 150) + 2 * flange;
  print('same 4000 mm² of steel, bending stiffness I:');
  print('  plank lying flat  200×20 : ${fixed(flat, 0).padLeft(10)} mm⁴');
  print('  plank on edge     20×200 : ${fixed(onEdge, 0).padLeft(10)} mm⁴');
  print('  I-beam 175 deep          : ${fixed(iBeam, 0).padLeft(10)} mm⁴');
  const mass = 2.0, length = 1.2;
  final aboutCentre = mass * length * length / 12;
  print(
    'rod 2 kg × 1.2 m: spin about centre mL²/12 = ${fixed(aboutCentre)} '
    'kg·m², about one end = ${fixed(parallelAxis(aboutCentre, mass, 0.6))}',
  );

  // ---------------------------------------------------------------------
  // 8. PAPPUS
  //
  // Spin a flat region round an axis. Volume = area × distance its
  // centroid travels = A · 2πȳ. Check on the cone from section 5, then a
  // ring (torus) of tube radius 1 whose centre circles at radius 5.
  // ---------------------------------------------------------------------
  section('8. Pappus: area × distance travelled by the centroid');
  final coneArea = gaussLegendre(cone, 0, 10);
  final coneCentroid = centroidOfRegion(cone, 0, 10);
  print(
    'cone profile: A = ${fixed(coneArea)}, ȳ = ${fixed(coneCentroid.y)}, '
    'A·2πȳ = ${fixed(coneArea * 2 * math.pi * coneCentroid.y)}   '
    'disc method = ${fixed(volumeOfRevolution(cone, 0, 10))}',
  );
  print(
    'torus R = 5, r = 1: π·1² × 2π·5 = '
    '${fixed(math.pi * 1 * 1 * 2 * math.pi * 5)}',
  );

  // ---------------------------------------------------------------------
  // 9. TECHNIQUES: THE DERIVATIVE RULES RUN BACKWARDS
  //
  //   chain rule    -> substitution
  //   product rule  -> integration by parts  (pick u by LIATE)
  //   algebra       -> partial fractions, trig identities
  // Every result is checked twice: Expr.definiteIntegral (F(b) − F(a)) and
  // a purely numerical gaussLegendre.
  // ---------------------------------------------------------------------
  section('9. Techniques: derivative rules run backwards');
  void check(String integrand, double a, double b, RealFunction f) {
    final e = Expr.parse(integrand);
    print(
      '∫ $integrand dx = ${e.antiderivative('x')}\n'
      '    from ${fixed(a)} to ${fixed(b)}: symbolic '
      '${fixed(e.definiteIntegral('x', a, b), 6)}   numerical '
      '${fixed(gaussLegendre(f, a, b, panels: 20), 6)}',
    );
  }

  print('-- substitution (u = x², du = 2x dx)');
  check(
    '2*x*cos(x^2)',
    0,
    math.sqrt(math.pi / 2),
    (x) => 2 * x * math.cos(x * x),
  );
  print('-- by parts (LIATE: u = x, dv = eˣ dx)');
  check('x*exp(x)', 0, 1, (x) => x * math.exp(x));
  print('-- by parts (LIATE: u = ln x, dv = x dx)');
  check('x*ln(x)', 1, math.e, (x) => x * math.log(x));
  print('-- partial fractions');
  try {
    Expr.parse('1/((x+1)*(x+2))').antiderivative('x');
  } on UnsupportedError {
    print('1/((x+1)*(x+2)) as written: antiderivative not found');
  }
  final split = RationalFunction.fromCoefficients(
    [1],
    [1, 3, 2],
  ).inverseLaplace(variable: 'x');
  print(
    'inverseLaplace of 1/(s²+3s+2) = $split  -> coefficients +1 at −1, '
    '−1 at −2',
  );
  check('1/(x+1) - 1/(x+2)', 0, 1, (x) => 1 / ((x + 1) * (x + 2)));
  print('    exact ln(4/3) = ${fixed(math.log(4 / 3), 6)}');
  print('-- trig identity sin²x = (1 − cos 2x)/2');
  check('sin(x)^2', 0, math.pi, (x) => math.pow(math.sin(x), 2).toDouble());

  // ---------------------------------------------------------------------
  // 10. REDUCTION FORMULAE = RECURSION
  //
  // Iₙ = ∫₀^{π/2} sinⁿx dx satisfies Iₙ = ((n − 1)/n)·Iₙ₋₂ (by parts once,
  // then sin² = 1 − cos²). Base cases I₀ = π/2, I₁ = 1. Memoise like
  // Fibonacci. sinPowerIntegral does exactly this.
  // ---------------------------------------------------------------------
  section('10. Reduction formula as a memoised recursion');
  for (final n in [0, 1, 2, 3, 4, 5, 8]) {
    final numericIn = gaussLegendre(
      (x) => math.pow(math.sin(x), n).toDouble(),
      0,
      math.pi / 2,
      panels: 20,
    );
    print(
      'I$n = ${fixed(sinPowerIntegral(n), 6)}   numerical '
      '${fixed(numericIn, 6)}',
    );
  }

  // ---------------------------------------------------------------------
  // 11. THE t = tan(θ/2) TRICK
  //
  // With t = tan(θ/2): cos θ = (1 − t²)/(1 + t²) and dθ = 2 dt/(1 + t²).
  // Any rational function of sin and cos becomes a rational function of t.
  // ∫ dθ/(1 + cos θ) collapses to ∫ dt = tan(θ/2).
  // ---------------------------------------------------------------------
  section('11. The t = tan(θ/2) trick');
  try {
    Expr.parse('1/(1+cos(x))').antiderivative('x');
  } on UnsupportedError {
    print('1/(1+cos(x)): the library has no rule for it');
  }
  print(
    'tan(θ/2) trick: ∫₀^{π/2} dθ/(1 + cos θ) = tan(π/4) = '
    '${fixed(math.tan(math.pi / 4), 6)}   numerical '
    '${fixed(gaussLegendre((x) => 1 / (1 + math.cos(x)), 0, math.pi / 2), 6)}',
  );

  // ---------------------------------------------------------------------
  // 12. EXERCISE ANSWERS
  // ---------------------------------------------------------------------
  section('12. Exercise answers');
  print(
    'E1 mean of 3t² + 2 on [0, 2] = ${fixed(meanValue((t) => 3 * t * t + 2, 0, 2))}',
  );
  print(
    'E2 RMS of a 0→10 sawtooth = ${fixed(rmsValue((t) => 10 * t, 0, 1))}'
    '   (10/√3 = ${fixed(10 / math.sqrt(3))}; a sine of peak 10: '
    '${fixed(rmsValue((t) => 10 * math.sin(t), 0, 2 * math.pi))})',
  );
  final e3 = [1.0, -2.0, 2.0, -4.0];
  print(
    'E3 errors $e3: mean error = '
    '${fixed(e3.reduce((a, b) => a + b) / 4)}   RMSE = '
    '${fixed(math.sqrt(e3.map((e) => e * e).reduce((a, b) => a + b) / 4))}',
  );
  print(
    'E4 area between 4 and t on [0, 8] = '
    '${fixed(areaBetween((t) => 4, (t) => t, 0, 8))}'
    '   crossing at ${fixed(curveCrossings((t) => 4, (t) => t, 0, 8).single)}',
  );
  print(
    'E5 nose cone y = √x, 0..4: V = '
    '${fixed(volumeOfRevolution(math.sqrt, 0, 4))}   (8π)',
  );
  final tShape = [
    (2.0, 0.0),
    (4.0, 0.0),
    (4.0, 4.0),
    (6.0, 4.0),
    (6.0, 6.0),
    (0.0, 6.0),
    (0.0, 4.0),
    (2.0, 4.0),
  ];
  final tc = polygonCentroid(tShape);
  print(
    'E6 T-shape: area = ${polygonArea(tShape)}, centroid = '
    '(${fixed(tc.x)}, ${fixed(tc.y)})',
  );
  print(
    'E7 ∫₀^π x·sin x dx = '
    '${fixed(Expr.parse('x*sin(x)').definiteIntegral('x', 0, math.pi))}'
    '   (π = ${fixed(math.pi)})',
  );
  print(
    'E8 I6 = ${fixed(sinPowerIntegral(6), 6)}   '
    '(15π/96 = ${fixed(15 * math.pi / 96, 6)})',
  );
}
