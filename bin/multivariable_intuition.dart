// Multivariable calculus for programmers.
//
// Run with: dart run bin/multivariable_intuition.dart
// Longer write-up: doc/multivariable-calculus.md
//
// THE ONE-LINE VERSION
// A function of several inputs is a height map. To see how one input
// matters, FREEZE all the others and NUDGE that one: that is a partial
// derivative, ∂f/∂x. Stack the partials into an arrow, the gradient ∇f,
// and it points straight uphill. Flat spots are minima, maxima or saddles.
// Integrating over an area or volume is just a nested loop.
//
// SECTIONS
//   1. Two inputs, one output: a latency heat map.
//   2. Partial derivatives: freeze one input, nudge the other.
//   3. Second-order partials, and mixed partials agree.
//   4. The total differential: error propagation and tolerance stacking.
//   5. The chain rule: when every input moves over time.
//   6. The gradient: the steepest-uphill arrow.
//   7. Gradient descent on a 2D loss surface.
//   8. Stationary points: minimum, maximum or saddle (the Hessian test).
//   9. Saddle points slow training down.
//  10. Double integrals as nested loops.
//  11. Order of integration: same total either way.
//  12. Triple integrals: the mass of a volume.
//  13. Exercise answers.
import 'dart:math' as math;

import 'package:dart_eng_math/dart_eng_math.dart';

void section(String title) => print('\n=== $title ===');

String fixed(num x, [int digits = 4]) => x.toStringAsFixed(digits);

String vec(List<double> v, [int digits = 4]) =>
    '(${v.map((x) => fixed(x, digits)).join(', ')})';

/// Mean latency in ms of a service with [replicas] copies, each able to
/// serve 100 requests per second, under [rate] requests per second
/// (the M/M/1 queue formula 1/(μ − λ), in milliseconds).
double latency(double replicas, double rate) => 1000 / (100 - rate / replicas);

void main() {
  // ---------------------------------------------------------------------
  // 1. TWO INPUTS, ONE OUTPUT
  //
  // L(r, q) = 1000 / (100 − q/r) ms: r replicas, q requests per second,
  // each replica serves 100 req/s. Two inputs give one number, so the whole
  // function is a table, a heat map, or a landscape with height = latency.
  // "over" marks cells where the replicas cannot keep up (q/r ≥ 100).
  // ---------------------------------------------------------------------
  section('1. Latency L(r, q) in ms as a heat map');
  final rates = [100.0, 200.0, 300.0, 400.0, 500.0];
  print(
    'replicas r \\ rate q  ${rates.map((q) => '${q.toInt()}'.padLeft(7)).join()}',
  );
  for (var r = 2.0; r <= 6; r++) {
    final cells = [
      for (final q in rates)
        (q / r >= 100 ? 'over' : fixed(latency(r, q), 1)).padLeft(7),
    ];
    print('r = ${r.toInt()}                ${cells.join()}');
  }

  // ---------------------------------------------------------------------
  // 2. PARTIAL DERIVATIVES: FREEZE ONE INPUT, NUDGE THE OTHER
  //
  // At r = 4, q = 300: freeze r and nudge q by h; the slope ΔL/Δq settles
  // to ∂L/∂q. Freeze q and nudge r (pretend replicas can be fractional)
  // and the slope settles to ∂L/∂r. The curly ∂ just says "the other
  // inputs are held still".
  // ---------------------------------------------------------------------
  section('2. Partial derivatives at r = 4, q = 300');
  const r0 = 4.0, q0 = 300.0;
  print('L(4, 300) = ${fixed(latency(r0, q0))} ms');
  for (final h in [10.0, 1.0, 0.1, 0.001]) {
    final dq = (latency(r0, q0 + h) - latency(r0, q0)) / h;
    final dr = (latency(r0 + h / 100, q0) - latency(r0, q0)) / (h / 100);
    print(
      'nudge q by ${h.toString().padRight(5)} ΔL/Δq = ${fixed(dq).padLeft(8)}'
      '    nudge r by ${(h / 100).toString().padRight(7)} ΔL/Δr = '
      '${fixed(dr).padLeft(9)}',
    );
  }
  double latencyOf(List<double> p) => latency(p[0], p[1]);
  print(
    'partialDerivative: ∂L/∂r = ${fixed(partialDerivative(latencyOf, [r0, q0], 0))}'
    '   ∂L/∂q = ${fixed(partialDerivative(latencyOf, [r0, q0], 1))}',
  );
  final symbolic = Expr.parse('1000/(100 - q/r)').gradient();
  print('symbolic ∂L/∂q = ${symbolic['q']}');
  print('symbolic ∂L/∂r = ${symbolic['r']}');
  print(
    'evaluated at (4, 300): ∂L/∂r = '
    '${fixed(symbolic['r']!.evaluate({'r': r0, 'q': q0}))}'
    '   ∂L/∂q = ${fixed(symbolic['q']!.evaluate({'r': r0, 'q': q0}))}',
  );

  // ---------------------------------------------------------------------
  // 3. SECOND-ORDER AND MIXED PARTIALS
  //
  // f(x, y) = x³y² + e^(xy). Differentiate twice: f_xx, f_yy, and the mixed
  // ones f_xy (x first, then y) and f_yx (y first, then x). For smooth
  // functions the order never matters: f_xy = f_yx. Check it three ways.
  // ---------------------------------------------------------------------
  section('3. Second-order partials of f = x³y² + e^(xy) at (1, 0.5)');
  double f3(List<double> p) =>
      p[0] * p[0] * p[0] * p[1] * p[1] + math.exp(p[0] * p[1]);
  final p3 = [1.0, 0.5];
  double fx(List<double> p) => partialDerivative(f3, p, 0);
  double fy(List<double> p) => partialDerivative(f3, p, 1);
  print(
    'nudge x, then y: f_xy ≈ ${fixed(partialDerivative(fx, p3, 1))}'
    '   nudge y, then x: f_yx ≈ ${fixed(partialDerivative(fy, p3, 0))}',
  );
  final e3 = Expr.parse('x^3*y^2 + exp(x*y)');
  final exy = e3.derivative('x').derivative('y');
  final eyx = e3.derivative('y').derivative('x');
  print('symbolic f_xy = $exy');
  print('symbolic f_yx = $eyx');
  print(
    'both evaluate to ${fixed(exy.evaluate({'x': 1, 'y': 0.5}))} and '
    '${fixed(eyx.evaluate({'x': 1, 'y': 0.5}))}',
  );
  final h3 = numericalHessian(f3, p3);
  print('numericalHessian = [${vec(h3[0])}, ${vec(h3[1])}]');

  // ---------------------------------------------------------------------
  // 4. THE TOTAL DIFFERENTIAL: ADD UP EACH INPUT'S CONTRIBUTION
  //
  // df ≈ f_x·dx + f_y·dy + …: each input's sensitivity times its nudge.
  // Power P = I²R with I = 2.0 ± 0.05 A and R = 50 ± 1 Ω. Worst case: add
  // the absolute contributions. Independent random errors: root-sum-square.
  // Cloud bill C = instances × hours × price: nudge all three at once.
  // ---------------------------------------------------------------------
  section('4. Total differential: error propagation');
  double power(List<double> p) => p[0] * p[0] * p[1];
  final ir = [2.0, 50.0];
  final dPdI = partialDerivative(power, ir, 0);
  final dPdR = partialDerivative(power, ir, 1);
  print(
    'P = ${fixed(power(ir), 1)} W   ∂P/∂I = ${fixed(dPdI, 1)} W per A   '
    '∂P/∂R = ${fixed(dPdR, 1)} W per Ω',
  );
  print(
    'contributions: from I ${fixed(dPdI * 0.05, 2)} W, from R '
    '${fixed(dPdR * 1, 2)} W',
  );
  final worst = totalDifferential(power, ir, [0.05, 1]);
  final rss = math.sqrt(math.pow(dPdI * 0.05, 2) + math.pow(dPdR * 1, 2));
  print(
    'worst case dP = ${fixed(worst, 2)} W   actual P(2.05, 51) − P(2, 50) = '
    '${fixed(power([2.05, 51]) - power(ir), 4)} W',
  );
  print('root-sum-square (independent errors) = ${fixed(rss, 2)} W');
  double bill(List<double> p) => p[0] * p[1] * p[2];
  final plan = [12.0, 720.0, 0.10];
  final change = [1.0, -10.0, 0.005];
  print(
    'bill = 12 × 720 h × \$0.10 = \$${fixed(bill(plan), 2)}   '
    'dC ≈ \$${fixed(totalDifferential(bill, plan, change), 2)}   '
    'actual change = \$${fixed(bill([13, 710, 0.105]) - bill(plan), 2)}',
  );

  // ---------------------------------------------------------------------
  // 5. THE CHAIN RULE: EVERY INPUT MOVES OVER TIME
  //
  // Traffic ramps up, q(t) = 300 + 20t, while the autoscaler adds replicas,
  // r(t) = 4 + 0.1t (t in minutes). dL/dt = L_r·dr/dt + L_q·dq/dt: each
  // input's effect, times how fast that input is moving.
  // ---------------------------------------------------------------------
  section('5. Chain rule: dL/dt = L_r·dr/dt + L_q·dq/dt');
  final lr = partialDerivative(latencyOf, [r0, q0], 0);
  final lq = partialDerivative(latencyOf, [r0, q0], 1);
  print(
    'L_r·dr/dt = ${fixed(lr)} × 0.1 = ${fixed(lr * 0.1)}   '
    'L_q·dq/dt = ${fixed(lq)} × 20 = ${fixed(lq * 20)}',
  );
  print('chain rule total dL/dt = ${fixed(lr * 0.1 + lq * 20)} ms per minute');
  double overTime(double t) => latency(4 + 0.1 * t, 300 + 20 * t);
  print(
    'direct check: slope of L(r(t), q(t)) at t = 0 = '
    '${fixed(centralDifference(overTime, 0))} ms per minute',
  );
  print(
    'break-even replica rate: dr/dt = ${fixed(lq * 20)} / ${fixed(-lr)} = '
    '${fixed(lq * 20 / -lr)} replicas per minute',
  );

  // ---------------------------------------------------------------------
  // 6. THE GRADIENT: STEEPEST UPHILL
  //
  // loss(w1, w2) = (w1 − 3)² + 4(w2 + 1)². ∇loss = (∂/∂w1, ∂/∂w2) is an
  // arrow. Walk a tiny step in each compass direction and measure the
  // slope: the biggest slope is along ∇loss, and equals its length |∇loss|.
  // ---------------------------------------------------------------------
  section('6. The gradient points uphill');
  double loss(List<double> w) =>
      math.pow(w[0] - 3, 2) + 4 * math.pow(w[1] + 1, 2).toDouble();
  final w0 = [0.0, 0.0];
  final g0 = gradient(loss, w0);
  final gLen = math.sqrt(g0[0] * g0[0] + g0[1] * g0[1]);
  print(
    'loss(0, 0) = ${fixed(loss(w0), 1)}   ∇loss = ${vec(g0, 2)}   '
    '|∇loss| = ${fixed(gLen, 2)}',
  );
  final gAngle = math.atan2(g0[1], g0[0]) * 180 / math.pi;
  for (final deg in [0.0, 45, 90, gAngle, 135, 180, 270]) {
    final a = deg * math.pi / 180;
    const step = 1e-6;
    final slope =
        (loss([step * math.cos(a), step * math.sin(a)]) - loss(w0)) / step;
    final mark = deg == gAngle ? '   <- direction of ∇loss' : '';
    print(
      'direction ${fixed(deg, 2).padLeft(6)}°  slope = '
      '${fixed(slope, 2).padLeft(6)}$mark',
    );
  }
  final symbolicGrad = Expr.parse('(w1 - 3)^2 + 4*(w2 + 1)^2').gradient();
  print('symbolic ∇loss = $symbolicGrad');

  // ---------------------------------------------------------------------
  // 7. GRADIENT DESCENT
  //
  // Step against the arrow: w ← w − η·∇loss, with learning rate η = 0.1.
  // ---------------------------------------------------------------------
  section('7. Gradient descent on the loss surface');
  var w = [0.0, 0.0];
  for (var i = 0; i <= 40; i++) {
    if ([0, 1, 2, 3, 5, 10, 20, 40].contains(i)) {
      print(
        'step ${i.toString().padLeft(2)}: w = ${vec(w)}   '
        'loss = ${fixed(loss(w), 6)}',
      );
    }
    final g = gradient(loss, w);
    w = [w[0] - 0.1 * g[0], w[1] - 0.1 * g[1]];
  }
  final best = gradientDescent(loss, [0, 0], learningRate: 0.1);
  print(
    'gradientDescent: w = ${vec(best.x)} after '
    '${best.iterations} iterations',
  );

  // ---------------------------------------------------------------------
  // 8. STATIONARY POINTS AND THE HESSIAN TEST
  //
  // f(x, y) = x³ − 3x − y³ + 12y. ∇f = (3x² − 3, 12 − 3y²) = 0 at x = ±1,
  // y = ±2. The Hessian holds the curvatures; in 2D the test is
  //   D = f_xx·f_yy − f_xy²
  //   D > 0, f_xx > 0: minimum   D > 0, f_xx < 0: maximum
  //   D < 0: saddle              D = 0: inconclusive
  // ---------------------------------------------------------------------
  section('8. Classifying stationary points with the Hessian');
  double f8(List<double> p) =>
      math.pow(p[0], 3) - 3 * p[0] - math.pow(p[1], 3) + 12 * p[1];
  print('symbolic ∇f = ${Expr.parse('x^3 - 3*x - y^3 + 12*y').gradient()}');
  print('point       f_xx     f_yy     f_xy        D   f      kind');
  for (final p in [
    [1.0, 2.0],
    [1.0, -2.0],
    [-1.0, 2.0],
    [-1.0, -2.0],
  ]) {
    final h = numericalHessian(f8, p);
    final d = h[0][0] * h[1][1] - h[0][1] * h[0][1];
    print(
      '(${fixed(p[0], 0).padLeft(2)}, ${fixed(p[1], 0).padLeft(2)})  '
      '${fixed(h[0][0], 2).padLeft(7)}  ${fixed(h[1][1], 2).padLeft(7)}  '
      '${fixed(h[0][1], 2).padLeft(7)}  ${fixed(d, 1).padLeft(7)}  '
      '${fixed(f8(p), 0).padLeft(3)}    ${classifyStationaryPoint(f8, p).name}',
    );
  }
  final origin = [0.0, 0.0];
  final examples = <String, MultivariateFunction>{
    'x² + y²  (bowl)': (p) => p[0] * p[0] + p[1] * p[1],
    '−x² − y² (dome)': (p) => -p[0] * p[0] - p[1] * p[1],
    'x² − y²  (Pringle)': (p) => p[0] * p[0] - p[1] * p[1],
    'x⁴ + y⁴  (flat bowl)': (p) =>
        math.pow(p[0], 4) + math.pow(p[1], 4).toDouble(),
  };
  examples.forEach((label, fn) {
    final h = numericalHessian(fn, origin);
    final d = h[0][0] * h[1][1] - h[0][1] * h[0][1];
    print(
      '${label.padRight(20)} at (0, 0): D = ${fixed(d, 4).padLeft(7)}  '
      '${classifyStationaryPoint(fn, origin).name}',
    );
  });
  double f3d(List<double> p) =>
      p[0] * p[0] + p[1] * p[1] - p[2] * p[2] + p[0] * p[1];
  print(
    '3D: x² + y² − z² + xy at (0, 0, 0): '
    '${classifyStationaryPoint(f3d, [0, 0, 0]).name}',
  );

  // ---------------------------------------------------------------------
  // 9. SADDLE POINTS SLOW TRAINING
  //
  // loss(x, y) = x² + y⁴/4 − y²/2 has a saddle at (0, 0) and two valleys
  // at y = ±1. Gradient descent started almost exactly on the ridge
  // (y tiny) creeps for a long time with a near-zero gradient before it
  // rolls off. That plateau looks like "training has converged".
  // ---------------------------------------------------------------------
  section('9. A saddle point stalls gradient descent');
  double saddleLoss(List<double> p) =>
      p[0] * p[0] + math.pow(p[1], 4) / 4 - p[1] * p[1] / 2;
  print('(0, 0) is a ${classifyStationaryPoint(saddleLoss, origin).name}');
  for (final y0 in [0.1, 1e-3, 1e-6]) {
    var p = [1.0, y0];
    var steps = 0;
    var plateau = double.infinity;
    while (p[1].abs() < 0.99 && steps < 10000) {
      final g = gradient(saddleLoss, p);
      if (steps == 30) plateau = math.sqrt(g[0] * g[0] + g[1] * g[1]);
      p = [p[0] - 0.1 * g[0], p[1] - 0.1 * g[1]];
      steps++;
    }
    final plateauText = plateau.isFinite
        ? '|∇| at step 30 = ${plateau.toStringAsExponential(1)}'
        : 'reached the valley before step 30';
    print(
      'start y = ${y0.toString().padRight(8)} steps to reach the valley '
      '= ${steps.toString().padLeft(3)}   $plateauText',
    );
  }

  // ---------------------------------------------------------------------
  // 10. DOUBLE INTEGRALS AS NESTED LOOPS
  //
  // A metal plate 2 m × 1 m with temperature T(x, y) = 20 + 5x + 3y² °C.
  // ∬ T dA = Σ over a grid of tiny cells of T(cell centre) × cell area.
  // Average temperature = ∬ T dA / area. Then the library's
  // doubleIntegral: users per km² ρ(x, y) = 50 + 100xy over a 4 km × 3 km
  // city gives the total user count.
  // ---------------------------------------------------------------------
  section('10. Double integrals: nested loops over a grid');
  double temp(double x, double y) => 20 + 5 * x + 3 * y * y;
  for (final n in [2, 10, 100, 1000]) {
    final dx = 2 / n, dy = 1 / n;
    var sum = 0.0;
    for (var i = 0; i < n; i++) {
      for (var j = 0; j < n; j++) {
        sum += temp((i + 0.5) * dx, (j + 0.5) * dy) * dx * dy;
      }
    }
    print(
      '${n.toString().padLeft(4)} × ${n.toString().padRight(4)} cells: '
      '∬ T dA = ${fixed(sum, 6)}   average = ${fixed(sum / 2, 6)} °C',
    );
  }
  final plate = doubleIntegral(temp, 0, 2, (_) => 0, (_) => 1);
  print(
    'doubleIntegral: ∬ T dA = ${fixed(plate, 6)}   '
    'average = ${fixed(plate / 2, 6)} °C',
  );
  final users = doubleIntegral(
    (x, y) => 50 + 100 * x * y,
    0,
    4,
    (_) => 0,
    (_) => 3,
  );
  print('users over the 4 km × 3 km city = ${fixed(users, 4)}');

  // ---------------------------------------------------------------------
  // 11. ORDER OF INTEGRATION
  //
  // Region: the triangle 0 ≤ y ≤ x ≤ 1 (think "second event after the
  // first"). Integrate f = xy. Inner loop over y from 0 to x, or inner
  // loop over x from y to 1: different bounds, same region, same total.
  // ---------------------------------------------------------------------
  section('11. Order of integration on the triangle 0 ≤ y ≤ x ≤ 1');
  final yFirst = doubleIntegral((x, y) => x * y, 0, 1, (_) => 0, (x) => x);
  final xFirst = doubleIntegral((y, x) => x * y, 0, 1, (y) => y, (_) => 1);
  print('y inside, x outside: ${fixed(yFirst, 10)}');
  print('x inside, y outside: ${fixed(xFirst, 10)}');
  print('exact 1/8          = ${fixed(1 / 8, 10)}');

  // ---------------------------------------------------------------------
  // 12. TRIPLE INTEGRALS: MASS OF A VOLUME
  //
  // A tank of coolant 2 m × 1 m × 3 m deep. Density grows with depth z:
  // ρ = 1000 + 50z kg/m³. ∭ 1 dV = volume; ∭ ρ dV = mass.
  // ---------------------------------------------------------------------
  section('12. Triple integrals: volume and mass of a tank');
  final volume = tripleIntegral((x, y, z) => 1, 0, 2, 0, 1, 0, 3);
  final mass = tripleIntegral((x, y, z) => 1000 + 50 * z, 0, 2, 0, 1, 0, 3);
  print(
    'volume = ${fixed(volume, 6)} m³   mass = ${fixed(mass, 6)} kg   '
    'average density = ${fixed(mass / volume, 6)} kg/m³',
  );

  // ---------------------------------------------------------------------
  // 13. EXERCISE ANSWERS (see the end of doc/multivariable-calculus.md)
  // ---------------------------------------------------------------------
  section('13. Exercise answers');
  double cost(List<double> p) => 0.12 * p[0] * p[1];
  print(
    'E1  ∂C/∂n = ${fixed(partialDerivative(cost, [10, 500], 0), 4)}   '
    '∂C/∂h = ${fixed(partialDerivative(cost, [10, 500], 1), 4)}',
  );
  double e2(List<double> p) => p[0] * p[0] * p[1] + 3 * p[1];
  double e2x(List<double> p) => partialDerivative(e2, p, 0);
  double e2y(List<double> p) => partialDerivative(e2, p, 1);
  print(
    'E2  f_x = ${fixed(e2x([2, 1]))}   f_y = ${fixed(e2y([2, 1]))}   '
    'f_xy = ${fixed(partialDerivative(e2x, [2, 1], 1))}   '
    'f_yx = ${fixed(partialDerivative(e2y, [2, 1], 0))}',
  );
  double throughput(List<double> p) => p[0] / p[1];
  print(
    'E3  T = ${fixed(throughput([1200, 8]), 1)} MB/s   worst-case dT = '
    '${fixed(totalDifferential(throughput, [1200, 8], [10, -0.1]), 4)} MB/s',
  );
  double area(double t) => (800 + 40 * t) * (600 + 30 * t);
  print(
    'E4  dA/dt at t = 0: chain rule = ${600 * 40 + 800 * 30} px²/s   '
    'direct = ${fixed(centralDifference(area, 0), 2)} px²/s',
  );
  double e5(List<double> p) => 3 * p[0] + 4 * p[1] * p[1];
  final g5 = gradient(e5, [1, 1]);
  print(
    'E5  ∇f(1, 1) = ${vec(g5)}   steepest slope |∇f| = '
    '${fixed(math.sqrt(g5[0] * g5[0] + g5[1] * g5[1]))}',
  );
  double e6(List<double> p) =>
      p[0] * p[0] + p[0] * p[1] + p[1] * p[1] - 3 * p[0];
  final min6 = gradientDescent(e6, [0, 0]);
  print(
    'E6  stationary point ${vec(min6.x)}   f = ${fixed(min6.value)}   '
    '${classifyStationaryPoint(e6, [2, -1]).name}',
  );
  double e7(List<double> p) => p[0] * p[1] + 2;
  final h7 = numericalHessian(e7, origin);
  print(
    'E7  D = ${fixed(h7[0][0] * h7[1][1] - h7[0][1] * h7[0][1])}   '
    '${classifyStationaryPoint(e7, origin).name}',
  );
  final average8 = doubleIntegral((x, y) => x * y, 0, 2, (_) => 0, (_) => 3);
  final mass8 = tripleIntegral((x, y, z) => 1 + x * y * z, 0, 2, 0, 2, 0, 2);
  print(
    'E8  ∬ xy dA = ${fixed(average8)}   average = ${fixed(average8 / 6)}'
    '   mass of the cube = ${fixed(mass8)} kg',
  );
}
