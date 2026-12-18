import 'dart:math' as math;

import 'linear_algebra.dart' as la;

/// An immutable 3D vector (x, y, z) for games, graphics and robotics.
///
/// Use `z = 0` for 2D work: every 2D vector is a 3D vector lying flat in the
/// x–y plane, so the same class (and the cross product) covers both.
///
/// The dot and cross products reuse [la.dot] and [la.cross] from
/// `linear_algebra.dart`; this class adds value semantics and operators.
class Vector3 {
  /// Component along the x axis (the `i` direction).
  final double x;

  /// Component along the y axis (the `j` direction).
  final double y;

  /// Component along the z axis (the `k` direction). Defaults to 0 for 2D.
  final double z;

  /// Creates the vector (x, y, z). Omit [z] for a 2D vector.
  const Vector3(this.x, this.y, [this.z = 0]);

  /// Creates a vector from a list of 2 or 3 numbers.
  factory Vector3.fromList(List<num> values) {
    if (values.length != 2 && values.length != 3) {
      throw ArgumentError.value(values, 'values', 'must have 2 or 3 entries');
    }
    return Vector3(
      values[0].toDouble(),
      values[1].toDouble(),
      values.length == 3 ? values[2].toDouble() : 0,
    );
  }

  /// The zero vector (0, 0, 0).
  static const zero = Vector3(0, 0, 0);

  /// Unit vector along x, written **i** in maths.
  static const i = Vector3(1, 0, 0);

  /// Unit vector along y, written **j** in maths.
  static const j = Vector3(0, 1, 0);

  /// Unit vector along z, written **k** in maths.
  static const k = Vector3(0, 0, 1);

  /// The components as `[x, y, z]`.
  List<double> toList() => [x, y, z];

  /// Tip-to-tail addition.
  Vector3 operator +(Vector3 other) =>
      Vector3(x + other.x, y + other.y, z + other.z);

  /// Subtraction: `b - a` is the arrow from a to b.
  Vector3 operator -(Vector3 other) =>
      Vector3(x - other.x, y - other.y, z - other.z);

  /// The same length, pointing the opposite way.
  Vector3 operator -() => Vector3(-x, -y, -z);

  /// Scales the length by [factor] (a negative factor also flips it).
  Vector3 operator *(num factor) => Vector3(x * factor, y * factor, z * factor);

  /// Divides every component by [divisor].
  Vector3 operator /(num divisor) =>
      Vector3(x / divisor, y / divisor, z / divisor);

  /// Dot product x₁x₂ + y₁y₂ + z₁z₂ = |a||b|cos θ.
  double dot(Vector3 other) => la.dot(toList(), other.toList());

  /// Cross product: perpendicular to both vectors (right-hand rule), with
  /// length equal to the area of the parallelogram they span.
  Vector3 cross(Vector3 other) =>
      Vector3.fromList(la.cross(toList(), other.toList()));

  /// Squared length; cheaper than [length] for comparisons.
  double get lengthSquared => dot(this);

  /// Length (magnitude) √(x² + y² + z²).
  double get length => math.sqrt(lengthSquared);

  /// The unit vector (length 1) pointing the same way.
  ///
  /// Throws [StateError] for the zero vector, which has no direction.
  Vector3 normalized() {
    final len = length;
    if (len == 0) throw StateError('Cannot normalise the zero vector');
    return this / len;
  }

  /// Straight-line distance between two points.
  double distanceTo(Vector3 other) => (this - other).length;

  /// Angle between the two vectors in radians, in [0, π].
  ///
  /// Throws [StateError] if either vector is zero.
  double angleTo(Vector3 other) {
    final denominator = length * other.length;
    if (denominator == 0) throw StateError('Zero vector has no direction');
    return math.acos((dot(other) / denominator).clamp(-1.0, 1.0));
  }

  /// The part of this vector that lies along [direction] (its "shadow").
  ///
  /// Throws [StateError] if [direction] is zero.
  Vector3 projectOnto(Vector3 direction) {
    final d2 = direction.lengthSquared;
    if (d2 == 0) throw StateError('Cannot project onto the zero vector');
    return direction * (dot(direction) / d2);
  }

  @override
  bool operator ==(Object other) =>
      other is Vector3 && other.x == x && other.y == y && other.z == z;

  @override
  int get hashCode => Object.hash(x, y, z);

  @override
  String toString() => 'Vector3($x, $y, $z)';
}

/// Scalar triple product a · (b × c).
///
/// Its absolute value is the volume of the slanted box (parallelepiped) with
/// edges a, b and c. It is 0 exactly when the three vectors are coplanar.
double tripleProduct(Vector3 a, Vector3 b, Vector3 c) => a.dot(b.cross(c));

/// The point on the infinite line `linePoint + t·direction` nearest to
/// [point].
///
/// Throws [ArgumentError] if [direction] is the zero vector.
Vector3 closestPointOnLine(
  Vector3 point,
  Vector3 linePoint,
  Vector3 direction,
) {
  final d2 = direction.lengthSquared;
  if (d2 == 0) {
    throw ArgumentError.value(direction, 'direction', 'must be non-zero');
  }
  final t = (point - linePoint).dot(direction) / d2;
  return linePoint + direction * t;
}

/// Where the ray `origin + t·direction` (t ≥ 0) hits the plane through
/// [planePoint] with normal [planeNormal].
///
/// Returns `null` if the ray is parallel to the plane or the plane is behind
/// the ray's origin.
Vector3? rayPlaneIntersection(
  Vector3 origin,
  Vector3 direction,
  Vector3 planePoint,
  Vector3 planeNormal, {
  double tolerance = 1e-12,
}) {
  final denominator = planeNormal.dot(direction);
  if (denominator.abs() <= tolerance) return null;
  final t = planeNormal.dot(planePoint - origin) / denominator;
  if (t < 0) return null;
  return origin + direction * t;
}

/// Which side of the directed line a → b the point c is on, using x and y
/// only: `1` = left (anticlockwise turn), `-1` = right (clockwise turn),
/// `0` = collinear (within [tolerance]).
int orientation2D(Vector3 a, Vector3 b, Vector3 c, {double tolerance = 1e-12}) {
  final value = la.orientation([a.x, a.y], [b.x, b.y], [c.x, c.y]);
  if (value.abs() <= tolerance) return 0;
  return value > 0 ? 1 : -1;
}
