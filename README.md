# dart_eng_math

Engineering maths for software developers, in pure Dart with no
dependencies.

Every module comes with a docs page that explains the maths in programming
terms (loops, complexity, floating-point pitfalls) and the software problems
it solves: backpropagation, SLO capacity planning, Raft quorums, flaky CI,
A/B tests, embedding search, PageRank, game physics, FFT, RSA and more.

```dart
import 'package:dart_eng_math/dart_eng_math.dart';

void main() {
  // Symbolic derivative, and the same derivative by backpropagation.
  print(Expr.parse('x^2*sin(x)').derivative('x')); // 2*x*sin(x) + x^2*cos(x)
  print(gradientAt((p) => p[0] * p[1] + p[0].sin(), [2, 3]).gradient);
  // All roots of x³ − 6x² + 11x − 6 = 0, as Complex numbers.
  print(polynomial(0, [1, -6, 11, -6]));                       // [1.0, 2.0, 3.0]

  // 5-node Raft cluster, each node up 99% of the time.
  print(kOutOfNReliability(3, 5, 0.99));                       // 0.99999…

  // Latency SLO: p99 of a sample.
  print(percentile([12, 15, 11, 230, 14, 13], 99));

  // Why 90% CPU hurts: M/M/1 latency at 90 req/s on a 100 req/s server.
  print(mm1Queue(arrivalRate: 90, serviceRate: 100).avgTimeInSystem); // 0.1 s

  // Simplify a gnarly condition.
  print(simplifyBoolean(['a', 'b', 'c'],
      (v) => (v['a']! && v['b']!) || (v['a']! && !v['b']!) || v['c']!)); // a || c
}
```

## Modules

| Module | Highlights | Guide |
|---|---|---|
| **Calculus** | symbolic `Expr` (parse, derivative, antiderivative, gradient, Taylor, compile), autodiff `Dual` / `GradNode` (backprop), `Polynomial`, `limit`, `adaptiveSimpson`, `improperIntegral`, `doubleIntegral`, `findExtrema` | [calculus](doc/calculus.md) |
| Series | `PowerSeries` (Maclaurin, arithmetic, composition), generating functions, `sumSeries`, `fourierSeries` | [series](doc/series.md) |
| Laplace | `Expr.laplace`, `RationalFunction.inverseLaplace` (partial fractions), `solveLinearOde`, poles and stability, final value | [laplace](doc/laplace.md) |
| Equations and `Complex` | `quadratic`, `binomial`, `polynomial` (all complex roots) | [equations](doc/equations.md), [complex numbers](doc/complex-numbers.md) |
| Binomial | `nCr`, `nCrBig`, expansion coefficients, series, distribution, k-of-n reliability | [theory](doc/binomial-theorem.md), [applications](doc/binomial-applications.md) |
| Linear algebra | vectors, `cosineSimilarity`, `Matrix` (LU solve, det, inverse, pow), `pageRank` | [linear-algebra](doc/linear-algebra.md) |
| Root finding | bisection, Newton, secant, fixed point, `lastTrue` | [root-finding](doc/root-finding.md) |
| Numerical calculus | safe derivatives, `gradientDescent`, Simpson, Monte Carlo, RK4, semi-implicit Euler | [numerical-calculus](doc/numerical-calculus.md) |
| Statistics | percentiles, `RunningStats`, regression, Poisson/normal, Bayes, `mm1Queue` | [statistics](doc/statistics.md) |
| Fourier | `fft`, `inverseFft`, `dominantFrequency`, `convolve` | [fourier](doc/fourier.md) |
| Number theory | `modPow`, `isPrime`, `chineseRemainder`, toy RSA, `fibonacci` | [number-theory](doc/number-theory.md) |
| Graphs | BFS, DFS, topological sort, Dijkstra, union–find, Kruskal | [graphs](doc/graphs.md) |
| Logic | truth tables, equivalence, `simplifyBoolean` (Quine–McCluskey) | [logic](doc/logic.md) |
| Markov chains | n-step distribution, stationary distribution, hitting times | [markov-chains](doc/markov-chains.md) |
| Codes | CRC-32, Luhn, parity, Hamming(7,4) | [codes](doc/codes.md) |
| Interpolation | `lerp`, Bézier, CSS `cubic-bezier`, Lagrange, cubic splines | [interpolation](doc/interpolation.md) |
| Statistical inference | `oneSampleTTest`, `welchTTest`, `meanConfidenceInterval`, `chiSquareGoodnessOfFit`, `chiSquareIndependence`, `permutationTest`, `twoProportionZTest` | [statistical-inference](doc/statistical-inference.md) |
| Multivariable calculus | `partialDerivative`, `numericalHessian`, `classifyStationaryPoint` (min/max/saddle), `totalDifferential`, `tripleIntegral` | [multivariable-calculus](doc/multivariable-calculus.md) |
| Integration applications | `meanValue`, `rmsValue`, `areaBetween`, `volumeOfRevolution`, `centroidOfRegion`, `polygonArea`, `polygonCentroid` | [integration-applications](doc/integration-applications.md) |
| 3D vectors | `Vector3` (dot, cross, normalise, project), `tripleProduct`, `closestPointOnLine`, `rayPlaneIntersection`, `orientation2D` | [vectors-3d](doc/vectors-3d.md) |
| Series solutions | `besselJ`, `besselJZeros`, `legendreP`, `legendreRoots`, `gammaFunction`, `seriesSolutionCoefficients` | [series-solutions](doc/series-solutions.md) |
| Fourier extras | `halfRangeCosineSeries`, `halfRangeSineSeries`, `harmonicAnalysis` | [fourier-series](doc/fourier-series.md) |
| Algebra tools | `toBase`, `fromBase`, `fractionToBase`, `dividePolynomial`, `signChart`, `cramer` | [algebra-toolkit](doc/algebra-toolkit.md) |
| Heaviside | `heaviside`, `laplaceOfDelayed` (delayed inputs, e^(−as)F(s)) | [laplace-transform](doc/laplace-transform.md) |

Start with the **[step-by-step study path](doc/study-path.md)**, the
**[docs index](doc/README.md)**, the
**[real-world cookbook](doc/cs-examples.md)**, or the
**[engineering maths reference sheet](doc/engineering-math-for-cs.md)**.

## Command line

```sh
dart run dart_eng_math roots 0 1 -6 11 -6     # solve a polynomial
dart run dart_eng_math diff "x**2*sin(x)"     # symbolic derivative
dart run dart_eng_math integrate "exp(-x**2)" -inf inf
dart run dart_eng_math limit "sin(x)/x" 0
dart run dart_eng_math antiderivative "x*exp(x)"
dart run dart_eng_math series "sin(x)" 8
dart run dart_eng_math laplace "t*exp(-t)"
dart run dart_eng_math ilaplace 1 / 1 3 2     # inverse of 1/(s²+3s+2)
dart run dart_eng_math stats 12 15 11 230 14  # mean, p50/p95/p99
dart run dart_eng_math queue 90 100           # M/M/1 latency
dart run dart_eng_math ncr 100 50             # exact big binomial
dart run dart_eng_math --help
```

Expressions accept `^` or `**` for powers. On Windows, `dart` is a batch
file and `cmd.exe` strips `^` from arguments, so use `**` there.

## Examples

```sh
dart run example/example.dart       # quick tour
dart run bin/calculus_example.dart  # derivatives, backprop, limits, integrals
dart run bin/series_laplace_example.dart # integration techniques, series, Laplace
dart run bin/notation_intuition.dart     # maths symbols decoded into code, step by step
dart run bin/logic_intuition.dart        # logic & set symbols as booleans and Sets
dart run bin/binomial_intuition.dart     # n-choose-k and the binomial theorem from scratch
dart run bin/limits_intuition.dart       # limits from scratch: converging loops, ε–δ, e, Big-O
dart run bin/linear_algebra_intuition.dart # vectors, matrices, solving, eigenvectors from scratch
dart run bin/statistics_intuition.dart   # statistics symbols explained by simulation
dart run bin/modular_intuition.dart      # modular arithmetic and RSA, step by step
dart run bin/algebra_toolkit_intuition.dart # inequalities, division, partial fractions, bases
dart run bin/logs_intuition.dart         # logarithms, exponentials and progressions
dart run bin/trigonometry_intuition.dart # Pythagoras → atan2 → waves → identities
dart run bin/hyperbolic_intuition.dart   # cosh, sinh, tanh and the catenary
dart run bin/vectors_intuition.dart      # vectors: arrows, dot/cross, rays and planes
dart run bin/derivative_rules_intuition.dart # where every derivative rule comes from
dart run bin/integration_applications_intuition.dart # RMS, volumes, centroids, techniques
dart run bin/multivariable_intuition.dart # partials, gradient, saddles, double/triple integrals
dart run bin/differential_equations_intuition.dart # ODEs: cooling, Euler vs RK4, springs
dart run bin/series_solutions_intuition.dart # power-series solutions, Bessel, Legendre
dart run bin/pdes_intuition.dart         # heat, wave and Laplace equations on a grid
dart run bin/inference_intuition.dart    # A/B tests, t-tests, chi-square, permutation tests
dart run bin/power_series_intuition.dart # where power series come from, step by step
dart run bin/integration_intuition.dart  # integration as running totals, step by step
dart run bin/fundamental_theorem_intuition.dart # speedometer vs odometer: the fundamental theorem
dart run bin/euler_formula_intuition.dart  # Euler's formula derived from power series, step by step
dart run bin/fourier_series_intuition.dart # Fourier series from scratch, step by step
dart run bin/fourier_transform_intuition.dart # Fourier transform from scratch, step by step
dart run bin/laplace_intuition.dart      # Laplace transform from scratch, step by step
dart run bin/cs_examples.dart       # 18 software scenarios
dart run bin/modules_example.dart   # one scenario per numerical module
dart run bin/discrete_example.dart  # graphs, logic, Markov, codes, interpolation
dart run bin/equations_example.dart
dart run bin/binomial_example.dart
```

## Development

```sh
dart pub get
dart analyze
dart format .
dart test
dart doc            # API docs in doc/api
```

Free textbooks for further reading (MIT, OpenStax, Hefferon) can be
downloaded with the commands in [references/README.md](references/README.md).

## Licence

[MIT](LICENSE) © Kelly Kinyama
