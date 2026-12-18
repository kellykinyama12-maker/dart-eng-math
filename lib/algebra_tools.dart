/// Small algebra helpers: number bases, polynomial division, sign charts
/// for inequalities and Cramer's rule.
///
/// Not exported from `dart_eng_math.dart`; import it directly:
/// `import 'package:dart_eng_math/algebra_tools.dart';`
library;

import 'dart:math' as math;

import 'calculus.dart' show Polynomial;
import 'linear_algebra.dart' show Matrix;

const _digits = '0123456789abcdefghijklmnopqrstuvwxyz';

void _checkBase(int base) {
  if (base < 2 || base > 36) {
    throw ArgumentError.value(base, 'base', 'must be between 2 and 36');
  }
}

/// Writes [value] in [base] (2–36) by repeated division: each remainder is
/// the next digit, read from right to left. Digits above 9 are `a`–`z`;
/// negative values get a leading `-`.
///
/// `toBase(255, 16)` is `ff`, `toBase(-5, 2)` is `-101`.
String toBase(int value, int base) {
  _checkBase(base);
  if (value == 0) return '0';
  final out = <String>[];
  var v = value;
  while (v != 0) {
    // remainder() keeps the sign of v, so this also works for the most
    // negative int, whose absolute value doesn't fit in an int.
    out.add(_digits[v.remainder(base).abs()]);
    v = v ~/ base;
  }
  return '${value < 0 ? '-' : ''}${out.reversed.join()}';
}

/// Reads [digits] written in [base] (2–36) using place value: each step
/// multiplies the total so far by the base and adds the next digit.
/// Letters are case-insensitive and a leading `-` or `+` is allowed.
///
/// Throws [FormatException] for empty input or a digit that is not valid in
/// [base].
int fromBase(String digits, int base) {
  _checkBase(base);
  var text = digits.trim().toLowerCase();
  var negative = false;
  if (text.startsWith('-') || text.startsWith('+')) {
    negative = text.startsWith('-');
    text = text.substring(1);
  }
  if (text.isEmpty) throw FormatException('No digits', digits);
  var total = 0;
  for (final ch in text.split('')) {
    final d = _digits.indexOf(ch);
    if (d < 0 || d >= base) {
      throw FormatException('"$ch" is not a base-$base digit', digits);
    }
    total = negative ? total * base - d : total * base + d;
  }
  return total;
}

/// Writes [value] (whole and fractional part) in [base] (2–36).
///
/// The fractional part uses repeated multiplication: multiply by the base,
/// the whole part that pops out is the next digit, keep the rest. Stops when
/// nothing is left or after [maxDigits] digits; a trailing `…` marks a
/// result that was cut off. `fractionToBase(0.625, 2)` is `0.101`;
/// `fractionToBase(0.1, 2, 8)` is `0.00011001…`.
///
/// Uses `double` arithmetic, so in bases that are not powers of two the
/// last few of many digits can be affected by rounding.
String fractionToBase(double value, int base, [int maxDigits = 20]) {
  _checkBase(base);
  if (!value.isFinite) {
    throw ArgumentError.value(value, 'value', 'must be finite');
  }
  if (maxDigits < 0) {
    throw ArgumentError.value(maxDigits, 'maxDigits', 'must be >= 0');
  }
  final sign = value < 0 ? '-' : '';
  final magnitude = value.abs();
  final whole = magnitude.truncateToDouble();
  final wholeDigits = whole < 9e15
      ? toBase(whole.toInt(), base)
      : BigInt.from(whole).toRadixString(base);
  var rest = magnitude - whole;
  if (rest == 0) return '$sign$wholeDigits';
  final out = StringBuffer();
  for (var i = 0; i < maxDigits && rest > 0; i++) {
    rest *= base;
    final digit = rest.floor();
    out.write(_digits[digit]);
    rest -= digit;
  }
  return '$sign$wholeDigits.$out${rest > 0 ? '…' : ''}';
}

/// Long division of polynomials: [dividend] = quotient × [divisor] +
/// remainder, with the remainder's degree below the divisor's.
///
/// The same algorithm as grade-school long division, on coefficient lists:
/// divide the leading terms, subtract that multiple of the divisor, repeat.
/// Dividing by x − a leaves the constant remainder p(a) (remainder theorem).
({Polynomial quotient, Polynomial remainder}) dividePolynomial(
  Polynomial dividend,
  Polynomial divisor,
) {
  if (divisor.isZero) throw ArgumentError('Cannot divide by zero polynomial');
  final rest = dividend.coefficients.toList();
  final d = divisor.coefficients;
  if (dividend.degree < divisor.degree || dividend.isZero) {
    return (quotient: Polynomial(const [0]), remainder: dividend);
  }
  final quotient = <double>[];
  for (var i = 0; i <= rest.length - d.length; i++) {
    final factor = rest[i] / d.first;
    quotient.add(factor);
    for (var j = 0; j < d.length; j++) {
      rest[i + j] -= factor * d[j];
    }
  }
  return (
    quotient: Polynomial(quotient),
    remainder: Polynomial(rest.sublist(rest.length - d.length + 1)),
  );
}

/// One stretch of the number line and the sign of the function on it.
/// [from] may be −∞ and [to] may be +∞; the end points themselves are
/// critical points (zeros or undefined) and are not included.
typedef SignInterval = ({double from, double to, int sign});

/// Sign chart of [numerator] / [denominator] (or of [numerator] alone):
/// the open intervals between consecutive real roots of either polynomial,
/// each with the sign (+1, −1 or 0) of the function there.
///
/// The sign can only change at a root, so testing one point inside each
/// interval is enough. This solves inequalities such as p(x) > 0 or
/// N(x)/D(x) ≤ 0: keep the intervals with the sign you want, then decide
/// about the end points separately (roots of D are never allowed).
List<SignInterval> signChart(Polynomial numerator, [Polynomial? denominator]) {
  final den = denominator ?? Polynomial(const [1]);
  if (den.isZero) throw ArgumentError('Denominator must be non-zero');
  final critical = <double>[
    if (!numerator.isZero) ...numerator.realRoots(),
    ...den.realRoots(),
  ]..sort();
  final points = <double>[];
  for (final x in critical) {
    if (points.isEmpty ||
        (x - points.last).abs() > 1e-9 * math.max(1, x.abs())) {
      points.add(x);
    }
  }
  final ends = [double.negativeInfinity, ...points, double.infinity];
  int signAt(double x) => (numerator(x) / den(x)).sign.toInt();
  return [
    for (var i = 0; i + 1 < ends.length; i++)
      (
        from: ends[i],
        to: ends[i + 1],
        sign: signAt(_inside(ends[i], ends[i + 1])),
      ),
  ];
}

double _inside(double a, double b) {
  if (a.isInfinite && b.isInfinite) return 0;
  if (a.isInfinite) return b - 1;
  if (b.isInfinite) return a + 1;
  return (a + b) / 2;
}

/// Solves the square system A·x = b by Cramer's rule:
/// xᵢ = det(Aᵢ) / det(A), where Aᵢ is A with column i replaced by b.
///
/// Elegant for 2×2 and 3×3 by hand, but it needs n + 1 determinants, so use
/// `Matrix.solve` for anything bigger. Throws [StateError] if A is singular
/// (det(A) is zero relative to the size of its entries).
List<double> cramer(List<List<num>> a, List<num> b) {
  final n = a.length;
  if (n == 0 || a.any((row) => row.length != n)) {
    throw ArgumentError('Cramer\'s rule needs a square matrix');
  }
  if (b.length != n) {
    throw ArgumentError('b must have $n entries, got ${b.length}');
  }
  final det = Matrix.fromRows(a).determinant();
  // Hadamard's bound: |det A| ≤ product of the row lengths.
  var bound = 1.0;
  for (final row in a) {
    bound *= math.sqrt(row.fold<double>(0, (s, x) => s + x * x));
  }
  if (det == 0 || det.abs() <= 1e-12 * bound) {
    throw StateError('Matrix is singular: Cramer\'s rule needs det(A) ≠ 0');
  }
  return [
    for (var i = 0; i < n; i++)
      Matrix.fromRows([
            for (var r = 0; r < n; r++)
              [for (var c = 0; c < n; c++) c == i ? b[r] : a[r][c]],
          ]).determinant() /
          det,
  ];
}
