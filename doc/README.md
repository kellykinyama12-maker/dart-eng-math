# dart_eng_math — Maths for programmers

This guide explains the maths in the library the way a programmer would: in
terms of types, loops, complexity, edge cases and floating-point behaviour.
Every formula is paired with the code that implements it, and every concept
comes with a software use case.

> **New here?** Follow the **[step-by-step study path](study-path.md)**: what
> to read in which order, which script to run with each page, exercises, and
> shortcuts for ML, backend, crypto, games and audio.

## Start here

| Page | You'll learn | Code |
|---|---|---|
| [Reading maths notation](#reading-maths-notation-as-code) | Σ, ∏, n!, lim… as loops and functions | — |
| **[Maths notation decoder from scratch](maths-notation.md)** | **No maths needed. Start here if symbols look Greek.** Σ/∏ as loops, subscripts vs superscripts, n!, \|x\|, ⌊x⌋, mod, sets and set-builder, ∀/∃ as every/any, ⇒/⇔, f: A → B, ∘, f⁻¹, =/:=/≡/≈/∝, Greek letters, log/ln/e, iff/s.t./w.r.t., and where each symbol comes from | [notation_intuition.dart](../bin/notation_intuition.dart) |
| [Logic and set symbols from scratch](logic-and-sets.md) | What ∧ ∨ ¬ ⊕ → ↔ ∀ ∃ ∈ ⊆ ∪ ∩ ∅ 𝒫 × mean as booleans and Sets; truth tables, De Morgan, implication as a contract, inclusion–exclusion, SQL/bitmask links | [logic.dart](../lib/logic.dart) |
| [Algebra toolkit from scratch](algebra-toolkit.md) | **No maths needed.** Inequalities and tolerance bands, sign charts, polynomial division (factor and remainder theorems), partial fractions, number bases and binary fractions, bit tricks, graph transformations, even/odd/inverse functions | [algebra_tools.dart](../lib/algebra_tools.dart) |
| [Logarithms, exponentials and progressions from scratch](logs-and-exponentials.md) | Exponent laws, logs as "how many halvings", log-probabilities, e and ln, half-life, rule of 72, log–log fitting, retry backoff and the arithmetic/geometric sum formulas | — |
| [Trigonometry from scratch](trigonometry.md) | Pythagoras, sin/cos/tan, `atan2`, radians, unit circle, polar coordinates, sine/cosine rules, waves A·sin(ωt + α), identities from rotation, solving trig equations | — |
| [Hyperbolic functions from scratch](hyperbolic-functions.md) | cosh/sinh/tanh as the even and odd halves of eˣ, the catenary, identities and Osborne's rule, derivatives, inverses, tanh in ML | `sinh`/`cosh` in [symbolic.dart](../lib/symbolic.dart) |
| [Vectors in 2D and 3D from scratch](vectors-3d.md) | Adding arrows, components and `atan2`, normalising, phasors, dot/cross products for lighting, culling and torque, rays and planes | [vector3.dart](../lib/vector3.dart) |
| [Complex numbers](complex-numbers.md) | A 2-field value type that rotates, powers FFTs and signals "no solution" | `Complex` in [functions.dart](../lib/functions.dart) |
| [Solving equations](equations.md) | Closed-form solvers vs. iterative fixed-point solvers, and where floats bite | [functions.dart](../lib/functions.dart) |
| [Binomial theorem from scratch](binomial-from-scratch.md) | **No maths needed.** n!, nPk and n-choose-k by counting; Pascal's triangle as DP; why (a+b)ⁿ gives the choose numbers; 2ⁿ subsets; (1+x)ⁿ ≈ 1+nx; the binomial distribution checked by simulation; factorial overflow | [binomial.dart](../lib/binomial.dart) |
| [Binomial coefficients](binomial-theorem.md) | `nCr` without overflow, Pascal's triangle as a DP table, lazy infinite series | [binomial.dart](../lib/binomial.dart) |
| [Binomial applications](binomial-applications.md) | Back-of-envelope estimates, probability of N independent events, k-of-n redundancy | [binomial.dart](../lib/binomial.dart) |
| **[Calculus](calculus.md)** | **Start here for calculus.** Symbolic vs automatic vs numerical derivatives, backpropagation, integration techniques (substitution, by parts), limits, integrals, optimisation | [symbolic.dart](../lib/symbolic.dart), [autodiff.dart](../lib/autodiff.dart), [calculus.dart](../lib/calculus.dart) |
| [Limits from scratch](limits.md) | **No calculus needed.** What lim, →, 0⁺, ∞, ε and δ mean; holes (0/0), one-sided limits, asymptotes; derivatives, e, series and Big-O as limits; floating-point traps | [calculus.dart](../lib/calculus.dart) |
| [Derivative rules from scratch](derivative-rules.md) | Where every differentiation rule comes from (power, eˣ, ln, sin/cos, product, quotient, chain), implicit/parametric/logarithmic differentiation, tangents, turning points, small changes, backprop | [symbolic.dart](../lib/symbolic.dart), [autodiff.dart](../lib/autodiff.dart) |
| [Integration for programmers](integration.md) | **Intuition first:** integrals as running totals, prefix sums = the fundamental theorem, time-weighted averages, probability as area, Monte Carlo, adaptive methods | [calculus.dart](../lib/calculus.dart), [symbolic.dart](../lib/symbolic.dart) |
| [Fundamental theorem of calculus from scratch](fundamental-theorem.md) | **No calculus needed.** Speedometer vs odometer, prefix sums and differences, where $\frac{dy}{dx}$, $\int$, $dt$ and $+C$ come from, why $\int_a^b f = F(b) - F(a)$ (telescoping), Prometheus `rate()`/`increase()`, CDFs | [symbolic.dart](../lib/symbolic.dart) |
| [Integration techniques and applications from scratch](integration-applications.md) | Area between curves, mean and RMS, volumes, centroids, I-beams, Pappus; substitution, by parts, partial fractions and reduction formulae as derivative rules run backwards | [integration_applications.dart](../lib/integration_applications.dart) |
| [Multivariable calculus from scratch](multivariable-calculus.md) | Partial derivatives, total differential and error propagation, chain rule, gradient and descent, min/max/saddle via the Hessian, double and triple integrals | [multivariable.dart](../lib/multivariable.dart) |
| [Differential equations from scratch](differential-equations.md) | ODEs as game-loop update rules, slope fields, initial conditions, separable/integrating-factor/homogeneous methods, Euler vs RK4, second-order springs, forcing, coupled systems | [numerical_calculus.dart](../lib/numerical_calculus.dart), [laplace.dart](../lib/laplace.dart) |
| [Power-series solutions from scratch](series-solutions.md) | Solving ODEs with recurrences, Leibniz's rule, Airy, Frobenius, Bessel (drums, FM, lens blur), Legendre and Gauss nodes | [series_solutions.dart](../lib/series_solutions.dart) |
| [Partial differential equations from scratch](pdes.md) | ∂ notation, partial integration, heat/wave/Laplace equations as "neighbour averaging" grid loops, stability limits, separation of variables → Fourier sine series | — |
| [Series](series.md) | **Where power series come from** (plain-language intuition), Maclaurin and Taylor series, series arithmetic, generating functions for counting, summing infinite series, Fourier series | [series.dart](../lib/series.dart) |
| [Laplace transforms](laplace.md) | Calculus → algebra, partial fractions, solving ODEs exactly (springs, autoscalers), stability from poles, final value theorem | [laplace.dart](../lib/laplace.dart) |
| [Derivatives](derivatives.md) | Finite differences, machine epsilon, and why gradient descent needs this | [derivative.dart](../lib/derivative.dart), [first_principle.dart](../lib/first_principle.dart) |
| [Linear algebra from scratch](linear-algebra-from-scratch.md) | **No maths needed.** Vectors as lists, dot product and cosine similarity, matrices as transformations, solving Ax = b, inverse vs solve, determinant, eigenvectors → PageRank | [linear_algebra.dart](../lib/linear_algebra.dart) |
| [Linear algebra](linear-algebra.md) | Cosine similarity for embeddings, `Matrix` with LU solve, matrix powers, PageRank | [linear_algebra.dart](../lib/linear_algebra.dart) |
| [Root finding](root-finding.md) | Bisection as binary search, Newton, secant, `lastTrue` for SLO and `git bisect`-style searches | [root_finding.dart](../lib/root_finding.dart) |
| [Numerical calculus](numerical-calculus.md) | Safe derivatives, gradient descent, integrating metrics, RK4, stable game physics | [numerical_calculus.dart](../lib/numerical_calculus.dart) |
| [Statistics symbols from scratch](statistics-from-scratch.md) | **No maths needed.** x̄, μ, σ, n−1, E[X], P(A\|B), Bayes, the normal formula, z-scores, percentiles and the central limit theorem, built up from counting and simulation | [statistics.dart](../lib/statistics.dart) |
| [Statistical inference from scratch](statistical-inference.md) | Correlation, least squares, standard error, confidence intervals, p-values, t/Welch/chi-square/permutation tests, power and p-hacking, A/B tests | [inference.dart](../lib/inference.dart) |
| [Statistics and queueing](statistics.md) | Percentiles, Welford, empirical Big-O, Poisson, Bayes and alert fatigue, M/M/1, Little's law | [statistics.dart](../lib/statistics.dart) |
| [Euler's formula from scratch](euler-formula.md) | **No prior knowledge beyond the power series intuition.** Derives $e^{i\theta} = \cos\theta + i\sin\theta$ twice (series, compounding/rotation); $e^{i\pi} = -1$, rotation by multiplication, trig identities, roots of unity | `Complex` in [functions.dart](../lib/functions.dart) |
| [Fourier series from scratch](fourier-series.md) | **No prior knowledge needed.** Where $2\pi$, $T$, $\omega$, $n$, $a_n$, $b_n$, $a_0/2$, $i$ and $X_k$ come from; multiply-and-average (orthogonality) as a dot product; square waves and Gibbs; from series to the DFT; even/odd symmetry, half-range series, harmonic analysis from a table | [series.dart](../lib/series.dart), [fourier.dart](../lib/fourier.dart), [fourier_extras.dart](../lib/fourier_extras.dart) |
| [Fourier transform from scratch](fourier-transform.md) | **No prior knowledge beyond the series page.** Stretching the period to ∞, where $\omega$, $F(\omega)$ and the $\frac{1}{2\pi}$ come from, time–bandwidth trade-off, delay/derivative/convolution rules, filters, link to the FFT | [fourier.dart](../lib/fourier.dart) |
| [Laplace transform from scratch](laplace-transform.md) | **No prior knowledge beyond the Fourier pages.** Where $s = \sigma + i\omega$ comes from, the $s$-plane, why derivatives become $\times s$, solving a spring ODE with algebra, poles and stability, frequency response, final value theorem, Heaviside step and delays | [laplace.dart](../lib/laplace.dart), [heaviside.dart](../lib/heaviside.dart) |
| [Fourier and FFT](fourier.md) | FFT as divide and conquer, finding cycles in metrics, fast polynomial and big-number multiply | [fourier.dart](../lib/fourier.dart) |
| [Modular arithmetic and RSA from scratch](modular-arithmetic.md) | **No maths needed.** `%` as clock arithmetic (and negatives), ≡ and ∣, reducing early to avoid overflow, Euclid's gcd, modular inverse, square-and-multiply, Fermat and Euler's φ, toy RSA and why it decrypts, Miller–Rabin | [number_theory.dart](../lib/number_theory.dart), [codes.dart](../lib/codes.dart) |
| [Number theory](number-theory.md) | gcd, `modPow`, Miller–Rabin, toy RSA, fast Fibonacci, ID collision sizing | [number_theory.dart](../lib/number_theory.dart) |
| [Graphs](graphs.md) | BFS/DFS, build order (topological sort), Dijkstra, union–find, minimum spanning tree | [graphs.dart](../lib/graphs.dart) |
| [Boolean logic](logic.md) | Truth tables, verifying refactors, dead-code detection, simplifying conditions | [logic.dart](../lib/logic.dart) |
| [Markov chains](markov-chains.md) | Funnels, retries, server health: n-step, long-run and time-to-reach | [markov.dart](../lib/markov.dart) |
| [Error-detecting codes](codes.md) | Parity, Luhn, CRC-32, Hamming(7,4) self-correcting codes | [codes.dart](../lib/codes.dart) |
| [Interpolation and curves](interpolation.md) | `lerp`, Bézier via de Casteljau, CSS easing, Lagrange vs cubic splines | [interpolation.dart](../lib/interpolation.dart) |
| **[Real-world cookbook](cs-examples.md)** | 18 worked scenarios: Raft quorums, flaky CI, A/B tests, ray tracing, CSS easing… | [cs_examples.dart](../bin/cs_examples.dart) |
| **[Engineering maths for developers](engineering-math-for-cs.md)** | Reference sheet: number systems, Boolean algebra, series, root finding, vectors, matrices, calculus, numerical methods, probability, statistics, Fourier, z-transforms — each with a software use case and Dart snippet | links to the modules above |
| [Free textbooks](../references/README.md) | Downloaded open textbooks (MIT, OpenStax, Hefferon, MML) and which page each pairs with | `references/` |

```dart
import 'package:dart_eng_math/dart_eng_math.dart'; // every module
```

```sh
dart run dart_eng_math --help        # command-line calculator
dart run example/example.dart        # quick tour
dart run bin/cs_examples.dart        # software scenarios
dart run bin/modules_example.dart    # one scenario per numerical module
dart run bin/discrete_example.dart   # graphs, logic, Markov, codes, interpolation
dart run bin/calculus_example.dart   # symbolic & automatic differentiation, limits, integrals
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
dart run bin/power_series_intuition.dart # step-by-step intuition for power series
dart run bin/integration_intuition.dart  # step-by-step intuition for integration
dart run bin/fundamental_theorem_intuition.dart # fundamental theorem of calculus, step by step
dart run bin/euler_formula_intuition.dart  # step-by-step derivation of Euler's formula
dart run bin/fourier_series_intuition.dart # step-by-step intuition for Fourier series
dart run bin/fourier_transform_intuition.dart # step-by-step intuition for the Fourier transform
dart run bin/laplace_intuition.dart      # step-by-step intuition for the Laplace transform
dart run bin/equations_example.dart  # solver API tour
dart run bin/binomial_example.dart   # coefficient API tour
dart test
```

## Library conventions

- **Solvers answer "for which `x` is `f(x) == y`?"** The target `y` is always
  the first argument: `quadratic(y, a, b, c)`.
- **Polynomials are coefficient lists, highest power first**, like digits in a
  number: `[1, -6, 11, -6]` means $x^3 - 6x^2 + 11x - 6$.
- **Roots are always `Complex`.** The return type is total: an equation of
  degree $n$ always returns exactly $n$ roots, and you never get `NaN`. Filter
  with `.where((r) => r.isReal)` if you only care about real answers.
- **Invalid input throws `ArgumentError`**, e.g. `a == 0` in `quadratic`.
  Nothing silently returns garbage.

## Reading maths notation as code

A quick reference. For every symbol explained from scratch, including
where each one comes from, see [maths-notation.md](maths-notation.md).

| Notation | Read as | Dart |
|---|---|---|
| $\sum_{k=0}^{n} f(k)$ | sum over a range | `for (var k = 0; k <= n; k++) sum += f(k);` |
| $\prod_{i=1}^{k} f(i)$ | product over a range | `for (var i = 1; i <= k; i++) prod *= f(i);` |
| $n!$ | factorial | `List.generate(n, (i) => i + 1).fold(1, (a, b) => a * b)` |
| $\binom{n}{k}$ | "n choose k": number of k-element subsets | `nCr(n, k)` |
| $\lvert x\rvert$ | absolute value / magnitude | `x.abs()`, `z.modulus` |
| $\lfloor x\rfloor$ | floor | `x.floor()`, or `~/` for ints |
| $x \in S$ | x is an element of S | `s.contains(x)` |
| $\pm$ | two results, one with `+` and one with `-` | a record `(x1, x2)` |
| $\lim_{h\to0}$ | the value approached as `h` shrinks | a small `h`, chosen carefully ([why](derivatives.md)) |
| $x \approx y$ | approximately equal | `(x - y).abs() < tolerance` |
| $O(n^2)$ | grows like $n^2$ | — |
| $i$ (or $j$) | $\sqrt{-1}$ | `Complex(0, 1)` |
| $e^{i\theta}$ | unit vector at angle θ | `Complex.polar(1, theta)` |
