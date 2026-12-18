// Trigonometry for programmers with no maths background.
//
// Run with: dart run bin/trigonometry_intuition.dart
// Longer write-up: doc/trigonometry.md
//
// THE ONE-LINE VERSION
// Trigonometry turns "which way and how far" into "how far across and how
// far up", and back again:
//   (x, y) = (r·cos θ, r·sin θ)      and      θ = atan2(y, x), r = √(x² + y²)
// Everything else (waves, rotation, aiming, GPS) is that one swap reused.
//
// SECTIONS
//   1. Pythagoras: the area picture and the distance between two points.
//   2. sin, cos, tan are ratios that only depend on the angle.
//   3. Going backwards: asin, acos, atan, and why atan2 exists.
//   4. Degrees vs radians: arc length decides.
//   5. The unit circle: sin and cos for any angle, even negative ones.
//   6. Polar <-> Cartesian: radar, joysticks, Complex.polar.
//   7. Arcs, sectors and spinning things: s = rθ, v = ωr.
//   8. Triangles without a right angle: cosine rule, sine rule, area.
//   9. Waves: A·sin(ωt + α) read like a function's parameters.
//  10. a·sin + b·cos is one shifted wave R·sin(ωt + α).
//  11. Identities from rotation: compound and double angles.
//  12. Trig equations have many answers: find them all in a range.
//  13. Products become sums: beats and AM radio.
//  14. Exercise answers.
import 'dart:math' as math;

import 'package:dart_eng_math/dart_eng_math.dart';

void section(String title) => print('\n=== $title ===');

// Like toStringAsFixed, but prints -0.0000 as 0.0000.
String fixed(num x, [int digits = 4]) {
  final s = x.toStringAsFixed(digits);
  return s.startsWith('-') && double.parse(s) == 0 ? s.substring(1) : s;
}

double rad(num degrees) => degrees * math.pi / 180;

double deg(num radians) => radians * 180 / math.pi;

/// Every x in [lo, hi] with sin(x) = c, sorted.
List<double> solveSin(double c, double lo, double hi) {
  final base = math.asin(c); // the one answer asin gives, in [−π/2, π/2]
  return _allTurns([base, math.pi - base], lo, hi);
}

/// Every x in [lo, hi] with cos(x) = c, sorted.
List<double> solveCos(double c, double lo, double hi) {
  final base = math.acos(c); // the one answer acos gives, in [0, π]
  return _allTurns([base, -base], lo, hi);
}

// Adds whole turns (2π·k) to each base answer and keeps those in range.
List<double> _allTurns(List<double> bases, double lo, double hi) {
  const turn = 2 * math.pi;
  final found = <double>[];
  for (final b in bases) {
    for (var k = ((lo - b) / turn).floor(); b + k * turn <= hi + 1e-12; k++) {
      final x = b + k * turn;
      final isNew = found.every((y) => (y - x).abs() > 1e-9);
      if (x >= lo - 1e-12 && isNew) found.add(x);
    }
  }
  return found..sort();
}

String list(List<double> xs) => xs.map(fixed).join(', ');

void main() {
  // ---------------------------------------------------------------------
  // 1. PYTHAGORAS
  //
  // Put four copies of a right triangle (short sides a, b; long side c)
  // inside a big square of side a + b, pointing round in a ring. The gap in
  // the middle is a tilted square of side c. Count the area two ways:
  //   (a + b)² = 4·(½ab) + c²   =>   a² + b² = c²
  // Distance between two points is the same rule with a = Δx, b = Δy.
  // ---------------------------------------------------------------------
  section('1. Pythagoras: count the area two ways');
  const a = 3.0, b = 4.0;
  final bigSquare = (a + b) * (a + b);
  final fourTriangles = 4 * (0.5 * a * b);
  final middle = bigSquare - fourTriangles;
  print(
    'big square (a+b)² = $bigSquare   four triangles = $fourTriangles   '
    'middle square c² = $middle',
  );
  print('a² + b² = ${a * a + b * b}   so c = ${math.sqrt(middle)}');
  const px = 2.0, py = 1.0, ex = 7.0, ey = 13.0;
  final dx = ex - px, dy = ey - py;
  print(
    'player ($px, $py) -> enemy ($ex, $ey): Δx = $dx, Δy = $dy, '
    'distance = √(Δx² + Δy²) = ${math.sqrt(dx * dx + dy * dy)}',
  );
  final dz = 4.0;
  print(
    'in 3D add Δz = $dz: distance = '
    '${fixed(math.sqrt(dx * dx + dy * dy + dz * dz))}',
  );

  // ---------------------------------------------------------------------
  // 2. SIN, COS, TAN ARE RATIOS
  //
  // In a right triangle, pick one of the sharp corners and call its angle
  // θ. The sides are: hypotenuse (longest, opposite the right angle),
  // opposite (across from θ), adjacent (next to θ, not the hypotenuse).
  //   sin θ = opp/hyp   cos θ = adj/hyp   tan θ = opp/adj   (SOH CAH TOA)
  // Scaling the triangle scales every side, so the ratios don't change:
  // they depend on the angle alone. That is why a function of θ makes sense.
  // ---------------------------------------------------------------------
  section('2. Ratios depend only on the angle (30° ramps of any size)');
  for (final hyp in [1.0, 2.0, 10.0]) {
    final opp = hyp * math.sin(rad(30));
    final adj = hyp * math.cos(rad(30));
    print(
      'hyp = ${hyp.toString().padLeft(4)}  opp = ${fixed(opp).padLeft(7)}  '
      'adj = ${fixed(adj).padLeft(7)}  opp/hyp = ${fixed(opp / hyp)}  '
      'adj/hyp = ${fixed(adj / hyp)}  opp/adj = ${fixed(opp / adj)}',
    );
  }
  print(
    'math.sin(30°) = ${fixed(math.sin(rad(30)))}  '
    'math.cos(30°) = ${fixed(math.cos(rad(30)))}  '
    'math.tan(30°) = ${fixed(math.tan(rad(30)))}',
  );

  // ---------------------------------------------------------------------
  // 3. GOING BACKWARDS: asin, acos, atan, atan2
  //
  // The inverse functions take a ratio and give back the angle. atan(y/x)
  // loses information: (3, 3) and (−3, −3) give the same ratio 1. atan2
  // takes y and x separately, sees both signs, and returns the full angle
  // in (−180°, 180°]. Use it whenever "face the target" is the question.
  // ---------------------------------------------------------------------
  section('3. Inverses: from ratio back to angle, and atan2');
  print(
    'ramp rising 3 over a run of 4: atan(3/4) = '
    '${fixed(deg(math.atan(3 / 4)), 2)}°  asin(3/5) = '
    '${fixed(deg(math.asin(3 / 5)), 2)}°  acos(4/5) = '
    '${fixed(deg(math.acos(4 / 5)), 2)}°',
  );
  for (final t in [
    [3.0, 3.0],
    [-3.0, 3.0],
    [-3.0, -3.0],
    [3.0, -3.0],
  ]) {
    final x = t[0], y = t[1];
    print(
      'target (${x.toString().padLeft(4)}, ${y.toString().padLeft(4)})  '
      'atan(y/x) = ${fixed(deg(math.atan(y / x)), 1).padLeft(6)}°  '
      'atan2(y, x) = ${fixed(deg(math.atan2(y, x)), 1).padLeft(6)}°',
    );
  }

  // ---------------------------------------------------------------------
  // 4. DEGREES VS RADIANS
  //
  // 360 is an old Babylonian choice: it divides evenly by 2, 3, 4, 5, 6, 8,
  // 9, 10, 12 … Radians measure an angle by the arc it cuts from a circle
  // of radius 1. A full turn is the whole circumference, 2π ≈ 6.2832.
  // Then arc length is simply s = r·θ, with no conversion factor.
  // ---------------------------------------------------------------------
  section('4. Degrees vs radians');
  final divisors = [for (var d = 1; d <= 360; d++) d]
      .where((d) => 360 % d == 0);
  print('360 has ${divisors.length} divisors: ${divisors.join(', ')}');
  for (final d in [30, 45, 90, 180, 360]) {
    print(
      '${d.toString().padLeft(3)}° = ${fixed(rad(d)).padLeft(6)} rad'
      '  = π × ${fixed(d / 180, 4)}',
    );
  }
  print('1 rad = ${fixed(deg(1))}°  (the angle whose arc equals the radius)');

  // ---------------------------------------------------------------------
  // 5. THE UNIT CIRCLE
  //
  // Walk round a circle of radius 1 from (1, 0), anticlockwise for positive
  // angles, clockwise for negative. The point you reach is (cos θ, sin θ).
  // For angles under 90° this matches the triangle ratios (hyp = 1). Past
  // 90°, it is the definition, and the signs tell you the quadrant.
  // ---------------------------------------------------------------------
  section('5. The unit circle: (cos θ, sin θ) for any θ');
  for (final d in [0, 30, 90, 150, 210, 300, 360, 390, -30]) {
    final t = rad(d);
    print(
      'θ = ${d.toString().padLeft(4)}°  cos θ = '
      '${fixed(math.cos(t)).padLeft(7)}  sin θ = '
      '${fixed(math.sin(t)).padLeft(7)}  cos² + sin² = '
      '${fixed(math.pow(math.cos(t), 2) + math.pow(math.sin(t), 2))}',
    );
  }

  // ---------------------------------------------------------------------
  // 6. POLAR <-> CARTESIAN
  //
  // Polar: (distance r, angle θ). Cartesian: (x, y).
  //   x = r cos θ,  y = r sin θ        r = √(x² + y²),  θ = atan2(y, x)
  // Complex.polar(r, θ) and z.modulus / z.argument do exactly this.
  // ---------------------------------------------------------------------
  section('6. Polar <-> Cartesian');
  const blipR = 10.0, blipDeg = 120.0;
  final blip = Complex.polar(blipR, rad(blipDeg));
  print(
    'radar blip r = $blipR km at θ = $blipDeg°  ->  x = '
    '${fixed(blip.real)} km, y = ${fixed(blip.imaginary)} km',
  );
  const jx = -0.6, jy = 0.8;
  final stick = const Complex(jx, jy);
  print(
    'joystick (x = $jx, y = $jy)  ->  push r = ${fixed(stick.modulus)}, '
    'direction θ = ${fixed(deg(stick.argument), 2)}°',
  );
  print('polar curve r = 1 + cos θ (a cardioid, mic pickup pattern):');
  for (final d in [0, 90, 180, 270]) {
    final r = 1 + math.cos(rad(d));
    final p = Complex.polar(r, rad(d)).cleaned();
    print(
      '  θ = ${d.toString().padLeft(3)}°  r = ${fixed(r, 2)}  (x, y) = '
      '(${fixed(p.real, 2)}, ${fixed(p.imaginary, 2)})',
    );
  }

  // ---------------------------------------------------------------------
  // 7. ARCS, SECTORS, SPINNING THINGS
  //
  //   arc length   s = r·θ          sector area   A = ½·r²·θ
  //   angular velocity ω = θ per second (rad/s)   rim speed v = ω·r
  // rpm (revolutions per minute) to rad/s: ω = rpm · 2π / 60.
  // ---------------------------------------------------------------------
  section('7. Arcs, sectors, spinning things');
  const spinnerR = 24.0;
  final spinnerTheta = rad(270);
  print(
    'loading spinner r = $spinnerR px, 270° arc: length = '
    '${fixed(spinnerR * spinnerTheta, 2)} px, sector area = '
    '${fixed(0.5 * spinnerR * spinnerR * spinnerTheta, 2)} px²',
  );
  const wheelR = 0.35, wheelRpm = 600.0;
  final wheelW = wheelRpm * 2 * math.pi / 60;
  print(
    'wheel r = $wheelR m at $wheelRpm rpm: ω = ${fixed(wheelW, 2)} rad/s, '
    'v = ωr = ${fixed(wheelW * wheelR, 2)} m/s = '
    '${fixed(wheelW * wheelR * 3.6, 2)} km/h',
  );
  const diskRpm = 7200.0;
  final diskW = diskRpm * 2 * math.pi / 60;
  for (final r in [0.02, 0.045]) {
    print(
      'disk at $diskRpm rpm, track radius $r m: ω = ${fixed(diskW, 2)} rad/s,'
      ' v = ${fixed(diskW * r, 2)} m/s',
    );
  }

  // ---------------------------------------------------------------------
  // 8. TRIANGLES WITHOUT A RIGHT ANGLE
  //
  // Cosine rule (Pythagoras plus a correction for the angle C between a, b):
  //   c² = a² + b² − 2ab·cos C          (C = 90° gives back Pythagoras)
  // Sine rule (each side over the sine of the opposite angle is constant):
  //   a / sin A = b / sin B = c / sin C
  // Area = ½·a·b·sin C. Haversine is the cosine rule redone on a sphere.
  // ---------------------------------------------------------------------
  section('8. Cosine rule, sine rule, area');
  const wa = 5.0, wb = 8.0, wAngle = 60.0;
  final wc = math.sqrt(wa * wa + wb * wb - 2 * wa * wb * math.cos(rad(wAngle)));
  print(
    'waypoints $wa km and $wb km from base, $wAngle° apart: '
    'distance between them = ${fixed(wc)} km',
  );
  print(
    'area of that triangle = ½·$wa·$wb·sin $wAngle° = '
    '${fixed(0.5 * wa * wb * math.sin(rad(wAngle)))} km²',
  );
  const baseline = 10.0, angleA = 50.0, angleB = 60.0;
  const angleC = 180 - angleA - angleB;
  final ratio = baseline / math.sin(rad(angleC));
  final fromA = ratio * math.sin(rad(angleB));
  final fromB = ratio * math.sin(rad(angleA));
  print(
    'observers $baseline km apart see a drone at $angleA° and $angleB°: '
    'angle at drone = $angleC°',
  );
  print(
    '  distance from A = ${fixed(fromA)} km, from B = ${fixed(fromB)} km, '
    'height above baseline = ${fixed(fromA * math.sin(rad(angleA)))} km',
  );
  double haversineKm(double lat1, double lon1, double lat2, double lon2) {
    const earthR = 6371.0;
    final dLat = rad(lat2 - lat1), dLon = rad(lon2 - lon1);
    final h =
        math.pow(math.sin(dLat / 2), 2) +
        math.cos(rad(lat1)) *
            math.cos(rad(lat2)) *
            math.pow(math.sin(dLon / 2), 2);
    return 2 * earthR * math.asin(math.sqrt(h));
  }

  print(
    'haversine London (51.5074, -0.1278) -> Paris (48.8566, 2.3522) = '
    '${fixed(haversineKm(51.5074, -0.1278, 48.8566, 2.3522), 1)} km',
  );

  // ---------------------------------------------------------------------
  // 9. WAVES: y = A·sin(ωt + α)
  //
  //   A  amplitude: how far it swings from the middle
  //   f  frequency: cycles per second (Hz); ω = 2πf rad/s
  //   T  period: seconds per cycle = 1/f
  //   α  phase: a head start, in radians (α/ω seconds early)
  // ---------------------------------------------------------------------
  section('9. Waves: A·sin(ωt + α)');
  const amp = 8.0, freq = 2.0, phase = math.pi / 2;
  final omega = 2 * math.pi * freq;
  print(
    'button wobble: A = $amp px, f = $freq Hz -> ω = ${fixed(omega)} rad/s, '
    'T = ${1 / freq} s, α = π/2 (starts at the top)',
  );
  for (var k = 0; k <= 8; k++) {
    final t = k * 0.0625;
    final y = amp * math.sin(omega * t + phase);
    print('  t = ${fixed(t, 4)} s  offset = ${fixed(y, 2).padLeft(6)} px');
  }
  const lfoCentre = 1000.0, lfoDepth = 300.0, lfoRate = 0.5;
  final lfoValues = [
    for (var t = 0.0; t < 2; t += 0.5)
      lfoCentre + lfoDepth * math.sin(2 * math.pi * lfoRate * t),
  ];
  print(
    'LFO filter cutoff = $lfoCentre + $lfoDepth·sin(2π·$lfoRate·t) Hz at '
    't = 0, 0.5, 1, 1.5 s: ${lfoValues.map((v) => fixed(v, 0)).join(', ')}',
  );

  // ---------------------------------------------------------------------
  // 10. a·sin + b·cos = R·sin(ωt + α)
  //
  // Two waves of the same frequency always add up to one wave of that
  // frequency, just shifted. Treat (a, b) as a point:
  //   R = √(a² + b²)    α = atan2(b, a)
  // ---------------------------------------------------------------------
  section('10. a·sin t + b·cos t = R·sin(t + α)');
  const sa = 3.0, sb = 4.0;
  final bigR = math.sqrt(sa * sa + sb * sb);
  final alpha = math.atan2(sb, sa);
  print(
    'a = $sa, b = $sb  ->  R = $bigR, α = atan2(b, a) = ${fixed(alpha)} rad '
    '(${fixed(deg(alpha), 2)}°)',
  );
  for (final t in [0.0, 1.0, 2.5, 4.0]) {
    print(
      '  t = $t  3 sin t + 4 cos t = '
      '${fixed(sa * math.sin(t) + sb * math.cos(t)).padLeft(7)}   '
      '5 sin(t + α) = ${fixed(bigR * math.sin(t + alpha)).padLeft(7)}',
    );
  }

  // ---------------------------------------------------------------------
  // 11. IDENTITIES FROM ROTATION
  //
  // Rotating by a then by b is rotating by a + b. With complex numbers a
  // rotation is multiplying by (cos a + i sin a). Multiply it out:
  //   cos(a+b) = cos a cos b − sin a sin b
  //   sin(a+b) = sin a cos b + cos a sin b
  // Put b = a for the double-angle formulas. The rotation of a point
  // (x, y) by θ is (x cos θ − y sin θ, x sin θ + y cos θ).
  // ---------------------------------------------------------------------
  section('11. Compound and double angles from rotation');
  final ra = rad(40), rb = rad(25);
  final twoTurns = Complex.polar(1, ra) * Complex.polar(1, rb);
  print(
    'rotate 40° then 25°: (${fixed(twoTurns.real)}, '
    '${fixed(twoTurns.imaginary)})   rotate 65° once: '
    '(${fixed(math.cos(ra + rb))}, ${fixed(math.sin(ra + rb))})',
  );
  print(
    'cos a cos b − sin a sin b = '
    '${fixed(math.cos(ra) * math.cos(rb) - math.sin(ra) * math.sin(rb))}   '
    'sin a cos b + cos a sin b = '
    '${fixed(math.sin(ra) * math.cos(rb) + math.cos(ra) * math.sin(rb))}',
  );
  print(
    'double angle, a = 40°: cos²a − sin²a = '
    '${fixed(math.pow(math.cos(ra), 2) - math.pow(math.sin(ra), 2))}  '
    'cos 80° = ${fixed(math.cos(2 * ra))}   2 sin a cos a = '
    '${fixed(2 * math.sin(ra) * math.cos(ra))}  sin 80° = '
    '${fixed(math.sin(2 * ra))}',
  );
  const qx = 4.0, qy = 1.0;
  final turn = rad(30);
  final rx = qx * math.cos(turn) - qy * math.sin(turn);
  final ry = qx * math.sin(turn) + qy * math.cos(turn);
  final viaComplex = const Complex(qx, qy) * Complex.polar(1, turn);
  print(
    'sprite corner ($qx, $qy) rotated 30°: (${fixed(rx)}, ${fixed(ry)})   '
    'via Complex: (${fixed(viaComplex.real)}, '
    '${fixed(viaComplex.imaginary)})',
  );

  // ---------------------------------------------------------------------
  // 12. TRIG EQUATIONS HAVE MANY ANSWERS
  //
  // asin(0.5) returns one angle, π/6. But sin is symmetric about 90°
  // (sin(π − x) = sin x) and repeats every 2π, so the full answer is
  //   x = π/6 + 2πk   or   x = 5π/6 + 2πk   for any whole number k.
  // solveSin/solveCos list every answer in a range; a brute-force scan for
  // sign changes confirms the count.
  // ---------------------------------------------------------------------
  section('12. Solving trig equations: all answers in a range');
  final hits = solveSin(0.5, 0, 4 * math.pi);
  print('asin(0.5) = ${fixed(math.asin(0.5))} (one answer only)');
  print('sin x = 0.5 for x in [0, 4π]: ${list(hits)}');
  print('  in degrees: ${hits.map((x) => fixed(deg(x), 1)).join(', ')}');
  var crossings = 0;
  const steps = 100000;
  for (var i = 0; i < steps; i++) {
    final x0 = 4 * math.pi * i / steps, x1 = 4 * math.pi * (i + 1) / steps;
    if ((math.sin(x0) - 0.5).sign != (math.sin(x1) - 0.5).sign) crossings++;
  }
  print('  brute-force scan finds $crossings crossings');
  final wobbleHits = [
    for (final u in solveSin(4 / amp, phase, omega * 1 + phase))
      (u - phase) / omega,
  ];
  print(
    'when is the wobble at +4 px in the first second? '
    't = ${wobbleHits.map((t) => fixed(t)).join(', ')} s',
  );

  // ---------------------------------------------------------------------
  // 13. PRODUCTS TO SUMS
  //
  //   2 sin a sin b = cos(a − b) − cos(a + b)
  //   sin a + sin b = 2 sin((a+b)/2) cos((a−b)/2)
  // Two close notes added sound like one note whose loudness pulses at the
  // difference frequency (beats). Multiplying an audio tone by a radio
  // carrier (AM) creates the sum and difference frequencies (sidebands).
  // ---------------------------------------------------------------------
  section('13. Products to sums: beats and AM radio');
  final pa = rad(70), pb = rad(20);
  print(
    '2 sin 70° sin 20° = ${fixed(2 * math.sin(pa) * math.sin(pb))}   '
    'cos 50° − cos 90° = ${fixed(math.cos(pa - pb) - math.cos(pa + pb))}',
  );
  const f1 = 440.0, f2 = 444.0;
  const t0 = 0.013;
  final sum = math.sin(2 * math.pi * f1 * t0) + math.sin(2 * math.pi * f2 * t0);
  final product =
      2 *
      math.sin(2 * math.pi * (f1 + f2) / 2 * t0) *
      math.cos(2 * math.pi * (f2 - f1) / 2 * t0);
  print(
    'at t = $t0 s: sin(2π·$f1·t) + sin(2π·$f2·t) = ${fixed(sum)}   '
    '2 sin(2π·${(f1 + f2) / 2}·t) cos(2π·${(f2 - f1) / 2}·t) = '
    '${fixed(product)}',
  );
  print(
    'tone at ${(f1 + f2) / 2} Hz, loudness pulses ${f2 - f1} times a second',
  );
  const carrier = 1000.0, audio = 5.0;
  print(
    'AM: carrier $carrier kHz × audio $audio kHz -> sidebands at '
    '${carrier - audio} kHz and ${carrier + audio} kHz',
  );

  // ---------------------------------------------------------------------
  // 14. EXERCISE ANSWERS
  // ---------------------------------------------------------------------
  section('14. Exercise answers');
  print('Ex 1: distance (1, 2) -> (9, 17) = ${math.sqrt(8 * 8 + 15 * 15)}');
  print(
    'Ex 2: ramp angle = ${fixed(deg(math.atan(0.5 / 6)), 2)}°, '
    'surface length = ${fixed(math.sqrt(6 * 6 + 0.5 * 0.5), 3)} m',
  );
  final aim = math.atan2(2 - 10, 4 - 10);
  print(
    'Ex 3: atan2(-8, -6) = ${fixed(deg(aim), 2)}° '
    '(= ${fixed(deg(aim) + 360, 2)}° going anticlockwise), '
    'atan(-8 / -6) = ${fixed(deg(math.atan(-8 / -6)), 2)}°',
  );
  final fanW = 1200 * 2 * math.pi / 60;
  print(
    'Ex 4: ω = ${fixed(fanW, 2)} rad/s, tip speed = '
    '${fixed(fanW * 0.15, 2)} m/s',
  );
  final towers = math.sqrt(9 + 25 - 2 * 3 * 5 * math.cos(rad(120)));
  print(
    'Ex 5: tower distance = ${fixed(towers)} km, triangle area = '
    '${fixed(0.5 * 3 * 5 * math.sin(rad(120)))} km²',
  );
  final r6 = math.sqrt(5 * 5 + 12 * 12), a6 = math.atan2(12, 5);
  print(
    'Ex 6: R = $r6, α = ${fixed(a6)} rad (${fixed(deg(a6), 2)}°), '
    'peak at t = π/2 − α = ${fixed(math.pi / 2 - a6)}',
  );
  final ex7 = solveCos(-0.5, 0, 2 * math.pi);
  print('Ex 7: cos x = -0.5 in [0, 2π]: ${list(ex7)}');
  print('      in degrees: ${ex7.map((x) => fixed(deg(x), 1)).join(', ')}');
  // sin 2x = 0.5: solve for u = 2x over [0, 4π), then halve each answer.
  final ex8 = [for (final u in solveSin(0.5, 0, 4 * math.pi)) u / 2];
  print('Ex 8: sin 2x = 0.5 in [0, 2π): ${list(ex8)}');
  print('      in degrees: ${ex8.map((x) => fixed(deg(x), 1)).join(', ')}');
}
