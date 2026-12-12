import 'dart:math' as math;

import 'package:dart_eng_math/dart_eng_math.dart';
import 'package:test/test.dart';

void main() {
  group('linear algebra', () {
    test('solve uses pivoting (zero on the diagonal)', () {
      final a = Matrix.fromRows([
        [0, 2, 1],
        [1, 1, 1],
        [2, 1, 3],
      ]);
      final x = a.solve([7, 6, 13]);
      expect(x[0], closeTo(1, 1e-12));
      expect(x[1], closeTo(2, 1e-12));
      expect(x[2], closeTo(3, 1e-12));
    });

    test('determinant, singular matrices and inverse', () {
      final a = Matrix.fromRows([
        [4, 7],
        [2, 6],
      ]);
      expect(a.determinant(), closeTo(10, 1e-12));
      final identity = a * a.inverse();
      expect(identity.at(0, 0), closeTo(1, 1e-12));
      expect(identity.at(0, 1), closeTo(0, 1e-12));

      final singular = Matrix.fromRows([
        [1, 2],
        [2, 4],
      ]);
      expect(singular.determinant(), 0);
      expect(() => singular.solve([1, 2]), throwsStateError);
    });

    test('matrix power computes Fibonacci', () {
      final q = Matrix.fromRows([
        [1, 1],
        [1, 0],
      ]);
      expect(q.pow(30).at(0, 1), 832040);
    });

    test('power iteration and PageRank', () {
      final a = Matrix.fromRows([
        [2, 0],
        [0, 1],
      ]);
      expect(powerIteration(a).value, closeTo(2, 1e-9));

      // Page 2 is linked to by both others, so it ranks highest.
      final ranks = pageRank([
        [2],
        [2],
        [0],
      ]);
      expect(ranks.reduce((a, b) => a + b), closeTo(1, 1e-9));
      expect(ranks.indexOf(ranks.reduce(math.max)), 2);
    });

    test('vector helpers', () {
      expect(cosineSimilarity([1, 0], [0, 1]), closeTo(0, 1e-15));
      expect(cross([1, 0, 0], [0, 1, 0]), [0, 0, 1]);
      expect(orientation([0, 0], [1, 0], [0, 1]), greaterThan(0));
    });
  });

  group('root finding', () {
    double f(double x) => x * x - 2;

    test('all methods find √2', () {
      expect(bisection(f, 0, 2).root, closeTo(math.sqrt2, 1e-10));
      expect(
        newtonRaphson(f, (x) => 2 * x, 1).root,
        closeTo(math.sqrt2, 1e-12),
      );
      expect(secant(f, 1, 2).root, closeTo(math.sqrt2, 1e-12));
      expect(
        fixedPoint((x) => (x + 2 / x) / 2, 1).root,
        closeTo(math.sqrt2, 1e-12),
      );
    });

    test('newton converges much faster than bisection', () {
      final b = bisection(f, 0, 2);
      final n = newtonRaphson(f, (x) => 2 * x, 1);
      expect(n.iterations, lessThan(b.iterations ~/ 5));
    });

    test('bisection rejects a bracket without a sign change', () {
      expect(() => bisection(f, 2, 3), throwsArgumentError);
    });

    test('lastTrue finds the boundary of a monotone predicate', () {
      expect(lastTrue(1, 1000, (n) => n * n <= 500), 22);
      expect(lastTrue(1, 10, (n) => false), 0);
    });
  });

  group('numerical calculus', () {
    test('default step sizes avoid the NaN trap', () {
      double f(double x) => x * x;
      expect(forwardDifference(f, 3), closeTo(6, 1e-6));
      expect(centralDifference(f, 3), closeTo(6, 1e-9));
      expect(centralDifference(f, 1e8), closeTo(2e8, 1e-1));
      expect(secondDerivative(math.sin, 1), closeTo(-math.sin(1), 1e-6));
    });

    test('integration rules', () {
      expect(trapezoidal(math.sin, 0, math.pi), closeTo(2, 1e-5));
      expect(simpson(math.sin, 0, math.pi), closeTo(2, 1e-10));
      expect(trapezoidalSamples([0, 1, 2, 3, 4], 1), 8);
      expect(() => simpson(math.sin, 0, 1, n: 3), throwsArgumentError);
      final area = monteCarloIntegrate(
        (p) => 1,
        [(0, 2), (0, 3)],
        samples: 10,
        random: math.Random(1),
      );
      expect(area, closeTo(6, 1e-12));
    });

    test('RK4 is far more accurate than Euler', () {
      double growth(double t, double y) => y;
      final euler = solveOde(growth, 0, 1, 0.1, 10, step: eulerStep).last.$2;
      final rk4 = solveOde(growth, 0, 1, 0.1, 10).last.$2;
      expect((rk4 - math.e).abs(), lessThan(1e-5));
      expect((euler - math.e).abs(), greaterThan(0.1));
    });

    test('gradient descent finds the minimum of a bowl', () {
      final result = gradientDescent(
        (p) => math.pow(p[0] - 3, 2) + math.pow(p[1] + 1, 2).toDouble(),
        [0, 0],
      );
      expect(result.x[0], closeTo(3, 1e-6));
      expect(result.x[1], closeTo(-1, 1e-6));
    });

    test('semi-implicit Euler keeps a spring bounded', () {
      final path = semiImplicitEuler((x, v) => -x, 1, 0, 0.1, 10000);
      expect(path.map((s) => s.x.abs()).reduce(math.max), lessThan(1.1));
    });
  });

  group('statistics', () {
    const data = [2, 4, 4, 4, 5, 5, 7, 9];

    test('descriptive statistics', () {
      expect(mean(data), 5);
      expect(variance(data, sample: false), 4);
      expect(standardDeviation(data, sample: false), 2);
      expect(median(data), 4.5);
      expect(percentile([1, 2, 3, 4, 5], 90), closeTo(4.6, 1e-12));
    });

    test('RunningStats is stable with a large offset', () {
      final stats = RunningStats()..addAll(data.map((x) => x + 1e9));
      expect(stats.populationVariance, closeTo(4, 1e-6));
      expect(stats.min, 1e9 + 2);
    });

    test('regression and complexity exponent', () {
      final fit = linearRegression([1, 2, 3, 4], [3, 5, 7, 9]);
      expect(fit.slope, closeTo(2, 1e-12));
      expect(fit.intercept, closeTo(1, 1e-12));
      expect(fit.r2, closeTo(1, 1e-12));
      final sizes = [1000, 2000, 4000, 8000];
      expect(
        complexityExponent(sizes, [for (final n in sizes) 3e-9 * n * n]),
        closeTo(2, 1e-9),
      );
    });

    test('distributions', () {
      expect(poissonProbability(2, 3), closeTo(0.224042, 1e-6));
      expect(poissonCdf(100, 3), closeTo(1, 1e-12));
      expect(normalCdf(1.96), closeTo(0.975, 1e-4));
      expect(normalCdf(0), closeTo(0.5, 1e-7));
      expect(exponentialCdf(1, math.ln2), closeTo(0.5, 1e-12));
    });

    test('Bayes, entropy and queues', () {
      // 1% real incidents, alert catches 99%, 5% false alarms.
      expect(
        bayesPosterior(
          prior: 0.01,
          truePositiveRate: 0.99,
          falsePositiveRate: 0.05,
        ),
        closeTo(0.1667, 1e-4),
      );
      expect(entropyBits([0.5, 0.5]), 1);
      final q = mm1Queue(arrivalRate: 8, serviceRate: 10);
      expect(q.utilization, closeTo(0.8, 1e-12));
      expect(q.avgTimeInSystem, closeTo(0.5, 1e-12));
      expect(
        littlesLaw(arrivalRate: 8, timeInSystem: q.avgTimeInSystem),
        closeTo(q.avgInSystem, 1e-12),
      );
      expect(
        () => mm1Queue(arrivalRate: 10, serviceRate: 10),
        throwsArgumentError,
      );
    });
  });

  group('fourier', () {
    test('FFT matches the naive DFT and inverts', () {
      final x = [1, 2, 3, 4, 0, -1, 2, 5];
      final fast = fftReal(x);
      final slow = dft(x);
      for (var k = 0; k < x.length; k++) {
        expect((fast[k] - slow[k]).modulus, lessThan(1e-9));
      }
      final back = inverseFft(fast);
      for (var i = 0; i < x.length; i++) {
        expect(back[i].real, closeTo(x[i], 1e-9));
      }
      expect(() => fftReal([1, 2, 3]), throwsArgumentError);
    });

    test('dominant frequency of a sampled sine', () {
      final samples = [
        for (var i = 0; i < 256; i++) math.sin(2 * math.pi * 5 * i / 64),
      ];
      expect(dominantFrequency(samples, 64), closeTo(5, 1e-9));
    });

    test('dominant frequency ignores a constant offset', () {
      final hourly = [
        for (var h = 0; h < 24 * 14; h++)
          100 + 40 * math.sin(2 * math.pi * h / 24),
      ];
      // 336 samples are padded to 512, so bin resolution is 1/512 per hour.
      expect(1 / dominantFrequency(hourly, 1), closeTo(24, 0.5));
    });

    test('polynomial multiplication via convolution', () {
      // (x + 1)(x - 1) = x² - 1, highest power first.
      expect(multiplyPolynomials([1, 1], [1, -1]), [1, 0, -1]);
      expect(multiplyPolynomials([1, 2, 3], [4, 5]), [4, 13, 22, 15]);
    });
  });

  group('number theory', () {
    test('gcd, lcm and extended gcd', () {
      expect(gcd(48, 18), 6);
      expect(lcm(4, 6), 12);
      final r = extendedGcd(240, 46);
      expect(r.gcd, 2);
      expect(240 * r.x + 46 * r.y, 2);
    });

    test('modular arithmetic, including large moduli', () {
      expect(modPow(2, 10, 1000), 24);
      expect(
        modPow(3, 200, 1000000007),
        BigInt.from(3)
            .modPow(BigInt.from(200), BigInt.from(1000000007))
            .toInt(),
      );
      const bigPrime = 9223372036854775783; // largest prime below 2^63
      expect(modPow(2, bigPrime - 1, bigPrime), 1); // Fermat's little theorem
      expect(modInverse(3, 11), 4);
      expect(() => modInverse(2, 4), throwsArgumentError);
    });

    test('primality', () {
      expect(primesUpTo(30), [2, 3, 5, 7, 11, 13, 17, 19, 23, 29]);
      expect(isPrime(1000000007), isTrue);
      expect(isPrime(9223372036854775783), isTrue);
      expect(
        isPrime(3215031751),
        isFalse,
      ); // strong pseudoprime to bases 2,3,5,7
      expect(primeFactors(360), [2, 2, 2, 3, 3, 5]);
      expect(eulerPhi(36), 12);
    });

    test('CRT and RSA round trip', () {
      expect(chineseRemainder([2, 3, 2], [3, 5, 7]), 23);
      final key = rsaKeyPair(61, 53, e: 17);
      expect(key.d, 2753);
      expect(rsaDecrypt(rsaEncrypt(65, key.e, key.n), key.d, key.n), 65);
    });

    test('fibonacci, bits and collisions', () {
      expect(fibonacci(90), BigInt.parse('2880067194370816120'));
      expect(fibonacci(200).toString().length, 42);
      expect(bitsNeeded(1000), 10);
      expect(bitsNeeded(1024), 10);
      expect(collisionProbability(23, 365), closeTo(0.5073, 1e-4));
    });
  });
}
