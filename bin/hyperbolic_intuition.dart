// Hyperbolic functions (sinh, cosh, tanh) for programmers.
//
// Run with: dart run bin/hyperbolic_intuition.dart
// Longer write-up: doc/hyperbolic-functions.md
//
// THE ONE-LINE VERSION
// eˣ is lopsided: huge on the right, tiny on the left. Split it into a
// mirror-symmetric half and a flip-symmetric half and you get
//   cosh x = (eˣ + e⁻ˣ)/2   (even: same value at x and −x)
//   sinh x = (eˣ − e⁻ˣ)/2   (odd: value flips sign at −x)
// with cosh + sinh = eˣ. They are cos and sin with the minus signs removed:
// (cosh t, sinh t) runs along the hyperbola x² − y² = 1 instead of the
// circle x² + y² = 1.
//
// SECTIONS
//   1. The even and odd halves of eˣ (and of any function).
//   2. Why "hyperbolic": points on x² − y² = 1.
//   3. Shapes: cosh is a U, sinh an S through 0, tanh a squashed S.
//   4. The catenary: sag and length of a hanging cable.
//   5. Identities, and Osborne's rule from cos(ix) = cosh x.
//   6. Derivatives: no minus sign.
//   7. Integrals, with the library.
//   8. Inverse functions from a quadratic in eˣ.
//   9. Series: the sin/cos series without alternating signs.
//  10. Solving a·cosh x + b·sinh x = c.
//  11. tanh in machine learning: activation, gradient, sigmoid.
//  12. Soft clipping in audio.
//  13. Relativity: speeds don't add, rapidities do.
//  14. Exercise answers.
import 'dart:math' as math;

import 'package:dart_eng_math/dart_eng_math.dart';

void section(String title) => print('\n=== $title ===');

String fixed(num x, [int digits = 4]) => x.toStringAsFixed(digits);

/// Right-aligned fixed-point number, so columns line up.
String col(num x, [int digits = 4, int width = 9]) =>
    fixed(x, digits).padLeft(width);

double sinh(double x) => (math.exp(x) - math.exp(-x)) / 2;
double cosh(double x) => (math.exp(x) + math.exp(-x)) / 2;
double tanh(double x) => sinh(x) / cosh(x);
double arsinh(double y) => math.log(y + math.sqrt(y * y + 1));
double arcosh(double y) => math.log(y + math.sqrt(y * y - 1));
double artanh(double y) => 0.5 * math.log((1 + y) / (1 - y));

/// e^z for a complex z = a + bi: length eᵃ, angle b (Euler's formula).
Complex cexp(Complex z) => Complex.polar(math.exp(z.real), z.imaginary);

String complex(Complex z) {
  final sign = z.imaginary < -5e-7 ? '-' : '+';
  return '${fixed(z.real, 6)} $sign ${fixed(z.imaginary.abs(), 6)}i';
}

/// Real solutions of a·cosh x + b·sinh x = c.
/// Multiply by 2eˣ: (a + b)u² − 2c·u + (a − b) = 0 with u = eˣ > 0.
List<double> solveCoshSinh(double a, double b, double c) {
  final (u1, u2) = quadratic(0, a + b, -2 * c, a - b);
  return [
    for (final u in [u1, u2])
      if (u.isReal && u.real > 0) math.log(u.real),
  ];
}

void main() {
  // ---------------------------------------------------------------------
  // 1. THE EVEN AND ODD HALVES OF eˣ
  //
  // Any function f splits into
  //   even part  (f(x) + f(−x))/2   — a mirror image either side of 0
  //   odd part   (f(x) − f(−x))/2   — flips sign when x flips sign
  // and the two parts add back to f. For f = eˣ the parts have names:
  // cosh (even) and sinh (odd). tanh = sinh/cosh.
  // ---------------------------------------------------------------------
  section('1. The even and odd halves of eˣ');
  print('    x        eˣ    cosh x    sinh x   cosh+sinh');
  for (final x in [-2.0, -1.0, 0.0, 1.0, 2.0]) {
    print(
      '${col(x, 1, 5)} ${col(math.exp(x))} ${col(cosh(x))} ${col(sinh(x))}'
      ' ${col(cosh(x) + sinh(x), 4, 11)}',
    );
  }
  print('cosh(−1.5) = ${fixed(cosh(-1.5))}   cosh(1.5) = ${fixed(cosh(1.5))}');
  print('sinh(−1.5) = ${fixed(sinh(-1.5))}  sinh(1.5) = ${fixed(sinh(1.5))}');
  double poly(double x) => 3 + 2 * x + x * x + 4 * x * x * x;
  const x2 = 2.0;
  final even = (poly(x2) + poly(-x2)) / 2, odd = (poly(x2) - poly(-x2)) / 2;
  print(
    'f(x) = 3 + 2x + x² + 4x³ at x = 2: f = ${poly(x2)}, even part = $even '
    '(3 + x²), odd part = $odd (2x + 4x³)',
  );

  // ---------------------------------------------------------------------
  // 2. WHY "HYPERBOLIC"
  //
  // (cos t, sin t) always lands on the circle x² + y² = 1.
  // (cosh t, sinh t) always lands on the hyperbola x² − y² = 1.
  // In both cases t is twice the area of the "slice" swept from the
  // origin, which is why t plays the role of an angle.
  // ---------------------------------------------------------------------
  section('2. Why "hyperbolic": (cosh t, sinh t) is on x² − y² = 1');
  for (final t in [0.0, 0.5, 1.0, 2.0]) {
    final x = cosh(t), y = sinh(t);
    print(
      't = $t  (cosh t, sinh t) = (${fixed(x)}, ${fixed(y)})  '
      'x² − y² = ${fixed(x * x - y * y, 6)}   '
      '(cos t, sin t): x² + y² = '
      '${fixed(math.pow(math.cos(t), 2) + math.pow(math.sin(t), 2), 6)}',
    );
  }
  // Area of the hyperbolic slice for t = 1: triangle under the ray minus
  // the area under the hyperbola y = √(x² − 1) from 1 to cosh t.
  const tArea = 1.0;
  const steps = 200000;
  final top = cosh(tArea), dx = (top - 1) / steps;
  var under = 0.0;
  for (var i = 0; i < steps; i++) {
    final x = 1 + (i + 0.5) * dx;
    under += math.sqrt(x * x - 1) * dx;
  }
  final slice = top * sinh(tArea) / 2 - under;
  print(
    'area of the hyperbolic slice for t = 1: ${fixed(slice, 6)}  '
    '(t/2 = ${fixed(tArea / 2, 6)}, same rule as a circle slice)',
  );

  // ---------------------------------------------------------------------
  // 3. SHAPES
  //
  // cosh: a U with its lowest point (0, 1).  sinh: an S through (0, 0).
  // tanh: an S squashed between −1 and 1. For large x, e⁻ˣ is negligible,
  // so cosh x ≈ sinh x ≈ eˣ/2 and tanh x ≈ 1.
  // ---------------------------------------------------------------------
  section('3. Shapes: cosh is a U, sinh an S, tanh a squashed S');
  print('    x    cosh x    sinh x    tanh x');
  for (final x in [-3.0, -2.0, -1.0, -0.5, 0.0, 0.5, 1.0, 2.0, 3.0]) {
    print('${col(x, 1, 5)} ${col(cosh(x))} ${col(sinh(x))} ${col(tanh(x))}');
  }
  print(
    'x = 10: cosh = ${fixed(cosh(10), 2)}, sinh = ${fixed(sinh(10), 2)}, '
    'eˣ/2 = ${fixed(math.exp(10) / 2, 2)}, tanh = ${fixed(tanh(10), 9)}',
  );
  // A small text plot of tanh: it never crosses ±1.
  for (var row = 4; row >= -4; row--) {
    final level = row / 4;
    final line = StringBuffer(level == 0 ? '  0 |' : '    |');
    for (var c = -20; c <= 20; c++) {
      final y = tanh(c / 5);
      line.write((y - level).abs() < 0.125 ? '*' : (row == 0 ? '-' : ' '));
    }
    if (row == 4) line.write('  y = 1');
    if (row == -4) line.write('  y = −1');
    print(line.toString().trimRight());
  }
  print('     x from −4 to 4');

  // ---------------------------------------------------------------------
  // 4. THE CATENARY
  //
  // A cable hanging under its own weight takes the shape
  //   y = a·cosh(x/a)        with a = (horizontal tension)/(weight per metre)
  // For a span L between two poles at equal height:
  //   sag    = a·(cosh(L/2a) − 1)
  //   length = 2a·sinh(L/2a)
  // The inverse problem — "I can allow 2 m of sag, what tension?" — has no
  // closed form, so we bisect for a.
  // ---------------------------------------------------------------------
  section('4. The catenary: a hanging cable is a cosh curve');
  const span = 80.0, weight = 1.2; // metres, newtons per metre (fibre cable)
  for (final a in [50.0, 100.0, 200.0, 400.0]) {
    final sag = a * (cosh(span / (2 * a)) - 1);
    final length = 2 * a * sinh(span / (2 * a));
    print(
      'a = ${a.toStringAsFixed(0).padLeft(3)} m  tension = '
      '${col(a * weight, 0, 4)} N  sag = ${col(sag, 3, 6)} m  '
      'length = ${fixed(length, 3)} m  parabola sag L²/8a = '
      '${fixed(span * span / (8 * a), 3)} m',
    );
  }
  const wantedSag = 2.0;
  final fit = bisection(
    (a) => a * (cosh(span / (2 * a)) - 1) - wantedSag,
    10,
    10000,
  );
  print(
    'for a sag of $wantedSag m over $span m: a = ${fixed(fit.root, 3)} m, '
    'tension = ${fixed(fit.root * weight, 1)} N, cable length = '
    '${fixed(2 * fit.root * sinh(span / (2 * fit.root)), 4)} m',
  );

  // ---------------------------------------------------------------------
  // 5. IDENTITIES AND OSBORNE'S RULE
  //
  // cos² + sin² = 1   becomes   cosh² − sinh² = 1.
  // The link: cos(ix) = cosh x and sin(ix) = i·sinh x (Euler's formula
  // with an imaginary angle). Swapping sin → i·sinh turns sin·sin into
  // i²·sinh·sinh = −sinh·sinh: a sign flips exactly where a product of
  // two sines appears. That is Osborne's rule.
  // ---------------------------------------------------------------------
  section("5. Identities and Osborne's rule");
  for (final x in [0.3, 1.0, 2.5]) {
    print(
      'x = $x  cosh² − sinh² = '
      '${fixed(cosh(x) * cosh(x) - sinh(x) * sinh(x), 9)}   '
      'cos² + sin² = '
      '${fixed(math.cos(x) * math.cos(x) + math.sin(x) * math.sin(x), 9)}',
    );
  }
  const xi = 0.8;
  final ix = const Complex(0, xi);
  final iz = const Complex(0, 1) * ix; // i·(ix)
  final cosIx = (cexp(iz) + cexp(-iz)) / const Complex(2);
  final sinIx = (cexp(iz) - cexp(-iz)) / const Complex(0, 2);
  print('cos(i·$xi) = ${complex(cosIx)}   cosh($xi) = ${fixed(cosh(xi), 6)}');
  print('sin(i·$xi) = ${complex(sinIx)}   sinh($xi) = ${fixed(sinh(xi), 6)}');
  const a5 = 0.7, b5 = 0.4;
  print(
    'cos(a+b) = cos a·cos b − sin a·sin b  -> '
    'cosh(a+b) = ${fixed(cosh(a5 + b5), 6)}, '
    'cosh a·cosh b + sinh a·sinh b = '
    '${fixed(cosh(a5) * cosh(b5) + sinh(a5) * sinh(b5), 6)}',
  );
  print(
    'cos 2x = cos²x − sin²x            -> '
    'cosh(2·$a5) = ${fixed(cosh(2 * a5), 6)}, '
    'cosh² + sinh² = ${fixed(math.pow(cosh(a5), 2) + math.pow(sinh(a5), 2), 6)}',
  );
  print(
    'sin 2x = 2 sin x·cos x            -> '
    'sinh(2·$a5) = ${fixed(sinh(2 * a5), 6)}, '
    '2 sinh·cosh = ${fixed(2 * sinh(a5) * cosh(a5), 6)}',
  );

  // ---------------------------------------------------------------------
  // 6. DERIVATIVES: NO MINUS SIGN
  //
  // d/dx sin = cos, d/dx cos = −sin    (round a circle: y'' = −y, wobbles)
  // d/dx sinh = cosh, d/dx cosh = sinh (no minus: y'' = +y, runs away)
  // ---------------------------------------------------------------------
  section('6. Derivatives: no minus sign');
  for (final source in [
    'sinh(x)',
    'cosh(x)',
    'tanh(x)',
    'cosh(3*x)',
    'x*sinh(x)',
    'asinh(x)',
    'acosh(x)',
    'atanh(x)',
  ]) {
    final e = Expr.parse(source);
    print('d/dx ${source.padRight(10)} = ${e.derivative('x')}');
  }
  final f6 = Expr.parse('cosh(x)').toFunction('x');
  const h = 1e-5, at = 1.2;
  print(
    'check at x = $at: (cosh(x+h) − cosh(x−h))/2h = '
    '${fixed((f6(at + h) - f6(at - h)) / (2 * h), 6)}   sinh($at) = '
    '${fixed(sinh(at), 6)}',
  );
  print(
    "second derivatives: cos'' = ${Expr.parse('cos(x)').derivative('x', 2)}"
    "   cosh'' = ${Expr.parse('cosh(x)').derivative('x', 2)}",
  );

  // ---------------------------------------------------------------------
  // 7. INTEGRALS
  //
  // Run the derivative rules backwards. The library also handles a linear
  // argument (divide by its slope), polynomial × sinh/cosh by parts, and
  // sinh², cosh² by the double-angle identities.
  // ---------------------------------------------------------------------
  section('7. Integrals with Expr.antiderivative');
  for (final source in [
    'cosh(x)',
    'sinh(x)',
    'sinh(4*x - 1)',
    'x*cosh(x)',
    'cosh(x)^2',
    'tanh(x)',
    'asinh(x)',
  ]) {
    print(
      '∫ ${source.padRight(13)} dx = '
      '${Expr.parse(source).antiderivative('x')}',
    );
  }
  print(
    '∫₀¹ cosh x dx = ${fixed(Expr.parse('cosh(x)').definiteIntegral('x', 0, 1), 6)}'
    '   sinh(1) = ${fixed(sinh(1), 6)}',
  );
  // Arc length of the catenary: ∫ √(1 + y'²) dx with y' = sinh(x/a),
  // and 1 + sinh² = cosh², so the integrand is just cosh(x/a).
  const a7 = 100.0;
  final arc = Expr.parse('sqrt(1 + sinh(x/$a7)^2)').toFunction('x');
  var length = 0.0;
  const n7 = 100000, dx7 = span / n7;
  for (var i = 0; i < n7; i++) {
    length += arc(-span / 2 + (i + 0.5) * dx7) * dx7;
  }
  print(
    'cable length for a = $a7, span = $span: loop over √(1 + sinh²) = '
    '${fixed(length, 6)}   2a·sinh(L/2a) = '
    '${fixed(2 * a7 * sinh(span / (2 * a7)), 6)}',
  );

  // ---------------------------------------------------------------------
  // 8. INVERSE FUNCTIONS
  //
  // Solve y = sinh x for x. Write u = eˣ: y = (u − 1/u)/2, so
  //   u² − 2y·u − 1 = 0  →  u = y + √(y² + 1)  (the other root is < 0)
  //   arsinh y = ln(y + √(y² + 1))
  // Likewise arcosh y = ln(y + √(y² − 1)) for y ≥ 1 and
  // artanh y = ½·ln((1 + y)/(1 − y)) for −1 < y < 1.
  // ---------------------------------------------------------------------
  section('8. Inverses: solve a quadratic in eˣ');
  for (final y in [-2.0, 0.5, 3.0, 10.0]) {
    final (u1, u2) = quadratic(0, 1, -2 * y, -1);
    final x = arsinh(y);
    print(
      'y = ${y.toString().padLeft(4)}  roots u = ${col(u1.real)}, '
      '${col(u2.real)}  arsinh y = ln(u) = ${col(x)}  '
      'sinh(arsinh y) = ${fixed(sinh(x))}',
    );
  }
  print(
    'arcosh(2) = ${fixed(arcosh(2), 6)}  Expr acosh(2) = '
    '${fixed(Expr.parse('acosh(2)').evaluate(), 6)}  cosh of it = '
    '${fixed(cosh(arcosh(2)), 6)}',
  );
  print(
    'artanh(0.5) = ${fixed(artanh(0.5), 6)}  Expr atanh(0.5) = '
    '${fixed(Expr.parse('atanh(0.5)').evaluate(), 6)}  tanh of it = '
    '${fixed(tanh(artanh(0.5)), 6)}',
  );

  // ---------------------------------------------------------------------
  // 9. SERIES
  //
  // sin x = x − x³/3! + x⁵/5! − …    sinh x = x + x³/3! + x⁵/5! + …
  // cos x = 1 − x²/2! + x⁴/4! − …    cosh x = 1 + x²/2! + x⁴/4! + …
  // The hyperbolic versions are the odd and even terms of eˣ = Σ xⁿ/n!.
  // ---------------------------------------------------------------------
  section('9. Series: sin and cos without the alternating signs');
  final sinhSeries = PowerSeries.sinh(10), coshSeries = PowerSeries.cosh(10);
  print(
    'sinh coefficients: '
    '${[for (final c in sinhSeries.coefficients) fixed(c, 6)].join(' ')}',
  );
  print(
    'cosh coefficients: '
    '${[for (final c in coshSeries.coefficients) fixed(c, 6)].join(' ')}',
  );
  final sums = sinhSeries.partialSums(1);
  print(
    'partial sums of sinh(1): '
    '${[for (var k = 1; k < sums.length; k += 2) fixed(sums[k], 6)].join(', ')}'
    '   sinh(1) = ${fixed(sinh(1), 6)}',
  );
  print(
    'cosh series at x = 2 with 10 terms = ${fixed(coshSeries(2), 6)}   '
    'cosh(2) = ${fixed(cosh(2), 6)}',
  );

  // ---------------------------------------------------------------------
  // 10. SOLVING a·cosh x + b·sinh x = c
  //
  // Replace cosh and sinh by exponentials and multiply by 2eˣ:
  //   (a + b)·e²ˣ − 2c·eˣ + (a − b) = 0
  // a quadratic in u = eˣ. Keep positive roots, then x = ln u.
  // ---------------------------------------------------------------------
  section('10. Solving a·cosh x + b·sinh x = c');
  for (final (a, b, c) in [(3.0, 2.0, 5.0), (2.0, 1.0, 1.0), (1.0, 1.0, 4.0)]) {
    final roots = solveCoshSinh(a, b, c);
    final checks = [for (final x in roots) a * cosh(x) + b * sinh(x)];
    print(
      '${a.toInt()}·cosh x + ${b.toInt()}·sinh x = ${c.toInt()}: '
      'x = ${roots.isEmpty ? 'none' : roots.map(fixed).join(', ')}'
      '${checks.isEmpty ? '' : '   check: ${checks.map(fixed).join(', ')}'}',
    );
  }
  // When a > |b| the left side has a lowest point, √(a² − b²).
  print(
    'lowest value of 2·cosh x + 1·sinh x = √(2² − 1²) = '
    '${fixed(math.sqrt(3))} > 1, so no solution',
  );

  // ---------------------------------------------------------------------
  // 11. tanh IN MACHINE LEARNING
  //
  // tanh squashes any input into (−1, 1) and is centred on 0. Its gradient
  // is 1 − tanh², which is 1 at 0 and almost 0 for large |x| (the
  // "vanishing gradient"). The logistic sigmoid σ(x) = 1/(1 + e⁻ˣ) is
  // tanh in disguise: σ(x) = (1 + tanh(x/2))/2.
  // ---------------------------------------------------------------------
  section('11. tanh as an activation function');
  final grad = Expr.parse('tanh(x)').derivative('x');
  print("Expr: d/dx tanh(x) = $grad");
  print('    x    tanh x  1 − tanh²     σ(x)  (1+tanh(x/2))/2');
  for (final x in [-4.0, -1.0, 0.0, 0.5, 2.0, 4.0]) {
    final t = tanh(x);
    print(
      '${col(x, 1, 5)} ${col(t)} ${col(1 - t * t, 4, 10)} '
      '${col(1 / (1 + math.exp(-x)), 4, 8)} ${col((1 + tanh(x / 2)) / 2, 4, 16)}',
    );
  }

  // ---------------------------------------------------------------------
  // 12. SOFT CLIPPING
  //
  // Hard clipping chops a too-loud sample at ±1 (a sharp corner = harsh
  // harmonics). tanh(x) bends smoothly towards ±1 instead: its slope is 1
  // at 0, so quiet samples pass almost untouched, and it never exceeds ±1.
  // ---------------------------------------------------------------------
  section('12. Soft clipping for audio');
  print('input   hard clip   tanh soft clip');
  for (final x in [0.1, 0.3, 0.6, 0.9, 1.2, 2.0, 4.0]) {
    print(
      '${col(x, 1, 5)} ${col(x.clamp(-1, 1), 4, 11)} ${col(tanh(x), 4, 16)}',
    );
  }

  // ---------------------------------------------------------------------
  // 13. RELATIVITY: RAPIDITY
  //
  // In special relativity, speeds (as fractions of light speed c) don't
  // add. Rapidities do: φ = artanh(v/c). Combined speed = tanh(φ₁ + φ₂),
  // which can never reach 1.
  // ---------------------------------------------------------------------
  section('13. Relativity: speeds combine through tanh');
  for (final (u, v) in [(0.1, 0.1), (0.6, 0.6), (0.9, 0.9)]) {
    final combined = tanh(artanh(u) + artanh(v));
    print(
      '$u c + $v c: naive sum = ${fixed(u + v, 1)} c   '
      'tanh(artanh u + artanh v) = ${fixed(combined, 4)} c   '
      '(u+v)/(1+uv) = ${fixed((u + v) / (1 + u * v), 4)} c',
    );
  }

  // ---------------------------------------------------------------------
  // 14. EXERCISE ANSWERS
  // ---------------------------------------------------------------------
  section('14. Exercise answers');
  final e2 = math.exp(2);
  print(
    'Ex 1: e² = ${fixed(e2)}, cosh 2 = ${fixed(cosh(2))}, '
    'sinh 2 = ${fixed(sinh(2))}, cosh² − sinh² = '
    '${fixed(cosh(2) * cosh(2) - sinh(2) * sinh(2), 6)}',
  );
  double pow2(double x) => math.pow(2, x).toDouble();
  print(
    'Ex 2: 2ˣ at x = 3: even part = ${(pow2(3) + pow2(-3)) / 2}, '
    'odd part = ${(pow2(3) - pow2(-3)) / 2}, '
    'cosh(3·ln 2) = ${fixed(cosh(3 * math.ln2), 4)}',
  );
  final ex3 = Expr.parse('x*sinh(3*x)').derivative('x');
  print(
    'Ex 3: d/dx x·sinh(3x) = $ex3, at x = 0.5: '
    '${fixed(ex3.evaluate({'x': 0.5}))}',
  );
  const ex4a = 50.0, ex4span = 40.0;
  print(
    'Ex 4: sag = ${fixed(ex4a * (cosh(ex4span / (2 * ex4a)) - 1))} m, '
    'length = ${fixed(2 * ex4a * sinh(ex4span / (2 * ex4a)))} m, '
    'extra cable = ${fixed(2 * ex4a * sinh(ex4span / (2 * ex4a)) - ex4span)} m',
  );
  final ex5 = solveCoshSinh(4, -2, 5);
  print(
    'Ex 5: 4·cosh x − 2·sinh x = 5: e^x = '
    '${ex5.map((x) => fixed(math.exp(x))).join(', ')}, x = '
    '${ex5.map(fixed).join(', ')}',
  );
  final ex6 = artanh(math.sqrt(0.99));
  print(
    'Ex 6: 1 − tanh² = 0.01 when tanh x = ${fixed(math.sqrt(0.99), 6)}, '
    'x = ${fixed(ex6)}',
  );
  print(
    'Ex 7: arsinh(3) = ln(3 + √10) = ${fixed(arsinh(3))}, '
    'sinh of it = ${fixed(sinh(arsinh(3)), 6)}',
  );
  print(
    'Ex 8: 0.8c + 0.5c = ${fixed(tanh(artanh(0.8) + artanh(0.5)))} c, '
    'rapidities ${fixed(artanh(0.8))} + ${fixed(artanh(0.5))} = '
    '${fixed(artanh(0.8) + artanh(0.5))}',
  );
}
