# Linear algebra

Source: [lib/linear_algebra.dart](../lib/linear_algebra.dart) ·
Tour: [bin/modules_example.dart](../bin/modules_example.dart) ·
Further reading: Hefferon *Linear Algebra*, *Mathematics for Machine Learning*
(linear algebra and analytic geometry chapters), in [references/](../references/README.md)

> New to vectors and matrices? Start with
> [linear-algebra-from-scratch.md](linear-algebra-from-scratch.md).

Linear algebra is the maths of **arrays of numbers and the transformations
between them**. In software it powers graphics, ML, search ranking,
recommendation engines and simulations.

## Vectors are `List<num>`

Vector functions take plain lists, so they work with anything numeric,
whether that's embeddings from an API, coordinates or feature vectors.

| Function | Maths | Software use |
|---|---|---|
| `dot(a, b)` | $\sum a_ib_i$ | weighted sums, neural network neurons, lighting |
| `norm(a)` | $\sqrt{a\cdot a}$ | length, distance, normalisation |
| `normalize(a)` | $a / \lvert a\rvert$ | direction vectors, unit embeddings |
| `cosineSimilarity(a, b)` | $\dfrac{a\cdot b}{\lvert a\rvert\lvert b\rvert}$ | **semantic search, RAG retrieval, recommendations, dedup** |
| `distance(a, b)` | $\lvert a - b\rvert$ | k-nearest neighbours, clustering |
| `cross(a, b)` | 3D perpendicular | surface normals, back-face culling |
| `project(a, b)` | $\frac{a\cdot b}{b\cdot b}b$ | sliding along walls, decomposing forces |
| `orientation(a, b, c)` | 2D cross product sign | convex hull, polygon winding, segment intersection |

**Why cosine and not distance for embeddings?** Cosine compares *direction*
only, so a long document and a short one about the same topic still score
high. If your embeddings are already normalised (many APIs do this), cosine
similarity is just `dot`, which vector databases can compute very fast.

## Matrices: `Matrix`

A row-major `List<double>` behind a small API:

```dart
final a = Matrix.fromRows([[4, 7], [2, 6]]);
a * b;            // product
a.apply([1, 2]);  // matrix × vector
a.transpose();
a.determinant();  // 10
a.solve([1, 2]);  // x with A·x = b
a.inverse();
a.pow(50);        // repeated squaring
Matrix.identity(3); Matrix.rotation2D(math.pi / 4);
```

### Multiplication = composing transformations

Applying transform B then A is the single matrix `A * B`. GPUs, CSS
`transform: matrix3d(...)`, Flutter's `Matrix4` and game engines all collapse
long chains of translate, rotate and scale into one matrix this way.

Implementation note: the inner loops run in **i-k-j order** so both matrices
are read row by row, which suits the CPU cache. Production BLAS libraries
add blocking and SIMD on top of the same idea.

### Solving A·x = b: Gaussian elimination with partial pivoting

`solve` factorises **PA = LU** (permuted lower × upper triangular), then does
two cheap triangular substitutions:

1. **Eliminate:** for each column, pick the row with the **largest absolute
   value** as the pivot (partial pivoting), swap it up, and subtract
   multiples of it from the rows below.
2. **Forward-substitute** $Ly = Pb$, then **back-substitute** $Ux = y$.

| Concern | Choice | Why |
|---|---|---|
| Pivoting | largest \|value\| in column | avoids dividing by tiny numbers, which amplifies rounding error. Without it, a matrix with a 0 on the diagonal fails outright |
| Singular detection | pivot ≤ 1e-12 × largest entry | relative tolerance; exact `== 0` almost never happens with floats |
| Cost | $O(n^3)$ factorise, $O(n^2)$ per right-hand side | factorise once, solve many |
| `inverse()` | n solves on one LU | prefer `solve`: inverting is slower and less accurate |

Use cases: load-balancer weights with constraints (see the tour), fitting
models (least squares), circuit and constraint solvers, and finding the
coefficients of an interpolating curve.

### Determinant

`determinant()` = product of the pivots × the sign of the row permutation.

- **Zero ⇒ singular:** the transform squashes space flat, so it has no
  inverse and the system has no unique solution.
- **Magnitude** = how much the transform scales area or volume. **Sign** =
  whether it mirrors (flips orientation).

### Matrix power: O(log n) linear recurrences

`pow(n)` uses **repeated squaring** (same as fast `modPow`), so $A^n$ takes
$O(\log n)$ multiplications. Any linear recurrence becomes a matrix power:

$$\begin{pmatrix}F_{n+1}\\F_n\end{pmatrix} = \begin{pmatrix}1&1\\1&0\end{pmatrix}^n\begin{pmatrix}1\\0\end{pmatrix}$$

```dart
Matrix.fromRows([[1, 1], [1, 0]]).pow(50).at(0, 1); // F(50) = 12586269025
```

The same trick counts paths of length n in a graph: raise the adjacency
matrix to the n-th power.

## Eigenvectors: `powerIteration`, `pageRank`

An **eigenvector** $v$ of $A$ is a direction that $A$ only stretches:
$Av = \lambda v$. The dominant eigenvector (largest $|\lambda|$) describes
the long-run behaviour of repeatedly applying $A$.

**Power iteration** finds it: start anywhere, repeatedly compute
`v = normalize(A·v)`. Components along other eigenvectors shrink by a factor
of $|\lambda_2/\lambda_1|$ each step.

```dart
final r = powerIteration(a); // r.value = λ, r.vector = v, r.iterations
```

**PageRank** is the dominant eigenvector of the web's link matrix. It
answers "where does a random surfer end up?":

```dart
pageRank([[1, 2, 3], [2], [0], [2]]); // adjacency lists -> scores summing to 1
```

- `damping = 0.85`: the surfer follows a link 85% of the time and jumps to a
  random page otherwise. This guarantees a unique answer and convergence.
- Dangling pages (no outgoing links) spread their rank evenly.
- The same algorithm ranks users in social graphs, finds important
  functions in call graphs, and powers recommendation systems.

**Other eigenvector uses:** PCA (dimensionality reduction for embeddings and
visualisation), spectral clustering, and the stability of iterative
algorithms. An iteration converges if every eigenvalue satisfies
$|\lambda| < 1$, which is the same rule as the [z-transform stability
check](engineering-math-for-cs.md#15-laplace-and-z-transforms).
