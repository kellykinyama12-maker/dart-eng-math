import 'dart:math' as math;

import 'package:dart_eng_math/dart_eng_math.dart';
import 'package:test/test.dart';

void main() {
  group('meanValue and rmsValue', () {
    test('mean of x² on [0, 3] is 3', () {
      expect(meanValue((x) => x * x, 0, 3), closeTo(3, 1e-12));
    });

    test('rms of sin over a period is 1/√2, of A·sin is A/√2', () {
      expect(
        rmsValue(math.sin, 0, 2 * math.pi),
        closeTo(1 / math.sqrt2, 1e-12),
      );
      expect(
        rmsValue((t) => 5 * math.sin(3 * t), 0, 2 * math.pi),
        closeTo(5 / math.sqrt2, 1e-12),
      );
    });

    test('rms of a constant is its size, mean of sin over a period is 0', () {
      expect(rmsValue((_) => -4, 1, 2), closeTo(4, 1e-12));
      expect(meanValue(math.sin, 0, 2 * math.pi), closeTo(0, 1e-12));
    });

    test('rejects an empty or reversed interval', () {
      expect(() => meanValue(math.sin, 1, 1), throwsArgumentError);
      expect(() => rmsValue(math.sin, 2, 1), throwsArgumentError);
    });
  });

  group('curveCrossings and areaBetween', () {
    test('finds where x and x³ cross', () {
      final xs = curveCrossings((x) => x, (x) => x * x * x, -2, 2);
      expect(xs, hasLength(3));
      expect(xs[0], closeTo(-1, 1e-9));
      expect(xs[1], closeTo(0, 1e-9));
      expect(xs[2], closeTo(1, 1e-9));
    });

    test('crossing curves add up instead of cancelling', () {
      // ∫|x − x³| on [−1, 1] = 2·¼ = ½, although the signed integral is 0.
      expect(
        areaBetween((x) => x, (x) => x * x * x, -1, 1),
        closeTo(0.5, 1e-12),
      );
      // sin and cos on [0, π]: 2√2 exactly.
      expect(
        areaBetween(math.sin, math.cos, 0, math.pi),
        closeTo(2 * math.sqrt2, 1e-12),
      );
    });

    test('without a crossing it is the plain integral, in either order', () {
      expect(areaBetween((x) => x * x, (_) => 0, 0, 3), closeTo(9, 1e-12));
      expect(areaBetween((x) => x * x, (_) => 0, 3, 0), closeTo(9, 1e-12));
    });
  });

  group('volumeOfRevolution', () {
    test('cone of radius r and height h is πr²h/3', () {
      const r = 2.0, h = 5.0;
      expect(
        volumeOfRevolution((x) => r * x / h, 0, h),
        closeTo(math.pi * r * r * h / 3, 1e-10),
      );
    });

    test('sphere of radius 3 is 36π', () {
      expect(
        volumeOfRevolution(
          (x) => math.sqrt(math.max(0, 9 - x * x)),
          -3,
          3,
          panels: 2000,
        ),
        closeTo(36 * math.pi, 1e-6),
      );
    });
  });

  group('centroids', () {
    test('semicircular disc: ȳ = 4r/(3π)', () {
      const r = 2.0;
      final c = centroidOfRegion(
        (x) => math.sqrt(math.max(0, r * r - x * x)),
        -r,
        r,
        panels: 2000,
      );
      expect(c.x, closeTo(0, 1e-9));
      expect(c.y, closeTo(4 * r / (3 * math.pi), 1e-5));
    });

    test('triangle under y = x on [0, 3] has centroid (2, 1)', () {
      final c = centroidOfRegion((x) => x, 0, 3);
      expect(c.x, closeTo(2, 1e-12));
      expect(c.y, closeTo(1, 1e-12));
    });

    test('zero area throws', () {
      expect(() => centroidOfRegion((_) => 0, 0, 1), throwsStateError);
    });
  });

  group('polygons (shoelace)', () {
    const square = [(1.0, 1.0), (3.0, 1.0), (3.0, 3.0), (1.0, 3.0)];

    test('square area and centroid, either winding', () {
      expect(polygonArea(square), 4);
      expect(polygonArea(square.reversed.toList()), 4);
      final c = polygonCentroid(square.reversed.toList());
      expect(c.x, closeTo(2, 1e-12));
      expect(c.y, closeTo(2, 1e-12));
    });

    test('triangle centroid is the mean of its corners', () {
      final c = polygonCentroid(const [(0.0, 0.0), (6.0, 0.0), (0.0, 3.0)]);
      expect(polygonArea(const [(0.0, 0.0), (6.0, 0.0), (0.0, 3.0)]), 9);
      expect(c.x, closeTo(2, 1e-12));
      expect(c.y, closeTo(1, 1e-12));
    });

    test('L-shape centroid is the area-weighted mean of its rectangles', () {
      // 4×1 bar along the bottom plus a 1×3 post on the left (total area 7).
      const shape = [
        (0.0, 0.0),
        (4.0, 0.0),
        (4.0, 1.0),
        (1.0, 1.0),
        (1.0, 4.0),
        (0.0, 4.0),
      ];
      final c = polygonCentroid(shape);
      expect(polygonArea(shape), closeTo(7, 1e-12));
      expect(c.x, closeTo((4 * 2 + 3 * 0.5) / 7, 1e-12));
      expect(c.y, closeTo((4 * 0.5 + 3 * 2.5) / 7, 1e-12));
    });

    test('degenerate input throws', () {
      expect(
        () => polygonArea(const [(0.0, 0.0), (1.0, 1.0)]),
        throwsArgumentError,
      );
      expect(
        () => polygonCentroid(const [(0.0, 0.0), (1.0, 1.0), (2.0, 2.0)]),
        throwsStateError,
      );
    });
  });

  group('second moments', () {
    test('rectangle bh³/12 and the parallel axis shift to its base', () {
      expect(secondMomentOfRectangle(2, 6), 36);
      // About the base: bh³/3 = 144.
      expect(parallelAxis(secondMomentOfRectangle(2, 6), 12, 3), 144);
    });
  });

  group('sinPowerIntegral (reduction formula)', () {
    test('matches the closed forms and numerical integration', () {
      expect(sinPowerIntegral(4), closeTo(3 * math.pi / 16, 1e-15));
      expect(sinPowerIntegral(5), closeTo(8 / 15, 1e-15));
      expect(
        sinPowerIntegral(9),
        closeTo(
          meanValue(
                (x) => math.pow(math.sin(x), 9).toDouble(),
                0,
                math.pi / 2,
              ) *
              math.pi /
              2,
          1e-12,
        ),
      );
    });

    test('negative n throws', () {
      expect(() => sinPowerIntegral(-1), throwsArgumentError);
    });
  });
}
