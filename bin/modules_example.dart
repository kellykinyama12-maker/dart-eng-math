// Software scenarios for every numerical module.
// Run with: dart run bin/modules_example.dart
// Explanations: doc/README.md
import 'dart:math' as math;

import 'package:dart_eng_math/dart_eng_math.dart';

void section(String title) => print('\n=== $title ===');

String pct(num p, [int digits = 2]) => '${(p * 100).toStringAsFixed(digits)}%';

void main() {
  linearAlgebra();
  rootFinding();
  numericalCalculus();
  statistics();
  fourier();
  numberTheory();
}

void linearAlgebra() {
  section('Linear algebra: semantic search with cosine similarity');
  final docs = {
    'reset password': [0.9, 0.1, 0.0],
    'billing invoice': [0.1, 0.9, 0.2],
    'login problems': [0.8, 0.2, 0.1],
  };
  const query = [0.85, 0.15, 0.05]; // embedding of "can't sign in"
  final ranked = docs.entries.toList()
    ..sort(
      (a, b) => cosineSimilarity(
        query,
        b.value,
      ).compareTo(cosineSimilarity(query, a.value)),
    );
  for (final e in ranked) {
    print(
      '  ${e.key.padRight(16)} ${cosineSimilarity(query, e.value).toStringAsFixed(4)}',
    );
  }

  section('Linear algebra: PageRank');
  // 0: home, 1: blog, 2: docs, 3: about. Everyone links to docs.
  final ranks = pageRank([
    [1, 2, 3],
    [2],
    [0],
    [2],
  ]);
  const names = ['home', 'blog', 'docs', 'about'];
  for (var i = 0; i < ranks.length; i++) {
    print('  ${names[i].padRight(6)} ${ranks[i].toStringAsFixed(4)}');
  }

  section('Linear algebra: solving a system (load balancer weights)');
  // Three servers; find request rates x, y, z such that:
  //   x + y + z = 1000 total, x = 2y (server A is twice B), z = y + 100.
  final rates = Matrix.fromRows([
    [1, 1, 1],
    [1, -2, 0],
    [0, -1, 1],
  ]).solve([1000, 0, 100]);
  print(
    '  A=${rates[0].round()}, B=${rates[1].round()}, C=${rates[2].round()} req/s',
  );

  section('Linear algebra: O(log n) Fibonacci via matrix power');
  final q = Matrix.fromRows([
    [1, 1],
    [1, 0],
  ]);
  print('  F(50) = ${q.pow(50).at(0, 1).toStringAsFixed(0)}');
}

void rootFinding() {
  section('Root finding: max throughput that meets a 200 ms SLO');
  // M/M/1 latency W = 1/(μ − λ) with μ = 50 req/s. Find λ where W = 0.2 s.
  double latencyMinusSlo(double lambda) => 1 / (50 - lambda) - 0.2;
  final r = bisection(latencyMinusSlo, 0, 49.999);
  print(
    '  λ = ${r.root.toStringAsFixed(3)} req/s '
    '(${r.iterations} bisection steps)',
  );

  section('Root finding: Newton vs bisection for √2');
  double f(double x) => x * x - 2;
  final n = newtonRaphson(f, (x) => 2 * x, 1);
  final b = bisection(f, 0, 2);
  print('  Newton:    ${n.root} in ${n.iterations} iterations');
  print('  Bisection: ${b.root} in ${b.iterations} iterations');

  section('Root finding: discrete search (largest batch under 100 ms)');
  double batchMs(int size) => 5 + 0.03 * size * math.log(size);
  final best = lastTrue(1, 1000000, (size) => batchMs(size) <= 100);
  print(
    '  largest batch = $best items (${batchMs(best).toStringAsFixed(1)} ms)',
  );
}

void numericalCalculus() {
  section('Numerical calculus: derivative without the NaN trap');
  double f(double x) => x * x;
  print(
    '  d/dx x² at 3: forward ${forwardDifference(f, 3)}, '
    'central ${centralDifference(f, 3)}',
  );

  section('Numerical calculus: total requests from a rate graph');
  // req/s sampled every 60 s over 10 minutes.
  const rps = [120, 135, 150, 210, 260, 240, 190, 160, 140, 130, 125];
  print('  ≈ ${trapezoidalSamples(rps, 60).round()} requests');

  section('Numerical calculus: training a model with gradient descent');
  // Fit y = w·x + b to points by minimising mean squared error.
  const xs = [1.0, 2.0, 3.0, 4.0], ys = [3.1, 4.9, 7.2, 8.8];
  double mse(List<double> p) {
    var s = 0.0;
    for (var i = 0; i < xs.length; i++) {
      s += math.pow(p[0] * xs[i] + p[1] - ys[i], 2);
    }
    return s / xs.length;
  }

  final fit = gradientDescent(mse, [0, 0], learningRate: 0.05);
  print(
    '  w = ${fit.x[0].toStringAsFixed(3)}, b = ${fit.x[1].toStringAsFixed(3)} '
    'after ${fit.iterations} steps (loss ${fit.value.toStringAsFixed(4)})',
  );

  section('Numerical calculus: game physics — Euler vs semi-implicit Euler');
  // Spring: x'' = -x. Energy should stay constant (amplitude 1).
  var x = 1.0, v = 0.0;
  for (var i = 0; i < 1000; i++) {
    final a = -x;
    x += v * 0.1;
    v += a * 0.1;
  }
  final stable = semiImplicitEuler((x, v) => -x, 1, 0, 0.1, 1000).last;
  print(
    '  explicit Euler after 100 s:      x = ${x.toStringAsFixed(1)} (exploded)',
  );
  print(
    '  semi-implicit Euler after 100 s: x = ${stable.x.toStringAsFixed(3)} (bounded)',
  );
}

void statistics() {
  section('Statistics: latency percentiles');
  final random = math.Random(42);
  final latencies = [
    for (var i = 0; i < 10000; i++)
      -math.log(1 - random.nextDouble()) * 40 + 10, // exponential tail
  ];
  print(
    '  mean ${mean(latencies).toStringAsFixed(1)} ms, '
    'p50 ${percentile(latencies, 50).toStringAsFixed(1)}, '
    'p95 ${percentile(latencies, 95).toStringAsFixed(1)}, '
    'p99 ${percentile(latencies, 99).toStringAsFixed(1)} ms',
  );

  section('Statistics: measuring real complexity from benchmarks');
  final sizes = [1000, 2000, 4000, 8000, 16000];
  final times = [
    for (final n in sizes)
      1e-6 * n * math.log(n) * (1 + 0.02 * random.nextDouble()),
  ];
  print(
    '  fitted exponent k ≈ ${complexityExponent(sizes, times).toStringAsFixed(2)} '
    '(n log n looks like ~n^1.1)',
  );

  section('Statistics: alert fatigue (Bayes)');
  final p = bayesPosterior(
    prior: 0.001,
    truePositiveRate: 0.99,
    falsePositiveRate: 0.01,
  );
  print('  1-in-1000 real incidents, 99% detection, 1% false alarms:');
  print('  P(real | alert) = ${pct(p)}');

  section('Statistics: traffic spikes (Poisson)');
  print(
    '  avg 4 errors/min. P(≥ 10 in a minute) = '
    '${pct(1 - poissonCdf(9, 4), 3)}',
  );

  section('Statistics: queueing — why 90% utilisation hurts');
  for (final load in [0.5, 0.8, 0.9, 0.95, 0.99]) {
    final q = mm1Queue(arrivalRate: load * 100, serviceRate: 100);
    print(
      '  ${pct(load, 0).padLeft(4)} busy -> avg latency '
      '${(q.avgTimeInSystem * 1000).toStringAsFixed(0).padLeft(4)} ms, '
      '${q.avgInSystem.toStringAsFixed(1)} requests in flight',
    );
  }
}

void fourier() {
  section('Fourier: detecting a daily cycle in hourly metrics');
  final random = math.Random(7);
  final hourly = [
    for (var h = 0; h < 24 * 14; h++)
      100 + 40 * math.sin(2 * math.pi * h / 24) + 10 * random.nextDouble(),
  ];
  final cyclesPerHour = dominantFrequency(hourly, 1);
  print('  dominant period ≈ ${(1 / cyclesPerHour).toStringAsFixed(1)} hours');

  section('Fourier: multiplying polynomials / big numbers via FFT');
  // 123 × 456 as digit polynomials (highest digit first), then carry.
  final digits = multiplyPolynomials([1, 2, 3], [4, 5, 6]);
  var carry = 0;
  final out = <int>[];
  for (final d in digits.reversed) {
    final total = d.toInt() + carry;
    out.add(total % 10);
    carry = total ~/ 10;
  }
  while (carry > 0) {
    out.add(carry % 10);
    carry ~/= 10;
  }
  print('  123 × 456 = ${out.reversed.join()}');
}

void numberTheory() {
  section('Number theory: toy RSA');
  final key = rsaKeyPair(61, 53, e: 17);
  final cipher = rsaEncrypt(42, key.e, key.n);
  print('  public (n=${key.n}, e=${key.e}), private d=${key.d}');
  print(
    '  42 -> encrypted $cipher -> decrypted ${rsaDecrypt(cipher, key.d, key.n)}',
  );

  section('Number theory: hashing and IDs');
  print(
    '  32-bit IDs, 77,000 items: collision chance '
    '${pct(collisionProbability(77000, math.pow(2, 32)))}',
  );
  print('  bits needed for 10 million users: ${bitsNeeded(10000000)}');
  print(
    '  is 2^61 − 1 prime (Mersenne, used in hashing)? '
    '${isPrime((1 << 61) - 1)}',
  );

  section('Number theory: scheduling');
  print('  jobs every 6 min and 10 min coincide every ${lcm(6, 10)} min');
  print('  F(100) = ${fibonacci(100)}');
}
