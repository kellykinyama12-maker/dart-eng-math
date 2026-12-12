import 'dart:math' as math;

/// f'(x) from first principles: f'(x) = lim[h→0] (f(x+h) − f(x)) / h.
///
/// For f(x) = x²: ((x+h)² − x²) / h = (2xh + h²) / h = 2x + h → 2x.
///
/// Numerically, h cannot go to zero: a step like 1e-22 is below the spacing
/// of doubles near x, so x + h == x and the quotient becomes 0/0 = NaN. This
/// uses a central difference with a step scaled to x (≈ ε^(1/3)·max(1,|x|)),
/// which balances truncation against rounding error. See doc/derivatives.md.
num derivative(num Function(num) func, {required num x}) {
  final h = 6.055454452393343e-6 * math.max(1, x.abs());
  return (func(x + h) - func(x - h)) / (2 * h);
}
