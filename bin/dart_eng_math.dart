// Command-line front end for quick calculations.
// Run with: dart run dart_eng_math <command> [arguments]
import 'dart:io';

import 'package:dart_eng_math/dart_eng_math.dart';

const _usage = '''
dart_eng_math — engineering maths for developers

Usage: dart run dart_eng_math <command> [arguments]

Commands:
  roots <y> <a_n> ... <a_0>   Solve a_n·x^n + ... + a_0 = y (all complex roots)
  ncr <n> <k>                 Binomial coefficient n choose k (exact, any size)
  prime <n>                   Primality test and prime factors
  fib <n>                     n-th Fibonacci number (exact)
  stats <x1> <x2> ...         Mean, std dev, p50/p95/p99, min/max
  queue <arrivals> <service>  M/M/1 queue: utilisation, latency, in-flight
  collisions <items> <bits>   Chance of a duplicate among random <bits>-bit IDs

Examples:
  dart run dart_eng_math roots 0 1 -6 11 -6
  dart run dart_eng_math stats 12 15 11 230 14 13
  dart run dart_eng_math queue 90 100
''';

void main(List<String> arguments) {
  if (arguments.isEmpty ||
      const {'-h', '--help', 'help'}.contains(arguments.first)) {
    stdout.write(_usage);
    return;
  }
  final [command, ...rest] = arguments;
  try {
    stdout.writeln(_run(command, rest));
  } on FormatException catch (e) {
    _fail('Invalid number: ${e.source}');
  } on ArgumentError catch (e) {
    _fail('${e.message}');
  } on _UsageError catch (e) {
    _fail(e.message);
  }
}

String _run(String command, List<String> args) {
  switch (command) {
    case 'roots':
      _needAtLeast(args, 3, 'roots <y> <a_n> ... <a_0>');
      final [y, ...coeffs] = args.map(num.parse).toList();
      return polynomial(y, coeffs).map((r) => '  $r').join('\n');
    case 'ncr':
      _needExactly(args, 2, 'ncr <n> <k>');
      return '${nCrBig(int.parse(args[0]), int.parse(args[1]))}';
    case 'prime':
      _needExactly(args, 1, 'prime <n>');
      final n = int.parse(args[0]);
      return isPrime(n)
          ? '$n is prime'
          : '$n is not prime${n > 1 ? ' = ${primeFactors(n).join(' × ')}' : ''}';
    case 'fib':
      _needExactly(args, 1, 'fib <n>');
      return '${fibonacci(int.parse(args[0]))}';
    case 'stats':
      _needAtLeast(args, 1, 'stats <x1> <x2> ...');
      final xs = args.map(num.parse).toList();
      final s = RunningStats()..addAll(xs);
      String f(num v) => v.toStringAsFixed(3);
      return [
        'count  ${s.count}',
        'mean   ${f(s.mean)}',
        'stddev ${f(s.standardDeviation)}',
        'min    ${f(s.min)}',
        'p50    ${f(percentile(xs, 50))}',
        'p95    ${f(percentile(xs, 95))}',
        'p99    ${f(percentile(xs, 99))}',
        'max    ${f(s.max)}',
      ].join('\n');
    case 'queue':
      _needExactly(args, 2, 'queue <arrival rate> <service rate>');
      final q = mm1Queue(
        arrivalRate: double.parse(args[0]),
        serviceRate: double.parse(args[1]),
      );
      String ms(double seconds) => '${(seconds * 1000).toStringAsFixed(1)} ms';
      return [
        'utilisation        ${(q.utilization * 100).toStringAsFixed(1)}%',
        'avg time in system ${ms(q.avgTimeInSystem)}',
        'avg wait in queue  ${ms(q.avgWaitInQueue)}',
        'avg in system      ${q.avgInSystem.toStringAsFixed(2)}',
        '(rates are per second)',
      ].join('\n');
    case 'collisions':
      _needExactly(args, 2, 'collisions <items> <bits>');
      final p = collisionProbability(
        int.parse(args[0]),
        BigInt.two.pow(int.parse(args[1])).toDouble(),
      );
      return 'P(at least one duplicate) = ${(p * 100).toStringAsPrecision(4)}%';
    default:
      throw _UsageError('Unknown command "$command". Run with --help.');
  }
}

class _UsageError implements Exception {
  final String message;
  _UsageError(this.message);
}

void _needExactly(List<String> args, int n, String usage) {
  if (args.length != n) throw _UsageError('Usage: $usage');
}

void _needAtLeast(List<String> args, int n, String usage) {
  if (args.length < n) throw _UsageError('Usage: $usage');
}

Never _fail(String message) {
  stderr.writeln('Error: $message');
  exit(64);
}
