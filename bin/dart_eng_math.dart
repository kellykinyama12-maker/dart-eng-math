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
  diff <expr> [var] [order]   Symbolic derivative, e.g. diff "x^2*sin(x)"
  antiderivative <expr> [var] Symbolic indefinite integral (+ C)
  integrate <expr> <a> <b>    Definite integral; bounds may be inf / -inf
  limit <expr> <a | inf>      Limit as x → a (or → ∞)
  series <expr> [terms] [at]  Taylor series (Maclaurin when at = 0)
  laplace <expr>              Laplace transform of f(t), e.g. "t*exp(-t)"
  ilaplace <num…> / <den…>    Inverse Laplace of N(s)/D(s), coefficients
                              highest power first, e.g. ilaplace 1 / 1 3 2

Examples:
  dart run dart_eng_math roots 0 1 -6 11 -6
  dart run dart_eng_math stats 12 15 11 230 14 13
  dart run dart_eng_math queue 90 100
  dart run dart_eng_math diff "1/(1 + exp(-x))"
  dart run dart_eng_math integrate "exp(-x**2)" -inf inf
  dart run dart_eng_math limit "sin(x)/x" 0
  dart run dart_eng_math series "exp(x)" 6
  dart run dart_eng_math ilaplace 1 / 1 3 2

Expressions accept ^ or ** for powers. On Windows, dart.bat passes
arguments through cmd.exe, which strips ^, so use ** there.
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
    _fail('${e.message}${e.source == null ? '' : ': ${e.source}'}');
  } on ArgumentError catch (e) {
    _fail('${e.message}');
  } on StateError catch (e) {
    _fail(e.message);
  } on UnsupportedError catch (e) {
    _fail('${e.message}');
  } on _UsageError catch (e) {
    _fail(e.message);
  }
}

double _bound(String s) => switch (s.toLowerCase()) {
  'inf' || '+inf' || 'infinity' => double.infinity,
  '-inf' || '-infinity' => double.negativeInfinity,
  _ => Expr.parse(s).evaluate(), // allows pi, pi/2, 2e, ...
};

num _number(String s) =>
    num.tryParse(s) ?? (throw _UsageError('Invalid number: "$s"'));

int _integer(String s) =>
    int.tryParse(s) ?? (throw _UsageError('Invalid integer: "$s"'));

double Function(double) _singleVariable(String source) {
  final e = Expr.parse(source);
  final vars = e.variables;
  if (vars.length > 1) throw _UsageError('Use one variable, got $vars');
  final f = e.toFunction(vars.isEmpty ? 'x' : vars.single);
  return (x) => f(x);
}

String _run(String command, List<String> args) {
  switch (command) {
    case 'antiderivative':
      if (args.isEmpty || args.length > 2) {
        throw _UsageError('Usage: antiderivative <expr> [variable]');
      }
      final e = Expr.parse(args[0]);
      final variable = args.length > 1
          ? args[1]
          : (e.variables.toList()..sort()).firstOrNull ?? 'x';
      return '${e.antiderivative(variable)} + C';
    case 'series':
      if (args.isEmpty || args.length > 3) {
        throw _UsageError('Usage: series <expr> [terms] [at]');
      }
      final e = Expr.parse(args[0]);
      final vars = e.variables;
      if (vars.length > 1) throw _UsageError('Use one variable, got $vars');
      final variable = vars.isEmpty ? 'x' : vars.single;
      final terms = args.length > 1 ? _integer(args[1]) : 8;
      final at = args.length > 2 ? _bound(args[2]) : 0.0;
      return taylorSeries(
        e,
        variable,
        at,
        terms,
      ).format(variable: variable, at: at);
    case 'laplace':
      _needExactly(args, 1, 'laplace <expr in t>');
      final e = Expr.parse(args[0]);
      final vars = e.variables;
      if (vars.length > 1) throw _UsageError('Use one variable, got $vars');
      return 'F(s) = ${e.laplace(variable: vars.isEmpty ? 't' : vars.single)}';
    case 'ilaplace':
      final slash = args.indexOf('/');
      if (slash < 1 || slash == args.length - 1) {
        throw _UsageError('Usage: ilaplace <numerator…> / <denominator…>');
      }
      final transform = RationalFunction.fromCoefficients(
        args.sublist(0, slash).map(_number).toList(),
        args.sublist(slash + 1).map(_number).toList(),
      );
      return 'f(t) = ${transform.inverseLaplace()}';
    case 'diff':
      if (args.isEmpty || args.length > 3) {
        throw _UsageError('Usage: diff <expr> [variable] [order]');
      }
      final e = Expr.parse(args[0]);
      final variable = args.length > 1
          ? args[1]
          : (e.variables.toList()..sort()).firstOrNull ?? 'x';
      final order = args.length > 2 ? _integer(args[2]) : 1;
      return '${e.derivative(variable, order)}';
    case 'integrate':
      _needExactly(args, 3, 'integrate <expr> <a> <b>');
      final f = _singleVariable(args[0]);
      final a = _bound(args[1]), b = _bound(args[2]);
      final finite = a.isFinite && b.isFinite;
      return '${finite ? adaptiveSimpson(f, a, b) : improperIntegral(f, a, b)}';
    case 'limit':
      _needExactly(args, 2, 'limit <expr> <a | inf | -inf>');
      final f = _singleVariable(args[0]);
      final a = _bound(args[1]);
      return a.isFinite
          ? '${limit(f, a)}'
          : '${limitAtInfinity(f, negative: a < 0)}';
    case 'roots':
      _needAtLeast(args, 3, 'roots <y> <a_n> ... <a_0>');
      final [y, ...coeffs] = args.map(_number).toList();
      return polynomial(y, coeffs).map((r) => '  $r').join('\n');
    case 'ncr':
      _needExactly(args, 2, 'ncr <n> <k>');
      return '${nCrBig(_integer(args[0]), _integer(args[1]))}';
    case 'prime':
      _needExactly(args, 1, 'prime <n>');
      final n = _integer(args[0]);
      return isPrime(n)
          ? '$n is prime'
          : '$n is not prime${n > 1 ? ' = ${primeFactors(n).join(' × ')}' : ''}';
    case 'fib':
      _needExactly(args, 1, 'fib <n>');
      return '${fibonacci(_integer(args[0]))}';
    case 'stats':
      _needAtLeast(args, 1, 'stats <x1> <x2> ...');
      final xs = args.map(_number).toList();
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
        arrivalRate: _number(args[0]).toDouble(),
        serviceRate: _number(args[1]).toDouble(),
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
        _integer(args[0]),
        BigInt.two.pow(_integer(args[1])).toDouble(),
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
