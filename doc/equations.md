# Solving equations

Source: [lib/functions.dart](../lib/functions.dart) ·
Tour: [bin/equations_example.dart](../bin/equations_example.dart) ·
Cookbook: [cs-examples.md](cs-examples.md)

Every solver answers one question: **for which `x` is `f(x) == y`?** It
rewrites the problem as $f(x) - y = 0$ and finds the **roots**, the inputs
where the function returns zero.

| Function | Equation | Strategy | Returns |
|---|---|---|---|
| `linear(y, a, b)` | $ax + b = y$ | closed form, $O(1)$ | `num` |
| `quadratic(y, a, b, c)` | $ax^2 + bx + c = y$ | closed form, $O(1)$ | `(Complex, Complex)` |
| `binomial(y, a, b, n)` | $(ax + b)^n = y$ | closed form, $O(n)$ | `List<Complex>` of length $n$ |
| `polynomial(y, coeffs)` | $\sum a_kx^k = y$ | iterative, $O(n^2)$ per iteration | `List<Complex>` of length $n$ |

**Typical software uses:** finding where two cost curves cross, reversing a
count back to its input size, capacity planning, collision detection, and
inverting animation curves. See the [cookbook](cs-examples.md).

## Linear

$$x = \frac{y - b}{a}$$

Undo the operations in reverse order, like popping a stack. Requires $a \ne 0$.

## Quadratic

$$x = \frac{-b \pm \sqrt{b^2 - 4a(c - y)}}{2a}$$

The algorithm:

```dart
final c0 = c - y;                     // move y to the left-hand side
final d  = b * b - 4 * a * c0;        // the discriminant
final re = -b / (2 * a);
if (d >= 0) return (re + sqrt(d)/(2a), re - sqrt(d)/(2a));  // 2 real roots
return (Complex(re,  sqrt(-d)/(2a)),                        // complex pair
        Complex(re, -sqrt(-d)/(2a)));
```

**The discriminant `d` is a classifier.** You often only need its sign:

| `d` | Roots | Ray tracing | Algorithm crossover |
|---|---|---|---|
| `> 0` | 2 real | ray enters and exits the sphere | curves cross at 2 points |
| `== 0` | 1 repeated | ray grazes the surface | curves just touch |
| `< 0` | complex pair | **miss** | curves never cross |

Ray tracers often check `d < 0` to reject misses early, before computing any
square root.

**Where the formula comes from**, in one line: divide by $a$, then complete
the square, $\left(x + \frac{b}{2a}\right)^2 = \frac{b^2 - 4ac}{4a^2}$, and
take the square root of both sides.

**Edge cases:**

- `a == 0` throws `ArgumentError`, because the equation is linear. Call
  `linear` instead.
- *Catastrophic cancellation, handled:* when $b^2 \gg 4ac$, the textbook
  formula computes one root as $-b + \sqrt{b^2 - \dots}$, which subtracts two
  nearly equal floats and loses most of its digits. The solver instead
  computes $q = -\tfrac12\left(b + \operatorname{sign}(b)\sqrt D\right)$ and
  returns $q/a$ and $c'/q$, which never subtract like-signed values. For
  $x^2 + 10^8x + 1 = 0$, the small root comes back as $-1.0\times10^{-8}$ to
  full precision. The naive formula gets only about half its digits right.

## Binomial equations

Solves $(ax + b)^n = y$ in $O(n)$ without any iteration.

1. Substitute $w = ax + b$, so the problem becomes $w^n = y$.
2. Find all $n$ complex $n$-th roots of $y$. In polar form they are
   **evenly spaced around a circle** of radius $|y|^{1/n}$:
   $$w_k = |y|^{1/n}\cdot e^{\,i(\theta + 2\pi k)/n},\qquad k = 0..n-1,\qquad \theta = \begin{cases}0 & y \ge 0\\ \pi & y < 0\end{cases}$$
3. Undo the substitution: $x_k = (w_k - b)/a$.

```dart
List.generate(n, (k) {
  final w = Complex.polar(pow(y.abs(), 1 / n), (theta + 2 * pi * k) / n);
  return ((w - Complex(b)) / Complex(a)).cleaned();
});
```

**Special case: roots of unity.** `binomial(1, 1, 0, n)` solves $x^n = 1$.
These $n$ points are the FFT twiddle factors. Their symmetry
$\omega^{k+n/2} = -\omega^k$ is what lets the FFT split a problem in half
recursively and reach $O(n\log n)$.

**Example:** `binomial(2, 1, 1, 12)` solves $(1 + r)^{12} = 2$. Its positive
real root, $r \approx 5.95\%$, is the monthly growth rate that doubles a
metric in a year.

## Polynomial equations

Solves $a_nx^n + \dots + a_0 = y$ for any degree. It dispatches on degree:

```dart
// strip leading zeros, subtract y from the constant term, then:
degree 1  -> closed form (linear)
degree 2  -> closed form (quadratic)
degree 3+ -> Durand–Kerner iteration
```

There is **provably no closed-form formula** using only `+ - * /` and roots
for degree $\ge 5$ (Abel–Ruffini theorem), so for general polynomials
iterating is unavoidable.

### Durand–Kerner: a parallel fixed-point iteration

Make the polynomial monic (divide by $a_n$). It then factors as
$p(x) = (x - r_1)\cdots(x - r_n)$. Start with $n$ guesses and refine **all of
them at once**:

```dart
roots = [for (i in 0..<n) seed^i];        // seed = 0.4 + 0.9i
repeat until converged:
  next = [
    for (i in 0..<n)
      roots[i] - p(roots[i]) / product(roots[i] - roots[j] for j != i)
  ];
  roots = next;                           // Jacobi-style: update from a snapshot
```

Intuition: if every other guess were exactly right, dividing $p$ by
$\prod_{j\ne i}(x - r_j)$ would leave $(x - r_i)$, and the update would jump
straight to $r_i$. Since they are only nearly right, each step moves every
guess closer, and they converge together.

Implementation details:

| Concern | Choice | Why |
|---|---|---|
| Initial guesses | powers of `0.4 + 0.9i` | distinct and not symmetric. Real seeds could never reach complex roots, and symmetric seeds can stall |
| Evaluating `p(z)` | **Horner's rule**: `coeffs.fold(0, (acc, c) => acc * z + c)` | $n$ multiplies instead of $O(n^2)$ for naive powers, and more accurate |
| Cost | $O(n^2)$ per iteration | each of $n$ roots computes a product over the other $n-1$ |
| Termination | max change < `1e-14` or `maxIterations` (1000) | the cap guarantees it halts even on pathological input |
| Convergence | quadratic near simple roots | correct digits roughly double per iteration, like Newton's method |

### Repeated roots and the limits of `double`

A root with multiplicity $m$ is **ill-conditioned**. An error of size
$\varepsilon$ in the coefficients moves the root by about $\varepsilon^{1/m}$.
With 64-bit doubles ($\varepsilon \approx 2.2\times10^{-16}$), Durand–Kerner
alone returns a double root as two points about $10^{-8}$ apart, e.g.
`2 ± 1.9e-8i` instead of `2, 2`.

`polynomial` fixes this with a post-processing pass:

1. **Detect clusters.** $m$ roots within $10\cdot\varepsilon^{1/m}\cdot\max(1, |z|)$
   of each other are treated as one $m$-fold root. Larger $m$ is checked
   first, because the expected spread grows with multiplicity.
2. **Start from the centroid.** The individual roots are noisy, but their
   *average* is accurate, because the sum of a cluster's roots is
   well-conditioned.
3. **Polish with Newton on the (m−1)-th derivative.** An $m$-fold root of
   $p$ is a *simple* root of $p^{(m-1)}$, so Newton converges fast there.
   If the polish wanders outside the cluster, the centroid is kept.

```dart
polynomial(4, [2, -9, 12, 0]);        // (2x-1)(x-2)²  ->  [0.5, 2.0, 2.0]
polynomial(0, [1, -12, 54, -108, 81]); // (x-3)⁴        ->  [3.0, 3.0, 3.0, 3.0]
```

**Trade-off:** distinct roots closer together than that radius (about
$1.5\times10^{-7}$ for pairs, $6\times10^{-5}$ for triples, relative to their
size) are indistinguishable from a repeated root at double precision, and
are merged. Roots like 1 and 1.001 are far outside the radius and stay
separate. If you need to tell apart roots that close, you need
higher-precision or symbolic arithmetic.

## Closed form vs. expansion

$(ax + b)^n = y$ can be solved two ways:

| | `binomial` | `solveBinomialByExpansion` |
|---|---|---|
| Method | $n$-th roots directly | expand to coefficients, then call `polynomial` |
| Cost | $O(n)$ | $O(n^2)$ per iteration × iterations |
| Accuracy | full precision | iterative. For `y = 0` the root is $n$-fold repeated and relies on the cluster refinement above |

The general solver is a useful **test oracle** for the specialised one. Run
both and assert that they agree, which is a property-based testing pattern.
See [Binomial coefficients](binomial-theorem.md#solving-via-expansion).
