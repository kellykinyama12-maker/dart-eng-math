/// The Heaviside step H(t) and delayed Laplace transforms e^(−as)·F(s).
///
/// Not exported from `dart_eng_math.dart`; import it directly:
/// `import 'package:dart_eng_math/heaviside.dart';`
library;

import 'dart:math' as math;

import 'laplace.dart' show RationalFunction;
import 'symbolic.dart' show Expr;

/// The Heaviside unit step: 0 before [t] = 0, 1 from then on ("a switch
/// flipped at t = 0"). H(t − a) is the same switch flipped at t = a.
///
/// The value exactly at 0 is a convention; this uses H(0) = 1, which never
/// changes an integral.
double heaviside(num t) => t >= 0 ? 1 : 0;

/// The Laplace transform of a delayed signal f(t − a)·H(t − a): the
/// original transform [transform] = F(s) multiplied by e^(−as).
///
/// e^(−as) isn't a ratio of polynomials, so it can't be folded into a
/// [RationalFunction]; this keeps the delay alongside it instead.
class DelayedTransform {
  /// F(s), the transform of the signal before it was delayed.
  final RationalFunction transform;

  /// The delay a ≥ 0: the switch-on time.
  final double delay;

  DelayedTransform(this.transform, num delay) : delay = delay.toDouble() {
    if (!(delay >= 0) || !delay.isFinite) {
      throw ArgumentError.value(delay, 'delay', 'must be finite and >= 0');
    }
  }

  /// e^(−as)·F(s) at a real [s].
  double call(num s) => math.exp(-delay * s) * transform(s);

  /// The shifted copy f(t − a) as an expression in [variable]. Valid only
  /// for t ≥ a; before that the delayed signal is 0 (see [inverse]).
  Expr shiftedExpression({String variable = 't'}) {
    final f = transform.inverseLaplace(variable: variable);
    if (delay == 0) return f;
    return f
        .substitute(variable, Expr.variable(variable) - Expr.number(delay))
        .simplify();
  }

  /// The delayed signal f(t − a)·H(t − a) as a function of time: 0 before
  /// the switch-on time, the shifted original after it.
  double Function(double t) inverse() {
    final f = transform.inverseLaplace(variable: 't').toFunction('t');
    return (t) => t < delay ? 0 : f(t - delay);
  }

  @override
  String toString() =>
      delay == 0 ? transform.toString() : 'e^(-${_number(delay)}s)·$transform';
}

String _number(double v) =>
    v == v.roundToDouble() ? v.toInt().toString() : v.toString();

/// L{f(t − a)·H(t − a)} = e^(−as)·F(s), the time-shift theorem: switching
/// a signal on [a] seconds later multiplies its transform by e^(−as).
DelayedTransform laplaceOfDelayed(RationalFunction transform, num a) =>
    DelayedTransform(transform, a);
