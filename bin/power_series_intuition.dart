// Where power series come from — an intuition-first walkthrough.
//
// Run with: dart run bin/power_series_intuition.dart
// Longer write-up: doc/series.md#where-power-series-come-from-the-intuition
//
// THE QUESTION
// A CPU only has instructions for +, −, × and ÷. There is no "sin" circuit.
// Yet math.sin(1.0) returns 0.8414709848. How?
//
// THE ANSWER IN ONE LINE
// Anything built from + and × alone is a polynomial, c₀ + c₁x + c₂x² + …,
// so the library finds a polynomial that *behaves like* sin near 0 and
// evaluates that. A power series is the recipe for finding it:
//
//     f(x) = f(0) + f'(0)·x + f''(0)/2!·x² + f'''(0)/3!·x³ + …
//
// Each section below builds one piece of that idea and prints the numbers
// that prove it:
//
//   0. Why "only + and ×" always produces c₀ + c₁x + c₂x² + … (and where
//      the c's and the powers come from).
//   1. You already use power series: dead reckoning (position + speed·t + …).
//   2. Deriving the formula by "matching" eˣ at 0, one derivative at a time.
//   3. The same game for sin x, whose derivatives go round in a cycle.
//   4. Adding terms one by one: the partial sums close in on the answer.
//   5. Far from 0 you need many more terms, so libraries shrink x first.
//   6. Why a series can stop working: 1/(1 − x) has a "wall" at x = 1.
//   7. A free error estimate: the first term you drop ≈ the error you make.
import 'dart:math' as math;

import 'package:dart_eng_math/dart_eng_math.dart';

void section(String title) => print('\n=== $title ===');

String fixed(num x, [int digits = 7]) => x.toStringAsFixed(digits);

/// A polynomial as a coefficient list in ASCENDING order: index k holds cₖ,
/// the number multiplying xᵏ. [3, -2, -1, 1] means 3 − 2x − x² + x³.
class Coeffs {
  final List<double> c;
  const Coeffs(this.c);

  /// Adding: same powers add up, bucket by bucket.
  Coeffs operator +(Coeffs other) => Coeffs([
    for (var k = 0; k < math.max(c.length, other.c.length); k++)
      (k < c.length ? c[k] : 0) + (k < other.c.length ? other.c[k] : 0),
  ]);

  /// Multiplying: every term times every term; xⁱ·xʲ = xⁱ⁺ʲ, so the
  /// product lands in bucket i + j.
  Coeffs operator *(Coeffs other) {
    final out = List<double>.filled(c.length + other.c.length - 1, 0);
    for (var i = 0; i < c.length; i++) {
      for (var j = 0; j < other.c.length; j++) {
        out[i + j] += c[i] * other.c[j];
      }
    }
    return Coeffs(out);
  }

  /// Horner's rule: c₀ + x(c₁ + x(c₂ + x·c₃)). One × and one + per
  /// coefficient.
  double call(double x) => c.reversed.fold(0.0, (acc, ck) => acc * x + ck);

  @override
  String toString() {
    String number(double v) =>
        v == v.roundToDouble() ? v.toInt().toString() : v.toString();
    final out = StringBuffer();
    for (var k = 0; k < c.length; k++) {
      if (c[k] == 0) continue;
      final magnitude = c[k].abs();
      final digits = magnitude == 1 && k > 0 ? '' : number(magnitude);
      if (out.isEmpty) {
        if (c[k] < 0) out.write('−');
      } else {
        out.write(c[k] < 0 ? ' − ' : ' + ');
      }
      out.write('$digits${_power(k)}');
    }
    return out.isEmpty ? '0' : out.toString();
  }

  static String _power(int k) => switch (k) {
    0 => '',
    1 => 'x',
    _ => 'x^$k',
  };
}

void main() {
  // ---------------------------------------------------------------------
  // 0. WHY "ONLY + AND ×" GIVES c₀ + c₁x + c₂x² + …
  //
  // Take any program whose only inputs are x and fixed numbers, and whose
  // only operations are +, − and ×. Follow what can happen:
  //   * x × x × x            -> x³          (repeated × makes POWERS)
  //   * 5 × x²               -> 5x²         (a number times a power)
  //   * 5x² + 2x² + x        -> 7x² + x     (+ collects equal powers)
  //   * (x + 1) × (x − 2)    -> x² − x − 2  (× of sums: every term times
  //                                          every term, then collect)
  // Whatever the program, the result always tidies up into "one number per
  // power of x". Those numbers are the coefficients c₀, c₁, c₂, …: a
  // Map<power, number>, or simply a list indexed by power. Subtraction is
  // + with a coefficient of −1; dividing by a fixed number just scales the
  // c's. (Dividing by something containing x is different: it gives a
  // ratio of two polynomials.)
  //
  // Below, the same program runs twice: once on numbers, and once on
  // coefficient lists, where x is the list [0, 1] (0 + 1·x).
  // ---------------------------------------------------------------------
  section('0. Any +/× program is secretly a polynomial');
  {
    double program(double x) => (x + 1) * (x - 2) * x + 3;
    const one = Coeffs([1]), two = Coeffs([2]), three = Coeffs([3]);
    const x = Coeffs([0, 1]);
    final xPlus1 = x + one;
    final xMinus2 = x + two * const Coeffs([-1]);
    final step1 = xPlus1 * xMinus2;
    final step2 = step1 * x;
    final expanded = step2 + three;
    print('x + 1                 -> c = ${xPlus1.c}   $xPlus1');
    print('x − 2                 -> c = ${xMinus2.c}   $xMinus2');
    print('(x + 1)(x − 2)        -> c = ${step1.c}   $step1');
    print('… × x                 -> c = ${step2.c}   $step2');
    print('… + 3                 -> c = ${expanded.c}   $expanded');
    // The library's Polynomial stores the same numbers highest power first.
    final library = Polynomial([1, -1, -2, 3]);
    for (final v in [-1.5, 0.5, 2.0, 10.0]) {
      print(
        'x = ${v.toString().padLeft(4)}:  program ${program(v)}   '
        'Horner on c ${expanded(v)}   Polynomial ${library(v)}',
      );
    }
    // Polynomials can't stay between −1 and 1 forever the way sin does: the
    // highest power always wins eventually. So a polynomial can only *imitate*
    // sin over a limited range — which is why we need the recipe below.
    const sinNearZero = Coeffs([0, 1, 0, -1 / 6, 0, 1 / 120]);
    for (final v in [0.5, 2.0, 10.0]) {
      print(
        'x − x³/6 + x⁵/120 at x = ${v.toString().padLeft(4)}: '
        '${fixed(sinNearZero(v), 4).padLeft(10)}   sin x = '
        '${fixed(math.sin(v), 4)}',
      );
    }
  }

  // ---------------------------------------------------------------------
  // 1. DEAD RECKONING IS A POWER SERIES
  //
  // To guess where a car will be a moment from now, you use what you know
  // *right now*:
  //
  //   s(t) ≈ s₀            where it is        (the value,       f(0))
  //        + v·t           how fast it moves  (the slope,       f'(0))
  //        + ½·a·t²        how speed changes  (the curvature,   f''(0))
  //        + ⅙·j·t³        how that changes   (the jerk,        f'''(0))
  //
  // Every term is a correction to the previous guess. The guess is
  // excellent for small t and drifts as you predict further ahead. That is
  // exactly the behaviour of every power series: accurate near the point
  // you expand around, less so far away. GPS and game engines extrapolate
  // positions between updates this way.
  // ---------------------------------------------------------------------
  section('1. Dead reckoning is a power series');
  // A car at 10 m, moving at 4 m/s, accelerating at 2 m/s² (and the true
  // motion has a little jerk: s(t) = 10 + 4t + t² + 0.1t³).
  double truth(double t) => 10 + 4 * t + t * t + 0.1 * t * t * t;
  print('t      position only   + speed   + acceleration   true');
  for (final t in [0.1, 0.5, 1.0, 3.0]) {
    print(
      '${t.toString().padRight(6)} '
      '${fixed(10, 2).padRight(15)} '
      '${fixed(10 + 4 * t, 2).padRight(9)} '
      '${fixed(10 + 4 * t + t * t, 2).padRight(16)} '
      '${fixed(truth(t), 2)}',
    );
  }
  print('Each extra term corrects the guess; all are great for small t.');

  // ---------------------------------------------------------------------
  // 2. THE MATCHING GAME: DERIVING THE FORMULA
  //
  // Assume f can be written as a polynomial with unknown coefficients:
  //
  //   f(x)    = c₀ + c₁x + c₂x²  + c₃x³  + c₄x⁴ + …
  //
  // Make it match f at x = 0. The trick: putting x = 0 deletes every term
  // that still contains an x, leaving exactly one coefficient each time.
  //
  //   value:     f(0)    = c₀
  //   slope:     f'(x)   = c₁ + 2c₂x + 3c₃x² + 4c₄x³ + …   → f'(0)   = c₁
  //   curvature: f''(x)  = 2c₂ + 6c₃x + 12c₄x² + …        → f''(0)  = 2c₂
  //   next:      f'''(x) = 6c₃ + 24c₄x + …                → f'''(0) = 6c₃
  //
  // The divisors 1, 1, 2, 6, 24, … are n!: differentiating xⁿ n times
  // multiplies by n·(n−1)·…·1. Undo that and you get the whole formula:
  //
  //   cₙ = f⁽ⁿ⁾(0) / n!
  //
  // For eˣ every derivative is eˣ again and e⁰ = 1, so cₙ = 1/n!:
  //   eˣ = 1 + x + x²/2 + x³/6 + x⁴/24 + …
  //
  // The loop below plays the game literally: differentiate, plug in 0,
  // divide by n!. The library function maclaurinSeries does the same.
  // ---------------------------------------------------------------------
  section('2. The matching game for e^x');
  final f = Expr.parse('exp(x)');
  var derivative = f;
  var factorial = 1.0;
  print('n   f⁽ⁿ⁾(x)   f⁽ⁿ⁾(0)   ÷ n!   = coefficient cₙ');
  for (var n = 0; n < 6; n++) {
    if (n > 0) factorial *= n;
    final atZero = derivative.evaluate({'x': 0});
    print(
      '$n   ${derivative.toString().padRight(8)}  $atZero       '
      '${factorial.toInt().toString().padRight(4)}   ${fixed(atZero / factorial, 6)}',
    );
    derivative = derivative.derivative('x');
  }
  print('maclaurinSeries does exactly this: ${maclaurinSeries(f, 'x', 6)}');

  // ---------------------------------------------------------------------
  // 3. THE SAME GAME FOR sin x
  //
  // The derivatives of sin go round a cycle of four:
  //   sin → cos → −sin → −cos → sin → …
  // At 0 they are 0, 1, 0, −1, 0, 1, 0, −1, …
  //
  // The zeros remove every even power, and the ±1 make the signs alternate:
  //   sin x = x − x³/3! + x⁵/5! − x⁷/7! + …
  //
  // No memorising needed: the cycle *produces* the formula.
  // ---------------------------------------------------------------------
  section('3. The matching game for sin x: derivatives go round a cycle');
  derivative = Expr.parse('sin(x)');
  for (var n = 0; n < 8; n++) {
    print(
      'd$n: ${derivative.toString().padRight(9)} at 0 → '
      '${derivative.evaluate({'x': 0}).round()}',
    );
    derivative = derivative.derivative('x');
  }
  print('So sin x = ${PowerSeries.sin(8)}');

  // ---------------------------------------------------------------------
  // 4. WATCHING THE PARTIAL SUMS CLOSE IN
  //
  // "Infinite sum" sounds scary, but in practice you add terms until the
  // answer stops changing. Because n! grows so fast, each term of eˣ or
  // sin x is much smaller than the one before, so the running total locks
  // onto the true value quickly: about one more correct digit per term
  // here. Four terms of sin(1) already give 5 correct digits.
  // ---------------------------------------------------------------------
  section('4. Watching partial sums close in');
  print('e^1 = ${math.e}');
  final expSums = PowerSeries.exp(10).partialSums(1);
  for (var k = 0; k < expSums.length; k++) {
    print(
      '  ${k + 1} terms: ${fixed(expSums[k])}   '
      'error ${(expSums[k] - math.e).abs().toStringAsExponential(1)}',
    );
  }
  print('sin(1) = ${math.sin(1)}');
  final sinSums = PowerSeries.sin(8).partialSums(1);
  for (final k in [1, 3, 5, 7]) {
    print('  up to x^$k: ${fixed(sinSums[k])}');
  }

  // ---------------------------------------------------------------------
  // 5. FAR FROM 0 YOU NEED MORE TERMS
  //
  // The series is built from information at x = 0, like dead reckoning
  // from "now". The further x is from 0, the bigger xⁿ gets, so more terms
  // are needed before the factorials win.
  //
  // Real libraries therefore never sum many terms. They first shrink the
  // input with an identity (for sin: sin(x + 2π) = sin x, sin(π − x) =
  // sin x) until x is small, then evaluate a short, fixed polynomial with
  // Horner's rule: a handful of multiply-adds.
  // ---------------------------------------------------------------------
  section('5. Far from 0 you need more terms');
  for (final x in [0.5, 2.0, 6.0]) {
    final sums = PowerSeries.sin(30).partialSums(x);
    final needed = sums.indexWhere((s) => (s - math.sin(x)).abs() < 1e-6) + 1;
    print('sin($x): $needed terms for 6 correct digits');
  }
  print('That is why libraries first shrink x (sin(x + 2π) = sin x).');

  // ---------------------------------------------------------------------
  // 6. WHY A SERIES CAN STOP WORKING: THE "WALL"
  //
  // 1/(1 − x) = 1 + x + x² + x³ + … , derived with no calculus at all:
  // call the answer S. Since S·(1 − x) = 1, we get S = 1 + x·S. Substitute
  // S into itself again and again, like unrolling a recursive call:
  //   S = 1 + x(1 + xS) = 1 + x + x²S = 1 + x + x² + x³ + …
  //
  // But at x = 2 the true value is 1/(1 − 2) = −1, while 1 + 2 + 4 + 8 + …
  // shoots off to infinity. The function divides by zero at x = 1, a
  // "wall". A series built at 0 can only be trusted out to the nearest
  // wall. That distance is the RADIUS OF CONVERGENCE (here 1):
  //   |x| < 1 → partial sums settle on the true value
  //   |x| > 1 → they run away, however many terms you add
  //
  // eˣ and sin x have no walls, so their series work for every x (they
  // just need more terms far away, as section 5 showed).
  // ---------------------------------------------------------------------
  section('6. 1/(1 − x) = 1 + x + x² + … and its wall at x = 1');
  final geometric = PowerSeries.geometric(30);
  for (final x in [0.5, 0.9, 1.5, 2.0]) {
    final sums = geometric.partialSums(x);
    print(
      'x = $x: true ${fixed(1 / (1 - x), 3).padRight(8)} '
      'sum of 5 terms ${fixed(sums[4], 3).padRight(9)} '
      'of 30 terms ${fixed(sums[29], 3)}',
    );
  }
  print('Inside |x| < 1 the sums settle; outside they run away.');
  print('Estimated radius of convergence: ${geometric.radiusOfConvergence}');

  // ---------------------------------------------------------------------
  // 7. A FREE ERROR ESTIMATE
  //
  // When the terms shrink quickly, the first term you leave out is about
  // the size of the error you make. Keep sin x ≈ x − x³/6 at x = 0.1, and
  // the next term, x⁵/120, predicts the error before you compute it.
  //
  // This is the same reasoning behind the accuracy of finite differences,
  // ODE steppers like RK4, Newton's method, and the (1 + x)ʳ ≈ 1 + r·x
  // rule of thumb: they are all "the first few terms of a power series",
  // and their error is the first dropped term.
  // ---------------------------------------------------------------------
  section('7. Error estimate for free: the first dropped term');
  const x = 0.1;
  final approx = x - x * x * x / 6; // sin x up to x³
  print('sin(0.1) ≈ x − x³/6 = $approx');
  print(
    'actual error ${(approx - math.sin(x)).abs().toStringAsExponential(2)}, '
    'next term x⁵/120 = ${(math.pow(x, 5) / 120).toStringAsExponential(2)}',
  );
}
