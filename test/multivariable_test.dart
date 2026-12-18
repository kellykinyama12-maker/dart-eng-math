import 'dart:math' as math;

import 'package:dart_eng_math/dart_eng_math.dart';
import 'package:test/test.dart';

void main() {
  group('partialDerivative', () {
    test('freezes the other inputs', () {
      double f(List<double> p) => p[0] * p[0] * p[1] + math.sin(p[1]);
      expect(partialDerivative(f, [3, 2], 0), closeTo(12, 1e-8));
      expect(partialDerivative(f, [3, 2], 1), closeTo(9 + math.cos(2), 1e-8));
    });

    test('is accurate for large inputs', () {
      double f(List<double> p) => p[0] * p[0] * p[0] / p[1];
      expect(partialDerivative(f, [1e4, 5], 0), closeTo(6e7, 6e7 * 1e-8));
    });

    test('rejects a bad index', () {
      expect(() => partialDerivative((p) => p[0], [1], 1), throwsRangeError);
    });
  });

  test('numericalHessian matches known second derivatives', () {
    double f(List<double> p) => p[0] * p[0] * p[0] * p[1] * p[1];
    final h = numericalHessian(f, [1, 2]);
    expect(h[0][0], closeTo(24, 1e-5)); // 6xy²
    expect(h[1][1], closeTo(2, 1e-5)); // 2x³
    expect(h[0][1], closeTo(12, 1e-5)); // 6x²y
    expect(h[1][0], h[0][1]);
  });

  group('classifyStationaryPoint', () {
    final origin = <double>[0, 0];
    test('x² + y² is a minimum', () {
      expect(
        classifyStationaryPoint((p) => p[0] * p[0] + p[1] * p[1], origin),
        StationaryPointKind.minimum,
      );
    });

    test('−x² − y² is a maximum', () {
      expect(
        classifyStationaryPoint((p) => -p[0] * p[0] - p[1] * p[1], origin),
        StationaryPointKind.maximum,
      );
    });

    test('x² − y² and xy are saddles', () {
      expect(
        classifyStationaryPoint((p) => p[0] * p[0] - p[1] * p[1], origin),
        StationaryPointKind.saddle,
      );
      expect(
        classifyStationaryPoint((p) => p[0] * p[1], origin),
        StationaryPointKind.saddle,
      );
    });

    test('x⁴ + y⁴ is inconclusive', () {
      expect(
        classifyStationaryPoint(
          (p) => math.pow(p[0], 4) + math.pow(p[1], 4).toDouble(),
          origin,
        ),
        StationaryPointKind.inconclusive,
      );
    });

    test('works in three dimensions', () {
      final o = <double>[0, 0, 0];
      expect(
        classifyStationaryPoint(
          (p) => p[0] * p[0] + p[1] * p[1] + p[2] * p[2] + p[0] * p[1],
          o,
        ),
        StationaryPointKind.minimum,
      );
      expect(
        classifyStationaryPoint(
          (p) => -p[0] * p[0] - 2 * p[1] * p[1] - p[2] * p[2],
          o,
        ),
        StationaryPointKind.maximum,
      );
      expect(
        classifyStationaryPoint(
          (p) => p[0] * p[0] + p[1] * p[1] - p[2] * p[2],
          o,
        ),
        StationaryPointKind.saddle,
      );
    });
  });

  test('classifyHessian spots a saddle in a singular Hessian', () {
    expect(
      classifyHessian([
        [1, 0, 0],
        [0, -1, 0],
        [0, 0, 0],
      ]),
      StationaryPointKind.saddle,
    );
    expect(
      classifyHessian([
        [1, 0],
        [0, 0],
      ]),
      StationaryPointKind.inconclusive,
    );
  });

  group('tripleIntegral', () {
    test('of 1 over a box is its volume', () {
      expect(
        tripleIntegral((x, y, z) => 1, 0, 2, -1, 2, 1, 5),
        closeTo(24, 1e-10),
      );
    });

    test('of xyz factorises', () {
      // (2²/2)(3²/2)(4²/2) = 2 · 4.5 · 8 = 72
      expect(
        tripleIntegral((x, y, z) => x * y * z, 0, 2, 0, 3, 0, 4, panels: 2),
        closeTo(72, 1e-9),
      );
    });

    test('handles a non-polynomial integrand', () {
      // ∭ e^(x+y+z) over [0,1]³ = (e − 1)³
      expect(
        tripleIntegral((x, y, z) => math.exp(x + y + z), 0, 1, 0, 1, 0, 1),
        closeTo(math.pow(math.e - 1, 3), 1e-10),
      );
    });
  });

  group('totalDifferential', () {
    test('adds each input’s contribution', () {
      // P = I²R at I = 2, R = 50: dP = 2IR·dI + I²·dR = 200·0.05 + 4·1
      final dp = totalDifferential(
        (p) => p[0] * p[0] * p[1],
        [2, 50],
        [0.05, 1],
      );
      expect(dp, closeTo(14, 1e-7));
    });

    test('is close to the real change for small nudges', () {
      double f(List<double> p) => p[0] * p[1] * p[2];
      final point = [12.0, 720.0, 0.1];
      final deltas = [0.01, -0.1, 0.0001];
      final actual =
          f([for (var i = 0; i < 3; i++) point[i] + deltas[i]]) - f(point);
      expect(totalDifferential(f, point, deltas), closeTo(actual, 1e-3));
    });

    test('rejects mismatched lengths', () {
      expect(
        () => totalDifferential((p) => p[0], [1, 2], [1]),
        throwsArgumentError,
      );
    });
  });
}
