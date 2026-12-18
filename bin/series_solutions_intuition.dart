// Power-series solutions of differential equations, for programmers.
//
// Run with: dart run bin/series_solutions_intuition.dart
// Longer write-up: doc/series-solutions.md
//
// THE ONE-LINE VERSION
// When a differential equation has no formula for its answer, guess that the
// answer is a power series y = a₀ + a₁x + a₂x² + …, plug the guess in, and
// make the coefficients of every power of x agree. That gives a RECURRENCE:
// each aₙ from earlier a's. A recurrence is a loop, so the computer can
// produce as many terms as you like.
//
// SECTIONS
//   1. Trust the method: y' = y gives back eˣ.
//   2. y'' = −y gives back cos and sin.
//   3. Leibniz's rule: the n-th derivative of a product is binomial.
//   4. Leibniz–Maclaurin: differentiate the equation itself n times.
//   5. Airy's equation y'' = xy: no formula, so series vs RK4.
//   6. Radius of convergence: how far from 0 the series is any good.
//   7. Frobenius: singular point at 0, so try y = xʳ·Σ aₙxⁿ.
//   8. Bessel's equation: the series for J₀ and J₁.
//   9. Zeros of J₀: the notes of a round drum.
//  10. FM radio sidebands and the blur of a round lens.
//  11. Legendre's equation: the series stops, giving polynomials Pₙ.
//  12. Rodrigues' formula and the gravity expansion.
//  13. Roots of P₅ are the Gauss–Legendre nodes.
//  14. Exercise answers.
import 'dart:math' as math;

import 'package:dart_eng_math/dart_eng_math.dart';

void section(String title) => print('\n=== $title ===');

String fixed(num x, [int digits = 6]) {
  var s = x.toStringAsFixed(digits);
  if (double.parse(s) == 0) s = (0.0).toStringAsFixed(digits); // no "-0.00"
  return s.startsWith('-') ? s : ' $s'; // keep columns aligned with minus signs
}

String list(List<double> xs, [int digits = 6]) =>
    '[${xs.map((x) => fixed(x, digits).trim()).join(', ')}]';

/// Sums the first [terms] coefficients of Σ aₙxⁿ.
double partialSum(List<double> a, double x, int terms) {
  var sum = 0.0, power = 1.0;
  for (var n = 0; n < terms; n++) {
    sum += a[n] * power;
    power *= x;
  }
  return sum;
}

double factorial(int n) {
  var f = 1.0;
  for (var k = 2; k <= n; k++) {
    f *= k;
  }
  return f;
}

/// One RK4 step for a second-order equation y'' = acc(x, y), carried as the
/// pair (y, v = y'). Same recipe as rk4Step in lib/numerical_calculus.dart.
(double, double) rk4PairStep(
  double Function(double x, double y) acc,
  double x,
  double y,
  double v,
  double h,
) {
  final k1y = v, k1v = acc(x, y);
  final k2y = v + h / 2 * k1v, k2v = acc(x + h / 2, y + h / 2 * k1y);
  final k3y = v + h / 2 * k2v, k3v = acc(x + h / 2, y + h / 2 * k2y);
  final k4y = v + h * k3v, k4v = acc(x + h, y + h * k3y);
  return (
    y + h / 6 * (k1y + 2 * k2y + 2 * k3y + k4y),
    v + h / 6 * (k1v + 2 * k2v + 2 * k3v + k4v),
  );
}

// Airy's Ai(0) and Ai'(0) (standard published constants).
const ai0 = 0.355028053887817239;
const aiPrime0 = -0.258819403792806798;

List<double> airyCoefficients(int count) => seriesSolutionCoefficients(
  (n, a) => n == 2 ? 0 : a[n - 3] / (n * (n - 1)),
  ai0,
  aiPrime0,
  count,
);

void main() {
  // ---------------------------------------------------------------------
  // 1. y' = y
  //
  // Guess y = Σ aₙxⁿ. Then y' = Σ n·aₙxⁿ⁻¹. Matching the coefficient of xⁿ⁻¹
  // on both sides: n·aₙ = aₙ₋₁, so aₙ = aₙ₋₁ / n. With a₀ = 1 that is
  // 1, 1, 1/2, 1/6, … = 1/n!, the series of eˣ.
  // ---------------------------------------------------------------------
  section('1. y\' = y: guess, plug in, match → aₙ = aₙ₋₁ / n');
  final expCoefficients = seriesSolutionCoefficients(
    (n, a) => a[n - 1] / n,
    1,
    1, // a₁ = a₀ / 1, straight from the equation
    20,
  );
  print('a₀..a₆ = ${list(expCoefficients.sublist(0, 7))}');
  print('1/n!   = ${list([for (var n = 0; n < 7; n++) 1 / factorial(n)])}');
  print(
    'sum of 20 terms at x = 1: ${fixed(partialSum(expCoefficients, 1, 20), 12)}'
    '   math.e = ${fixed(math.e, 12)}',
  );

  // ---------------------------------------------------------------------
  // 2. y'' = −y
  //
  // y'' = Σ n(n−1)aₙxⁿ⁻². Match xⁿ⁻²: n(n−1)aₙ = −aₙ₋₂. Two starting
  // numbers (a₀ = position, a₁ = velocity) because the equation is second
  // order. a₀ = 1, a₁ = 0 → cos x; a₀ = 0, a₁ = 1 → sin x.
  // ---------------------------------------------------------------------
  section('2. y\'\' = −y: aₙ = −aₙ₋₂ / (n(n − 1))');
  double springRule(int n, List<double> a) => -a[n - 2] / (n * (n - 1));
  final cosLike = seriesSolutionCoefficients(springRule, 1, 0, 30);
  final sinLike = seriesSolutionCoefficients(springRule, 0, 1, 30);
  print('a₀ = 1, a₁ = 0: ${list(cosLike.sublist(0, 7))}');
  print('a₀ = 0, a₁ = 1: ${list(sinLike.sublist(0, 7))}');
  for (final x in [1.0, 2.0, 3.0]) {
    print(
      'x = $x  series ${fixed(partialSum(cosLike, x, 30))}  cos x '
      '${fixed(math.cos(x))}   series ${fixed(partialSum(sinLike, x, 30))}'
      '  sin x ${fixed(math.sin(x))}',
    );
  }

  // ---------------------------------------------------------------------
  // 3. LEIBNIZ'S RULE
  //
  //   (u·v)⁽ⁿ⁾ = Σₖ C(n, k) · u⁽ᵏ⁾ · v⁽ⁿ⁻ᵏ⁾
  // the binomial theorem with "power" replaced by "derivative".
  // Example: u = x², v = eˣ at x = 0. u(0) = u'(0) = 0, u''(0) = 2, and all
  // derivatives of eˣ are 1 at 0, so only k = 2 survives: C(n,2)·2 = n(n−1).
  // ---------------------------------------------------------------------
  section('3. Leibniz: (x²·eˣ)⁽ⁿ⁾ at x = 0');
  const uDerivativesAt0 = [0.0, 0.0, 2.0]; // x², 2x, 2 at x = 0; then 0
  // x²eˣ = Σ xⁿ/(n−2)!, so its n-th derivative at 0 is n!/(n−2)!.
  final x2expCoefficients = [
    0.0,
    0.0,
    for (var n = 2; n < 10; n++) 1 / factorial(n - 2),
  ];
  for (var n = 0; n <= 6; n++) {
    var leibniz = 0.0;
    for (var k = 0; k <= n && k < uDerivativesAt0.length; k++) {
      leibniz += nCr(n, k) * uDerivativesAt0[k] * 1.0; // v⁽ⁿ⁻ᵏ⁾(0) = 1
    }
    final fromSeries = x2expCoefficients[n] * factorial(n);
    print(
      'n = $n  Pascal row ${pascalRow(n).toString().padRight(26)} '
      'Leibniz sum = ${leibniz.toStringAsFixed(0).padLeft(2)}   '
      'n!·aₙ = ${fromSeries.toStringAsFixed(0).padLeft(2)}',
    );
  }

  // ---------------------------------------------------------------------
  // 4. LEIBNIZ–MACLAURIN
  //
  // Differentiate y'' = x·y n times. By Leibniz, (x·y)⁽ⁿ⁾ = x·y⁽ⁿ⁾ + n·y⁽ⁿ⁻¹⁾
  // (x has only one non-zero derivative). At x = 0:
  //   y⁽ⁿ⁺²⁾(0) = n · y⁽ⁿ⁻¹⁾(0)
  // a loop for all derivatives at 0. Divide by n! to get series coefficients
  // (Maclaurin: aₙ = y⁽ⁿ⁾(0) / n!), the same as the recurrence in section 5.
  // ---------------------------------------------------------------------
  section('4. Leibniz–Maclaurin for y\'\' = xy: y⁽ⁿ⁺²⁾(0) = n·y⁽ⁿ⁻¹⁾(0)');
  final d = [ai0, aiPrime0, 0.0];
  for (var n = 1; n + 2 < 10; n++) {
    d.add(n * d[n - 1]);
  }
  final airyFromRecurrence = airyCoefficients(10);
  for (var n = 0; n < 10; n++) {
    print(
      'n = $n  y⁽ⁿ⁾(0) = ${fixed(d[n])}   y⁽ⁿ⁾(0)/n! = '
      '${fixed(d[n] / factorial(n), 8)}   recurrence aₙ = '
      '${fixed(airyFromRecurrence[n], 8)}',
    );
  }

  // ---------------------------------------------------------------------
  // 5. AIRY'S EQUATION y'' = x·y
  //
  // Plug in: Σ n(n−1)aₙxⁿ⁻² = Σ aₙxⁿ⁺¹. Match xⁿ⁻²:
  //   n(n−1)aₙ = aₙ₋₃   (and a₂ = 0 because the right side has no x⁰ term)
  // No elementary formula exists for the answer, so check the series
  // against a step-by-step RK4 solver started from the same y(0), y'(0).
  // ---------------------------------------------------------------------
  section('5. Airy y\'\' = xy: series vs RK4');
  final airy = airyCoefficients(120);
  double airyRk4(double target) {
    const steps = 20000;
    final h = target / steps;
    var y = ai0, v = aiPrime0;
    for (var i = 0; i < steps; i++) {
      (y, v) = rk4PairStep((x, y) => x * y, i * h, y, v, h);
    }
    return y;
  }

  for (final x in [-8.0, -6.0, -4.0, -2.0, -1.0, 0.0, 1.0, 2.0, 4.0]) {
    final series = partialSum(airy, x, 120);
    final rk4 = airyRk4(x);
    print(
      'x = ${x.toStringAsFixed(1).padLeft(4)}  series ${fixed(series, 10)}'
      '  RK4 ${fixed(rk4, 10)}  difference ${(series - rk4).abs().toStringAsExponential(1)}',
    );
  }

  // ---------------------------------------------------------------------
  // 6. RADIUS OF CONVERGENCE
  //
  // (1 − x)·y' = y with y(0) = 1. Matching gives aₙ₊₁ = aₙ: every
  // coefficient is 1, the series of 1/(1 − x). The equation breaks at x = 1
  // (the factor in front of y' is zero), and the series only converges for
  // |x| < 1: the distance from 0 to the nearest bad point.
  // Airy's equation has no bad point, so its series converges everywhere.
  // ---------------------------------------------------------------------
  section('6. Radius of convergence');
  final geometric = seriesSolutionCoefficients((n, a) => a[n - 1], 1, 1, 80);
  for (final terms in [5, 10, 20, 40, 80]) {
    print(
      '${terms.toString().padLeft(2)} terms: x = 0.5 → '
      '${fixed(partialSum(geometric, 0.5, terms), 8)}   x = 1.5 → '
      '${partialSum(geometric, 1.5, terms).toStringAsExponential(3)}   '
      'Airy x = −8 → ${fixed(partialSum(airy, -8, terms), 8)}',
    );
  }
  print(
    'true values:  1/(1 − 0.5) = ${fixed(1 / (1 - 0.5), 8)}   '
    '1/(1 − 1.5) = ${fixed(1 / (1 - 1.5), 1)}   Ai(−8) = '
    '${fixed(airyRk4(-8), 8)}',
  );

  // ---------------------------------------------------------------------
  // 7. FROBENIUS
  //
  // Bessel's equation x²y'' + xy' + (x² − ν²)y = 0 has x² in front of y''.
  // At x = 0 that factor vanishes: a SINGULAR point. Near 0 the x²y term is
  // tiny, leaving x²y'' + xy' − ν²y ≈ 0, solved by y = xʳ with
  //   r(r − 1) + r − ν² = 0  →  r² = ν²  →  r = ±ν   (indicial equation)
  // So the answer behaves like x^ν near 0, which a plain power series cannot
  // do when ν is not a whole number (e.g. √x). Frobenius: y = xʳ·Σ aₙxⁿ.
  // Γ (gamma) is the factorial for non-whole numbers: Γ(n + 1) = n!.
  // ---------------------------------------------------------------------
  section('7. Frobenius: leading behaviour near the singular point');
  for (final x in [1.0, 2.0, 3.0, 4.0, 5.0, 0.5, 1.5, 2.5]) {
    print(
      'Γ(${x.toString().padRight(3)}) = '
      '${fixed(gammaFunction(x), 10)}',
    );
  }
  print('√π      = ${fixed(math.sqrt(math.pi), 10)}');
  for (final nu in [0.0, 0.5, 1.0, 2.5]) {
    final ratios = [
      for (final x in [0.1, 0.01, 0.001])
        fixed(besselJReal(nu, x) / math.pow(x, nu), 8),
    ];
    final limit = 1 / (math.pow(2, nu) * gammaFunction(nu + 1));
    print(
      'ν = $nu  r = ±$nu  Jᵥ(x)/x^ν at x = 0.1, 0.01, 0.001: '
      '${ratios.join(' ')}   → 1/(2^ν·Γ(ν+1)) = ${fixed(limit, 8)}',
    );
  }

  // ---------------------------------------------------------------------
  // 8. BESSEL J₀ AND J₁
  //
  // Plug y = Σ aₙxⁿ⁺ʳ into Bessel's equation and match xⁿ⁺ʳ:
  //   ((n + r)² − ν²)·aₙ = −aₙ₋₂,  with r = ν:  aₙ = −aₙ₋₂ / (n(n + 2ν))
  // ν = 0: a₀ = 1 → J₀.  ν = 1: J₁ = x·Σ aₙxⁿ with a₀ = 1/2.
  // ---------------------------------------------------------------------
  section('8. Bessel J₀ and J₁ from the Frobenius recurrence');
  final j0 = seriesSolutionCoefficients(
    (n, a) => -a[n - 2] / (n * n),
    1,
    0,
    80,
  );
  final j1 = seriesSolutionCoefficients(
    (n, a) => -a[n - 2] / (n * (n + 2)),
    0.5,
    0,
    80,
  );
  print('J₀ coefficients a₀..a₆: ${list(j0.sublist(0, 7), 8)}');
  print('J₁/x coefficients a₀..a₆: ${list(j1.sublist(0, 7), 8)}');
  for (var x = 0.0; x <= 12; x += 1) {
    final s0 = partialSum(j0, x, 80);
    final s1 = x * partialSum(j1, x, 80);
    final column = 20 + (s0 * 16).round();
    print(
      'x = ${x.toStringAsFixed(0).padLeft(2)}  J₀ ${fixed(s0, 8)} '
      '(besselJ ${fixed(besselJ(0, x), 8)})  J₁ ${fixed(s1, 8)}  '
      '|${' ' * column}*',
    );
  }
  double bessel0(double x) => besselJ(0, x);
  for (final x in [1.0, 3.0, 7.0]) {
    final residual =
        x * x * secondDerivative(bessel0, x) +
        x * centralDifference(bessel0, x) +
        x * x * bessel0(x);
    print(
      'check x²y\'\' + xy\' + x²y at x = $x: '
      '${residual.toStringAsExponential(1)} (≈ 0)',
    );
  }

  // ---------------------------------------------------------------------
  // 9. ZEROS OF J₀: DRUM FREQUENCIES
  //
  // A round drum skin is clamped at its rim (radius R), so the shape
  // J₀(k·r) must be 0 at r = R: k·R is a zero of J₀. Frequency is
  // proportional to k, so the notes are in the ratio of the zeros.
  // ---------------------------------------------------------------------
  section('9. Zeros of J₀ and the notes of a drum');
  final zeros0 = besselJZeros(0, 5);
  for (var i = 0; i < zeros0.length; i++) {
    final gap = i == 0 ? '' : '  gap ${fixed(zeros0[i] - zeros0[i - 1], 6)}';
    print(
      'zero ${i + 1}: ${fixed(zeros0[i], 12)}  ratio to first '
      '${fixed(zeros0[i] / zeros0[0], 4)}  200 Hz drum → '
      '${fixed(200 * zeros0[i] / zeros0[0], 1)} Hz$gap',
    );
  }
  print('π = ${fixed(math.pi, 6)} (the gaps approach π)');
  print('string harmonics for comparison: 200, 400, 600, 800, 1000 Hz');

  // ---------------------------------------------------------------------
  // 10. FM SIDEBANDS AND LENS BLUR
  //
  // FM radio: a carrier wobbled in frequency by a tone puts energy at the
  // carrier ± n·(tone frequency). The amplitude of the n-th pair is Jₙ(β),
  // where β is the modulation index. Power is conserved:
  //   J₀² + 2(J₁² + J₂² + …) = 1.
  // Lens blur: a round aperture blurs a point of light into the "Airy disk"
  // (2·J₁(x)/x)². The first dark ring is at the first zero of J₁, giving
  // the resolution limit θ ≈ 1.22·λ/D.
  // ---------------------------------------------------------------------
  section('10. FM radio sidebands and the blur of a round lens');
  for (final beta in [0.5, 1.0, 2.404825557695773, 5.0]) {
    final amps = [for (var n = 0; n <= 5; n++) besselJ(n, beta)];
    var power = amps[0] * amps[0];
    for (var n = 1; n <= 30; n++) {
      power += 2 * math.pow(besselJ(n, beta), 2);
    }
    print(
      'β = ${beta.toStringAsFixed(3)}  J₀..J₅ = '
      '${amps.map((a) => fixed(a, 4)).join(' ')}   total power '
      '${fixed(power, 10)}',
    );
  }
  final firstZeroJ1 = besselJZeros(1, 1).first;
  print(
    'first zero of J₁ = ${fixed(firstZeroJ1, 6)}   divided by π = '
    '${fixed(firstZeroJ1 / math.pi, 4)}   (the 1.22 in 1.22·λ/D)',
  );
  for (final x in [0.0, 1.0, 2.0, 3.0, firstZeroJ1, 5.0]) {
    final intensity = x == 0 ? 1.0 : math.pow(2 * besselJ(1, x) / x, 2);
    print(
      'x = ${x.toStringAsFixed(4)}  brightness (2J₁(x)/x)² = '
      '${fixed(intensity, 6)}',
    );
  }

  // ---------------------------------------------------------------------
  // 11. LEGENDRE'S EQUATION
  //
  // (1 − x²)y'' − 2xy' + ℓ(ℓ + 1)y = 0. Match xᵏ:
  //   aₖ₊₂ = (k(k + 1) − ℓ(ℓ + 1)) / ((k + 2)(k + 1)) · aₖ
  // When k reaches ℓ the top is 0, so every later coefficient (two steps
  // apart) is 0 too: the infinite series stops and becomes a polynomial.
  // Scaled so that P(1) = 1, these are the Legendre polynomials Pₗ.
  // ---------------------------------------------------------------------
  section('11. Legendre: the series stops, leaving a polynomial');
  for (var l = 0; l <= 5; l++) {
    final raw = seriesSolutionCoefficients(
      (k, a) => (k - 2) * (k - 1) == l * (l + 1)
          ? 0
          : ((k - 2) * (k - 1) - l * (l + 1)) / (k * (k - 1)) * a[k - 2],
      l.isEven ? 1 : 0,
      l.isEven ? 0 : 1,
      l + 3,
    );
    final scale = 1 / raw.reduce((s, c) => s + c); // makes P(1) = 1
    final scaled = [for (final c in raw.sublist(0, l + 1)) c * scale];
    print(
      'ℓ = $l  raw series ${list(raw, 4)}   scaled ${list(scaled, 4)}'
      '   legendreCoefficients ${list(legendreCoefficients(l), 4)}',
    );
  }
  print(
    'three-term recurrence (k + 1)Pₖ₊₁ = (2k + 1)x·Pₖ − k·Pₖ₋₁ at x = 0.5:',
  );
  print(
    [for (var n = 0; n <= 5; n++) 'P$n = ${fixed(legendreP(n, 0.5), 6).trim()}']
        .join('  '),
  );

  // ---------------------------------------------------------------------
  // 12. RODRIGUES' FORMULA AND GRAVITY
  //
  // Pₙ(x) = 1/(2ⁿ·n!) · dⁿ/dxⁿ (x² − 1)ⁿ. Expand (x² − 1)ⁿ with the
  // binomial theorem, differentiate the coefficient list n times, divide.
  // Gravity / electrostatics: 1/distance = Σ tⁿ·Pₙ(x) with t = r'/r and
  // x = cos(angle), the "multipole" expansion used in planet gravity models.
  // ---------------------------------------------------------------------
  section('12. Rodrigues\' formula and the 1/distance expansion');
  for (var n = 0; n <= 5; n++) {
    // (x² − 1)ⁿ = Σ C(n, j)·x²ʲ·(−1)ⁿ⁻ʲ, as a coefficient list.
    var poly = List<double>.filled(2 * n + 1, 0);
    for (var j = 0; j <= n; j++) {
      poly[2 * j] = nCr(n, j) * ((n - j).isEven ? 1.0 : -1.0);
    }
    for (var times = 0; times < n; times++) {
      poly = [for (var i = 1; i < poly.length; i++) i * poly[i]];
    }
    final rodrigues = [
      for (final c in poly) c / (math.pow(2, n) * factorial(n)),
    ];
    print('n = $n  Rodrigues ${list(rodrigues, 4)}');
  }
  const t = 0.5, cosAngle = 0.3;
  final exact = 1 / math.sqrt(1 - 2 * cosAngle * t + t * t);
  for (final terms in [1, 2, 4, 8, 16]) {
    var sum = 0.0;
    for (var n = 0; n < terms; n++) {
      sum += math.pow(t, n) * legendreP(n, cosAngle);
    }
    print(
      '${terms.toString().padLeft(2)} terms of Σ tⁿPₙ(0.3), t = 0.5: '
      '${fixed(sum, 8)}   exact 1/√(1 − 2xt + t²) = ${fixed(exact, 8)}',
    );
  }

  // ---------------------------------------------------------------------
  // 13. GAUSS–LEGENDRE NODES
  //
  // gaussLegendre in lib/calculus.dart samples f at five fixed points in
  // [−1, 1]. They are exactly the roots of P₅. The weights follow from
  // P₅' at each root: w = 2 / ((1 − x²)·P₅'(x)²).
  // ---------------------------------------------------------------------
  section('13. Roots of P₅ = Gauss–Legendre nodes');
  // Copied from the private table in lib/calculus.dart.
  const gaussNodes = [
    -0.9061798459386640,
    -0.5384693101056831,
    0.0,
    0.5384693101056831,
    0.9061798459386640,
  ];
  final roots5 = legendreRoots(5);
  for (var i = 0; i < 5; i++) {
    final x = roots5[i];
    final dp = 5 * (x * legendreP(5, x) - legendreP(4, x)) / (x * x - 1);
    final weight = 2 / ((1 - x * x) * dp * dp);
    print(
      'root ${fixed(x, 16)}  calculus.dart node ${fixed(gaussNodes[i], 16)}'
      '  weight ${fixed(weight, 16)}',
    );
  }
  for (final power in [8, 9, 10]) {
    final gauss = gaussLegendre((x) => math.pow(x, power).toDouble(), -1, 1);
    final exactIntegral = power.isOdd ? 0.0 : 2 / (power + 1);
    print(
      '∫₋₁¹ x^$power dx: gaussLegendre ${fixed(gauss, 12)}   exact '
      '${fixed(exactIntegral, 12)}',
    );
  }

  // ---------------------------------------------------------------------
  // 14. EXERCISE ANSWERS
  // ---------------------------------------------------------------------
  section('14. Exercise answers');
  // E1: y' = 2y → n·aₙ = 2aₙ₋₁.
  final e1 = seriesSolutionCoefficients((n, a) => 2 * a[n - 1] / n, 1, 2, 25);
  print('E1: a₀..a₄ = ${list(e1.sublist(0, 5))}');
  print(
    '    sum at x = 0.5: ${fixed(partialSum(e1, 0.5, 25), 6)}   e¹ = '
    '${fixed(math.e, 6)}',
  );
  // E2: y'' = y → n(n−1)aₙ = aₙ₋₂, with a₀ = 1, a₁ = 0.
  final e2 = seriesSolutionCoefficients(
    (n, a) => a[n - 2] / (n * (n - 1)),
    1,
    0,
    30,
  );
  final cosh1 = (math.exp(1) + math.exp(-1)) / 2;
  print('E2: a₀..a₆ = ${list(e2.sublist(0, 7))}');
  print(
    '    sum at x = 1: ${fixed(partialSum(e2, 1, 30))}   cosh 1 = '
    '${fixed(cosh1)}',
  );
  // E3: which Airy coefficients are zero?
  final e3 = airyCoefficients(15);
  print(
    'E3: zero coefficients among a₀..a₁₄: '
    '${[for (var n = 0; n < 15; n++)
      if (e3[n] == 0) 'a$n'].join(', ')}',
  );
  // E4: 4th derivative of x²·cos x at 0, by Leibniz. Only k = 2 survives:
  // C(4,2)·2·cos''(0) = 6·2·(−1).
  final e4 = nCr(4, 2) * 2 * -math.cos(0);
  final cosCoefficients = PowerSeries.cos(10).coefficients;
  print(
    'E4: Leibniz C(4,2)·2·cos\'\'(0) = ${e4.toStringAsFixed(0)}   '
    'series check: 4!·(coefficient of x⁴ in x²·cos x) = '
    '${(factorial(4) * cosCoefficients[2]).toStringAsFixed(0)}',
  );
  // E5: drum with a 200 Hz fundamental.
  final zeroJ0 = besselJZeros(0, 2);
  print(
    'E5: second circular mode ${fixed(200 * zeroJ0[1] / zeroJ0[0], 1)} Hz'
    '   one-diameter mode ${fixed(200 * firstZeroJ1 / zeroJ0[0], 1)} Hz',
  );
  // E6: blur limit of a 2 mm aperture at 550 nm.
  final theta = firstZeroJ1 / math.pi * 550e-9 / 0.002;
  print(
    'E6: θ = ${fixed(firstZeroJ1 / math.pi, 4)} × 550e-9 / 0.002 = '
    '${fixed(theta * 1e6, 1)} microradians'
    ' = ${fixed(theta * 180 / math.pi * 3600, 1)} arcseconds',
  );
  // E7: P₃(0.5) and the indicial roots for ν = 3.
  print(
    'E7: P₃(0.5) = ${fixed(legendreP(3, 0.5), 4)}   '
    '(5·0.5³ − 3·0.5)/2 = ${fixed((5 * 0.125 - 1.5) / 2, 4)}   '
    'ν = 3 → r = ±3',
  );
  // E8: J_{1/2}(x) = √(2/(πx))·sin x.
  print(
    'E8: besselJReal(0.5, 1) = ${fixed(besselJReal(0.5, 1), 8)}   '
    '√(2/π)·sin 1 = ${fixed(math.sqrt(2 / math.pi) * math.sin(1), 8)}',
  );
}
