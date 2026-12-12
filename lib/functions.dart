import 'dart:math' as math;

/// Solves ax + b = y, i.e. x = (y − b) / a.
num linear(num y, num a, num b) {
  if (a == 0) throw ArgumentError.value(a, 'a', 'must be non-zero');
  return (y - b) / a;
}

class Complex {
  final num real;
  final num imaginary;

  const Complex(this.real, [this.imaginary = 0]);

  factory Complex.polar(num modulus, num argument) =>
      Complex(modulus * math.cos(argument), modulus * math.sin(argument));

  bool get isReal => imaginary == 0;

  double get modulus => math.sqrt(real * real + imaginary * imaginary);

  double get argument => math.atan2(imaginary, real);

  Complex operator +(Complex other) =>
      Complex(real + other.real, imaginary + other.imaginary);

  Complex operator -(Complex other) =>
      Complex(real - other.real, imaginary - other.imaginary);

  Complex operator -() => Complex(-real, -imaginary);

  Complex operator *(Complex other) => Complex(
    real * other.real - imaginary * other.imaginary,
    real * other.imaginary + imaginary * other.real,
  );

  Complex operator /(Complex other) {
    final denominator =
        other.real * other.real + other.imaginary * other.imaginary;
    if (denominator == 0) throw UnsupportedError('Division by zero');
    return Complex(
      (real * other.real + imaginary * other.imaginary) / denominator,
      (imaginary * other.real - real * other.imaginary) / denominator,
    );
  }

  // Zeroes out floating-point noise, e.g. 1e-17i -> 0.
  Complex cleaned([double tolerance = 1e-10]) {
    final scale = math.max(1.0, modulus);
    return Complex(
      real.abs() < tolerance * scale ? 0.0 : real,
      imaginary.abs() < tolerance * scale ? 0.0 : imaginary,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is Complex && other.real == real && other.imaginary == imaginary;

  @override
  int get hashCode => Object.hash(real, imaginary);

  @override
  String toString() {
    // -0.0 == 0, so abs() turns a negative zero into 0.0 for display.
    final re = real == 0 ? real.abs() : real;
    if (isReal) return '$re';
    final sign = imaginary < 0 ? '-' : '+';
    return '$re $sign ${imaginary.abs()}i';
  }
}

// Solves ax^2 + bx + c = y, i.e. ax^2 + bx + (c - y) = 0
// x = (-b ± √(b² - 4a(c - y))) / 2a
//
// Real roots use the cancellation-free form q = -(b + sign(b)·√D)/2,
// x = q/a and c/q, so a tiny root next to a huge one keeps full precision.
// Returns ((-b + √D)/2a, (-b - √D)/2a).
(Complex, Complex) quadratic(num y, num a, num b, num c) {
  if (a == 0) {
    throw ArgumentError.value(a, 'a', 'must be non-zero for a quadratic');
  }
  final c0 = c - y;
  final discriminant = b * b - 4 * a * c0;

  if (discriminant >= 0) {
    final sqrtD = math.sqrt(discriminant);
    final q = -(b + (b >= 0 ? sqrtD : -sqrtD)) / 2;
    if (q == 0) return (const Complex(0.0), const Complex(0.0));
    final (fromQ, fromC) = (q / a, c0 / q);
    // For b >= 0, q/a is the "-√D" root; otherwise it is the "+√D" root.
    return b >= 0
        ? (Complex(fromC), Complex(fromQ))
        : (Complex(fromQ), Complex(fromC));
  }

  final realPart = -b / (2 * a);
  final imaginaryPart = math.sqrt(-discriminant) / (2 * a);
  return (Complex(realPart, imaginaryPart), Complex(realPart, -imaginaryPart));
}

// Solves (ax + b)^n = y.
// ax + b = each of the n complex n-th roots of y, so x = (root - b) / a.
List<Complex> binomial(num y, num a, num b, int n) {
  if (a == 0) {
    throw ArgumentError.value(a, 'a', 'must be non-zero');
  }
  if (n < 1) {
    throw ArgumentError.value(n, 'n', 'must be a positive integer');
  }
  final modulus = math.pow(y.abs(), 1 / n);
  final argument = y < 0 ? math.pi : 0.0;
  final aC = Complex(a), bC = Complex(b);
  return List.generate(n, (k) {
    final root = Complex.polar(modulus, (argument + 2 * math.pi * k) / n);
    return ((root - bC) / aC).cleaned();
  });
}

// Solves a_n x^n + ... + a_1 x + a_0 = y.
// [coefficients] are ordered from highest degree to the constant term,
// e.g. [1, -6, 11, -6] is x^3 - 6x^2 + 11x - 6.
// Uses the Durand–Kerner method for degree 3 and above.
List<Complex> polynomial(
  num y,
  List<num> coefficients, {
  int maxIterations = 1000,
  double tolerance = 1e-14,
}) {
  final firstNonZero = coefficients.indexWhere((c) => c != 0);
  if (firstNonZero == -1 || firstNonZero == coefficients.length - 1) {
    throw ArgumentError.value(
      coefficients,
      'coefficients',
      'must describe a degree >= 1 polynomial',
    );
  }
  final coeffs = coefficients.sublist(firstNonZero).toList();
  coeffs[coeffs.length - 1] -= y;
  final degree = coeffs.length - 1;

  if (degree == 1) return [Complex(-coeffs[1] / coeffs[0])];
  if (degree == 2) {
    final (x1, x2) = quadratic(0, coeffs[0], coeffs[1], coeffs[2]);
    return [x1, x2];
  }

  final monic = [for (final c in coeffs) Complex(c / coeffs[0])];
  Complex evaluate(Complex x) =>
      monic.skip(1).fold(monic.first, (acc, c) => acc * x + c);

  // Standard non-real, non-root-of-unity seed so guesses start distinct.
  const seed = Complex(0.4, 0.9);
  var roots = <Complex>[const Complex(1)];
  for (var i = 1; i < degree; i++) {
    roots.add(roots.last * seed);
  }

  for (var iteration = 0; iteration < maxIterations; iteration++) {
    var maxChange = 0.0;
    final next = <Complex>[];
    for (var i = 0; i < degree; i++) {
      var denominator = const Complex(1);
      for (var j = 0; j < degree; j++) {
        if (i != j) denominator = denominator * (roots[i] - roots[j]);
      }
      final updated = roots[i] - evaluate(roots[i]) / denominator;
      maxChange = math.max(maxChange, (updated - roots[i]).modulus);
      next.add(updated);
    }
    roots = next;
    if (maxChange < tolerance) break;
  }

  return [for (final r in _refineRepeatedRoots(roots, coeffs)) r.cleaned()];
}

/// Durand–Kerner returns an m-fold root as m points scattered by about
/// ε^(1/m). This merges such clusters and polishes them: an m-fold root of p
/// is a simple root of p^(m−1), so Newton on that derivative converges fast
/// from the cluster centroid (which is itself accurate, because the sum of a
/// cluster's roots is well-conditioned). Order of the roots is preserved.
List<Complex> _refineRepeatedRoots(List<Complex> roots, List<num> coeffs) {
  const epsilon = 2.220446049250313e-16;
  final n = roots.length;
  final derivatives = <List<num>>[coeffs];
  while (derivatives.last.length > 1) {
    final p = derivatives.last;
    final degree = p.length - 1;
    derivatives.add([for (var i = 0; i < degree; i++) p[i] * (degree - i)]);
  }

  Complex evaluate(List<num> p, Complex z) =>
      p.skip(1).fold(Complex(p.first), (acc, c) => acc * z + Complex(c));

  final out = List.of(roots);
  final assigned = List<bool>.filled(n, false);
  for (var m = n; m >= 2; m--) {
    final radiusFactor = 10 * math.pow(epsilon, 1 / m);
    for (var i = 0; i < n; i++) {
      if (assigned[i]) continue;
      final radius = radiusFactor * math.max(1.0, roots[i].modulus);
      final near = [
        for (var j = 0; j < n; j++)
          if (j != i && !assigned[j] && (roots[j] - roots[i]).modulus <= radius)
            j,
      ];
      if (near.length < m - 1) continue;
      near.sort(
        (a, b) => (roots[a] - roots[i]).modulus.compareTo(
          (roots[b] - roots[i]).modulus,
        ),
      );
      final members = [i, ...near.take(m - 1)];

      final centroid =
          members.fold(const Complex(0), (s, j) => s + roots[j]) / Complex(m);
      final q = derivatives[m - 1], dq = derivatives[m];
      var z = centroid;
      for (var step = 0; step < 50; step++) {
        final slope = evaluate(dq, z);
        if (slope.modulus == 0) break;
        final next = z - evaluate(q, z) / slope;
        final moved = (next - z).modulus;
        z = next;
        if (moved <= 1e-15 * math.max(1.0, z.modulus)) break;
      }
      final polished = (z - centroid).modulus <= radius && z.modulus.isFinite
          ? z
          : centroid;
      for (final j in members) {
        out[j] = polished;
        assigned[j] = true;
      }
    }
  }
  return out;
}
