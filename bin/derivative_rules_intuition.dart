// Derivative rules for programmers: where each rule comes from.
//
// Run with: dart run bin/derivative_rules_intuition.dart
// Longer write-up: doc/derivative-rules.md
//
// THE ONE-LINE VERSION
// Nudge the input by a tiny h, see how much the output moves, divide by h.
// Every differentiation rule is just that nudge worked out once for a
// common shape (x^n, e^x, sin x, u·v, f(g(x)), …) so you never have to do
// it again. And the chain rule ("rates multiply") is all of backprop.
//
// SECTIONS
//   1. Recap: dy/dx is Δy/Δx with a tiny Δx.
//   2. Notation: dy/dx, f'(x), f''(x), dⁿy/dxⁿ, ẏ.
//   3. Constant and sum rules.
//   4. Power rule: expand (x + h)² and (x + h)³.
//   5. e^x is its own slope.
//   6. ln x: the inverse of e^x has slope 1/x.
//   7. sin and cos from small angles.
//   8. Product rule: a growing rectangle.
//   9. Quotient rule: the product rule in disguise.
//  10. Chain rule: gears and unit conversions (rates multiply).
//  11. Successive derivatives: position, velocity, acceleration, jerk.
//  12. Implicit differentiation: the slope of a circle.
//  13. Parametric curves: a sprite's path.
//  14. Logarithmic differentiation: x^x.
//  15. Inverse functions (arcsin, arctan) and hyperbolic functions.
//  16. Applications: tangents, normals, turning points, small changes.
//  17. Backprop is the chain rule; the library checks every rule.
//  18. Exercise answers.
import 'dart:math' as math;

import 'package:dart_eng_math/dart_eng_math.dart';

void section(String title) => print('\n=== $title ===');

String fixed(num x, [int digits = 4]) => x.toStringAsFixed(digits);

/// Central-difference slope: (f(x + h) − f(x − h)) / 2h with a small h.
double slope(double Function(double) f, double x, [double h = 1e-5]) =>
    (f(x + h) - f(x - h)) / (2 * h);

double sinh(double x) => (math.exp(x) - math.exp(-x)) / 2;
double cosh(double x) => (math.exp(x) + math.exp(-x)) / 2;
double tanh(double x) => sinh(x) / cosh(x);

void main() {
  // ---------------------------------------------------------------------
  // 1. RECAP: dy/dx IS Δy/Δx WITH A TINY Δx
  //
  // Δ ("delta") means "change in". Move x by Δx = h, measure the change
  // in y, divide. As h shrinks the ratio settles on one number: the slope
  // at that point, called the derivative. For y = x² at x = 3 it is 6.
  // ---------------------------------------------------------------------
  section('1. dy/dx = Δy/Δx with a tiny Δx');
  double sq(double x) => x * x;
  for (final h in [1.0, 0.1, 0.01, 0.001]) {
    final dy = sq(3 + h) - sq(3);
    print(
      'h = ${h.toString().padRight(5)}  Δy = ${fixed(dy, 6).padLeft(9)}'
      '  Δy/Δx = ${fixed(dy / h, 6)}',
    );
  }

  // ---------------------------------------------------------------------
  // 2. NOTATION
  //
  // Leibniz:  dy/dx, d²y/dx², dⁿy/dxⁿ  (a ratio of tiny changes)
  // Lagrange: f'(x), f''(x), f'''(x), f⁽ⁿ⁾(x)  (a prime per derivative)
  // Newton:   ẏ, ÿ  (a dot per derivative; time derivatives only)
  // d/dx on its own is the operation "take the slope with respect to x".
  // Expr.derivative('x', n) gives the n-th derivative.
  // ---------------------------------------------------------------------
  section('2. Notation: one function, its derivatives');
  final cubic = Expr.parse('x^3');
  for (var n = 0; n <= 4; n++) {
    final d = n == 0 ? cubic : cubic.derivative('x', n);
    print(
      'order $n: ${d.toString().padRight(6)}  at x = 2: '
      '${fixed(d.evaluate({'x': 2}), 1)}',
    );
  }

  // ---------------------------------------------------------------------
  // 3. CONSTANT AND SUM RULES
  //
  // A constant never moves when x is nudged: slope 0.
  // Adding a constant shifts the graph up but doesn't change its slope.
  // A constant multiplier scales every Δy, so it scales the slope.
  // For a sum, Δ(f + g) = Δf + Δg, so slopes add.
  // ---------------------------------------------------------------------
  section('3. Constant and sum rules');
  print('slope of 7          at x = 3: ${fixed(slope((x) => 7, 3))}');
  print('slope of x² + 100   at x = 3: ${fixed(slope((x) => x * x + 100, 3))}');
  print('slope of 5·x²       at x = 3: ${fixed(slope((x) => 5 * x * x, 3))}');
  final fs = slope((x) => x * x, 3), gs = slope(math.sin, 3);
  final sumSlope = slope((x) => x * x + math.sin(x), 3);
  print(
    'slope of x² + sin x at x = 3: ${fixed(sumSlope)}   '
    '= ${fixed(fs)} + (${fixed(gs)})',
  );

  // ---------------------------------------------------------------------
  // 4. POWER RULE
  //
  // (x + h)² = x² + 2xh + h²          → Δy/h = 2x + h        → 2x
  // (x + h)³ = x³ + 3x²h + 3xh² + h³  → Δy/h = 3x² + 3xh + h² → 3x²
  // In general the binomial theorem gives (x + h)ⁿ = xⁿ + n·xⁿ⁻¹h + (terms
  // with h², h³, …), so d/dx xⁿ = n·xⁿ⁻¹. It works for negative and
  // fractional n too (checked numerically).
  // ---------------------------------------------------------------------
  section('4. Power rule: d/dx xⁿ = n·xⁿ⁻¹');
  const x0 = 3.0, h0 = 0.001;
  print(
    '(x+h)² pieces at x = 3, h = 0.001: 2xh = ${fixed(2 * x0 * h0, 6)}'
    '  h² = ${fixed(h0 * h0, 6)}',
  );
  print(
    '(x+h)³ pieces: 3x²h = ${fixed(3 * x0 * x0 * h0, 6)}'
    '  3xh² = ${fixed(3 * x0 * h0 * h0, 6)}'
    '  h³ = ${h0 * h0 * h0}',
  );
  for (final n in [2, 3, 4, 5]) {
    print('d/dx x^$n = ${Expr.parse('x^$n').derivative('x')}');
  }
  for (final n in [-1.0, 0.5, 2.5]) {
    final numeric = slope((x) => math.pow(x, n).toDouble(), 4);
    final rule = n * math.pow(4, n - 1);
    print(
      'n = ${n.toString().padLeft(4)}  at x = 4: numeric ${fixed(numeric, 6)}'
      '  n·xⁿ⁻¹ = ${fixed(rule, 6)}',
    );
  }

  // ---------------------------------------------------------------------
  // 5. e^x IS ITS OWN SLOPE
  //
  // e^(x+h) = e^x · e^h, so Δy/h = e^x · (e^h − 1)/h. The factor
  // (e^h − 1)/h tends to 1 for e = 2.71828… (that is one way to define
  // e). For 2^x or 3^x the same factor tends to ln 2 or ln 3 instead.
  // ---------------------------------------------------------------------
  section('5. e^x is its own slope');
  for (final h in [0.1, 0.01, 0.001, 0.0001]) {
    final ratio2 = (math.pow(2, h) - 1) / h;
    final ratioE = (math.exp(h) - 1) / h;
    final ratio3 = (math.pow(3, h) - 1) / h;
    print(
      'h = ${h.toString().padRight(6)}  (2^h−1)/h = ${fixed(ratio2, 5)}'
      '  (e^h−1)/h = ${fixed(ratioE, 5)}  (3^h−1)/h = ${fixed(ratio3, 5)}',
    );
  }
  for (final x in [0.0, 1.0, 2.0]) {
    print(
      'x = $x  e^x = ${fixed(math.exp(x))}  slope = '
      '${fixed(slope(math.exp, x))}',
    );
  }

  // ---------------------------------------------------------------------
  // 6. ln x: THE INVERSE OF e^x
  //
  // y = ln x means x = e^y. Swapping x and y flips the graph across the
  // diagonal, which turns a slope m into 1/m. The slope of e^y is e^y = x,
  // so the slope of ln x is 1/x.
  // ---------------------------------------------------------------------
  section('6. ln x has slope 1/x');
  for (final x in [0.5, 1.0, 2.0, 10.0]) {
    print(
      'x = ${x.toString().padLeft(4)}  slope of ln = '
      '${fixed(slope(math.log, x))}  1/x = ${fixed(1 / x)}',
    );
  }

  // ---------------------------------------------------------------------
  // 7. sin AND cos
  //
  // On the unit circle, a tiny angle h (in radians) is a tiny arc of
  // length h, almost a straight line: sin h ≈ h and cos h ≈ 1 − h²/2.
  // Then the angle-addition formula
  //   sin(x + h) = sin x·cos h + cos x·sin h ≈ sin x + h·cos x
  // gives d/dx sin x = cos x, and similarly d/dx cos x = −sin x.
  // ---------------------------------------------------------------------
  section('7. sin and cos from small angles');
  for (final h in [0.1, 0.01, 0.001]) {
    print(
      'h = ${h.toString().padRight(5)}  sin(h)/h = ${fixed(math.sin(h) / h, 6)}'
      '  (cos h − 1)/h = ${fixed((math.cos(h) - 1) / h, 6)}',
    );
  }
  for (final x in [0.5, 1.0, 2.0]) {
    print(
      'x = $x  slope of sin = ${fixed(slope(math.sin, x))} '
      '(cos = ${fixed(math.cos(x))})  slope of cos = '
      '${fixed(slope(math.cos, x))} (−sin = ${fixed(-math.sin(x))})',
    );
  }

  // ---------------------------------------------------------------------
  // 8. PRODUCT RULE: A GROWING RECTANGLE
  //
  // A UI panel is u wide and v tall, area u·v. Grow both a little:
  //   (u + du)(v + dv) = uv + u·dv + v·du + du·dv
  // The new area is two thin strips plus a tiny corner. The corner du·dv
  // is a tiny × tiny, so it vanishes compared with the strips:
  //   d(uv) = u·dv + v·du.
  // ---------------------------------------------------------------------
  section('8. Product rule: a growing rectangle');
  const u = 4.0, v = 3.0, uRate = 0.5, vRate = 0.2; // cm and cm/s
  for (final dt in [1.0, 0.1, 0.01]) {
    final du = uRate * dt, dv = vRate * dt;
    final growth = (u + du) * (v + dv) - u * v;
    print(
      'dt = ${dt.toString().padRight(4)}  u·dv = ${fixed(u * dv, 5)}'
      '  v·du = ${fixed(v * du, 5)}  du·dv = ${fixed(du * dv, 5)}'
      '  ΔA/dt = ${fixed(growth / dt, 5)}',
    );
  }
  print('rule: u·v′ + v·u′ = ${fixed(u * vRate + v * uRate, 5)} cm²/s');
  final product = Expr.parse('x^2*sin(x)');
  print('d/dx $product = ${product.derivative('x')}');

  // ---------------------------------------------------------------------
  // 9. QUOTIENT RULE
  //
  // q = u/v means u = q·v. Product rule: u′ = q′v + qv′. Solve for q′:
  //   q′ = (u′ − q·v′)/v = (u′v − uv′)/v².
  // Example: throughput q = jobs/time with jobs = t², time = t + 1.
  // ---------------------------------------------------------------------
  section('9. Quotient rule from the product rule');
  double throughput(double t) => t * t / (t + 1);
  const t9 = 3.0;
  final qRule = (2 * t9 * (t9 + 1) - t9 * t9 * 1) / ((t9 + 1) * (t9 + 1));
  print(
    'q(t) = t²/(t + 1) at t = 3: numeric ${fixed(slope(throughput, t9))}'
    '  (u′v − uv′)/v² = ${fixed(qRule)}',
  );
  final quotient = Expr.parse('x^2/(x + 1)');
  print('d/dx $quotient = ${quotient.derivative('x')}');

  // ---------------------------------------------------------------------
  // 10. CHAIN RULE: RATES MULTIPLY
  //
  // Gears: if gear B turns 3× as fast as A, and C turns 2× as fast as B,
  // C turns 6× as fast as A. Units: £/GB × GB/hour = £/hour.
  // For y = f(u) with u = g(x): dy/dx = dy/du · du/dx.
  // Example: y = sin(x²) at x = 1.5: outer slope cos(x²), inner slope 2x.
  // ---------------------------------------------------------------------
  section('10. Chain rule: dy/dx = dy/du · du/dx');
  const pricePerGb = 0.09, gbPerHour = 40.0;
  print(
    '£/GB × GB/hour = $pricePerGb × $gbPerHour = '
    '${fixed(pricePerGb * gbPerHour, 2)} £/hour',
  );
  const x10 = 1.5;
  final outer = math.cos(x10 * x10), inner = 2 * x10;
  print(
    'y = sin(x²) at x = 1.5: dy/du = ${fixed(outer)}  du/dx = ${fixed(inner)}'
    '  product = ${fixed(outer * inner)}',
  );
  print(
    'numeric slope = ${fixed(slope((x) => math.sin(x * x), x10))}'
    '  Dual autodiff = ${fixed(derivativeAt((x) => (x * x).sin(), x10))}',
  );
  print('d/dx sin(x^2) = ${Expr.parse('sin(x^2)').derivative('x')}');

  // ---------------------------------------------------------------------
  // 11. SUCCESSIVE DERIVATIVES
  //
  // A sprite's position s(t) = t³ − 6t² + 9t (pixels, t in seconds).
  // velocity v = ds/dt, acceleration a = d²s/dt², jerk = d³s/dt³.
  // Newton's dots: ṡ = v, s̈ = a.
  // ---------------------------------------------------------------------
  section('11. Position, velocity, acceleration, jerk');
  final position = Expr.parse('t^3 - 6*t^2 + 9*t');
  final names = ['position', 'velocity', 'acceleration', 'jerk'];
  for (var n = 0; n < 4; n++) {
    final d = n == 0 ? position : position.derivative('t', n);
    final values = [
      for (final t in [0, 1, 2, 3]) fixed(d.evaluate({'t': t}), 1),
    ];
    print(
      '${names[n].padRight(12)} ${d.toString().padRight(20)} t=0..3: $values',
    );
  }

  // ---------------------------------------------------------------------
  // 12. IMPLICIT DIFFERENTIATION
  //
  // Circle x² + y² = 25. Differentiate both sides with respect to x,
  // treating y as "some function of x" (chain rule on y²):
  //   2x + 2y·dy/dx = 0  →  dy/dx = −x/y
  // No need to solve for y first. Check at (3, 4) using y = √(25 − x²).
  // ---------------------------------------------------------------------
  section('12. Implicit differentiation: x² + y² = 25');
  final upper = slope((x) => math.sqrt(25 - x * x), 3);
  print(
    'at (3, 4): −x/y = ${fixed(-3 / 4)}  numeric (top half) = ${fixed(upper)}',
  );
  print('at (0, 5): −x/y = ${fixed(-0 / 5)}  (flat at the top)');

  // ---------------------------------------------------------------------
  // 13. PARAMETRIC CURVES
  //
  // A sprite moves along x(t) = t², y(t) = t³ − 3t. The slope of its path
  // is (how fast y changes)/(how fast x changes):
  //   dy/dx = (dy/dt)/(dx/dt) = (3t² − 3)/(2t)
  // ---------------------------------------------------------------------
  section('13. Parametric curve: x = t², y = t³ − 3t');
  double px(double t) => t * t;
  double py(double t) => t * t * t - 3 * t;
  for (final t in [1.0, 2.0, 3.0]) {
    final rule = (3 * t * t - 3) / (2 * t);
    const h = 1e-6;
    final chord = (py(t + h) - py(t - h)) / (px(t + h) - px(t - h));
    print(
      't = $t  point (${fixed(px(t), 1)}, ${fixed(py(t), 1)})  '
      '(dy/dt)/(dx/dt) = ${fixed(rule)}  Δy/Δx = ${fixed(chord)}',
    );
  }

  // ---------------------------------------------------------------------
  // 14. LOGARITHMIC DIFFERENTIATION
  //
  // y = x^x: neither the power rule (exponent is not fixed) nor the e^x
  // rule (base is not fixed) applies. Take ln of both sides:
  //   ln y = x·ln x  →  (1/y)·dy/dx = ln x + 1  →  dy/dx = x^x(ln x + 1)
  // ---------------------------------------------------------------------
  section('14. Logarithmic differentiation: y = x^x');
  double xx(double x) => math.pow(x, x).toDouble();
  for (final x in [1.0, 2.0, 3.0]) {
    final rule = xx(x) * (math.log(x) + 1);
    final dual = derivativeAt((d) => d.pow(d), x);
    print(
      'x = $x  x^x = ${fixed(xx(x))}  x^x(ln x + 1) = ${fixed(rule)}'
      '  numeric = ${fixed(slope(xx, x))}  Dual = ${fixed(dual)}',
    );
  }

  // ---------------------------------------------------------------------
  // 15. INVERSE AND HYPERBOLIC FUNCTIONS
  //
  // If y = f(x) has slope m, its inverse x = f⁻¹(y) has slope 1/m.
  //   y = arcsin x → x = sin y → dx/dy = cos y = √(1 − x²) → 1/√(1 − x²)
  //   y = arctan x → x = tan y → dx/dy = 1 + tan²y = 1 + x² → 1/(1 + x²)
  // Hyperbolic: sinh′ = cosh, cosh′ = sinh, tanh′ = 1 − tanh².
  // ---------------------------------------------------------------------
  section('15. Inverse and hyperbolic functions');
  const x15 = 0.5;
  print(
    'arcsin at 0.5: numeric ${fixed(slope(math.asin, x15))}'
    '  1/√(1 − x²) = ${fixed(1 / math.sqrt(1 - x15 * x15))}',
  );
  print(
    'arctan at 0.5: numeric ${fixed(slope(math.atan, x15))}'
    '  1/(1 + x²) = ${fixed(1 / (1 + x15 * x15))}',
  );
  print(
    'sin at y = asin(0.5): slope ${fixed(math.cos(math.asin(x15)))}'
    '  → inverse slope 1/that = ${fixed(1 / math.cos(math.asin(x15)))}',
  );
  const x15h = 1.0;
  print(
    'sinh at 1: slope ${fixed(slope(sinh, x15h))}  cosh = ${fixed(cosh(x15h))}',
  );
  print(
    'cosh at 1: slope ${fixed(slope(cosh, x15h))}  sinh = ${fixed(sinh(x15h))}',
  );
  print(
    'tanh at 1: slope ${fixed(slope(tanh, x15h))}  1 − tanh² = '
    '${fixed(1 - tanh(x15h) * tanh(x15h))}  Dual = '
    '${fixed(derivativeAt((d) => d.tanh(), x15h))}',
  );

  // ---------------------------------------------------------------------
  // 16. APPLICATIONS
  //
  // Tangent at x = a: y = f(a) + f′(a)(x − a). Normal: slope −1/f′(a).
  // Turning points: f′(x) = 0. Second-derivative test: f″ > 0 is a
  // minimum (curving up), f″ < 0 a maximum.
  // Small change: Δy ≈ f′(x)·Δx — how an input error propagates.
  // ---------------------------------------------------------------------
  section('16. Tangents, normals, turning points, small changes');
  final curve = Expr.parse('x^3 - 3*x');
  final d1 = curve.derivative('x'), d2 = curve.derivative('x', 2);
  const a = 2.0;
  final fa = curve.evaluate({'x': a}), ma = d1.evaluate({'x': a});
  print('f(x) = $curve   f′(x) = $d1   f″(x) = $d2');
  print(
    'at x = 2: f = ${fixed(fa, 1)}  slope = ${fixed(ma, 1)}  '
    'tangent y = ${fixed(ma, 0)}x − ${fixed(ma * a - fa, 0)}  '
    'normal slope = ${fixed(-1 / ma)}',
  );
  for (final tp in [-1.0, 1.0]) {
    final curvature = d2.evaluate({'x': tp});
    print(
      'turning point x = ${tp.toString().padLeft(4)}: f′ = '
      '${fixed(d1.evaluate({'x': tp}), 1)}  f″ = ${fixed(curvature, 1)}  '
      '→ ${curvature > 0 ? 'minimum' : 'maximum'}, '
      'f = ${fixed(curve.evaluate({'x': tp}), 1)}',
    );
  }
  // Sphere volume error: r = 5 cm measured ±0.02 cm.
  double volume(double r) => 4 / 3 * math.pi * r * r * r;
  const r16 = 5.0, dr = 0.02;
  final estimate = 4 * math.pi * r16 * r16 * dr;
  print(
    'V = 4/3·πr³, r = 5 ± 0.02: ΔV ≈ 4πr²·Δr = ${fixed(estimate)}  '
    'exact = ${fixed(volume(r16 + dr) - volume(r16))}  '
    '(${fixed(100 * estimate / volume(r16), 2)} % = 3 × 0.40 %)',
  );

  // ---------------------------------------------------------------------
  // 17. BACKPROP IS THE CHAIN RULE
  //
  // One neuron: z = w·x + b, p = σ(z), loss L = (p − y)².
  //   dL/dw = dL/dp · dp/dz · dz/dw = 2(p − y) · p(1 − p) · x
  // GradNode records each step and multiplies the local slopes backwards.
  // Then: every rule on this page, checked by Expr (symbolic), Dual
  // (forward autodiff) and a central difference.
  // ---------------------------------------------------------------------
  section('17. Backprop = chain rule, and every rule checked');
  const xIn = 2.0, yTarget = 1.0, w = 0.3, b = -0.1;
  final z = w * xIn + b;
  final p = 1 / (1 + math.exp(-z));
  final dLdp = 2 * (p - yTarget), dpdz = p * (1 - p);
  print(
    'by hand: dL/dp = ${fixed(dLdp)}  dp/dz = ${fixed(dpdz)}  '
    'dz/dw = $xIn  dz/db = 1',
  );
  print(
    'by hand: dL/dw = ${fixed(dLdp * dpdz * xIn)}  '
    'dL/db = ${fixed(dLdp * dpdz)}',
  );
  final g = gradientAt((v) {
    final pNode = (v[0] * xIn + v[1]).sigmoid();
    return (pNode - yTarget).pow(2);
  }, [w, b]);
  print(
    'GradNode: loss = ${fixed(g.value)}  dL/dw = ${fixed(g.gradient[0])}  '
    'dL/db = ${fixed(g.gradient[1])}',
  );
  final checks = <(String, Dual Function(Dual))>[
    ('x^4', (d) => d.pow(4)),
    ('exp(x)', (d) => d.exp()),
    ('ln(x)', (d) => d.log()),
    ('sin(x)', (d) => d.sin()),
    ('cos(x)', (d) => d.cos()),
    ('x^2*exp(x)', (d) => d * d * d.exp()),
    ('sin(x)/x', (d) => d.sin() / d),
    ('sqrt(1 + x^2)', (d) => (d * d + 1).sqrt()),
    ('tanh(x)', (d) => d.tanh()),
  ];
  const xc = 1.2;
  print(
    '${'f(x)'.padRight(14)} ${'symbolic'.padLeft(9)} ${'Dual'.padLeft(9)}'
    ' ${'numeric'.padLeft(9)}',
  );
  for (final (src, f) in checks) {
    final e = Expr.parse(src);
    final sym = e.derivative('x').evaluate({'x': xc});
    final dual = derivativeAt(f, xc);
    final numeric = slope((x) => e.evaluate({'x': x}), xc);
    print(
      '${src.padRight(14)} ${fixed(sym, 5).padLeft(9)} '
      '${fixed(dual, 5).padLeft(9)} ${fixed(numeric, 5).padLeft(9)}',
    );
  }

  // ---------------------------------------------------------------------
  // 18. EXERCISE ANSWERS
  // ---------------------------------------------------------------------
  section('18. Exercise answers');
  print(
    'E1  d/dx (4x³ − 2x + 7) at x = 2 = '
    '${fixed(Expr.parse('4*x^3 - 2*x + 7').derivative('x').evaluate({'x': 2}), 1)}',
  );
  print(
    'E2  d/dx (x²·e^x) at x = 1 = (2x + x²)e^x = ${fixed(3 * math.e)}'
    '  Dual = ${fixed(derivativeAt((d) => d * d * d.exp(), 1))}',
  );
  print(
    'E3  d/dn √(1 + n²) at n = 3 = n/√(1 + n²) = '
    '${fixed(3 / math.sqrt(10))}  Dual = '
    '${fixed(derivativeAt((d) => (d * d + 1).sqrt(), 3))}',
  );
  print(
    'E4  d/dx x/(1 + x²) at x = 2 = (1 − x²)/(1 + x²)² = '
    '${fixed((1 - 4) / 25)}  numeric = '
    '${fixed(slope((x) => x / (1 + x * x), 2))}',
  );
  double cost(double n) => n + 400 / n;
  print(
    'E5  C(n) = n + 400/n: C′ = 0 at n = ${math.sqrt(400)}  '
    'C″(20) = ${fixed(800 / 8000, 2)} > 0 (minimum)  C(20) = ${cost(20)}',
  );
  final yE6 = 3 * math.sqrt(1 - 4 / 16);
  print(
    'E6  x²/16 + y²/9 = 1 at x = 2: y = ${fixed(yE6)}  '
    'dy/dx = −9x/(16y) = ${fixed(-9 * 2 / (16 * yE6))}  numeric = '
    '${fixed(slope((x) => 3 * math.sqrt(1 - x * x / 16), 2))}',
  );
  print(
    'E7  x = 12t, y = 20t − 4.9t²: slope at t = 1 = (20 − 9.8)/12 = '
    '${fixed((20 - 9.8) / 12)}  top at t = ${fixed(20 / 9.8)} s',
  );
  print(
    'E8  d/dx x^x = 0 when ln x = −1: x = 1/e = ${fixed(1 / math.e)}  '
    'minimum x^x = ${fixed(math.pow(1 / math.e, 1 / math.e))}',
  );
}
