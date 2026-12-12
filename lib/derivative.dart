import 'dart:math' as math;

/// Power rule: if f(x) = a·x^n then f'(x) = n·a·x^(n−1).
///
/// Evaluates the derivative of a·x^[exp] at [x]. The function argument is
/// kept for API compatibility and is not evaluated.
num deltAXExpN(num x, Function(int) y, {required num a, required int exp}) {
  return a * exp * math.pow(x, exp - 1);
}
