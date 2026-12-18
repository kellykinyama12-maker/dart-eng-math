import 'dart:math' as math;

import 'package:dart_eng_math/dart_eng_math.dart';
import 'package:test/test.dart';

void main() {
  group('Vector3', () {
    test('i × j = k, j × k = i, k × i = j', () {
      expect(Vector3.i.cross(Vector3.j), Vector3.k);
      expect(Vector3.j.cross(Vector3.k), Vector3.i);
      expect(Vector3.k.cross(Vector3.i), Vector3.j);
    });

    test('cross product is anti-commutative', () {
      const a = Vector3(2, -1, 3);
      const b = Vector3(0.5, 4, -2);
      expect(b.cross(a), -a.cross(b));
    });

    test('cross product is perpendicular to both inputs', () {
      const a = Vector3(1, 2, 3);
      const b = Vector3(-4, 0, 2.5);
      final n = a.cross(b);
      expect(n.dot(a), closeTo(0, 1e-12));
      expect(n.dot(b), closeTo(0, 1e-12));
    });

    test('|a × b| is the parallelogram area', () {
      // Base 4 along x, slanted side reaching height 3: area = 4 × 3.
      const a = Vector3(4, 0);
      const b = Vector3(2, 3);
      expect(a.cross(b).length, closeTo(12, 1e-12));
      expect(a.cross(b), const Vector3(0, 0, 12));
    });

    test('length, normalized, angleTo, projectOnto, distanceTo', () {
      const v = Vector3(3, 4);
      expect(v.length, 5);
      expect(v.normalized(), const Vector3(0.6, 0.8));
      expect(
        Vector3.i.angleTo(const Vector3(1, 1)),
        closeTo(math.pi / 4, 1e-12),
      );
      expect(
        const Vector3(3, 4).projectOnto(const Vector3(2, 0)),
        const Vector3(3, 0),
      );
      expect(const Vector3(1, 1, 1).distanceTo(const Vector3(3, 4, 7)), 7);
      expect(
        const Vector3(1, 2) + const Vector3(3, 4) * 2 / 2,
        const Vector3(4, 6),
      );
    });

    test('normalising the zero vector throws', () {
      expect(() => Vector3.zero.normalized(), throwsStateError);
    });

    test('value equality and hashCode', () {
      expect(const Vector3(1, 2, 3), Vector3.fromList([1, 2, 3]));
      expect(
        const Vector3(1, 2, 3).hashCode,
        Vector3.fromList([1, 2, 3]).hashCode,
      );
      expect(const Vector3(1, 2, 3) == const Vector3(1, 2, 4), isFalse);
    });
  });

  test('tripleProduct is box volume and 0 for coplanar vectors', () {
    expect(
      tripleProduct(
        const Vector3(2, 0, 0),
        const Vector3(0, 3, 0),
        const Vector3(0, 0, 4),
      ),
      24,
    );
    expect(
      tripleProduct(
        const Vector3(1, 2, 3),
        const Vector3(2, 0, 1),
        const Vector3(3, 2, 4),
      ),
      closeTo(0, 1e-12),
    );
  });

  test('closestPointOnLine drops a perpendicular', () {
    const p = Vector3(4, 5, 0);
    final c = closestPointOnLine(p, Vector3.zero, const Vector3(1, 1, 0));
    expect(c, const Vector3(4.5, 4.5, 0));
    expect((p - c).dot(const Vector3(1, 1, 0)), closeTo(0, 1e-12));
  });

  group('rayPlaneIntersection', () {
    const floorPoint = Vector3.zero;
    const up = Vector3.j;

    test('hits the floor', () {
      final hit = rayPlaneIntersection(
        const Vector3(2, 8, -3),
        const Vector3(1, -2, 1),
        floorPoint,
        up,
      );
      expect(hit, const Vector3(6, 0, 1));
    });

    test('misses when parallel', () {
      expect(
        rayPlaneIntersection(const Vector3(0, 5, 0), Vector3.i, floorPoint, up),
        isNull,
      );
    });

    test('misses when the plane is behind the ray', () {
      expect(
        rayPlaneIntersection(const Vector3(0, 5, 0), Vector3.j, floorPoint, up),
        isNull,
      );
    });
  });

  test('orientation2D: left, right, collinear', () {
    const a = Vector3(0, 0);
    const b = Vector3(4, 2);
    expect(orientation2D(a, b, const Vector3(1, 3)), 1);
    expect(orientation2D(a, b, const Vector3(3, -1)), -1);
    expect(orientation2D(a, b, const Vector3(8, 4)), 0);
  });
}
