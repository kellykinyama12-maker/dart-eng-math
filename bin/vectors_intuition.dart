// Vectors in 2D and 3D for programmers (games, graphics, robotics).
//
// Run with: dart run bin/vectors_intuition.dart
// Longer write-up: doc/vectors-3d.md
//
// THE ONE-LINE VERSION
// A vector is an arrow: a size AND a direction, stored as (x, y, z). Add
// arrows tip to tail, subtract to get "from here to there", and use two
// products: the DOT product asks "how much do these point the same way?"
// (a number) and the CROSS product builds "the arrow at right angles to
// both" (a vector). Rays, planes, lighting and hit tests are built from them.
//
// SECTIONS
//   1. Scalars vs vectors: speed vs velocity.
//   2. Adding arrows tip to tail: drone + wind.
//   3. Components with cos/sin, and back again with atan2.
//   4. Subtraction: where is the enemy, and how fast are we closing?
//   5. Unit vectors and normalisation (the diagonal-speed bug).
//   6. i, j, k: just names for the x, y, z axes.
//   7. Phasors: adding two same-frequency waves = adding arrows.
//   8. The dot product: angle, "in front?", work, projection, lighting.
//   9. The cross product: normals, area, winding, torque, left/right.
//  10. The scalar triple product: volume and coplanarity.
//  11. Lines: r = a + t·d, and the closest point on a line.
//  12. Planes: the plane equation and the ray–plane hit test.
//  13. Exercise answers.
import 'dart:math' as math;

import 'package:dart_eng_math/dart_eng_math.dart';

void section(String title) => print('\n=== $title ===');

String fixed(num x, [int digits = 3]) => x.toStringAsFixed(digits);

/// Formats a vector as (x, y, z) with [digits] decimals.
String v3(Vector3 v, [int digits = 3]) =>
    '(${fixed(v.x, digits)}, ${fixed(v.y, digits)}, ${fixed(v.z, digits)})';

/// Formats only x and y, for flat 2D examples.
String v2(Vector3 v, [int digits = 3]) =>
    '(${fixed(v.x, digits)}, ${fixed(v.y, digits)})';

double degrees(double radians) => radians * 180 / math.pi;
double radians(double degrees) => degrees * math.pi / 180;

/// Heading in degrees anticlockwise from +x, via atan2.
double headingDegrees(Vector3 v) => degrees(math.atan2(v.y, v.x));

String side(int o) => switch (o) {
  1 => 'left',
  -1 => 'right',
  _ => 'on the line',
};

void main() {
  // ---------------------------------------------------------------------
  // 1. SCALARS VS VECTORS
  //
  // A scalar is one plain number: speed 5 m/s, temperature, mass.
  // A vector is a size plus a direction: velocity (3, 4) m/s means
  // "3 east and 4 north every second". Its size (the speed) comes from
  // Pythagoras: √(3² + 4²) = 5. Two different velocities can share a speed.
  // ---------------------------------------------------------------------
  section('1. Scalars vs vectors');
  const velocityA = Vector3(3, 4);
  const velocityB = Vector3(-5, 0);
  print(
    'velocity A = ${v2(velocityA, 1)} m/s   speed |A| = '
    '${fixed(velocityA.length, 1)} m/s',
  );
  print(
    'velocity B = ${v2(velocityB, 1)} m/s   speed |B| = '
    '${fixed(velocityB.length, 1)} m/s   same speed, different velocity',
  );

  // ---------------------------------------------------------------------
  // 2. TIP TO TAIL
  //
  // Adding vectors = walking one arrow, then the next from where you
  // stopped. In code: add the x parts, add the y parts. A drone flying
  // 12 m/s east through air that drifts 5 m/s north moves over the ground
  // at (12, 5): 13 m/s, a bit north of east.
  // ---------------------------------------------------------------------
  section('2. Tip to tail: drone + wind');
  const airVelocity = Vector3(12, 0);
  const wind = Vector3(0, 5);
  final ground = airVelocity + wind;
  print('drone through the air = ${v2(airVelocity, 1)} m/s');
  print('wind                  = ${v2(wind, 1)} m/s');
  print(
    'ground velocity       = ${v2(ground, 1)} m/s   ground speed = '
    '${fixed(ground.length, 1)} m/s   heading = '
    '${fixed(headingDegrees(ground), 2)}° north of east',
  );
  print('order does not matter: wind + drone = ${v2(wind + airVelocity, 1)}');

  // ---------------------------------------------------------------------
  // 3. COMPONENTS AND BACK
  //
  // Polar (length r, angle θ) → components: x = r·cos θ, y = r·sin θ.
  // Components → polar: r = √(x² + y²), θ = atan2(y, x).
  // atan2 looks at the signs of x and y separately, so it knows which
  // quarter of the circle you are in. atan(y / x) cannot tell (−3, −3)
  // from (3, 3).
  // ---------------------------------------------------------------------
  section('3. Components with cos/sin, back with atan2');
  const launchSpeed = 30.0;
  const launchAngle = 40.0;
  final launch = Vector3(
    launchSpeed * math.cos(radians(launchAngle)),
    launchSpeed * math.sin(radians(launchAngle)),
  );
  print(
    'ball launched at $launchSpeed m/s, $launchAngle° up: '
    'vx = ${fixed(launch.x)}  vy = ${fixed(launch.y)}',
  );
  print(
    'back again: length = ${fixed(launch.length)}  '
    'angle = atan2(vy, vx) = ${fixed(headingDegrees(launch))}°',
  );
  const sw = Vector3(-3, -3);
  print(
    'arrow ${v2(sw, 0)}: atan(y/x) = '
    '${fixed(degrees(math.atan(sw.y / sw.x)), 1)}° (wrong quarter)   '
    'atan2(y, x) = ${fixed(headingDegrees(sw), 1)}° (correct)',
  );

  // ---------------------------------------------------------------------
  // 4. SUBTRACTION AND RELATIVE VELOCITY
  //
  // enemy − me = the arrow from me to the enemy. Its length is the distance.
  // Subtracting velocities the same way gives the enemy's velocity as seen
  // from my seat. The closing speed is how fast the gap shrinks: minus the
  // part of the relative velocity along the line between us.
  // ---------------------------------------------------------------------
  section('4. Subtraction: relative position and relative velocity');
  const me = Vector3(2, 1, 0);
  const enemy = Vector3(10, 7, 0);
  const myVelocity = Vector3(3, 0, 0);
  const enemyVelocity = Vector3(-1, -3, 0);
  final offset = enemy - me;
  final relativeVelocity = enemyVelocity - myVelocity;
  final closingSpeed = -relativeVelocity.dot(offset) / offset.length;
  print('enemy − me          = ${v3(offset, 1)}   distance = ${offset.length}');
  print('enemy vel − my vel  = ${v3(relativeVelocity, 1)}');
  print(
    'closing speed       = ${fixed(closingSpeed, 1)} m/s   '
    'time to contact ≈ ${fixed(offset.length / closingSpeed, 1)} s',
  );
  final meAt2 = me + myVelocity * 2;
  final enemyAt2 = enemy + enemyVelocity * 2;
  print('check at t = 2 s:   me ${v3(meAt2, 1)}   enemy ${v3(enemyAt2, 1)}');

  // ---------------------------------------------------------------------
  // 5. UNIT VECTORS
  //
  // A unit vector has length 1: pure direction. Normalising = dividing by
  // the length. Multiply a unit vector by a speed to get a velocity.
  // Classic bug: moving by raw input (1, 1) when two keys are held makes
  // diagonal movement √2 ≈ 1.414 times faster.
  // ---------------------------------------------------------------------
  section('5. Unit vectors and normalisation');
  final towardEnemy = offset.normalized();
  print(
    'direction to enemy = ${v3(towardEnemy, 1)}   '
    'length = ${fixed(towardEnemy.length, 1)}',
  );
  print('chase at 4 m/s     = ${v3(towardEnemy * 4, 1)}');
  const input = Vector3(1, 1);
  print(
    'keys right+up raw input ${v2(input, 0)}: speed × '
    '${fixed(input.length)}   normalised ${v2(input.normalized())}: speed × '
    '${fixed(input.normalized().length)}',
  );
  try {
    Vector3.zero.normalized();
  } on StateError catch (e) {
    print('normalising (0, 0, 0): ${e.message}');
  }

  // ---------------------------------------------------------------------
  // 6. i, j, k
  //
  // i, j, k are the unit arrows along x, y, z. "3i − 2j + 5k" is just
  // (3, −2, 5). The letters come from Hamilton's quaternions (1843),
  // numbers a + bi + cj + dk with i² = j² = k² = ijk = −1. Physicists
  // (Gibbs, Heaviside) later kept the i, j, k part and dropped the rest.
  // ---------------------------------------------------------------------
  section('6. i, j, k are the x, y, z axes');
  final built = Vector3.i * 3 - Vector3.j * 2 + Vector3.k * 5;
  print('3i − 2j + 5k = ${v3(built, 0)}');
  print(
    'i·j = ${Vector3.i.dot(Vector3.j)}   i×j = ${v3(Vector3.i.cross(Vector3.j), 0)} = k   '
    'j×k = ${v3(Vector3.j.cross(Vector3.k), 0)} = i   '
    'k×i = ${v3(Vector3.k.cross(Vector3.i), 0)} = j',
  );

  // ---------------------------------------------------------------------
  // 7. PHASORS
  //
  // A wave A·sin(ωt + φ) is the height of an arrow of length A spinning at
  // ω, starting at angle φ. Two waves with the SAME ω spin together, so
  // their sum is the height of the SUM of the arrows: one wave, same ω.
  // Add the arrows by components, or as complex numbers A·e^{iφ}.
  // ---------------------------------------------------------------------
  section('7. Phasors: two same-frequency waves make one');
  const amp1 = 3.0, phase1 = 0.0;
  const amp2 = 4.0, phase2 = 60.0;
  final arrow1 = Vector3(
    amp1 * math.cos(radians(phase1)),
    amp1 * math.sin(radians(phase1)),
  );
  final arrow2 = Vector3(
    amp2 * math.cos(radians(phase2)),
    amp2 * math.sin(radians(phase2)),
  );
  final sum = arrow1 + arrow2;
  print('wave 1: $amp1·sin(ωt + $phase1°)   arrow ${v2(arrow1)}');
  print('wave 2: $amp2·sin(ωt + $phase2°)  arrow ${v2(arrow2)}');
  print(
    'by components: arrow ${v2(sum)}   amplitude = ${fixed(sum.length)}   '
    'phase = ${fixed(headingDegrees(sum))}°',
  );
  final z =
      Complex.polar(amp1, radians(phase1)) +
      Complex.polar(amp2, radians(phase2));
  print(
    'by complex numbers: 3e^(i0°) + 4e^(i60°) = '
    '${fixed(z.real)} + ${fixed(z.imaginary)}i   modulus = '
    '${fixed(z.modulus)}   argument = ${fixed(degrees(z.argument))}°',
  );
  const omega = 2 * math.pi * 50; // 50 Hz mains
  var worst = 0.0;
  for (var n = 0; n <= 1000; n++) {
    final t = n * 0.00002;
    final direct =
        amp1 * math.sin(omega * t + radians(phase1)) +
        amp2 * math.sin(omega * t + radians(phase2));
    final single = sum.length * math.sin(omega * t + math.atan2(sum.y, sum.x));
    worst = math.max(worst, (direct - single).abs());
  }
  print(
    'check at 1001 times over one 50 Hz cycle: largest difference = '
    '${worst < 1e-12 ? '< 1e-12' : worst}',
  );

  // ---------------------------------------------------------------------
  // 8. THE DOT PRODUCT
  //
  // a·b = ax·bx + ay·by + az·bz = |a|·|b|·cos θ.
  // > 0: roughly the same way; 0: at right angles; < 0: opposing.
  // Uses: angle between arrows, "is it in front of me?", work done
  // (force · displacement), projection (shadow of one arrow on another),
  // Lambert lighting (brightness = max(0, normal · direction to light)).
  // ---------------------------------------------------------------------
  section('8. The dot product');
  const a8 = Vector3(1, 0, 0);
  const b8 = Vector3(1, 1, 0);
  print(
    'a = ${v3(a8, 0)}  b = ${v3(b8, 0)}  a·b = ${a8.dot(b8)}  '
    '|a||b| = ${fixed(a8.length * b8.length)}  angle = '
    '${fixed(degrees(a8.angleTo(b8)), 1)}°',
  );
  const guardFacing = Vector3(1, 0, 0);
  for (final target in const [Vector3(5, 2, 0), Vector3(-3, 1, 0)]) {
    final d = guardFacing.dot(target);
    final angle = degrees(guardFacing.angleTo(target));
    print(
      'guard at origin facing +x, target ${v3(target, 0)}: facing·target = '
      '${fixed(d, 1)} → ${d > 0 ? 'in front' : 'behind'}, '
      '${fixed(angle, 1)}° off-centre, '
      'inside a 90° view cone: ${angle <= 45}',
    );
  }
  const force = Vector3(10, 5, 0);
  const displacement = Vector3(4, 0, 0);
  print(
    'push ${v3(force, 0)} N while the crate moves ${v3(displacement, 0)} m: '
    'work = ${force.dot(displacement)} J (the sideways 5 N does nothing)',
  );
  print(
    'projection of ${v3(force, 0)} onto x = '
    '${v3(force.projectOnto(Vector3.i), 0)}',
  );
  const surfaceNormal = Vector3(0, 0, 1);
  for (final toLight in const [
    Vector3(0, 0, 1),
    Vector3(1, 1, 1),
    Vector3(1, 0, 0),
    Vector3(0, 0, -1),
  ]) {
    final l = toLight.normalized();
    final brightness = math.max(0.0, surfaceNormal.dot(l));
    print(
      'Lambert: light direction ${v3(toLight, 0)} → brightness '
      '${fixed(brightness)}',
    );
  }

  // ---------------------------------------------------------------------
  // 9. THE CROSS PRODUCT
  //
  // a × b = (ay·bz − az·by, az·bx − ax·bz, ax·by − ay·bx).
  // It is at right angles to both a and b (right-hand rule picks which of
  // the two ways), and its length |a||b| sin θ is the parallelogram area.
  // b × a = −(a × b). Uses: triangle normals, winding order and backface
  // culling, torque, and "left or right of a line" in 2D.
  // ---------------------------------------------------------------------
  section('9. The cross product');
  const a9 = Vector3(2, 1, 0);
  const b9 = Vector3(1, 3, 0);
  final c9 = a9.cross(b9);
  print('a = ${v3(a9, 0)}  b = ${v3(b9, 0)}');
  print(
    'a × b = ${v3(c9, 0)}   b × a = ${v3(b9.cross(a9), 0)}   '
    '(a×b)·a = ${c9.dot(a9)}   (a×b)·b = ${c9.dot(b9)}',
  );
  print(
    'parallelogram area = |a × b| = ${fixed(c9.length, 1)}   '
    '|a||b| sin θ = ${fixed(a9.length * b9.length * math.sin(a9.angleTo(b9)), 1)}   '
    'triangle = ${fixed(c9.length / 2, 1)}',
  );
  const p0 = Vector3(0, 0, 0), p1 = Vector3(1, 0, 0), p2 = Vector3(0, 1, 0);
  final normalCcw = (p1 - p0).cross(p2 - p0);
  final normalCw = (p2 - p0).cross(p1 - p0);
  print(
    'triangle p0 p1 p2 (anticlockwise seen from +z): normal ${v3(normalCcw, 0)}',
  );
  print(
    'same triangle listed p0 p2 p1 (clockwise):      normal ${v3(normalCw, 0)}',
  );
  const camera = Vector3(0.2, 0.2, 5);
  for (final (name, n) in [('p0 p1 p2', normalCcw), ('p0 p2 p1', normalCw)]) {
    final facing = n.dot(camera - p0);
    print(
      'camera at ${v3(camera, 1)}, order $name: normal·(camera − p0) = '
      '${fixed(facing, 1)} → ${facing > 0 ? 'front face, draw' : 'back face, cull'}',
    );
  }
  const lever = Vector3(0.25, 0, 0);
  for (final pull in const [Vector3(0, 40, 0), Vector3(20, 34.641, 0)]) {
    final torque = lever.cross(pull);
    print(
      'spanner r = ${v3(lever, 2)} m, force ${v3(pull, 1)} N: torque r × F = '
      '${v3(torque, 2)} N·m',
    );
  }
  const lineA = Vector3(0, 0), lineB = Vector3(4, 2);
  for (final c in const [Vector3(1, 3), Vector3(3, -1), Vector3(8, 4)]) {
    final z9 = (lineB - lineA).cross(c - lineA).z;
    print(
      'line ${v2(lineA, 0)}→${v2(lineB, 0)}, point ${v2(c, 0)}: z of cross = '
      '${fixed(z9, 0).padLeft(3)} → ${side(orientation2D(lineA, lineB, c))}',
    );
  }

  // ---------------------------------------------------------------------
  // 10. SCALAR TRIPLE PRODUCT
  //
  // a · (b × c): b × c is the base's area pointing straight up out of the
  // base; dotting with a keeps a's height above it. Area × height = volume
  // of the slanted box. Volume 0 → a, b, c lie in one plane.
  // ---------------------------------------------------------------------
  section('10. Scalar triple product: volume and coplanarity');
  print(
    'box (2,0,0), (0,3,0), (0,0,4): a·(b×c) = '
    '${tripleProduct(const Vector3(2, 0, 0), const Vector3(0, 3, 0), const Vector3(0, 0, 4))}',
  );
  print(
    'slanted box (2,0,0), (1,3,0), (1,1,4): a·(b×c) = '
    '${tripleProduct(const Vector3(2, 0, 0), const Vector3(1, 3, 0), const Vector3(1, 1, 4))}'
    '   (same base, same height)',
  );
  const q0 = Vector3(1, 0, 2), q1 = Vector3(3, 1, 2);
  const q2 = Vector3(0, 2, 2), q3a = Vector3(5, 5, 2), q3b = Vector3(5, 5, 2.3);
  print(
    'quad corner check: q3 = ${v3(q3a, 1)} → volume '
    '${fixed(tripleProduct(q1 - q0, q2 - q0, q3a - q0), 2)} (flat)   '
    'q3 = ${v3(q3b, 1)} → volume '
    '${fixed(tripleProduct(q1 - q0, q2 - q0, q3b - q0), 2)} (bent)',
  );

  // ---------------------------------------------------------------------
  // 11. LINES: r = a + t·d
  //
  // Start at point a, walk t lots of direction d. t is time for movement,
  // or distance along a ray if d is a unit vector. The closest point on
  // the line to p is a + t*·d with t* = (p − a)·d / (d·d): the projection.
  // ---------------------------------------------------------------------
  section('11. Lines: r = a + t·d and the closest point');
  const start = Vector3(0, 1, 0);
  const step = Vector3(2, 0.5, 0);
  print(
    'bullet r(t) = ${v3(start, 0)} + t·${v3(step, 1)}: '
    '${[for (var t = 0; t <= 3; t++) 't=$t ${v3(start + step * t, 1)}'].join('  ')}',
  );
  const lineStart = Vector3(0, 0, 0);
  const lineDir = Vector3(1, 2, 2);
  const point = Vector3(3, 3, 3);
  final closest = closestPointOnLine(point, lineStart, lineDir);
  final tStar = (point - lineStart).dot(lineDir) / lineDir.dot(lineDir);
  print(
    'line through ${v3(lineStart, 0)} along ${v3(lineDir, 0)}, point '
    '${v3(point, 0)}: t* = ${fixed(tStar, 4)}  closest = ${v3(closest)}',
  );
  print(
    'gap = ${v3(point - closest)}   distance = '
    '${fixed(point.distanceTo(closest), 4)}   gap·d = '
    '${fixed((point - closest).dot(lineDir).abs(), 4)} (right angle)',
  );

  // ---------------------------------------------------------------------
  // 12. PLANES AND RAY–PLANE HITS
  //
  // A plane = a point p0 on it + a normal n sticking out of it. Point r is
  // on the plane when n·(r − p0) = 0, i.e. ax + by + cz = d with
  // (a, b, c) = n and d = n·p0. A ray o + t·dir hits it at
  // t = n·(p0 − o) / (n·dir): no hit if n·dir = 0 (parallel) or t < 0
  // (the plane is behind).
  // ---------------------------------------------------------------------
  section('12. Planes and the ray–plane hit test');
  const n12 = Vector3(1, 2, 2);
  const onPlane = Vector3(3, 0, 0);
  print(
    'normal ${v3(n12, 0)} through ${v3(onPlane, 0)}: '
    '${n12.x.toInt()}x + ${n12.y.toInt()}y + ${n12.z.toInt()}z = '
    '${n12.dot(onPlane).toInt()}',
  );
  const testPoint = Vector3(1, 1, 3);
  print(
    'point ${v3(testPoint, 0)}: n·p − d = '
    '${n12.dot(testPoint) - n12.dot(onPlane)}   signed distance = '
    '${fixed((n12.dot(testPoint) - n12.dot(onPlane)) / n12.length)}',
  );
  const eye = Vector3(2, 8, -3);
  for (final dir in const [
    Vector3(1, -2, 1),
    Vector3(1, 0, 0),
    Vector3(0, 1, 0),
  ]) {
    final hit = rayPlaneIntersection(eye, dir, Vector3.zero, Vector3.j);
    print(
      'ray from ${v3(eye, 0)} along ${v3(dir, 0)} vs floor y = 0: '
      '${hit == null ? 'no hit' : 'hit at ${v3(hit, 1)}'}',
    );
  }

  // ---------------------------------------------------------------------
  // 13. EXERCISE ANSWERS (see the end of doc/vectors-3d.md)
  // ---------------------------------------------------------------------
  section('13. Exercise answers');
  const boat = Vector3(0, 8), current = Vector3(1.5, 0);
  final overGround = boat + current;
  print(
    'E1 ground speed = ${fixed(overGround.length, 2)} m/s   angle east of '
    'north = ${fixed(degrees(math.atan2(overGround.x, overGround.y)), 2)}°',
  );
  print(
    'E2 horizontal = ${fixed(50 * math.cos(radians(30)), 2)} N   vertical = '
    '${fixed(50 * math.sin(radians(30)), 2)} N',
  );
  const e3 = Vector3(2, -1, 2);
  print('E3 |v| = ${e3.length}   unit = ${v3(e3.normalized())}');
  const e4a = Vector3(1, 2, 3), e4b = Vector3(3, -1, 1);
  print(
    'E4 a·b = ${e4a.dot(e4b)}   cos θ = '
    '${fixed(e4a.dot(e4b) / (e4a.length * e4b.length), 4)}   θ = '
    '${fixed(degrees(e4a.angleTo(e4b)), 2)}°',
  );
  const e5a = Vector3(0, 0), e5b = Vector3(6, 2);
  for (final c in const [Vector3(2, 3), Vector3(4, -1), Vector3(9, 3)]) {
    print(
      'E5 point ${v2(c, 0)}: z of cross = '
      '${(e5b - e5a).cross(c - e5a).z} → ${side(orientation2D(e5a, e5b, c))}',
    );
  }
  const ta = Vector3(1, 0, 0), tb = Vector3(0, 2, 0), tc = Vector3(0, 0, 3);
  final e6 = (tb - ta).cross(tc - ta);
  print(
    'E6 AB×AC = ${v3(e6, 0)}   |AB×AC| = ${e6.length}   area = '
    '${e6.length / 2}   unit normal = ${v3(e6.normalized())}',
  );
  final e7 = Complex.polar(5, 0) + Complex.polar(5, radians(120));
  print(
    'E7 amplitude = ${fixed(e7.modulus)}   phase = '
    '${fixed(degrees(e7.argument), 1)}°',
  );
  final e8 = rayPlaneIntersection(
    Vector3.zero,
    const Vector3(1, 2, 3),
    const Vector3(2, 2, 2),
    const Vector3(1, 1, 1),
  )!;
  print('E8 hit at ${v3(e8, 1)}');
  print(
    'E8 reversed ray: '
    '${rayPlaneIntersection(Vector3.zero, const Vector3(-1, -2, -3), const Vector3(2, 2, 2), const Vector3(1, 1, 1)) ?? 'no hit'}',
  );
}
