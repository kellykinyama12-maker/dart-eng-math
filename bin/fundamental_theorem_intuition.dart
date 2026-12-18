// The fundamental theorem of calculus for programmers.
//
// Run with: dart run bin/fundamental_theorem_intuition.dart
// Longer write-up: doc/fundamental-theorem.md
//
// THE ONE-LINE VERSION
// A car has two dials: the SPEEDOMETER (a rate) and the ODOMETER (a running
// total). The theorem says they are tied together:
//   1. The speedometer reads how fast the odometer is changing.
//   2. Distance on a trip = odometer at the end − odometer at the start.
// In code: differences and prefix sums undo each other.
//
// SECTIONS
//   1. Arrays first: prefix sums and differences undo each other.
//   2. Why the subtraction works: a telescoping sum.
//   3. Where dy/dx comes from: a difference divided by a difference.
//   4. Part 1: the slope of the running total is the rate.
//   5. Part 2: total from a to b = F(b) − F(a), and why "+ C" doesn't matter.
//   6. The library does the same with formulas.
//   7. You already use it: Prometheus counters, rate() and increase().
//   8. And again: probabilities from a CDF.
//   9. Exercise answers.
import 'dart:math' as math;

import 'package:dart_eng_math/dart_eng_math.dart';

void section(String title) => print('\n=== $title ===');

String fixed(num x, [int digits = 4]) => x.toStringAsFixed(digits);

void main() {
  // ---------------------------------------------------------------------
  // 1. ARRAYS FIRST
  //
  // speed[k]    = metres driven during second k            (the rate)
  // odometer[k] = metres driven before second k            (prefix sum)
  // Differences of the odometer give the speeds back, and a trip's distance
  // is one subtraction of two odometer readings.
  // ---------------------------------------------------------------------
  section('1. Speedometer and odometer as arrays');
  final speed = [3.0, 5.0, 8.0, 8.0, 6.0, 2.0, 0.0, 4.0];
  final odometer = [0.0];
  for (final s in speed) {
    odometer.add(odometer.last + s);
  }
  final backAgain = [
    for (var k = 0; k < speed.length; k++) odometer[k + 1] - odometer[k],
  ];
  print('speed      = $speed');
  print('odometer   = $odometer   (running total)');
  print('differences of odometer = $backAgain   (speed again)');
  var loopSum = 0.0;
  for (var k = 2; k < 6; k++) {
    loopSum += speed[k];
  }
  print(
    'distance in seconds 2..5: loop over speeds = $loopSum, '
    'odometer[6] − odometer[2] = ${odometer[6] - odometer[2]}',
  );

  // ---------------------------------------------------------------------
  // 2. WHY THE SUBTRACTION WORKS: TELESCOPING
  //
  //   (F1 − F0) + (F2 − F1) + (F3 − F2) + … + (Fn − Fn−1)
  // Every middle value appears once with + and once with −, so all that
  // survives is Fn − F0. That is the whole proof of the theorem.
  // ---------------------------------------------------------------------
  section('2. Telescoping: the middle cancels');
  final f = [10.0, 13.0, 11.0, 20.0, 26.0];
  final pieces = [for (var k = 1; k < f.length; k++) f[k] - f[k - 1]];
  print('F = $f');
  print('steps F[k] − F[k−1] = $pieces');
  print(
    'sum of steps = ${pieces.reduce((a, b) => a + b)}   '
    'last − first = ${f.last - f.first}',
  );

  // ---------------------------------------------------------------------
  // 3. WHERE dy/dx COMES FROM
  //
  // Δ (capital delta) means "change in". The slope between two points is
  // Δy/Δx. Shrink Δx and the slope settles to one number: the derivative,
  // written dy/dx (d = a "tiny Δ") or f'(x). For y = x³ at x = 2 it is 12.
  // ---------------------------------------------------------------------
  section('3. dy/dx is Δy/Δx with a tiny Δx');
  double cube(double x) => x * x * x;
  for (final dx in [1.0, 0.1, 0.01, 0.001, 0.0001]) {
    final dy = cube(2 + dx) - cube(2);
    print(
      'Δx = ${dx.toString().padRight(6)}  Δy = ${fixed(dy, 6).padLeft(10)}'
      '  Δy/Δx = ${fixed(dy / dx, 6)}',
    );
  }

  // ---------------------------------------------------------------------
  // 4. PART 1: THE RUNNING TOTAL'S SLOPE IS THE RATE
  //
  // A(x) = ∫₀ˣ r(t) dt is the running total up to x. Extend x by a sliver h
  // and you add about r(x)·h more, so ΔA/Δx ≈ r(x). The running total
  // grows exactly as fast as the rate says.
  // ---------------------------------------------------------------------
  section('4. Part 1: slope of the running total = the rate');
  double rate(double t) => 2 + math.sin(t); // e.g. requests per ms
  double runningTotal(double x) {
    const steps = 100000;
    final dt = x / steps;
    var total = 0.0;
    for (var i = 0; i < steps; i++) {
      total += rate((i + 0.5) * dt) * dt;
    }
    return total;
  }

  for (final x in [1.0, 2.0, 4.0]) {
    const h = 1e-3;
    final slope = (runningTotal(x + h) - runningTotal(x - h)) / (2 * h);
    print(
      'x = $x  A(x) = ${fixed(runningTotal(x))}  slope of A = '
      '${fixed(slope)}  rate r(x) = ${fixed(rate(x))}',
    );
  }

  // ---------------------------------------------------------------------
  // 5. PART 2: TOTAL = F(b) − F(a)
  //
  // Rate r(t) = 3t². A function whose slope is 3t² is F(t) = t³ (check:
  // section 3 found slope 12 = 3·2² at t = 2). Total from 1 to 2:
  //   loop:        Σ r(t)·dt with shrinking dt
  //   shortcut:    F(2) − F(1) = 8 − 1 = 7
  // Adding any constant C to F (starting the odometer at 100 instead of 0)
  // cancels in the subtraction.
  // ---------------------------------------------------------------------
  section('5. Part 2: ∫₁² 3t² dt = F(2) − F(1) = 7');
  for (final dt in [0.1, 0.01, 0.001]) {
    var total = 0.0;
    for (var t = 1.0; t < 2 - dt / 2; t += dt) {
      total += 3 * t * t * dt;
    }
    print('loop with dt = ${dt.toString().padRight(5)} -> ${fixed(total, 6)}');
  }
  double antiderivative(double t) => t * t * t;
  print(
    'F(2) − F(1)               -> ${antiderivative(2) - antiderivative(1)}',
  );
  for (final c in [0.0, 100.0, -42.0]) {
    double shifted(double t) => antiderivative(t) + c;
    print(
      'with C = ${c.toString().padLeft(5)}: (F + C)(2) − (F + C)(1) = '
      '${shifted(2) - shifted(1)}',
    );
  }

  // ---------------------------------------------------------------------
  // 6. THE LIBRARY, WITH FORMULAS
  // ---------------------------------------------------------------------
  section('6. Expr.antiderivative and definiteIntegral');
  final r = Expr.parse('3*t^2');
  final big = r.antiderivative('t');
  print(
    'rate r(t) = $r   antiderivative F(t) = $big   F′(t) = '
    '${big.derivative('t')}',
  );
  print('definiteIntegral from 1 to 2 = ${r.definiteIntegral('t', 1, 2)}');

  // ---------------------------------------------------------------------
  // 7. PROMETHEUS COUNTERS
  //
  // http_requests_total is an odometer: it only goes up. rate() is the
  // speedometer (Δcounter/Δtime). increase(x[window]) is the trip
  // distance: counter(end) − counter(start). No need to keep every event.
  // ---------------------------------------------------------------------
  section('7. Prometheus: counter = odometer, rate() = speedometer');
  final random = math.Random(7);
  final counter = <int>[0]; // scraped once a minute
  for (var minute = 1; minute <= 60; minute++) {
    final perMinute = 100 + 60 * math.sin(minute / 10) + random.nextInt(20);
    counter.add(counter.last + perMinute.round());
  }
  final events = [for (var m = 1; m <= 60; m++) counter[m] - counter[m - 1]];
  final from = 15, to = 45;
  print(
    'increase over minutes $from..$to: counter[$to] − counter[$from] = '
    '${counter[to] - counter[from]}   summing per-minute events = '
    '${events.sublist(from, to).reduce((a, b) => a + b)}',
  );
  print(
    'rate at minute 30 ≈ (counter[31] − counter[29]) / 2 = '
    '${(counter[31] - counter[29]) / 2} requests/min',
  );

  // ---------------------------------------------------------------------
  // 8. PROBABILITY: CDF(b) − CDF(a)
  //
  // A density says how likely each moment is (a rate); the CDF is its
  // running total. P(a < T < b) = CDF(b) − CDF(a). Here: time until the
  // next request with an average of 2 per second, density 2e^(−2t),
  // CDF 1 − e^(−2t).
  // ---------------------------------------------------------------------
  section('8. Probability: P(a < T < b) = CDF(b) − CDF(a)');
  double density(double t) => 2 * math.exp(-2 * t);
  double cdf(double t) => 1 - math.exp(-2 * t);
  const a = 0.25, b = 1.0;
  const steps = 100000;
  const dt = (b - a) / steps;
  var area = 0.0;
  for (var i = 0; i < steps; i++) {
    area += density(a + (i + 0.5) * dt) * dt;
  }
  print(
    'area under the density from $a to $b = ${fixed(area, 6)}   '
    'CDF(b) − CDF(a) = ${fixed(cdf(b) - cdf(a), 6)}',
  );

  // ---------------------------------------------------------------------
  // 9. EXERCISE ANSWERS (doc/fundamental-theorem.md, "Exercises")
  // ---------------------------------------------------------------------
  section('9. Exercise answers');

  // Ex 1: prefix sums over daily sign-ups.
  final signups = [12, 7, 9, 15, 4, 11, 8];
  final prefix = [0];
  for (final s in signups) {
    prefix.add(prefix.last + s);
  }
  print('Ex 1: prefix = $prefix');
  print(
    '      days 2..5: prefix[6] − prefix[2] = ${prefix[6] - prefix[2]}   '
    'loop = ${signups.sublist(2, 6).reduce((a, b) => a + b)}',
  );

  // Ex 2: a counter read twice, 30 minutes apart.
  const at1000 = 1200, at1030 = 4800;
  print(
    'Ex 2: increase = ${at1030 - at1000}   '
    'average rate = ${(at1030 - at1000) / (30 * 60)} requests/s',
  );

  // Ex 3: energy from a power draw that ramps up, P(t) = 2 + 0.5t kW.
  final power = Expr.parse('2 + 0.5*t');
  print(
    'Ex 3: F(t) = ${power.antiderivative('t')}   F(4) − F(0) = '
    '${power.definiteIntegral('t', 0, 4)} kWh   loop with dt = 0.1: '
    '${fixed(riemannSum((t) => 2 + 0.5 * t, 0, 4, 40, rule: RiemannRule.left), 2)} kWh',
  );

  // Ex 4: displacement vs distance for v(t) = 3t² − 12.
  double position(double t) => t * t * t - 12 * t;
  final displacement = position(3) - position(0);
  final distance =
      (position(2) - position(0)).abs() + (position(3) - position(2)).abs();
  print('Ex 4: displacement = $displacement m   distance = $distance m');

  // Ex 5: Part 1 with no formula for F: d/dx ∫₀ˣ e^(−t²) dt at x = 1.
  double bell(double t) => math.exp(-t * t);
  double bellTotal(double x) => adaptiveSimpson(bell, 0, x);
  const h5 = 1e-4;
  print(
    'Ex 5: A(1) = ${fixed(bellTotal(1), 6)}   slope of A at 1 = '
    '${fixed((bellTotal(1 + h5) - bellTotal(1 - h5)) / (2 * h5), 6)}   '
    'e^(−1) = ${fixed(bell(1), 6)}',
  );

  // Ex 6: a summed-area table (2D prefix sums) on a 4 × 5 grid.
  final grid = [
    [3, 1, 4, 1, 5],
    [9, 2, 6, 5, 3],
    [5, 8, 9, 7, 9],
    [3, 2, 3, 8, 4],
  ];
  final rows = grid.length, cols = grid[0].length;
  final sat = List.generate(rows + 1, (_) => List.filled(cols + 1, 0));
  for (var i = 0; i < rows; i++) {
    for (var j = 0; j < cols; j++) {
      sat[i + 1][j + 1] =
          grid[i][j] + sat[i][j + 1] + sat[i + 1][j] - sat[i][j];
    }
  }
  // Rows 1..2 and columns 1..3 (0-based, inclusive).
  final fromTable = sat[3][4] - sat[1][4] - sat[3][1] + sat[1][1];
  var brute = 0;
  for (var i = 1; i <= 2; i++) {
    for (var j = 1; j <= 3; j++) {
      brute += grid[i][j];
    }
  }
  print(
    'Ex 6: S[3][4] − S[1][4] − S[3][1] + S[1][1] = ${sat[3][4]} − '
    '${sat[1][4]} − ${sat[3][1]} + ${sat[1][1]} = $fromTable   '
    'brute force = $brute',
  );

  // Ex 7: latency with mean 200 ms (rate 5 per second): P(0.1 < T < 0.3).
  double latencyCdf(double t) => 1 - math.exp(-5 * t);
  print(
    'Ex 7: CDF(0.3) − CDF(0.1) = ${fixed(latencyCdf(0.3), 6)} − '
    '${fixed(latencyCdf(0.1), 6)} = '
    '${fixed(latencyCdf(0.3) - latencyCdf(0.1), 6)}   area by loop = '
    '${fixed(riemannSum((t) => 5 * math.exp(-5 * t), 0.1, 0.3, 1000), 6)}',
  );
}
