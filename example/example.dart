import 'package:dart_eng_math/dart_eng_math.dart';

void main() {
  // Symbolic derivative, and the same derivative by backpropagation.
  print(Expr.parse('x^2*sin(x)').derivative('x')); // 2*x*sin(x) + x^2*cos(x)
  print(gradientAt((p) => p[0] * p[1] + p[0].sin(), [2, 3]).gradient);

  // All roots of x³ − 6x² + 11x − 6 = 0, as Complex numbers.
  print(polynomial(0, [1, -6, 11, -6])); // [1.0, 2.0, 3.0]

  // 5-node Raft cluster, each node up 99% of the time.
  print(kOutOfNReliability(3, 5, 0.99)); // 0.99999…

  // Latency SLO: p99 of a sample.
  print(percentile([12, 15, 11, 230, 14, 13], 99));

  // Why 90% CPU hurts: M/M/1 latency at 90 req/s on a 100 req/s server.
  print(mm1Queue(arrivalRate: 90, serviceRate: 100).avgTimeInSystem); // 0.1 s

  // Simplify a gnarly condition.
  print(
    simplifyBoolean([
      'a',
      'b',
      'c',
    ], (v) => (v['a']! && v['b']!) || (v['a']! && !v['b']!) || v['c']!),
  ); // a || c
}
