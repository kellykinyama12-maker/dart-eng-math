// Euler's formula for programmers — an intuition-first derivation.
//
// Run with: dart run bin/euler_formula_intuition.dart
// Longer write-up: doc/euler-formula.md
// Prerequisite: "Where power series come from" in doc/series.md
//
// THE ONE-LINE VERSION
//     e^(iθ) = cos θ + i·sin θ
// The power series of e^x uses only + and ×, which complex numbers support.
// Feed it x = iθ: the powers of i cycle 1, i, −1, −i, which sorts the terms
// into exactly the series for cos θ (real part) and sin θ (imaginary part).
// Geometrically: e^(iθ) is the point at angle θ on the unit circle.
//
// SECTIONS
//   1. Powers of i go round in a cycle of four.
//   2. Plugging iθ into the series for e^x, term by term.
//   3. Sorting the terms: the even ones are cos, the odd ones are sin.
//   4. Second derivation: compounding (1 + iθ/n)^n walks round a circle.
//   5. Why a circle: multiplying by i turns 90°, so velocity ⟂ position.
//   6. Payoffs: e^(iπ) = −1, angle-addition identities, cos and sin from
//      spins, rotation in one multiply, roots of unity.
//   7. Exercise answers.
import 'dart:math' as math;

import 'package:dart_eng_math/dart_eng_math.dart';

void section(String title) => print('\n=== $title ===');

String fixed(num x, [int digits = 6]) {
  final s = x.toStringAsFixed(digits);
  return double.parse(s) == 0 ? s.replaceFirst('-', '') : s;
}

String complex(Complex z, [int digits = 6]) {
  final im = z.imaginary;
  final sign = im < 0 && fixed(im, digits) != fixed(0, digits) ? '-' : '+';
  return '${fixed(z.real, digits).padLeft(digits + 3)} $sign '
      '${fixed(im.abs(), digits)}i';
}

const i = Complex(0, 1);

void main() {
  // ---------------------------------------------------------------------
  // 1. POWERS OF i CYCLE
  //
  // i is defined by i·i = −1. Keep multiplying and the results repeat every
  // four steps: 1, i, −1, −i, 1, … (each multiply by i is a quarter turn).
  // ---------------------------------------------------------------------
  section('1. Powers of i repeat every 4');
  var power = const Complex(1);
  for (var n = 0; n <= 8; n++) {
    print(
      'i^$n = ${complex(power, 0)}${n == 4 ? '      <- back to the start' : ''}',
    );
    power = power * i;
  }

  // ---------------------------------------------------------------------
  // 2. THE SERIES FOR e^x WITH x = iθ
  //
  //   e^x = 1 + x + x²/2! + x³/3! + x⁴/4! + …
  // Only + and × appear, so a Complex x works unchanged. Each term is the
  // previous one × x / n, the same loop as for a real x.
  // ---------------------------------------------------------------------
  const theta = 1.0;
  section('2. Summing 1 + (iθ) + (iθ)²/2! + … for θ = $theta');
  final x = const Complex(0, theta);
  var term = const Complex(1), sum = const Complex(0);
  for (var n = 0; n <= 10; n++) {
    sum = sum + term;
    print(
      'n=${n.toString().padLeft(2)}  term = ${complex(term)}   '
      'running sum = ${complex(sum)}',
    );
    term = term * x / Complex(n + 1);
  }
  print(
    'cos θ + i·sin θ          = '
    '${complex(Complex(math.cos(theta), math.sin(theta)))}',
  );

  // ---------------------------------------------------------------------
  // 3. SORTING THE TERMS
  //
  // Even n: (iθ)ⁿ is real, signs + − + − …  ->  1 − θ²/2! + θ⁴/4! − …
  // Odd n:  (iθ)ⁿ is imaginary, signs + − + −  ->  θ − θ³/3! + θ⁵/5! − …
  // Those are exactly the Maclaurin series of cos θ and sin θ.
  // ---------------------------------------------------------------------
  section('3. Even terms = cos series, odd terms = sin series');
  var cosSum = 0.0, sinSum = 0.0, factorial = 1.0;
  for (var n = 0; n <= 15; n++) {
    if (n > 0) factorial *= n;
    final value = math.pow(theta, n) / factorial;
    final sign = (n ~/ 2).isEven ? 1 : -1; // + + − − + + …
    if (n.isEven) {
      cosSum += sign * value;
    } else {
      sinSum += sign * value;
    }
  }
  print(
    'even terms: 1 − θ²/2! + θ⁴/4! − … = ${fixed(cosSum, 10)}   '
    'cos(1) = ${fixed(math.cos(theta), 10)}',
  );
  print(
    'odd terms:  θ − θ³/3! + θ⁵/5! − … = ${fixed(sinSum, 10)}   '
    'sin(1) = ${fixed(math.sin(theta), 10)}',
  );

  // ---------------------------------------------------------------------
  // 4. COMPOUNDING: (1 + x/n)ⁿ -> e^x
  //
  // Real x: compound interest. x = iθ: each step multiplies by (1 + iθ/n),
  // a tiny nudge sideways, i.e. a tiny rotation. n tiny rotations of
  // θ/n add up to a rotation by θ. With θ = π you end up half way round.
  // ---------------------------------------------------------------------
  section('4. (1 + iπ/n)ⁿ: n small rotations land on −1');
  for (final n in [1, 2, 4, 10, 100, 10000, 1000000]) {
    final step = Complex(1, math.pi / n);
    var z = const Complex(1);
    for (var k = 0; k < n; k++) {
      z = z * step;
    }
    print(
      'n=${n.toString().padLeft(7)}  (1 + iπ/n)ⁿ = ${complex(z)}   '
      '|z| = ${fixed(z.modulus)}',
    );
  }

  // ---------------------------------------------------------------------
  // 5. VELOCITY ⟂ POSITION
  //
  // d/dθ e^(iθ) = i·e^(iθ). Multiplying by i turns a vector 90° and keeps
  // its length. Moving at speed 1, always at right angles to the line from
  // the centre, is exactly circular motion with radius 1.
  // ---------------------------------------------------------------------
  section('5. i·z is z turned 90°: same length, zero dot product');
  for (final angle in [0.3, 1.0, 2.5]) {
    final z = Complex.polar(1, angle);
    final v = i * z;
    final dot = z.real * v.real + z.imaginary * v.imaginary;
    print(
      'z = ${complex(z, 4)}  i·z = ${complex(v, 4)}  '
      '|z| = ${fixed(z.modulus, 4)}  |i·z| = ${fixed(v.modulus, 4)}  '
      'z·(i·z) = ${fixed(dot, 4)}',
    );
  }

  // ---------------------------------------------------------------------
  // 6. PAYOFFS
  // ---------------------------------------------------------------------
  section('6a. e^(iπ) + 1 = 0');
  final eiPi = Complex.polar(1, math.pi);
  print(
    'e^(iπ) = ${complex(eiPi)}   cleaned: ${eiPi.cleaned()}   '
    'e^(iπ) + 1 = ${(eiPi + const Complex(1)).cleaned()}',
  );

  section('6b. e^(i(a+b)) = e^(ia)·e^(ib) gives the angle-addition rules');
  const a = 0.7, b = 1.1;
  final product = Complex.polar(1, a) * Complex.polar(1, b);
  print(
    'real part:  cos a·cos b − sin a·sin b = ${fixed(product.real)}   '
    'cos(a+b) = ${fixed(math.cos(a + b))}',
  );
  print(
    'imag part:  sin a·cos b + cos a·sin b = ${fixed(product.imaginary)}   '
    'sin(a+b) = ${fixed(math.sin(a + b))}',
  );

  section('6c. cos and sin are two opposite spins added together');
  const t = 0.9;
  final forward = Complex.polar(1, t), backward = Complex.polar(1, -t);
  final cosFromSpins = (forward + backward) / const Complex(2);
  final sinFromSpins = (forward - backward) / const Complex(0, 2);
  print(
    '(e^(iθ) + e^(−iθ))/2  = ${complex(cosFromSpins)}   '
    'cos θ = ${fixed(math.cos(t))}',
  );
  print(
    '(e^(iθ) − e^(−iθ))/2i = ${complex(sinFromSpins)}   '
    'sin θ = ${fixed(math.sin(t))}',
  );

  section('6d. Rotating the point (3, 4) by 90° is one multiplication');
  final rotated = const Complex(3, 4) * Complex.polar(1, math.pi / 2);
  print('(3 + 4i)·e^(iπ/2) = ${complex(rotated, 4)}');

  section('6e. The 8 eighth roots of unity e^(2πik/8)');
  var total = const Complex(0);
  for (var k = 0; k < 8; k++) {
    final root = Complex.polar(1, 2 * math.pi * k / 8);
    final eighth = List.filled(8, root).reduce((p, q) => p * q);
    total = total + root;
    print(
      'k=$k  root = ${complex(root, 4)}   root⁸ = '
      '${complex(eighth.cleaned(), 4)}',
    );
  }
  print('sum of all 8 roots = ${total.cleaned()}  (they cancel: FFT twiddles)');

  // ---------------------------------------------------------------------
  // 7. EXERCISE ANSWERS (doc/euler-formula.md, "Exercises")
  // ---------------------------------------------------------------------
  section('7. Exercise answers');
  String c4(Complex z) => complex(z, 4).trim();

  var iPower = const Complex(1);
  for (var n = 0; n < 2027; n++) {
    iPower = iPower * i;
  }
  print(
    'Ex 1: i^2027 = ${complex(iPower, 0).trim()}   (2027 mod 4 = '
    '${2027 % 4})',
  );

  final turned = const Complex(2, 1) * Complex.polar(1, math.pi / 6);
  print('Ex 2: (2 + 1i)·e^(iπ/6) = ${c4(turned)}');

  const stick = Complex(-3, 3);
  print(
    'Ex 3: r = ${fixed(stick.modulus, 4)}, θ = ${fixed(stick.argument, 4)} '
    'rad (${fixed(stick.argument * 180 / math.pi, 2)}°)',
  );

  const phasor = Complex(3, 4); // 3·e^(i·0) + 4·e^(iπ/2)
  var sampledPeak = 0.0;
  for (var k = 0; k < 100000; k++) {
    final t = 2 * math.pi * k / 100000;
    sampledPeak = math.max(
      sampledPeak,
      3 * math.cos(t) + 4 * math.cos(t + math.pi / 2),
    );
  }
  print(
    'Ex 4: amplitude = ${fixed(phasor.modulus, 4)}, phase = '
    '${fixed(phasor.argument, 4)} rad '
    '(${fixed(phasor.argument * 180 / math.pi, 2)}°), '
    'sampled peak = ${fixed(sampledPeak, 4)}',
  );

  const frames = 360;
  var naive = const Complex(1), exact = const Complex(1);
  final nudge = Complex(1, 2 * math.pi / frames);
  final spin = Complex.polar(1, 2 * math.pi / frames);
  for (var k = 0; k < frames; k++) {
    naive = naive * nudge;
    exact = exact * spin;
  }
  print(
    'Ex 5: after 360 frames: naive |z| = ${fixed(naive.modulus, 4)} '
    '(${fixed((naive.modulus - 1) * 100, 2)}% too far out), '
    'e^(iθ/n) steps |z| = ${fixed(exact.modulus, 4)}',
  );

  final target = Complex.polar(1, math.pi);
  var partial = const Complex(0), nextTerm = const Complex(1);
  var terms = 0;
  while ((partial - target).modulus >= 1e-6) {
    partial = partial + nextTerm;
    terms++;
    nextTerm = nextTerm * const Complex(0, math.pi) / Complex(terms);
  }
  print(
    'Ex 6: θ = π needs $terms terms (up to n = ${terms - 1}); error = '
    '${(partial - target).modulus.toStringAsExponential(2)}',
  );

  Complex neutral(double ia, double ib, double ic) =>
      Complex(ia) +
      Complex.polar(ib, 2 * math.pi / 3) +
      Complex.polar(ic, 4 * math.pi / 3);
  final balanced = neutral(10, 10, 10), unbalanced = neutral(10, 7, 10);
  print(
    'Ex 7: balanced neutral |I| = ${fixed(balanced.modulus, 4)} A; '
    'phase B at 7 A: I = ${c4(unbalanced)}, '
    '|I| = ${fixed(unbalanced.modulus, 4)} A',
  );

  const decay = 0.5, omega = 2.0, at = 3.0;
  final spring = Complex.polar(math.exp(-decay * at), omega * at);
  print(
    'Ex 8: z(3) = ${c4(spring)}, |z| = ${fixed(spring.modulus, 4)}, '
    'turns = ${fixed(omega * at / (2 * math.pi), 4)}, '
    '|z| < 1% after t = ${fixed(math.log(100) / decay, 4)} s',
  );
}
