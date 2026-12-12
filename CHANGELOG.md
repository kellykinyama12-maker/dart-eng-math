## 0.1.0

First public release.

- **Calculus:**
  - Symbolic `Expr`: recursive-descent parser, derivatives by rule,
    simplifier, gradient, Taylor polynomials, compilation to closures.
  - Automatic differentiation: forward mode (`Dual`, `derivativeAt`,
    `jacobianAt`) and reverse mode / backpropagation (`GradNode`,
    `gradientAt`, `hessianAt`).
  - Exact `Polynomial` calculus: derivative, integral, definite integral,
    stationary and inflection points.
  - Limits (`limit`, `limitAtInfinity`) with Richardson extrapolation.
  - Symbolic integration (`Expr.antiderivative`, `definiteIntegral`):
    linearity, standard forms, the log rule, substitution, tabular
    integration by parts and power reduction, with every result verified
    by differentiation.
  - Riemann sums, adaptive Simpson, Gauss–Legendre, improper integrals,
    double integrals and arc length.
  - `findExtrema` and `goldenSectionSearch`.
- **Series:** `PowerSeries` with Maclaurin series of standard functions,
  arithmetic, composition, exp/log/pow of series, generating functions,
  `taylorSeries` / `maclaurinSeries` of expressions, `sumSeries` with
  Wynn ε acceleration, and `fourierSeries`.
- **Laplace transforms:** `Expr.laplace` (table with shift and tⁿ rules),
  `RationalFunction` with exact partial-fraction `inverseLaplace`, poles,
  stability and the initial/final value theorems, `solveLinearOde`, and
  numerical forward/inverse (Gaver–Stehfest) transforms.
- **Solvers:** `linear`, `quadratic`, `binomial` and `polynomial` for
  `f(x) = y`, returning `Complex` roots. `quadratic` uses a
  cancellation-free formula. `polynomial` uses Durand–Kerner, then merges
  and refines repeated roots.
- **Complex numbers:** arithmetic, polar form, `cleaned()`.
- **Binomial:** overflow-safe `nCr`, exact `nCrBig`, `logNCr`, Pascal's
  triangle, expansion coefficients, binomial series and approximation,
  binomial distribution (computed in log space), k-of-n reliability.
- **Linear algebra:** vector helpers, cosine similarity, `Matrix` with LU
  solve, determinant, inverse and fast powers, power iteration, PageRank.
- **Root finding:** bisection, Newton–Raphson, secant, fixed point, and
  `lastTrue` (integer binary search).
- **Numerical calculus:** forward and central differences with safe step
  sizes, gradient, gradient descent, trapezoidal, Simpson and Monte Carlo
  integration, Euler, RK4 and semi-implicit Euler.
- **Statistics:** percentiles, Welford `RunningStats`, regression, empirical
  complexity exponent, Poisson, exponential and normal distributions, Bayes,
  entropy, M/M/1 queue, Little's law.
- **Fourier:** DFT, FFT, inverse FFT, dominant frequency, convolution and
  polynomial multiplication.
- **Number theory:** gcd and lcm, extended gcd, `modPow`, `modInverse`,
  Miller–Rabin, sieve, factorisation, CRT, toy RSA, fast Fibonacci, collision
  probability.
- **Graphs:** BFS, DFS, shortest paths, topological sort, cycle detection,
  Dijkstra, union–find, connected components, Kruskal's minimum spanning
  tree.
- **Logic:** truth tables, equivalence checking, satisfiability, and
  Quine–McCluskey simplification to Dart expressions.
- **Markov chains:** state distributions after n steps, stationary
  distribution, expected hitting times, simulation.
- **Codes:** parity, CRC-32, Luhn, Hamming(7,4), Hamming distance.
- **Interpolation:** lerp and remap, Bézier curves (de Casteljau), CSS
  cubic-bezier easing, Lagrange, natural cubic splines.
- **Command-line tool:** `dart run dart_eng_math <command>`, including
  `diff`, `antiderivative`, `integrate`, `limit`, `series`, `laplace` and
  `ilaplace`.

### Fixes compared with the unreleased prototype

- `derivative` (first principles) returned `NaN` because its step size was
  below double precision.
- `types.dart` did not compile.
- The quadratic formula lost precision for a tiny root next to a large one.
