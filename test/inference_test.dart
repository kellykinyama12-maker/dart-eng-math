import 'dart:math' as math;

import 'package:dart_eng_math/dart_eng_math.dart';
import 'package:test/test.dart';

void main() {
  // Reference values below are the standard t and chi-square table values
  // (or closed forms where one exists) to the precision the tables give.
  group('Student t distribution', () {
    test('two-sided p-values match standard t tables', () {
      expect(studentTTwoSidedPValue(2.0, 10), closeTo(0.0734, 1e-4));
      expect(studentTTwoSidedPValue(2.228, 10), closeTo(0.05, 1e-4));
      expect(studentTTwoSidedPValue(0, 7), closeTo(1, 1e-12));
    });

    test('CDF matches closed forms for 1 and 2 degrees of freedom', () {
      // df = 1 (Cauchy): 1/2 + atan(t)/π.  df = 2: 1/2 + t / (2√(2 + t²)).
      expect(studentTCdf(1, 1), closeTo(0.75, 1e-12));
      expect(studentTCdf(-3, 1), closeTo(0.5 + math.atan(-3) / math.pi, 1e-12));
      expect(studentTCdf(1, 2), closeTo(0.5 + 1 / (2 * math.sqrt(3)), 1e-12));
    });

    test('quantiles match standard t tables', () {
      expect(studentTQuantile(0.975, 1), closeTo(12.706, 1e-3));
      expect(studentTQuantile(0.975, 4), closeTo(2.776, 1e-3));
      expect(studentTQuantile(0.975, 10), closeTo(2.228, 1e-3));
      expect(studentTQuantile(0.975, 30), closeTo(2.042, 1e-3));
      expect(studentTQuantile(0.95, 10), closeTo(1.812, 1e-3));
      expect(studentTQuantile(0.025, 10), closeTo(-2.228, 1e-3));
      expect(studentTQuantile(0.975, double.infinity), closeTo(1.960, 1e-3));
    });

    test('rejects invalid arguments', () {
      expect(() => studentTCdf(1, 0), throwsArgumentError);
      expect(() => studentTQuantile(1, 5), throwsArgumentError);
      expect(() => studentTQuantile(0.5, -1), throwsArgumentError);
    });
  });

  group('chi-square distribution', () {
    test('5% critical values from standard chi-square tables', () {
      expect(chiSquarePValue(3.841, 1), closeTo(0.05, 1e-4));
      expect(chiSquarePValue(5.991, 2), closeTo(0.05, 1e-4));
      expect(chiSquarePValue(11.070, 5), closeTo(0.05, 1e-4));
      expect(chiSquarePValue(18.307, 10), closeTo(0.05, 1e-4));
    });

    test('matches closed forms', () {
      // df = 2: P(X > x) = e^(−x/2).  df = 1: P(X <= 1) = P(|Z| <= 1).
      expect(chiSquarePValue(7, 2), closeTo(math.exp(-3.5), 1e-12));
      expect(chiSquareCdf(1, 1), closeTo(0.682689, 1e-6));
      expect(chiSquareCdf(0, 3), 0);
      expect(chiSquarePValue(0, 3), 1);
    });
  });

  group('t-tests', () {
    test('one-sample t-test', () {
      // mean 14, s = √10, n = 5 → t = (14 − 12) / (√10/√5) = √2.
      final r = oneSampleTTest([10, 12, 14, 16, 18], 12);
      expect(r.statistic, closeTo(math.sqrt2, 1e-12));
      expect(r.degreesOfFreedom, 4);
      expect(r.pValue, closeTo(studentTTwoSidedPValue(math.sqrt2, 4), 1e-15));
      final greater = oneSampleTTest(
        [10, 12, 14, 16, 18],
        12,
        alternative: TestAlternative.greater,
      );
      expect(greater.pValue, closeTo(r.pValue / 2, 1e-12));
    });

    test('Welch t-test statistic and fractional degrees of freedom', () {
      // a: mean 3, s² = 2.5; b: mean 7, s² = 10; n = 5 each.
      // se² = 0.5 + 2 = 2.5 → t = −4/√2.5; df = 2.5² / (0.25/4 + 4/4).
      final r = welchTTest([1, 2, 3, 4, 5], [3, 5, 7, 9, 11]);
      expect(r.statistic, closeTo(-4 / math.sqrt(2.5), 1e-12));
      expect(r.degreesOfFreedom, closeTo(6.25 / 1.0625, 1e-12));
      final less = welchTTest(
        [1, 2, 3, 4, 5],
        [3, 5, 7, 9, 11],
        alternative: TestAlternative.less,
      );
      expect(less.pValue, closeTo(r.pValue / 2, 1e-12));
    });

    test('rejects too few values or zero spread', () {
      expect(() => oneSampleTTest([5], 1), throwsArgumentError);
      expect(() => oneSampleTTest([5, 5, 5], 1), throwsArgumentError);
      expect(() => welchTTest([1, 1], [2, 2]), throwsArgumentError);
    });
  });

  group('meanConfidenceInterval', () {
    test('uses the t multiplier', () {
      // mean 14, s/√n = √2, t(0.975, 4) = 2.776 → 14 ± 3.926.
      final ci = meanConfidenceInterval([10, 12, 14, 16, 18]);
      expect(ci.mean, 14);
      expect(ci.marginOfError, closeTo(3.926, 1e-3));
      expect(ci.lower, closeTo(10.074, 1e-3));
      expect(ci.upper, closeTo(17.926, 1e-3));
      final wider = meanConfidenceInterval([10, 12, 14, 16, 18], 0.99);
      expect(wider.marginOfError, greaterThan(ci.marginOfError));
    });

    test('rejects bad confidence or sample size', () {
      expect(() => meanConfidenceInterval([1, 2], 1), throwsArgumentError);
      expect(() => meanConfidenceInterval([1]), throwsArgumentError);
    });
  });

  group('chi-square tests', () {
    test('goodness of fit, with weights rescaled to the total', () {
      // 60 rolls, expected 10 each: (25 + 4 + 1 + 4 + 0 + 100) / 10 = 13.4.
      final r = chiSquareGoodnessOfFit(
        [5, 8, 9, 8, 10, 20],
        [1, 1, 1, 1, 1, 1],
      );
      expect(r.statistic, closeTo(13.4, 1e-12));
      expect(r.degreesOfFreedom, 5);
      expect(r.pValue, closeTo(0.0199, 1e-4));
      final counts = chiSquareGoodnessOfFit(
        [5, 8, 9, 8, 10, 20],
        [10, 10, 10, 10, 10, 10],
      );
      expect(counts.statistic, closeTo(13.4, 1e-12));
    });

    test('independence on a 2 x 2 table', () {
      // Expected 12, 18, 28, 42 → χ² = 4/12 + 4/18 + 4/28 + 4/42.
      final r = chiSquareIndependence([
        [10, 20],
        [30, 40],
      ]);
      expect(r.statistic, closeTo(4 / 12 + 4 / 18 + 4 / 28 + 4 / 42, 1e-12));
      expect(r.degreesOfFreedom, 1);
      expect(r.pValue, closeTo(chiSquarePValue(r.statistic, 1), 1e-15));
    });

    test('rejects malformed input', () {
      expect(() => chiSquareGoodnessOfFit([1, 2], [1]), throwsArgumentError);
      expect(() => chiSquareGoodnessOfFit([1, 2], [0, 1]), throwsArgumentError);
      expect(
        () => chiSquareIndependence([
          [1, 2],
          [3],
        ]),
        throwsArgumentError,
      );
      expect(
        () => chiSquareIndependence([
          [0, 2],
          [0, 3],
        ]),
        throwsArgumentError,
      );
    });
  });

  group('permutationTest', () {
    test('identical groups give p = 1', () {
      final r = permutationTest(
        [5, 5, 5],
        [5, 5, 5],
        iterations: 200,
        random: math.Random(1),
      );
      expect(r.observedDifference, 0);
      expect(r.pValue, 1);
    });

    test('agrees with the exact answer for clearly separated groups', () {
      // Only 2 of the C(8, 4) = 70 splits are as extreme → exact p = 2/70.
      final r = permutationTest(
        [10, 11, 12, 13],
        [1, 2, 3, 4],
        iterations: 20000,
        random: math.Random(2),
      );
      expect(r.observedDifference, 9);
      expect(r.pValue, closeTo(2 / 70, 0.005));
    });

    test('rejects empty groups and bad iteration counts', () {
      expect(() => permutationTest([], [1]), throwsArgumentError);
      expect(
        () => permutationTest([1], [2], iterations: 0),
        throwsArgumentError,
      );
    });
  });

  group('twoProportionZTest', () {
    test('pooled z statistic', () {
      // pA = 0.6, pB = 0.4, pooled 0.5: se = √(0.25 · 2/100) → z = 0.2/se.
      final r = twoProportionZTest(
        successesA: 60,
        trialsA: 100,
        successesB: 40,
        trialsB: 100,
      );
      expect(r.statistic, closeTo(0.2 / math.sqrt(0.005), 1e-12));
      expect(r.degreesOfFreedom, double.infinity);
      expect(r.pValue, closeTo(0.0047, 1e-4));
      expect(r.isSignificant(), isTrue);
    });

    test('rejects impossible counts and zero variation', () {
      expect(
        () => twoProportionZTest(
          successesA: 5,
          trialsA: 4,
          successesB: 1,
          trialsB: 4,
        ),
        throwsArgumentError,
      );
      expect(
        () => twoProportionZTest(
          successesA: 0,
          trialsA: 10,
          successesB: 0,
          trialsB: 10,
        ),
        throwsArgumentError,
      );
    });
  });
}
