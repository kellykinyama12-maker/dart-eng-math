// Differential equations for programmers.
//
// Run with: dart run bin/differential_equations_intuition.dart
// Longer write-up: doc/differential-equations.md
//
// THE ONE-LINE VERSION
// A differential equation is the update rule of a game loop written without
// the loop: "how fast is the state changing, given the state right now?"
// Solving it means finding the whole history that obeys the rule, starting
// from a known first value (the initial condition). When algebra can't do
// it, run the loop with small steps (Euler, or better, RK4).
//
// SECTIONS
//   1. A rule for change: the game-loop view.
//   2. Checking a candidate answer is just plugging it in.
//   3. Slope fields: arrows telling you which way to go.
//   4. A family of solutions; the initial condition picks one.
//   5. Separable equations: cooling a server room, draining a reservoir.
//   6. Linear first-order: an EWMA filter chasing a traffic ramp.
//   7. Homogeneous first-order: substitute y = v·x.
//   8. Euler's error vs RK4's error.
//   9. Second order: the three cases of the characteristic equation.
//  10. Forcing: constant and sinusoidal inputs.
//  11. Simultaneous equations: a two-stage job pipeline.
//  12. Exercise answers.
import 'dart:math' as math;

import 'package:dart_eng_math/dart_eng_math.dart';

void section(String title) => print('\n=== $title ===');

String fixed(num x, [int digits = 4]) => x.toStringAsFixed(digits);

void main() {
  // ---------------------------------------------------------------------
  // 1. A RULE FOR CHANGE
  //
  // Server room at 35 °C, air conditioning holds the air at 20 °C. Each
  // minute the room loses 10% of its excess heat:
  //     dT/dt = −0.1·(T − 20),   T(0) = 35.
  // The obvious program: next = current + rate(current) · dt.
  // ---------------------------------------------------------------------
  section('1. A rule for change: the game loop');
  double coolingRate(double t, double temp) => -0.1 * (temp - 20);
  var temp = 35.0;
  for (var minute = 0; minute <= 10; minute++) {
    if (minute <= 3 || minute == 10) {
      print(
        'minute ${minute.toString().padLeft(2)}  T = ${fixed(temp)}'
        '  rate = ${fixed(coolingRate(minute.toDouble(), temp))} °C/min',
      );
    }
    if (minute < 10) temp += coolingRate(minute.toDouble(), temp) * 1.0;
  }

  // ---------------------------------------------------------------------
  // 2. CHECKING A CANDIDATE
  //
  // Claim: T(t) = 20 + 15e^(−0.1t) obeys the rule. Measure its slope with
  // a tiny central difference and compare with what the rule demands.
  // ---------------------------------------------------------------------
  section('2. Checking a candidate: plug it in');
  double candidate(double t) => 20 + 15 * math.exp(-0.1 * t);
  const tiny = 1e-5;
  for (final t in [0.0, 5.0, 20.0]) {
    final slope = (candidate(t + tiny) - candidate(t - tiny)) / (2 * tiny);
    print(
      't = ${t.toStringAsFixed(0).padLeft(2)}  T = ${fixed(candidate(t))}'
      '  measured slope = ${fixed(slope)}'
      '  rule −0.1(T − 20) = ${fixed(coolingRate(t, candidate(t)))}',
    );
  }

  // ---------------------------------------------------------------------
  // 3. SLOPE FIELD
  //
  // dy/dt = t − y: a filter output y chasing an input that ramps up as t.
  // At every grid point draw a character showing the slope there:
  //   '-' flat, '/' rising, '\' falling, '|' steep.
  // Any solution curve must follow the arrows.
  // ---------------------------------------------------------------------
  section('3. Slope field for dy/dt = t − y');
  String arrow(double m) {
    if (m.abs() < 0.3) return '-';
    if (m > 2.5 || m < -2.5) return '|';
    return m > 0 ? '/' : r'\';
  }

  for (var row = 0; row <= 8; row++) {
    final y = 3 - 0.5 * row;
    final cells = [for (var col = 0; col <= 8; col++) arrow(0.5 * col - y)];
    print('y = ${y.toStringAsFixed(1).padLeft(4)} | ${cells.join(' ')}');
  }
  print('         +------------------');
  print('       t = 0   1   2   3   4');

  // ---------------------------------------------------------------------
  // 4. A FAMILY OF SOLUTIONS
  //
  // Every T = 20 + C·e^(−0.1t) obeys dT/dt = −0.1(T − 20), whatever C is.
  // C is the "how far from 20 did we start" dial. T(0) = 35 forces C = 15.
  // ---------------------------------------------------------------------
  section('4. One rule, many curves: T = 20 + C·e^(−0.1t)');
  print('     C |  t=0      t=5      t=10     t=30');
  for (final c in [-10.0, 0.0, 15.0, 30.0]) {
    final values = [
      for (final t in [0.0, 5.0, 10.0, 30.0])
        fixed(20 + c * math.exp(-0.1 * t)).padLeft(8),
    ];
    print('${c.toStringAsFixed(0).padLeft(6)} | ${values.join(' ')}');
  }
  print('initial condition T(0) = 35 → 20 + C = 35 → C = 15');

  // ---------------------------------------------------------------------
  // 5. SEPARABLE EQUATIONS
  //
  // Cooling: dT/(T − 20) = −0.1 dt → ln|T − 20| = −0.1t + c
  //          → T = 20 + 15e^(−0.1t).
  // Reservoir draining through a hole: dV/dt = −2√V, V(0) = 400 litres.
  //          dV/√V = −2 dt → 2√V = −2t + c → √V = 20 − t → V = (20 − t)².
  // ---------------------------------------------------------------------
  section('5. Separable: separate and integrate');
  print(
    'cooling formula T(10) = ${fixed(candidate(10))}'
    '   1-minute loop from section 1 gave ${fixed(temp)}',
  );
  print(
    'time to reach 25 °C: 15e^(−0.1t) = 5 → t = 10·ln 3 = '
    '${fixed(10 * math.log(3))} min',
  );
  final reservoir = solveOde((t, v) => -2 * math.sqrt(v), 0, 400, 0.01, 1500);
  for (final i in [500, 1000, 1500]) {
    final (t, v) = reservoir[i];
    print(
      't = ${t.toStringAsFixed(0).padLeft(2)}  RK4 V = ${fixed(v)}'
      '   formula (20 − t)² = ${fixed(math.pow(20 - t, 2))}',
    );
  }
  print('empty when √V = 0 → t = 20 (a finite time, unlike cooling)');

  // ---------------------------------------------------------------------
  // 6. LINEAR FIRST ORDER, INTEGRATING FACTOR
  //
  // EWMA / RC filter with time constant τ = 2 s smoothing a request rate
  // x(t) = 10 + 2t that ramps up:
  //     dy/dt + 0.5y = 0.5(10 + 2t),  y(0) = 10.
  // Multiply by e^(0.5t): (y·e^(0.5t))' = (5 + t)e^(0.5t). Integrate:
  //     y = 2t + 6 + 4e^(−0.5t).
  // The smoothed value lags the ramp by slope × τ = 2 × 2 = 4.
  // ---------------------------------------------------------------------
  section('6. Integrating factor: an EWMA chasing a ramp');
  double input(double t) => 10 + 2 * t;
  double filtered(double t) => 2 * t + 6 + 4 * math.exp(-0.5 * t);
  final ewma = solveOde((t, y) => 0.5 * (input(t) - y), 0, 10, 0.01, 1000);
  for (final i in [0, 200, 500, 1000]) {
    final (t, y) = ewma[i];
    print(
      't = ${t.toStringAsFixed(0).padLeft(2)}  input ${fixed(input(t), 2)}'
      '  RK4 ${fixed(y)}  formula ${fixed(filtered(t))}'
      '  lag ${fixed(input(t) - y)}',
    );
  }

  // ---------------------------------------------------------------------
  // 7. HOMOGENEOUS FIRST ORDER
  //
  // dy/dx = (x + y)/x = 1 + y/x depends only on the ratio v = y/x.
  // Put y = v·x, so dy/dx = v + x·dv/dx:  v + x·v' = 1 + v → v' = 1/x
  //   → v = ln x + C → y = x·ln x + C·x.   y(1) = 2 → C = 2.
  // ---------------------------------------------------------------------
  section('7. Homogeneous: substitute y = v·x');
  final homogeneous = solveOde((x, y) => 1 + y / x, 1, 2, 0.001, 2000);
  for (final i in [1000, 2000]) {
    final (x, y) = homogeneous[i];
    print(
      'x = ${x.toStringAsFixed(1)}  RK4 y = ${fixed(y)}'
      '   formula x·ln x + 2x = ${fixed(x * math.log(x) + 2 * x)}',
    );
  }

  // ---------------------------------------------------------------------
  // 8. EULER VS RK4
  //
  // Same cooling problem, solved to t = 10 with different step sizes.
  // Euler's error halves when h halves (error ∝ h). RK4 samples the slope
  // four times per step and its error drops 16× (error ∝ h⁴).
  // ---------------------------------------------------------------------
  section('8. Euler vs RK4 on the cooling problem, error at t = 10');
  final exact10 = candidate(10);
  print('exact T(10) = ${fixed(exact10, 8)}');
  print('     h |   Euler error   RK4 error');
  for (final h in [1.0, 0.5, 0.25, 0.1]) {
    final steps = (10 / h).round();
    final euler = solveOde(coolingRate, 0, 35, h, steps, step: eulerStep);
    final rk4 = solveOde(coolingRate, 0, 35, h, steps);
    final eulerError = (euler.last.$2 - exact10).abs();
    final rk4Error = (rk4.last.$2 - exact10).abs();
    print(
      '${h.toString().padLeft(6)} | ${eulerError.toStringAsExponential(3).padLeft(12)}'
      '  ${rk4Error.toStringAsExponential(3).padLeft(10)}',
    );
  }

  // ---------------------------------------------------------------------
  // 9. SECOND ORDER, CONSTANT COEFFICIENTS
  //
  // a·y'' + b·y' + c·y = 0. Try y = e^(rt): every derivative multiplies
  // by r, so (a·r² + b·r + c)·e^(rt) = 0 → a·r² + b·r + c = 0.
  // The roots decide the shape. Start every case at y(0) = 1, y'(0) = 0
  // (an autoscaler displaced by one unit of load, then released).
  // ---------------------------------------------------------------------
  section('9. Second order: three cases of a·r² + b·r + c = 0');
  final cases = <(String, List<num>, double Function(double))>[
    (
      'real distinct',
      [1, 5, 6],
      (t) => 3 * math.exp(-2 * t) - 2 * math.exp(-3 * t),
    ),
    ('repeated', [1, 4, 4], (t) => (1 + 2 * t) * math.exp(-2 * t)),
    (
      'complex',
      [1, 2, 10],
      (t) => math.exp(-t) * (math.cos(3 * t) + math.sin(3 * t) / 3),
    ),
  ];
  for (final (name, k, formula) in cases) {
    final a = k[0], b = k[1], c = k[2];
    final disc = b * b - 4 * a * c;
    final String roots;
    if (disc > 0) {
      roots =
          'r = ${fixed((-b + math.sqrt(disc)) / (2 * a), 1)}, '
          '${fixed((-b - math.sqrt(disc)) / (2 * a), 1)}';
    } else if (disc == 0) {
      roots = 'r = ${fixed(-b / (2 * a), 1)} (twice)';
    } else {
      roots =
          'r = ${fixed(-b / (2 * a), 1)} ± ${fixed(math.sqrt(-disc) / (2 * a), 1)}i';
    }
    final library = solveLinearOde(k, [1, 0]);
    print('$name: y″ + ${k[1]}y′ + ${k[2]}y = 0   b² − 4ac = $disc   $roots');
    print('  solveLinearOde: y(t) = $library');
    print(
      '  y(1): formula ${fixed(formula(1))}'
      '  library ${fixed(library.evaluate({'t': 1}))}',
    );
  }

  // ---------------------------------------------------------------------
  // 10. FORCING
  //
  // y'' + 2y' + 10y = 20 (a constant push): try y_p = A → 10A = 20 → A = 2.
  // y'' + 2y' + 10y = 10 sin t: try y_p = A cos t + B sin t and match the
  // cos and sin parts: 9A + 2B = 0, 9B − 2A = 10 → A = −4/17, B = 18/17.
  // Full solution = particular + decaying homogeneous part; after the
  // transient dies, only y_p is left.
  // ---------------------------------------------------------------------
  section('10. Forcing: what is left after the transient dies');
  final pushed = solveLinearOde(
    [1, 2, 10],
    [0, 0],
    forcing: Expr.parse('20').laplace(),
  );
  print('constant push 20: y(t) = $pushed');
  print('  y(10) = ${fixed(pushed.evaluate({'t': 10}))}   particular y_p = 2');
  final shaken = solveLinearOde(
    [1, 2, 10],
    [0, 0],
    forcing: Expr.parse('10*sin(t)').laplace(),
  );
  double steady(double t) => (-4 * math.cos(t) + 18 * math.sin(t)) / 17;
  print('sinusoidal push 10·sin t:');
  for (final t in [1.0, 15.0, 20.0]) {
    print(
      '  t = ${t.toStringAsFixed(0).padLeft(2)}'
      '  full y = ${fixed(shaken.evaluate({'t': t}))}'
      '  y_p = ${fixed(steady(t))}',
    );
  }
  print(
    '  steady amplitude √(A² + B²) = √340/17 = ${fixed(math.sqrt(340) / 17)}',
  );

  // ---------------------------------------------------------------------
  // 11. SIMULTANEOUS EQUATIONS
  //
  // Stage A holds 1000 jobs and hands them to stage B at rate 0.5·A;
  // B finishes them at rate 0.2·B:
  //     dA/dt = −0.5A,   dB/dt = 0.5A − 0.2B.
  // RK4 works the same on a vector of state: every k is a vector.
  // Exact: B = (1000·0.5/0.3)(e^(−0.2t) − e^(−0.5t)).
  // ---------------------------------------------------------------------
  section('11. Simultaneous: a two-stage job pipeline');
  List<double> pipeline(List<double> s) => [
    -0.5 * s[0],
    0.5 * s[0] - 0.2 * s[1],
  ];
  List<double> add(List<double> s, List<double> k, double h) => [
    for (var i = 0; i < s.length; i++) s[i] + h * k[i],
  ];
  double exactB(double t) =>
      1000 * 0.5 / 0.3 * (math.exp(-0.2 * t) - math.exp(-0.5 * t));
  var state = [1000.0, 0.0];
  const h = 0.01;
  var peakB = 0.0, peakT = 0.0;
  for (var i = 1; i <= 1000; i++) {
    final k1 = pipeline(state);
    final k2 = pipeline(add(state, k1, h / 2));
    final k3 = pipeline(add(state, k2, h / 2));
    final k4 = pipeline(add(state, k3, h));
    state = [
      for (var j = 0; j < 2; j++)
        state[j] + h / 6 * (k1[j] + 2 * k2[j] + 2 * k3[j] + k4[j]),
    ];
    final t = i * h;
    if (state[1] > peakB) {
      peakB = state[1];
      peakT = t;
    }
    if (i % 250 == 0) {
      print(
        't = ${t.toStringAsFixed(1).padLeft(4)}  A = ${fixed(state[0], 2).padLeft(7)}'
        '  B = ${fixed(state[1], 2).padLeft(7)}  exact B = ${fixed(exactB(t), 2)}',
      );
    }
  }
  print(
    'B peaks near t = ${fixed(peakT, 2)} with ${fixed(peakB, 1)} jobs;'
    ' exact peak time ln(2.5)/0.3 = ${fixed(math.log(2.5) / 0.3, 4)}',
  );

  // ---------------------------------------------------------------------
  // 12. EXERCISE ANSWERS
  // ---------------------------------------------------------------------
  section('12. Exercise answers');
  print(
    'E2  cache warm-up h = 1 − e^(−0.2t) reaches 0.9 at t = 5·ln 10 = '
    '${fixed(5 * math.log(10))} s',
  );
  final e3 = solveOde((t, y) => -0.5 * y, 0, 8, 1, 2, step: eulerStep);
  print(
    'E3  Euler h = 1: y(1) = ${e3[1].$2}, y(2) = ${e3[2].$2}'
    '   exact y(2) = 8e^(−1) = ${fixed(8 * math.exp(-1))}',
  );
  double e4(double t) => math.exp(-t) - math.exp(-2 * t);
  final e4Rk4 = solveOde((t, y) => math.exp(-t) - 2 * y, 0, 0, 0.01, 100);
  print(
    'E4  y = e^(−t) − e^(−2t): y(1) = ${fixed(e4(1))}'
    '  (RK4 ${fixed(e4Rk4.last.$2)}),  peak at t = ln 2 = ${fixed(math.ln2)}'
    ' with y = ${fixed(e4(math.ln2))}',
  );
  print(
    'E5  r = −3 ± 4i: decay e^(−3t), period 2π/4 = ${fixed(2 * math.pi / 4)} s',
  );
  print('E6  repeated root when k² = 4·16 → k = ${math.sqrt(4 * 16)}');
  final e7 = solveLinearOde(
    [1, 3, 2],
    [0, 0],
    forcing: Expr.parse('10').laplace(),
  );
  print(
    'E7  y(t) = $e7   y(1) = ${fixed(e7.evaluate({'t': 1}))}'
    '   y_p = 10/2 = 5',
  );
  print(
    'E8  pipeline rates 1 and 0.5: B peaks at t = ln(1/0.5)/(1 − 0.5) = '
    '${fixed(math.log(2) / 0.5)}',
  );
}
