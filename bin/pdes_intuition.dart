// Partial differential equations (PDEs) for programmers.
//
// Run with: dart run bin/pdes_intuition.dart
// Longer write-up: doc/pdes.md
//
// THE ONE-LINE VERSION
// An ODE describes one number changing over time. A PDE describes a whole
// ARRAY of numbers (a rod, a string, an image, a row of servers) changing
// over time, where each cell's change depends on its NEIGHBOURS. Turn the
// PDE into a grid and a double loop, and it's just "every cell moves
// towards the average of its neighbours".
//
// SECTIONS
//   1. One input vs several: partial derivatives by nudging one input.
//   2. Partial integration: the "constant" is a function of the other input.
//   3. The second difference = how far you are from your neighbours' average.
//   4. The heat equation u_t = k·u_xx on a rod, as a grid loop.
//   5. Boundary conditions: fixed ends vs sealed ends (load spreading).
//   6. Stability: k·dt/dx² ≤ ½, or the simulation blows up.
//   7. Separation of variables: the grid matches a Fourier sine series.
//   8. The wave equation u_tt = c²·u_xx: a plucked string.
//   9. Standing waves: nodes that never move.
//  10. Laplace's equation: every point is the average of its neighbours.
//  11. Exercise answers.
import 'dart:math' as math;

void section(String title) => print('\n=== $title ===');

String fixed(num x, [int digits = 4]) => x.toStringAsFixed(digits);

/// One character per cell: blank for cold, '@' for hot (0..maxValue).
String heatBar(List<double> u, double maxValue) {
  const ramp = ' .:-=+*#%@';
  final sb = StringBuffer();
  for (final v in u) {
    final level = (v / maxValue * (ramp.length - 1)).round();
    sb.write(ramp[level.clamp(0, ramp.length - 1)]);
  }
  return sb.toString();
}

/// A small sideways plot of a string's shape: 5 rows from +1 down to −1.
List<String> wavePlot(List<double> u) {
  const levels = [1.0, 0.5, 0.0, -0.5, -1.0];
  return [
    for (final level in levels)
      '${level > 0 ? '+' : ''}${fixed(level, 1).padLeft(level > 0 ? 3 : 4)} |'
          '${[for (final v in u) ((v - level).abs() < 0.25 ? '*' : ' ')].join()}|',
  ];
}

/// One explicit step of the heat equation with fixed (Dirichlet) ends.
List<double> heatStep(List<double> u, double r) {
  final next = List<double>.from(u);
  for (var i = 1; i < u.length - 1; i++) {
    next[i] = u[i] + r * (u[i - 1] - 2 * u[i] + u[i + 1]);
  }
  return next;
}

double maxAbs(List<double> u) => u.map((v) => v.abs()).reduce(math.max);

void main() {
  // ---------------------------------------------------------------------
  // 1. ONE INPUT VS SEVERAL
  //
  // A rod's temperature u(x, t) depends on position x AND time t. A partial
  // derivative nudges ONE input and holds the other still:
  //   ∂u/∂t (u_t)   nudge t, keep x       "how fast this spot heats up"
  //   ∂u/∂x (u_x)   nudge x, keep t       "slope along the rod right now"
  //   ∂²u/∂x² (u_xx) slope of the slope   "is this spot a dip or a bump?"
  // Example: u = 100·sin(πx)·e^(−kπ²t) with k = 0.5. It obeys u_t = k·u_xx.
  // ---------------------------------------------------------------------
  section('1. Partial derivatives: nudge one input, freeze the other');
  const k1 = 0.5;
  double rod(double x, double t) =>
      100 * math.sin(math.pi * x) * math.exp(-k1 * math.pi * math.pi * t);
  const x0 = 0.3, t0 = 0.1, h = 1e-4;
  final ut = (rod(x0, t0 + h) - rod(x0, t0 - h)) / (2 * h);
  final ux = (rod(x0 + h, t0) - rod(x0 - h, t0)) / (2 * h);
  final uxx = (rod(x0 - h, t0) - 2 * rod(x0, t0) + rod(x0 + h, t0)) / (h * h);
  print('u(x, t) = 100·sin(πx)·e^(−kπ²t), k = $k1, at x = $x0, t = $t0');
  print('u    = ${fixed(rod(x0, t0))}');
  print('u_t  = ${fixed(ut)}   (nudge t only: cooling at this spot)');
  print('u_x  = ${fixed(ux)}   (nudge x only: slope along the rod)');
  print('u_xx = ${fixed(uxx, 2)}   (slope of the slope: a bump, so negative)');
  print('k·u_xx = ${fixed(k1 * uxx)}   equals u_t, so u_t = k·u_xx holds');

  // ---------------------------------------------------------------------
  // 2. PARTIAL INTEGRATION
  //
  // If ∂u/∂x = 2xt, integrating in x (t frozen) gives u = x²t + "constant".
  // But "constant" only means "doesn't change when x changes", so it can be
  // any function of t: u = x²t + g(t). Every g gives the same ∂u/∂x.
  // ---------------------------------------------------------------------
  section('2. Partial integration: the "+ C" becomes "+ g(t)"');
  final candidates = <String, double Function(double, double)>{
    'x²t': (x, t) => x * x * t,
    'x²t + sin(t)': (x, t) => x * x * t + math.sin(t),
    'x²t + t³ − 7': (x, t) => x * x * t + t * t * t - 7,
  };
  for (final entry in candidates.entries) {
    final f = entry.value;
    final dfdx = (f(1.5 + h, 2) - f(1.5 - h, 2)) / (2 * h);
    final dfdt = (f(1.5, 2 + h) - f(1.5, 2 - h)) / (2 * h);
    print(
      'u = ${entry.key.padRight(13)} ∂u/∂x at (1.5, 2) = ${fixed(dfdx)}'
      '   ∂u/∂t = ${fixed(dfdt)}',
    );
  }
  print(
    'all agree with 2xt = ${fixed(2 * 1.5 * 2)}; only ∂u/∂t tells them apart',
  );

  // ---------------------------------------------------------------------
  // 3. THE SECOND DIFFERENCE
  //
  // On a grid, u_xx ≈ (u[i−1] − 2u[i] + u[i+1]) / dx². The top is
  //   2 × (average of the two neighbours − u[i])
  // so it measures how far a cell sits below (+) or above (−) its
  // neighbours' average.
  // ---------------------------------------------------------------------
  section('3. Second difference = distance from the neighbours\' average');
  final cells = [20.0, 20.0, 80.0, 30.0, 40.0, 50.0];
  print('cells = $cells');
  for (var i = 1; i < cells.length - 1; i++) {
    final d2 = cells[i - 1] - 2 * cells[i] + cells[i + 1];
    final avg = (cells[i - 1] + cells[i + 1]) / 2;
    print(
      'i = $i  u = ${fixed(cells[i], 1).padLeft(4)}  neighbours\' average = '
      '${fixed(avg, 1).padLeft(4)}  second difference = '
      '${fixed(d2, 1).padLeft(6)} = 2 × (${fixed(avg - cells[i], 1)})',
    );
  }

  // ---------------------------------------------------------------------
  // 4. THE HEAT EQUATION ON A ROD
  //
  // u_t = k·u_xx becomes, with forward steps in time:
  //   u_new[i] = u[i] + r·(u[i−1] − 2u[i] + u[i+1]),   r = k·dt/dx²
  // A 1 m rod, 21 points (dx = 0.05), k = 1, r = 0.4 (dt = 0.001).
  // Middle starts at 100 °C, the rest at 0; both ends held at 0 (iced).
  // ---------------------------------------------------------------------
  section('4. Heat on a rod: u_new = u + r·(left − 2u + right)');
  const n = 21, dx = 0.05, k = 1.0, r = 0.4;
  const dt = r * dx * dx / k;
  var u = [for (var i = 0; i < n; i++) (i >= 8 && i <= 12) ? 100.0 : 0.0];
  print('dx = $dx, k = $k, r = k·dt/dx² = $r, so dt = ${fixed(dt, 4)}');
  var step = 0;
  for (final target in [0, 10, 50, 100, 200, 400]) {
    while (step < target) {
      u = heatStep(u, r);
      step++;
    }
    print(
      't = ${fixed(step * dt, 3)}  |${heatBar(u, 100)}|  '
      'centre = ${fixed(u[n ~/ 2], 2).padLeft(6)}  '
      'total = ${fixed(u.reduce((a, b) => a + b), 1)}',
    );
  }

  // ---------------------------------------------------------------------
  // 5. BOUNDARY CONDITIONS: FIXED ENDS VS SEALED ENDS
  //
  // Section 4 held the ends at 0: heat leaks out, the total falls.
  // Sealed (insulated) ends let nothing out: each end cell only trades with
  // its one neighbour. Same loop = six servers in a row passing work to
  // neighbours: the total is conserved and everyone heads to the mean.
  // ---------------------------------------------------------------------
  section('5. Sealed ends: load spreading across a row of servers');
  var load = [90.0, 10.0, 50.0, 0.0, 30.0, 60.0];
  const share = 0.25;
  for (var tick = 0; tick <= 40; tick++) {
    if (tick % 10 == 0) {
      print(
        'tick ${tick.toString().padLeft(2)}  '
        '${load.map((v) => fixed(v, 1).padLeft(5)).join(' ')}'
        '   total = ${fixed(load.reduce((a, b) => a + b), 1)}',
      );
    }
    final next = List<double>.from(load);
    for (var i = 0; i < load.length; i++) {
      final left = i > 0 ? load[i - 1] : load[i]; // sealed: mirror itself
      final right = i < load.length - 1 ? load[i + 1] : load[i];
      next[i] = load[i] + share * (left - 2 * load[i] + right);
    }
    load = next;
  }
  print('mean load = ${fixed(240 / 6, 1)}');

  // ---------------------------------------------------------------------
  // 6. STABILITY
  //
  // If r = k·dt/dx² > ½, a cell overshoots past its neighbours' average,
  // the zig-zag grows every step and the numbers explode. Same as a game
  // physics engine whose time step is too big.
  // ---------------------------------------------------------------------
  section('6. Stability: r = k·dt/dx² must be ≤ ½');
  for (final rr in [0.4, 0.5, 0.6]) {
    var v = [for (var i = 0; i < n; i++) (i >= 8 && i <= 12) ? 100.0 : 0.0];
    final sb = StringBuffer('r = $rr  max |u| at steps 0,20,40,60,80:');
    for (var s = 0; s <= 80; s++) {
      if (s % 20 == 0) sb.write(' ${maxAbs(v).toStringAsExponential(2)}');
      v = heatStep(v, rr);
    }
    print(sb);
  }
  var bad = [for (var i = 0; i < n; i++) (i >= 8 && i <= 12) ? 100.0 : 0.0];
  for (var s = 0; s < 30; s++) {
    bad = heatStep(bad, 0.6);
  }
  print(
    'r = 0.6 after 30 steps, middle cells: '
    '${bad.sublist(8, 13).map((v) => fixed(v, 0)).join(', ')}',
  );

  // ---------------------------------------------------------------------
  // 7. SEPARATION OF VARIABLES = FOURIER SINE SERIES
  //
  // Guess u = X(x)·T(t). The heat equation splits into two ODEs whose
  // solutions are sin(nπx) and e^(−k n²π² t). Adding them up:
  //   u(x, t) = Σ b_n · sin(nπx) · e^(−k n²π² t)
  // b_n = 2∫₀¹ f(x) sin(nπx) dx are the half-range sine coefficients of
  // the starting shape f. Start: a tent f(x) = 1 − |2x − 1|.
  // ---------------------------------------------------------------------
  section('7. Separation of variables: grid vs Fourier sine series');
  double tent(double x) => 1 - (2 * x - 1).abs();
  final b = <double>[0];
  for (var m = 1; m <= 40; m++) {
    const slices = 10000;
    var sum = 0.0;
    for (var j = 0; j < slices; j++) {
      final x = (j + 0.5) / slices;
      sum += tent(x) * math.sin(m * math.pi * x) / slices;
    }
    b.add(2 * sum);
  }
  print('b_1..b_5 = ${[for (var m = 1; m <= 5; m++) fixed(b[m])].join(', ')}');
  double series(double x, double t, int terms) {
    var s = 0.0;
    for (var m = 1; m <= terms; m++) {
      s +=
          b[m] *
          math.sin(m * math.pi * x) *
          math.exp(-k * m * m * math.pi * math.pi * t);
    }
    return s;
  }

  const n7 = 51, dx7 = 0.02, r7 = 0.25;
  const dt7 = r7 * dx7 * dx7 / k;
  var g = [for (var i = 0; i < n7; i++) tent(i * dx7)];
  const steps7 = 200;
  for (var s = 0; s < steps7; s++) {
    g = heatStep(g, r7);
  }
  print(
    'grid: dx = $dx7, dt = ${fixed(dt7, 4)}, $steps7 steps → t = '
    '${fixed(steps7 * dt7, 2)}',
  );
  for (final x in [0.1, 0.3, 0.5]) {
    final i = (x / dx7).round();
    print(
      'x = ${fixed(x, 2)}  grid = ${fixed(g[i], 5)}  series (3 terms) = '
      '${fixed(series(x, steps7 * dt7, 3), 5)}  series (40 terms) = '
      '${fixed(series(x, steps7 * dt7, 40), 5)}',
    );
  }

  // ---------------------------------------------------------------------
  // 8. THE WAVE EQUATION: A PLUCKED STRING
  //
  // u_tt = c²·u_xx: acceleration (not speed) follows the neighbours. Step
  // with "new = 2·now − old + C²·(second difference)", C = c·dt/dx ≤ 1.
  // String of length 1, c = 1, pulled up to 1 in the middle and let go.
  // ---------------------------------------------------------------------
  section('8. The wave equation: a plucked string');
  const n8 = 41, dx8 = 0.025, c = 1.0, courant = 0.5;
  const dt8 = courant * dx8 / c;
  List<double> waveRun(List<double> start, int steps, double cc) {
    var old = List<double>.from(start);
    var now = List<double>.from(start);
    for (var i = 1; i < start.length - 1; i++) {
      // First step from rest: half the usual kick.
      now[i] =
          start[i] +
          0.5 * cc * cc * (start[i - 1] - 2 * start[i] + start[i + 1]);
    }
    if (steps == 0) return old;
    for (var s = 1; s < steps; s++) {
      final next = List<double>.filled(start.length, 0);
      for (var i = 1; i < start.length - 1; i++) {
        next[i] =
            2 * now[i] -
            old[i] +
            cc * cc * (now[i - 1] - 2 * now[i] + now[i + 1]);
      }
      old = now;
      now = next;
    }
    return now;
  }

  final pluck = [for (var i = 0; i < n8; i++) tent(i * dx8)];
  print('C = c·dt/dx = $courant, dt = ${fixed(dt8, 4)}');
  for (final steps in [0, 20, 40, 60, 80]) {
    print('t = ${fixed(steps * dt8, 2)}');
    wavePlot(waveRun(pluck, steps, courant)).forEach(print);
  }
  final unstable = waveRun(pluck, 200, 1.1);
  print(
    'with C = 1.1 instead, max |u| after 200 steps = '
    '${maxAbs(unstable).toStringAsExponential(2)}',
  );

  // ---------------------------------------------------------------------
  // 9. STANDING WAVES
  //
  // Start the string as sin(2πx). Separation of variables says
  //   u = sin(2πx)·cos(2πct)
  // so the shape stays put and only its size swings. x = 0.5 is a NODE.
  // ---------------------------------------------------------------------
  section('9. Standing waves: sin(2πx) just breathes in and out');
  final mode2 = [for (var i = 0; i < n8; i++) math.sin(2 * math.pi * i * dx8)];
  for (final steps in [0, 10, 20, 30, 40, 60, 80]) {
    final t = steps * dt8;
    final w = waveRun(mode2, steps, courant);
    print(
      't = ${fixed(t, 3)}  u(0.25) grid = ${fixed(w[10]).padLeft(7)}'
      '  exact cos(2πt) = ${fixed(math.cos(2 * math.pi * c * t)).padLeft(7)}'
      '  u(0.5) = ${fixed(w[20].abs() < 5e-5 ? 0 : w[20])}',
    );
  }

  // ---------------------------------------------------------------------
  // 10. LAPLACE'S EQUATION: u_xx + u_yy = 0
  //
  // No time at all: the settled (steady) state. On a grid it says each
  // point = average of its 4 neighbours. Jacobi iteration: replace every
  // interior point by its neighbours' average, repeat until nothing moves.
  // 9×9 plate; top edge held at 100 °C, the other three edges at 0 °C.
  // ---------------------------------------------------------------------
  section('10. Laplace\'s equation: Jacobi iteration on a plate');
  const m = 9;
  var plate = List.generate(
    m,
    (row) => List<double>.filled(m, row == 0 ? 100.0 : 0.0),
  );
  for (final row in plate) {
    row[0] = 0;
    row[m - 1] = 0;
  }
  var iterations = 0;
  while (true) {
    final next = [for (final row in plate) List<double>.from(row)];
    var change = 0.0;
    for (var i = 1; i < m - 1; i++) {
      for (var j = 1; j < m - 1; j++) {
        next[i][j] =
            (plate[i - 1][j] +
                plate[i + 1][j] +
                plate[i][j - 1] +
                plate[i][j + 1]) /
            4;
        change = math.max(change, (next[i][j] - plate[i][j]).abs());
      }
    }
    plate = next;
    iterations++;
    if (change < 1e-6) break;
  }
  print('converged after $iterations sweeps (largest change < 1e-6)');
  for (var i = 0; i < m; i++) {
    print(
      '${plate[i].map((v) => fixed(v, 0).padLeft(4)).join()}   '
      '|${heatBar(plate[i], 100)}|',
    );
  }
  print('centre = ${fixed(plate[4][4], 4)}  (symmetry says exactly 25)');
  var worst = 0.0;
  for (var i = 1; i < m - 1; i++) {
    for (var j = 1; j < m - 1; j++) {
      final avg =
          (plate[i - 1][j] +
              plate[i + 1][j] +
              plate[i][j - 1] +
              plate[i][j + 1]) /
          4;
      worst = math.max(worst, (avg - plate[i][j]).abs());
    }
  }
  print(
    'largest |point − neighbours\' average| = ${worst.toStringAsExponential(1)}',
  );

  // ---------------------------------------------------------------------
  // 11. EXERCISE ANSWERS
  // ---------------------------------------------------------------------
  section('11. Exercise answers');
  // E1: u = x²·t + 3t at (2, 1).
  double e1(double x, double t) => x * x * t + 3 * t;
  print(
    'E1  u_x = ${fixed((e1(2 + h, 1) - e1(2 - h, 1)) / (2 * h), 3)}'
    '  u_t = ${fixed((e1(2, 1 + h) - e1(2, 1 - h)) / (2 * h), 3)}',
  );
  // E2: second difference of [4, 10, 7], then one heat step with r = 0.25.
  const e2 = [4.0, 10.0, 7.0];
  final e2d = e2[0] - 2 * e2[1] + e2[2];
  print(
    'E2  second difference = ${fixed(e2d, 1)}  neighbours\' average = '
    '${fixed((e2[0] + e2[2]) / 2, 1)}  new middle = ${fixed(e2[1] + 0.25 * e2d, 2)}',
  );
  // E3: largest stable dt for k = 2, dx = 0.1, then dx = 0.05.
  print(
    'E3  dt_max (dx = 0.1) = ${fixed(0.5 * 0.1 * 0.1 / 2, 6)}'
    '  dt_max (dx = 0.05) = ${fixed(0.5 * 0.05 * 0.05 / 2, 6)}',
  );
  // E4: ∂u/∂t = 6tx → u = 3t²x + g(x); u(x, 0) = x + 1 → g(x) = x + 1.
  double e4(double x, double t) => 3 * t * t * x + x + 1;
  print(
    'E4  u(2, 1) = ${fixed(e4(2, 1), 1)}'
    '  check ∂u/∂t at (2, 1) = ${fixed((e4(2, 1 + h) - e4(2, 1 - h)) / (2 * h), 3)}',
  );
  // E5: 1D Laplace (u_xx = 0) with ends 20 and 80: Jacobi gives a line.
  var line = [20.0, 0.0, 0.0, 0.0, 80.0];
  for (var it = 0; it < 200; it++) {
    line = [
      line[0],
      for (var i = 1; i < 4; i++) (line[i - 1] + line[i + 1]) / 2,
      line[4],
    ];
  }
  print('E5  ${line.map((v) => fixed(v, 2)).join(', ')}');
  // E6: half-life of sin(nπx) modes with k = 1: ln 2 / (k n² π²).
  print(
    'E6  half-life n = 1: ${fixed(math.ln2 / (math.pi * math.pi), 5)}'
    '  n = 3: ${fixed(math.ln2 / (9 * math.pi * math.pi), 5)}  ratio = '
    '${fixed((math.ln2 / (math.pi * math.pi)) / (math.ln2 / (9 * math.pi * math.pi)), 1)}',
  );
  // E7: guitar string L = 0.65 m, c = 286 m/s: f_n = n·c / (2L).
  print(
    'E7  f_1 = ${fixed(286 / (2 * 0.65), 1)} Hz'
    '  f_2 = ${fixed(2 * 286 / (2 * 0.65), 1)} Hz',
  );
}
