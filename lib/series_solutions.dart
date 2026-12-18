/// Power-series solutions of differential equations: a generic recurrence
/// runner, Bessel functions Jₙ (and their zeros), Legendre polynomials Pₙ
/// (values, exact coefficients and roots) and the gamma function Γ.
///
/// Walkthrough: doc/series-solutions.md.
library;

import 'dart:math' as math;

import 'root_finding.dart' show bisection, newtonRaphson;

/// A coefficient recurrence for y = Σ aₙxⁿ.
///
/// Called with n ≥ 2 and the coefficients found so far, `a[0]` … `a[n − 1]`
/// (`a.length == n`); returns aₙ. Must not modify [a].
typedef SeriesRecurrence = double Function(int n, List<double> a);

/// Runs a power-series recurrence: starts from a₀ = [a0], a₁ = [a1] and
/// calls [recurrence] for n = 2, 3, … until [count] coefficients exist.
///
/// Matching coefficients after substituting y = Σ aₙxⁿ into a differential
/// equation usually gives "aₙ in terms of earlier a's"; this is that loop.
/// For y'' = −y the recurrence is `(n, a) => -a[n - 2] / (n * (n - 1))`,
/// and a₀ = 1, a₁ = 0 gives the coefficients of cos x.
///
/// For a first-order equation pass a₁ from the equation itself (for y' = y,
/// a₁ = a₀). Returns a list of length [count] (the first [count]
/// coefficients, lowest power first).
List<double> seriesSolutionCoefficients(
  SeriesRecurrence recurrence,
  double a0,
  double a1,
  int count,
) {
  if (count < 0) throw ArgumentError.value(count, 'count', 'must be >= 0');
  final a = <double>[a0, a1];
  for (var n = 2; n < count; n++) {
    a.add(recurrence(n, List.unmodifiable(a)));
  }
  return a.sublist(0, math.min(count, a.length));
}

const _lanczos = [
  0.99999999999980993,
  676.5203681218851,
  -1259.1392167224028,
  771.32342877765313,
  -176.61502916214059,
  12.507343278686905,
  -0.13857109526572012,
  9.9843695780195716e-6,
  1.5056327351493116e-7,
];

/// The gamma function Γ(x): the factorial stretched to non-whole numbers,
/// with Γ(n + 1) = n! and Γ(x + 1) = x·Γ(x).
///
/// Whole numbers 1…171 return the exact factorial product; other values use
/// the Lanczos approximation (g = 7, about 15 significant digits) and the
/// reflection formula Γ(x)Γ(1 − x) = π / sin(πx) for x < ½.
/// Throws [ArgumentError] at the poles 0, −1, −2, … .
double gammaFunction(double x) {
  if (x == x.roundToDouble()) {
    if (x <= 0) throw ArgumentError.value(x, 'x', 'Γ has a pole here');
    if (x <= 171) {
      var product = 1.0;
      for (var k = 2; k < x; k++) {
        product *= k;
      }
      return product;
    }
  }
  if (x < 0.5) {
    return math.pi / (math.sin(math.pi * x) * gammaFunction(1 - x));
  }
  final z = x - 1;
  var sum = _lanczos[0];
  for (var i = 1; i < _lanczos.length; i++) {
    sum += _lanczos[i] / (z + i);
  }
  final t = z + 7.5;
  return math.sqrt(2 * math.pi) * math.pow(t, z + 0.5) * math.exp(-t) * sum;
}

/// Jᵥ(x) for a real order ν ≥ 0 and x ≥ 0 by the Frobenius power series
///
///   Jᵥ(x) = Σₖ (−1)ᵏ (x/2)^(2k+ν) / (k! Γ(k + ν + 1)).
///
/// Every term is computed from the previous one, so this is a plain loop.
/// Terms grow to about e^x / x before they shrink, so digits cancel: expect
/// about 1e-12 absolute accuracy up to x ≈ 12, and fewer correct digits
/// beyond (about 1e-9 at x = 20). For whole orders prefer [besselJ].
double besselJReal(double nu, double x) {
  if (nu < 0) throw ArgumentError.value(nu, 'nu', 'must be >= 0');
  if (x < 0) throw ArgumentError.value(x, 'x', 'must be >= 0');
  if (x == 0) return nu == 0 ? 1.0 : 0.0;
  final half = x / 2;
  var term = math.pow(half, nu) / gammaFunction(nu + 1);
  var sum = term;
  for (var k = 1; k < 500; k++) {
    term *= -half * half / (k * (k + nu));
    sum += term;
    if (k > half && term.abs() < 1e-17 * sum.abs()) break;
  }
  return sum;
}

/// Jₙ(x), the Bessel function of the first kind of whole order [n].
///
/// For |x| ≤ 12 this sums the power series
/// Σₖ (−1)ᵏ (x/2)^(2k+n) / (k! (k + n)!) (about 1e-13 absolute accuracy).
/// Larger |x| makes the series lose digits to cancellation, so there it
/// switches to Miller's backward recurrence Jₖ₋₁ = (2k/x)Jₖ − Jₖ₊₁,
/// normalised with J₀ + 2(J₂ + J₄ + …) = 1, which stays accurate to about
/// 1e-14 for any x. Negative orders and arguments use
/// J₋ₙ = (−1)ⁿJₙ and Jₙ(−x) = (−1)ⁿJₙ(x).
double besselJ(int n, double x) {
  if (n < 0) return (n.isOdd ? -1 : 1) * besselJ(-n, x);
  if (x < 0) return (n.isOdd ? -1 : 1) * besselJ(n, -x);
  if (x == 0) return n == 0 ? 1.0 : 0.0;
  if (x <= 12) return _besselSeries(n, x);
  return _besselMiller(n, x);
}

double _besselSeries(int n, double x) {
  final half = x / 2;
  var term = 1.0;
  for (var k = 1; k <= n; k++) {
    term *= half / k;
  }
  var sum = term;
  for (var k = 1; k < 500; k++) {
    term *= -half * half / (k * (k + n));
    sum += term;
    if (k > half && term.abs() < 1e-17 * math.max(sum.abs(), 1e-300)) break;
  }
  return sum;
}

double _besselMiller(int n, double x) {
  final top = math.max(n, x.ceil());
  var start = top + 30 + (2 * math.sqrt(40.0 * top)).ceil();
  if (start.isOdd) start++;
  var next = 0.0; // J_{k+1}
  var current = 1e-30; // J_k, arbitrary small seed
  var result = 0.0;
  var norm = 0.0;
  for (var k = start; k > 0; k--) {
    final previous = 2 * k / x * current - next; // J_{k−1}
    next = current;
    current = previous;
    if (k - 1 == n) result = current;
    if ((k - 1).isEven && k - 1 > 0) norm += 2 * current;
    if (current.abs() > 1e250) {
      // Rescale to avoid overflow; only ratios matter.
      next *= 1e-250;
      current *= 1e-250;
      result *= 1e-250;
      norm *= 1e-250;
    }
  }
  norm += current; // J₀
  return result / norm;
}

/// The first [count] positive zeros of Jₙ (n ≥ 0), in increasing order.
///
/// Scans x upwards in steps of 0.25 (consecutive zeros are about π apart)
/// and polishes every sign change with [bisection] to about 1e-14.
/// For J₀ these are 2.404825557695773, 5.520078110286311, … — the
/// vibration modes of a round drum.
List<double> besselJZeros(int n, int count) {
  if (n < 0) throw ArgumentError.value(n, 'n', 'must be >= 0');
  if (count < 0) throw ArgumentError.value(count, 'count', 'must be >= 0');
  double f(double x) => besselJ(n, x);
  final zeros = <double>[];
  const step = 0.25;
  var lo = step;
  var fLo = f(lo);
  while (zeros.length < count) {
    final hi = lo + step;
    final fHi = f(hi);
    if (fLo == 0) {
      zeros.add(lo);
    } else if (fLo * fHi < 0) {
      zeros.add(bisection(f, lo, hi, tolerance: 1e-15).root);
    }
    lo = hi;
    fLo = fHi;
  }
  return zeros;
}

/// Pₙ(x), the Legendre polynomial of degree [n], by the three-term
/// recurrence (k + 1)Pₖ₊₁ = (2k + 1)x·Pₖ − k·Pₖ₋₁ from P₀ = 1, P₁ = x.
///
/// Stable for all |x| ≤ 1 (and fine outside); costs n steps.
double legendreP(int n, double x) => _legendrePair(n, x).$1;

/// (Pₙ(x), Pₙ₋₁(x)) by the three-term recurrence.
(double, double) _legendrePair(int n, double x) {
  if (n < 0) throw ArgumentError.value(n, 'n', 'must be >= 0');
  if (n == 0) return (1.0, 0.0);
  var previous = 1.0, current = x;
  for (var k = 1; k < n; k++) {
    final next = ((2 * k + 1) * x * current - k * previous) / (k + 1);
    previous = current;
    current = next;
  }
  return (current, previous);
}

/// The coefficients of Pₙ(x), lowest power first: `[c₀, c₁, …, cₙ]` with
/// Pₙ(x) = c₀ + c₁x + … + cₙxⁿ.
///
/// Runs the same three-term recurrence on coefficient lists. The values are
/// fractions with power-of-two denominators, so they are exact in a double
/// up to about n = 40. Example: `legendreCoefficients(2)` is
/// `[-0.5, 0.0, 1.5]`, i.e. (3x² − 1)/2.
List<double> legendreCoefficients(int n) {
  if (n < 0) throw ArgumentError.value(n, 'n', 'must be >= 0');
  var previous = <double>[1];
  if (n == 0) return previous;
  var current = <double>[0, 1];
  for (var k = 1; k < n; k++) {
    final next = List<double>.filled(k + 2, 0);
    for (var i = 0; i < current.length; i++) {
      next[i + 1] += (2 * k + 1) * current[i] / (k + 1);
    }
    for (var i = 0; i < previous.length; i++) {
      next[i] -= k * previous[i] / (k + 1);
    }
    previous = current;
    current = next;
  }
  return current;
}

/// The [n] roots of Pₙ in increasing order, all inside (−1, 1).
///
/// These are the nodes of n-point Gauss–Legendre quadrature (the 5 roots of
/// P₅ are the nodes used by `gaussLegendre`). Each root is polished with
/// [newtonRaphson] from the classic starting guess cos(π(i − ¼)/(n + ½)).
List<double> legendreRoots(int n) {
  if (n < 1) throw ArgumentError.value(n, 'n', 'must be >= 1');
  double p(double x) => legendreP(n, x);
  double dp(double x) {
    final (pn, pn1) = _legendrePair(n, x);
    return n * (x * pn - pn1) / (x * x - 1);
  }

  final roots = [
    for (var i = 1; i <= n; i++)
      newtonRaphson(
        p,
        dp,
        math.cos(math.pi * (i - 0.25) / (n + 0.5)),
        tolerance: 1e-15,
      ).root,
  ];
  // P_n is even or odd, so put exact symmetry back and keep 0 exact.
  for (var i = 0; i < n ~/ 2; i++) {
    final mean = (roots[i] - roots[n - 1 - i]) / 2;
    roots[i] = mean;
    roots[n - 1 - i] = -mean;
  }
  if (n.isOdd) roots[n ~/ 2] = 0;
  return roots.reversed.toList();
}
