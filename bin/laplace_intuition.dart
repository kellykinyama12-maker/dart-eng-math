// The Laplace transform for programmers — an intuition-first walkthrough.
//
// Run with: dart run bin/laplace_intuition.dart
// Longer write-up: doc/laplace-transform.md
// Prerequisite: doc/fourier-transform.md (bin/fourier_transform_intuition.dart)
//
// THE ONE-LINE VERSION
// The Fourier transform asks "how much of each spinning wave e^(iωt) is in
// f?" and fails for signals that grow or never die down. The Laplace
// transform asks "how much of each spinning-AND-growing/decaying spiral
// e^(st) is in f?", with s = σ + iω. The extra σ makes the integral
// converge, and because d/dt e^(st) = s·e^(st), derivatives become
// multiplication by s: calculus turns into algebra.
//
// SECTIONS
//   1. The Fourier integral of a step never settles; add e^(−σt) and it does.
//   2. s = σ + iω: the probe is a spiral.
//   3. A small transform table, checked against the integral.
//   4. Region of convergence: σ must out-decay the signal's growth.
//   5. Why s: differentiation becomes multiplication by s.
//   6. Solving differential equations with algebra.
//   7. Poles: the roots of the denominator ARE the behaviour.
//   8. Back to Fourier: s = iω gives the frequency response.
//   9. Final value theorem: where a system settles, from one evaluation.
//  11. The Heaviside step H(t − a) and the shift theorem e^(−as)·F(s): a
//      scale-up scheduled for t = 5. (Section 10 of the page, the
//      z-transform, has no numbers to print.)
//  12. Exercise answers.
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

/// ∫₀ᴸ f(t)·e^(−st) dt for complex s = σ + iω, as two real integrals.
Complex laplaceUpTo(double Function(double t) f, Complex s, double upper) {
  final sigma = s.real.toDouble(), w = s.imaginary.toDouble();
  final panels = (upper * 50).round();
  final re = gaussLegendre(
    (t) => f(t) * math.exp(-sigma * t) * math.cos(w * t),
    0,
    upper,
    panels: panels,
  );
  final im = gaussLegendre(
    (t) => -f(t) * math.exp(-sigma * t) * math.sin(w * t),
    0,
    upper,
    panels: panels,
  );
  return Complex(re, im);
}

void main() {
  // ---------------------------------------------------------------------
  // 1. TAMING THE INTEGRAL
  //
  // A unit step (a switch turned on at t = 0 and left on) has
  // ∫₀^∞ 1·e^(−iωt) dt, which keeps swinging however far you integrate.
  // Multiply by a decay e^(−σt) first and it settles — to 1/s, where
  // s = σ + iω.
  // ---------------------------------------------------------------------
  section('1. Step input: Fourier swings forever, Laplace settles');
  const w = 1.0, sigma = 0.5;
  const s = Complex(sigma, w);
  for (final upper in [10.0, 20.0, 40.0, 80.0]) {
    final fourier = laplaceUpTo((_) => 1, const Complex(0, w), upper);
    final laplace = laplaceUpTo((_) => 1, s, upper);
    print(
      'integrate to t=${upper.toStringAsFixed(0).padLeft(2)}  '
      'σ=0 (Fourier): ${complex(fourier).padLeft(17)}   '
      'σ=0.5: ${complex(laplace)}',
    );
  }
  print('formula 1/s with s = 0.5 + 1i: ${complex(const Complex(1) / s)}');

  // ---------------------------------------------------------------------
  // 2. THE PROBE e^(st) IS A SPIRAL
  //
  // e^(st) = e^(σt)·e^(iωt): a dot spinning at ω rad/s (the Fourier part)
  // whose distance from the centre changes like e^(σt). σ < 0 spirals in,
  // σ > 0 spirals out, σ = 0 is a plain circle.
  // ---------------------------------------------------------------------
  section('2. e^(st) for s = −0.5 + 2i: shrinking while spinning');
  print('s = −0.5 + 2i');
  for (final t in [0.0, 1.0, 2.0, 3.0]) {
    final z = Complex.polar(math.exp(-0.5 * t), 2 * t);
    print(
      't=$t  e^(st) = ${complex(z).padLeft(17)}  size = '
      '${fixed(z.modulus)}  angle = ${fixed(2 * t, 1)} rad',
    );
  }

  // ---------------------------------------------------------------------
  // 3. A SMALL TABLE
  //
  // Each row: the library's exact (symbolic) transform, evaluated at s = 2,
  // against brute-force numerical integration of ∫₀^∞ f(t)e^(−st) dt.
  // ---------------------------------------------------------------------
  section('3. Transform table, checked numerically at s = 2');
  final table = <String, double Function(double)>{
    '1': (_) => 1,
    't': (t) => t,
    'exp(-t)': (t) => math.exp(-t),
    'sin(3*t)': (t) => math.sin(3 * t),
    't*exp(-t)': (t) => t * math.exp(-t),
  };
  for (final MapEntry(key: text, value: f) in table.entries) {
    final exact = Expr.parse(text).laplace();
    print(
      '${text.padRight(10)} F(s) = ${exact.toString().padRight(22)} '
      'F(2) = ${fixed(exact(2))}   numeric = '
      '${fixed(laplaceTransformNumeric(f, 2))}',
    );
  }

  // ---------------------------------------------------------------------
  // 4. REGION OF CONVERGENCE
  //
  // e^(2t)·e^(−σt) = e^((2−σ)t). It only dies out if σ > 2. So the
  // transform 1/(s − 2) is only meaningful to the right of σ = 2.
  // ---------------------------------------------------------------------
  section('4. e^(2t): converges only when σ > 2');
  for (final sigmaTry in [3.0, 1.0]) {
    final values = [
      for (final upper in [5.0, 10.0, 20.0])
        laplaceUpTo((t) => math.exp(2 * t), Complex(sigmaTry), upper).real,
    ];
    print(
      'σ = $sigmaTry: ∫ to t = 5, 10, 20 -> '
      '${values.map((v) => v.toStringAsPrecision(5)).join(', ')}'
      '${sigmaTry > 2 ? "   (1/(s−2) = ${fixed(1 / (sigmaTry - 2))})" : "   diverges"}',
    );
  }

  // ---------------------------------------------------------------------
  // 5. WHY s: DERIVATIVE → MULTIPLY BY s
  //
  // e^(st) is the function whose slope is s times itself. Since F(s)
  // describes f in terms of these spirals, differentiating f multiplies
  // each one by s. The integral starts at t = 0, so the starting value
  // f(0) appears as a correction:  L{f′} = s·F(s) − f(0).
  // ---------------------------------------------------------------------
  section('5. L{f′} = s·F(s) − f(0)');
  const h = 1e-6, sReal = 1.5;
  for (final t in [0.0, 1.0]) {
    final slope =
        (math.exp(sReal * (t + h)) - math.exp(sReal * (t - h))) / (2 * h);
    print(
      't=$t  slope of e^(1.5t) = ${fixed(slope)}   1.5·e^(1.5t) = '
      '${fixed(sReal * math.exp(sReal * t))}',
    );
  }
  double f(double t) => math.cos(2 * t) + 3; // f(0) = 4
  double fPrime(double t) => -2 * math.sin(2 * t);
  final lhs = laplaceTransformNumeric(fPrime, sReal);
  final rhs = sReal * laplaceTransformNumeric(f, sReal) - f(0);
  print(
    'f = cos(2t) + 3:  L{f′}(1.5) = ${fixed(lhs)}   '
    's·F(s) − f(0) = ${fixed(rhs)}',
  );

  // ---------------------------------------------------------------------
  // 6. SOLVING A DIFFERENTIAL EQUATION WITH ALGEBRA
  //
  // Spring (CSS/Flutter spring animation): y″ + 4y′ + 13y = 0, y(0) = 1,
  // y′(0) = 0. Transform: (s² + 4s + 13)·Y = s + 4, so
  //     Y(s) = (s + 4) / (s² + 4s + 13)
  // and the inverse transform gives y(t) exactly. Compare with simulating
  // the equation in tiny time steps, the way a physics engine would.
  // ---------------------------------------------------------------------
  section('6. Spring y″ + 4y′ + 13y = 0: algebra vs simulation');
  final exact = solveLinearOde([1, 4, 13], [1, 0]);
  print('Laplace solution: y(t) = $exact');
  var y = 1.0, v = 0.0, time = 0.0;
  const dt = 1e-5;
  for (final checkpoint in [0.5, 1.0, 2.0]) {
    while (time < checkpoint - dt / 2) {
      v += (-4 * v - 13 * y) * dt;
      y += v * dt;
      time += dt;
    }
    print(
      't=$checkpoint  formula ${fixed(exact.evaluate({'t': checkpoint}), 5)}'
      '   simulation (dt=1e-5) ${fixed(y, 5)}',
    );
  }

  // ---------------------------------------------------------------------
  // 7. POLES: WHERE THE DENOMINATOR IS ZERO
  //
  // 1/(s − p) is the transform of e^(pt). So each pole p = σ + iω of F(s)
  // contributes a spiral e^(pt): σ is its growth/decay rate, ω its wobble.
  // Read stability straight off the poles: every σ < 0 means it settles.
  // ---------------------------------------------------------------------
  section('7. Poles tell you the behaviour without solving');
  final systems = {
    'spring  s²+4s+13': [1, 4, 13],
    'overdamped s²+3s+2': [1, 3, 2],
    'unstable s²−s+4': [1, -1, 4],
  };
  for (final MapEntry(key: name, value: denominator) in systems.entries) {
    final system = RationalFunction.fromCoefficients([1], denominator);
    final poles = system.poles().map((p) => complex(p.cleaned(), 3)).join(', ');
    print(
      '${name.padRight(19)} poles: ${poles.padRight(34)} '
      'stable: ${system.isStable}',
    );
  }

  // ---------------------------------------------------------------------
  // 8. BACK TO FOURIER: s = iω
  //
  // Set σ = 0 and the Laplace transform IS the Fourier transform. For a
  // system H(s), |H(iω)| is how much it amplifies a sine of frequency ω.
  // Low-pass filter y′ = −y + x  ->  H(s) = 1/(s + 1). Drive it with
  // sin(ωt), wait for it to settle, measure the output amplitude.
  // ---------------------------------------------------------------------
  section('8. Frequency response of H(s) = 1/(s + 1)');
  for (final omega in [0.1, 1.0, 10.0]) {
    final period = 2 * math.pi / omega;
    const step = 1e-4;
    var out = 0.0, t = 0.0, peak = 0.0;
    final settle = 20 + 3 * period;
    while (t < settle + period) {
      out += (-out + math.sin(omega * t)) * step;
      t += step;
      if (t > settle) peak = math.max(peak, out.abs());
    }
    final gain = (const Complex(1) / Complex(1, omega)).modulus;
    print(
      'ω=${omega.toString().padLeft(4)}  simulated amplitude '
      '${fixed(peak)}   |H(iω)| = 1/√(1+ω²) = ${fixed(gain)}',
    );
  }

  // ---------------------------------------------------------------------
  // 9. FINAL VALUE THEOREM
  //
  // lim t→∞ f(t) = lim s→0 s·F(s): where a stable system ends up, from one
  // evaluation. System 2/(s + 2) driven by a unit step (1/s):
  // ---------------------------------------------------------------------
  section('9. Where does it settle? s·F(s) at s = 0');
  final response =
      RationalFunction.fromCoefficients([2], [1, 2]) *
      Expr.parse('1').laplace();
  final inverse = response.inverseLaplace();
  print('F(s) = $response   f(t) = $inverse');
  print(
    'finalValue() = ${fixed(response.finalValue())}   '
    'f(50) = ${fixed(inverse.evaluate({'t': 50}))}',
  );

  // ---------------------------------------------------------------------
  // 11. THE HEAVISIDE STEP AND DELAYS
  //
  // H(t − a) is a switch flipped at t = a: 0 before, 1 after. A signal
  // that only starts at t = a is f(t − a)·H(t − a), and its transform is
  // the original one times e^(−as) (the shift theorem).
  //
  // Scenario: a scale-up of 4 replicas is scheduled for t = 5 minutes.
  // Ready capacity y lags the target x: y′ = (x − y)/2, so
  // H(s) = 0.5/(s + 0.5). Input X(s) = e^(−5s)·4/s, so
  // Y(s) = e^(−5s)·F(s) with F(s) = 2/(s(s + 0.5)).
  // ---------------------------------------------------------------------
  section('11. Heaviside step: a scale-up scheduled for t = 5');
  for (final t in [4.9, 5.0, 6.0]) {
    print('H(t − 5) at t = $t: ${heaviside(t - 5)}');
  }
  final lag = RationalFunction.fromCoefficients([0.5], [1, 0.5]);
  final undelayed = lag * Expr.parse('4').laplace();
  final scaleUp = laplaceOfDelayed(undelayed, 5);
  print('F(s) = $undelayed   f(t) = ${undelayed.inverseLaplace()}');
  print('Y(s) = $scaleUp');
  print('for t ≥ 5: y(t) = ${scaleUp.shiftedExpression()}');
  final yDelayed = scaleUp.inverse();
  for (final sTry in [0.5, 1.0]) {
    print(
      's = $sTry  e^(−5s)·F(s) = ${fixed(scaleUp(sTry), 6)}   '
      'numeric ∫ y(t)e^(−st) dt = '
      '${fixed(laplaceTransformNumeric(yDelayed, sTry), 6)}',
    );
  }
  var ready = 0.0, clock = 0.0;
  const tick = 1e-4;
  for (final checkpoint in [3.0, 5.0, 6.0, 8.0, 12.0]) {
    while (clock < checkpoint - tick / 2) {
      final target = 4 * heaviside(clock - 5);
      ready += (target - ready) / 2 * tick;
      clock += tick;
    }
    print(
      't=${checkpoint.toStringAsFixed(0).padLeft(2)}  formula '
      '${fixed(yDelayed(checkpoint))}   simulation ${fixed(ready)}',
    );
  }

  // ---------------------------------------------------------------------
  // 12. EXERCISE ANSWERS
  // ---------------------------------------------------------------------
  section('12. Exercise answers');
  final backlog = Expr.parse('50*exp(-0.2*t)').laplace();
  print(
    'Ex 1: F(s) = $backlog   F(1) = ${fixed(backlog(1))}   numeric = '
    '${fixed(laplaceTransformNumeric((t) => 50 * math.exp(-0.2 * t), 1))}',
  );
  for (final (name, denominator) in [
    ('tuned', [1, 2, 5]),
    ('aggressive', [1, -0.4, 5]),
  ]) {
    final loop = RationalFunction.fromCoefficients([1], denominator);
    final poles = loop.poles().map((p) => complex(p.cleaned(), 3)).join(', ');
    print(
      'Ex 2: ${name.padRight(10)} poles: $poles   stable: ${loop.isStable}',
    );
  }
  final settle = solveLinearOde([1, 6, 9], [1, 0]);
  print(
    'Ex 3: y(t) = $settle   y(1) = ${fixed(settle.evaluate({'t': 1}))}'
    '   y(2) = ${fixed(settle.evaluate({'t': 2}))}',
  );
  final replicas =
      RationalFunction.fromCoefficients([4], [1, 5]) *
      Expr.parse('100').laplace();
  print(
    'Ex 4: F(s) = $replicas   finalValue() = ${fixed(replicas.finalValue())}',
  );
  final runaway = RationalFunction.fromCoefficients([1], [1, -1, 0]);
  try {
    runaway.finalValue();
  } on StateError catch (e) {
    print('      F(s) = $runaway   finalValue() throws: ${e.message}');
  }
  for (final omega in [2.0, 20.0]) {
    final gain = (const Complex(2) / Complex(2, omega)).modulus;
    print(
      'Ex 5: H(s) = 2/(s + 2)  ω = ${omega.toInt()}  |H(iω)| = ${fixed(gain)}',
    );
  }
  final rollout = laplaceOfDelayed(
    RationalFunction.fromCoefficients([1], [1, 1]) * Expr.parse('10').laplace(),
    3,
  );
  final traffic = rollout.inverse();
  print('Ex 6: Y(s) = $rollout   for t ≥ 3: ${rollout.shiftedExpression()}');
  print(
    '      y(2) = ${fixed(traffic(2))}   y(4) = ${fixed(traffic(4))}   '
    'y(6) = ${fixed(traffic(6))}',
  );
  const sampleEvery = 0.1;
  for (final pole in [-2.0, 0.5]) {
    print(
      'Ex 7: s-pole $pole, Δt = $sampleEvery -> z = e^(sΔt) = '
      '${fixed(math.exp(pole * sampleEvery))}',
    );
  }
}
