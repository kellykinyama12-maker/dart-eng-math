# Linear algebra from scratch

Runnable companion: [bin/linear_algebra_intuition.dart](../bin/linear_algebra_intuition.dart)
(every number on this page is printed by it) ·
Related: [linear-algebra.md](linear-algebra.md) (library API),
[markov-chains.md](markov-chains.md), [equations.md](equations.md#linear),
[fourier-series.md](fourier-series.md#programmers-view-its-a-dot-product)
(a Fourier coefficient is a dot product)

No maths is assumed. Everything here is a `List<double>`, a 2D array and a
`for` loop. By the end, these lines should read like code:

$$\mathbf{a}\cdot\mathbf{b} = \sum_i a_i b_i \qquad A\mathbf{x} = \mathbf{b} \qquad A\mathbf{v} = \lambda\mathbf{v}$$

```sh
dart run bin/linear_algebra_intuition.dart
```

## The one-line version

**A vector is a list of numbers. A matrix is a 2D array that turns one list
into another. Almost every operation is a dot product (multiply pairs, add
them up) inside a loop.**

Linear algebra then answers three questions about that "list in, list out"
machine:

| Question | Name | Section |
|---|---|---|
| What does the machine do to a point? | matrix × vector, transformations | 5–7 |
| Which input gives this output? | solving $A\mathbf{x} = \mathbf{b}$ | 9–11 |
| Which inputs come out pointing the same way? | eigenvectors, $A\mathbf{v} = \lambda\mathbf{v}$ | 12 |

## Symbol cheat sheet

| Symbol | Plain meaning | In code |
|---|---|---|
| $\mathbf{v}$, $\vec v$ | a vector (bold or with an arrow): an ordered list of numbers | `List<double> v` |
| $v_i$ | component $i$ of $\mathbf{v}$; maths counts from 1 | `v[i - 1]` |
| $\mathbf{a} + \mathbf{b}$ | add matching components | `addVectors(a, b)` |
| $k\mathbf{a}$ | multiply every component by the number $k$ | `scaleVector(a, k)` |
| $\sum_i$ | "sum over $i$": a `for` loop that adds | `for (i…) sum += …` |
| $\mathbf{a}\cdot\mathbf{b}$ | dot product: $\sum_i a_i b_i$ | `dot(a, b)` |
| $\lVert\mathbf{v}\rVert$ | length (norm) of $\mathbf{v}$ | `norm(v)` |
| $\theta$ | theta: the angle between two arrows | `math.acos(…)` |
| $\cos\theta$ | 1 = same direction, 0 = right angle, −1 = opposite | `cosineSimilarity(a, b)` |
| $A$ | a matrix (capital letter): a grid of numbers | `Matrix` |
| $m\times n$ | "m by n": $m$ rows, $n$ columns | `a.rows`, `a.cols` |
| $A_{ij}$ | entry in row $i$, column $j$ (row first, counting from 1) | `a.at(i - 1, j - 1)` |
| $A\mathbf{x}$ | matrix × vector | `a.apply(x)` |
| $AB$ | matrix × matrix: do $B$, then $A$ | `a * b` |
| $I$ | identity: the "do nothing" matrix | `Matrix.identity(n)` |
| $A^\mathsf{T}$ | transpose: rows become columns | `a.transpose()` |
| $A\mathbf{x} = \mathbf{b}$ | a system of equations: find $\mathbf{x}$ | `a.solve(b)` |
| $A^{-1}$ | inverse: the matrix that undoes $A$ | `a.inverse()` |
| $\det A$ | determinant: how much $A$ scales area | `a.determinant()` |
| $\lambda$ | lambda: an eigenvalue, a stretch factor | `powerIteration(a).value` |
| $A\mathbf{v} = \lambda\mathbf{v}$ | $\mathbf{v}$ only gets stretched by $A$, not turned | `powerIteration(a).vector` |

Two habits trip up programmers. Maths counts from **1** where Dart counts
from **0**, and a matrix index is always **row first, then column**.

## 1. Vectors are lists: adding and scaling

A **vector** is an ordered list of numbers. Books write it in bold,
$\mathbf{v}$, or with an arrow, $\vec v$, to tell it apart from a single
number. Its entries are its **components** $v_1, v_2, \dots$. A 2D point
$(3, 1)$ is a vector, and so is a 1,536-number text embedding.

Picture a 2-component vector as an arrow from $(0, 0)$ to the point. Two
operations come for free:

- **Adding** adds matching components. As arrows: walk $\mathbf{a}$, then
  walk $\mathbf{b}$.
- **Scaling** by a number $k$ multiplies every component. As arrows: same
  direction, $k$ times as long (and reversed if $k < 0$).

```dart
final a = [3.0, 1.0], b = [1.0, 2.0];
addVectors(a, b);      // [4.0, 3.0]
scaleVector(a, 2);     // [6.0, 2.0]
subtractVectors(a, b); // [2.0, -1.0]
```

```text
a = [3.0, 1.0]   b = [1.0, 2.0]
a + b = [4.0, 3.0]   (add matching components)
2a    = [6.0, 2.0]   (double every component)
a − b = [2.0, -1.0]   (the arrow from b to a)
```

Those two operations, add and scale, are the "linear" in linear algebra.

## 2. The dot product: multiply pairs, add them up

The **dot product** of two equal-length vectors multiplies matching
components and adds the results:

$$\mathbf{a}\cdot\mathbf{b} = \sum_{i=1}^{n} a_i b_i = a_1b_1 + a_2b_2 + \dots + a_nb_n$$

$\sum$ is a capital Greek S, for **sum**. Read $\sum_{i=1}^{n}$ as
`for (var i = 1; i <= n; i++) sum += …`. The answer is one number, not a
vector.

You've computed one at every till. Quantities · prices = the bill:

```dart
var bill = 0.0;
for (var i = 0; i < quantities.length; i++) {
  bill += quantities[i] * prices[i];
}
```

```text
quantities = [2.0, 1.0, 3.0]   prices = [3.0, 2.0, 4.0]
loop: 2×3 + 1×2 + 3×4 = 20.0   library dot() = 20.0
```

A **weighted sum** is a dot product too: a neuron in a neural network, a
lighting calculation, a weighted score.

## 3. Length, angle and cosine similarity

### Length from Pythagoras

The arrow $(3, 4)$ is the long side of a right-angled triangle with sides 3
and 4. Pythagoras says its length is $\sqrt{3^2 + 4^2} = 5$. The same rule
works in any number of dimensions. The length, or **norm**, is written with
double bars:

$$\lVert\mathbf{v}\rVert = \sqrt{v_1^2 + v_2^2 + \dots + v_n^2} = \sqrt{\mathbf{v}\cdot\mathbf{v}}$$

So length is just a vector dotted with itself, then square-rooted.

```text
v = [3.0, 4.0]   ‖v‖ = √(3² + 4²) = √25.0 = 5.0
```

### What the dot product measures: alignment

The dot product has a second formula, using $\theta$ (theta), the angle
between the two arrows:

$$\mathbf{a}\cdot\mathbf{b} = \lVert\mathbf{a}\rVert\,\lVert\mathbf{b}\rVert\cos\theta$$

$\cos\theta$ is 1 when the arrows point the same way, 0 at a right angle and
−1 when they point opposite ways. (For where $\cos$ comes from, see
[fourier-series.md](fourier-series.md#where-cos-and-sin-come-from).)
So the dot product is "how much do these two arrows agree?", scaled by
their lengths:

```text
a = [1.0, 0.0]  b = [1.0, 1.0]  a·b =  1.0  cos θ =  0.7071  θ = 45°
a = [1.0, 0.0]  b = [0.0, 2.0]  a·b =  0.0  cos θ =  0.0000  θ = 90°
a = [1.0, 0.0]  b = [-1.0, 0.0] a·b = -1.0  cos θ = -1.0000  θ = 180°
```

A dot product of 0 means **perpendicular** (at right angles). Mathematicians
also say **orthogonal**: the two vectors share nothing.

### Cosine similarity: the score behind embedding search

Divide out the lengths and you keep only the direction:

$$\cos\theta = \frac{\mathbf{a}\cdot\mathbf{b}}{\lVert\mathbf{a}\rVert\,\lVert\mathbf{b}\rVert}$$

This is **cosine similarity**. Text embeddings put similar meanings in
similar directions, so semantic search, RAG retrieval and recommendations
all rank by it. A toy 3-number "embedding":

```dart
cosineSimilarity([0.90, 0.80, 0.10], [0.85, 0.75, 0.20]); // "cat" vs "kitten"
```

```text
query "cat" = [0.9, 0.8, 0.1]
  cosine similarity with kitten = 0.9958
  cosine similarity with puppy  = 0.9241
  cosine similarity with car    = 0.2926
```

## 4. Matrices are 2D arrays

A **matrix** is a rectangular grid of numbers, written with a capital
letter. A matrix with $m$ rows and $n$ columns is "$m\times n$" (say "m by
n"). $A_{ij}$ is the entry in **row $i$, column $j$**: row first, always.

```dart
final a = Matrix.fromRows([[1, 2, 3], [4, 5, 6]]);
a.at(0, 1); // A₁₂: maths counts from 1, Dart from 0
```

```text
A = [   1   2   3 ]
    [   4   5   6 ]
size: 2×3 (rows × columns)
A₁₂ (row 1, column 2) = sales.at(0, 1) = 2.0
A₂₃ (row 2, column 3) = sales.at(1, 2) = 6.0
```

You can read it as a table, e.g. rows = shops, columns = products. Behind
the scenes `Matrix` stores one flat row-major `List<double>`, like most
image and tensor libraries.

## 5. Matrix × vector: two views

Multiplying an $m\times n$ matrix by a vector of length $n$ gives a vector
of length $m$. There are two ways to see the same arithmetic. Both matter.

**Row view: one dot product per row.**

$$(A\mathbf{x})_i = \text{row } i \text{ of } A \cdot \mathbf{x} = \sum_j A_{ij}x_j$$

**Column view: a mix of the columns.** The components of $\mathbf{x}$ say
how much of each column to add:

$$A\mathbf{x} = x_1\cdot(\text{column }1) + x_2\cdot(\text{column }2) + \dots$$

For $A = \begin{pmatrix}2&1\\1&3\end{pmatrix}$ and $\mathbf{x} = (3, 2)$:

```text
A = [   2   1 ]
    [   1   3 ]
x = [3.0, 2.0]
rows view:    [row1·x, row2·x] = [2×3 + 1×2, 1×3 + 3×2] = [8.0, 9.0]
columns view: 3×[2.0, 1.0] + 2×[1.0, 3.0] = [8.0, 9.0]
library: A.apply(x) = [8.0, 9.0]
```

The row view is how you compute it. The column view is how you *think*
about it: it tells you which outputs are reachable at all (any mix of the
columns, and nothing else).

## 6. A matrix is a function that moves points

`A.apply` takes a point and returns a point, so a matrix is a function.
Use the column view on the two unit arrows $(1, 0)$ and $(0, 1)$:

$$A\begin{pmatrix}1\\0\end{pmatrix} = \text{column }1 \qquad A\begin{pmatrix}0\\1\end{pmatrix} = \text{column }2$$

**The columns of a matrix are where the unit arrows land.** Every other
point is a mix of those two, so it lands at the same mix of the columns.
To design a transformation, decide where $(1, 0)$ and $(0, 1)$ should go,
and write those as the columns.

```text
point p = [2.0, 1.0]
scale x by 2, y by 3      (1,0) → [2.00, 0.00]  (0,1) → [0.00, 3.00]  p → [4.00, 3.00]
rotate 90° anticlockwise  (1,0) → [0.00, 1.00]  (0,1) → [-1.00, 0.00]  p → [-1.00, 2.00]
shear (x += y)            (1,0) → [1.00, 0.00]  (0,1) → [1.00, 1.00]  p → [3.00, 1.00]
```

| Transformation | Matrix | Where the unit arrows go |
|---|---|---|
| scale | $\begin{pmatrix}2&0\\0&3\end{pmatrix}$ | stretched along their own axes |
| rotate by $\theta$ | $\begin{pmatrix}\cos\theta&-\sin\theta\\\sin\theta&\cos\theta\end{pmatrix}$ | turned by $\theta$, same length (`Matrix.rotation2D`) |
| shear | $\begin{pmatrix}1&1\\0&1\end{pmatrix}$ | $(1,0)$ stays, $(0,1)$ leans over to $(1,1)$ |

This is why linear algebra is everywhere in graphics: CSS `transform`,
Flutter's `Matrix4` and every game engine move points with matrices.

## 7. Matrix × matrix: composing transformations

Applying $B$ and then $A$ to a point is $A(B\mathbf{x})$. The single matrix
that does both at once is the product $AB$:

$$(AB)\mathbf{x} = A(B\mathbf{x}) \qquad (AB)_{ij} = \text{row } i \text{ of } A \cdot \text{column } j \text{ of } B = \sum_k A_{ik}B_{kj}$$

Read right to left, like nested function calls: $AB$ means "$B$ first". As
code it's the triple loop:

```dart
for (var i = 0; i < a.rows; i++) {
  for (var j = 0; j < b.cols; j++) {
    var sum = 0.0;
    for (var k = 0; k < a.cols; k++) sum += a.at(i, k) * b.at(k, j);
    c.set(i, j, sum);
  }
}
```

Take $R$ = rotate 90° and $S$ = stretch $x$ by 2, and apply them to
$\mathbf{q} = (1, 1)$ in both orders:

```text
S·R = [   0  -2 ]
      [   1   0 ]
R·S = [   0  -1 ]
      [   2   0 ]
triple loop matches library S * R: true
q = [1.0, 1.0]
rotate, then stretch: S(Rq) = [-2.0, 1.0]   (S·R)q = [-2.0, 1.0]
stretch, then rotate: R(Sq) = [-1.0, 2.0]   (R·S)q = [-1.0, 2.0]
```

**Order matters: $SR \neq RS$.** Matrix multiplication is not commutative
(you can't swap the order), just as "put on socks, then shoes" isn't
"shoes, then socks". The inner sizes must match too: an $m\times n$ times
an $n\times p$ gives an $m\times p$.

The payoff: a chain of 50 transformations collapses into one matrix,
computed once and applied to a million vertices.

## 8. Identity and transpose

The **identity** $I$ has 1s on the diagonal and 0s elsewhere. Its columns
are the unit arrows themselves, so it moves nothing: $I\mathbf{x} = \mathbf{x}$
and $AI = IA = A$. It's the matrix version of the number 1.

The **transpose** $A^\mathsf{T}$ flips a matrix over its diagonal, so rows
become columns: $(A^\mathsf{T})_{ij} = A_{ji}$. An $m\times n$ matrix
becomes $n\times m$.

```text
I = [   1   0 ]
    [   0   1 ]
I·p = [2.0, 1.0]   (p unchanged)
A = [   1   2   3 ]
    [   4   5   6 ]
Aᵀ = [   1   4 ]
     [   2   5 ]
     [   3   6 ]
```

The transpose turns "row" questions into "column" questions. The script
used it in section 5 to get the columns, and section 12 uses it for Markov
chains.

## 9. $A\mathbf{x} = \mathbf{b}$: a system of equations

Run section 5 backwards. You know the output and want the input. Two café
orders:

$$\begin{aligned}2c + 1m &= 8\\1c + 3m &= 9\end{aligned}
\qquad\Longleftrightarrow\qquad
\underbrace{\begin{pmatrix}2&1\\1&3\end{pmatrix}}_{A}\underbrace{\begin{pmatrix}c\\m\end{pmatrix}}_{\mathbf{x}} = \underbrace{\begin{pmatrix}8\\9\end{pmatrix}}_{\mathbf{b}}$$

$c$ is the price of a coffee, $m$ of a muffin. Each equation is one row of
$A$ dotted with the unknowns. So **a system of linear equations is exactly
$A\mathbf{x} = \mathbf{b}$**.

### Gaussian elimination: subtract rows until it's easy

Subtracting a multiple of one equation from another keeps it true. Choose
the multiple that cancels $c$ from row 2, solve for $m$, then substitute
back:

```text
row 1: 2.0c + 1.0m = 8.0
row 2: 1.0c + 3.0m = 9.0
row 2 − 0.5 × row 1: 0.0c + 2.5m = 5.0
so m = 5.0 / 2.5 = 2.0, then c = (8 − 1×2.0) / 2 = 3.0
library: A.solve([8, 9]) = [3.0, 2.0]
```

That's **Gaussian elimination**. For $n$ unknowns, repeat: use row 1 to
clear column 1 below it, row 2 to clear column 2, and so on, until the last
row has one unknown. Then **back-substitute** upwards. It's a triple loop,
so it costs $O(n^3)$.

`Matrix.solve` does exactly this, and records the steps as an **LU
decomposition** ($A$ = a Lower-triangular matrix of the multiples × an
Upper-triangular matrix left after elimination). It also swaps rows to
divide by the largest available number ("partial pivoting"), which keeps
rounding errors small. See
[linear-algebra.md](linear-algebra.md#matrices-matrix) for the details.

Three items, three orders:

```dart
final orders = Matrix.fromRows([[2, 1, 1], [1, 2, 0], [0, 1, 3]]);
orders.solve([12, 7, 14]); // [3.0, 2.0, 4.0]
```

```text
three items, three orders, totals [12.0, 7.0, 14.0]:
  prices (coffee, muffin, juice) = [3.00, 2.00, 4.00]
  check A·x = [12.00, 7.00, 14.00]
```

The same shape covers mixing problems (how much of each ingredient to hit
a target), fitting a curve through points, circuit currents and load
balancing.

## 10. The inverse, and why you solve instead

The **inverse** $A^{-1}$ undoes $A$: $A^{-1}A = I$. It's the matrix version
of dividing. Multiply both sides of $A\mathbf{x} = \mathbf{b}$ by it and you
get $\mathbf{x} = A^{-1}\mathbf{b}$:

```text
A⁻¹ = [  0.6 -0.2 ]
      [ -0.2  0.4 ]
A⁻¹A = [  1.0  0.0 ]
       [  0.0  1.0 ]
A⁻¹ · [8, 9] = [3.00, 2.00]   (same prices)
```

That's neat on paper, but in code **solve, don't invert**:

- `inverse()` runs one solve per column, so it's about $n$ times the
  back-substitution work of a single `solve`.
- It rounds more, and the extra error shows on hard ("ill-conditioned")
  matrices. The Hilbert matrix $H_{ij} = 1/(i + j - 1)$ is the classic
  example:

```text
10×10 Hilbert matrix, b chosen so the true x is all 1s:
  solve:         ‖Ax − b‖ = 2.7e-16   error in x = 5.2e-4
  inverse × b:   ‖Ax − b‖ = 1.2e-4   error in x = 2.3e-2
```

`solve` gives an answer about 40× closer to the truth, and one that fits the
equations almost perfectly. If you have several right-hand sides, solve
for each one; don't form $A^{-1}$.

## 11. The determinant: how much area is scaled

Transform the unit square (corners $(0,0), (1,0), (1,1), (0,1)$, area 1).
It becomes a parallelogram. The **determinant** $\det A$ is that new area.
For a $2\times2$ matrix:

$$\det\begin{pmatrix}a&b\\c&d\end{pmatrix} = ad - bc$$

The script measures the area of each transformed square directly and
compares it with `determinant()`:

```text
scale x by 2, y by 3      det =  6.00   area of unit square after = 6.00
rotate 90° anticlockwise  det =  1.00   area of unit square after = 1.00
shear (x += y)            det =  1.00   area of unit square after = 1.00
mirror (swap x and y)     det = -1.00   area of unit square after = 1.00
squash [[1, 2], [2, 4]]   det =  0.00   area of unit square after = 0.00
squash sends (1,0) → [1, 2] and (0,1) → [2, 4]: both on the line y = 2x
solve([1, 1]) → StateError: Matrix is singular
```

- **Size** of $\det A$: how much every area gets multiplied by. (In 3D,
  volume.)
- **Sign**: negative means the shape was mirrored.
- **Zero**: the square was **squashed flat** onto a line. Different inputs
  land on the same output, so you can't undo it: no inverse, and
  $A\mathbf{x} = \mathbf{b}$ has either no solution or infinitely many,
  never exactly one. Such a matrix is called **singular**. In equation
  terms, one equation is a multiple of another ($2x + 4y$ is just
  $2\times(x + 2y)$), so it adds no new information.

### Cramer's rule: solving $A\mathbf{x} = \mathbf{b}$ with areas

Determinants give a second way to solve the café system from section 9,
and it explains *why* a zero determinant means "no unique answer".

The right-hand side is a mix of the columns:
$\mathbf{b} = c\cdot(\text{column }1) + m\cdot(\text{column }2)$. Now build
a new matrix by swapping column 1 for $\mathbf{b}$, and look at the area
of its parallelogram. The $m\cdot(\text{column }2)$ part only slides the
shape along its own side, a shear, which keeps area the same. What's left
is column 1 stretched $c$ times, so the area is $c$ times the original:

$$\det[\,\mathbf{b}\mid\text{col }2\,] = c\cdot\det A \quad\Longrightarrow\quad c = \frac{\det[\,\mathbf{b}\mid\text{col }2\,]}{\det A}$$

That's **Cramer's rule**: unknown number $i$ is the determinant with
column $i$ replaced by $\mathbf{b}$, divided by $\det A$. In 3D the same
argument works with volumes.

```text
Cramer, café orders: det A = 5.00   det [b | col 2] = 15.00   det [col 1 | b] = 10.00
  c = 15.00 / 5.00 = 3.00   m = 10.00 / 5.00 = 2.00
  cramer(three orders) = [3.00, 2.00, 4.00]   (same as solve)
```

Dividing by $\det A$ is why it fails for singular matrices: you'd divide
by zero. It's tidy for $2\times2$ and $3\times3$ by hand, but it needs
$n + 1$ determinants. Worked out by the textbook expansion (cofactors),
each one costs about $n!$ multiplications. Even computed by elimination,
it's about $n^4$ in total. Plain elimination is about $n^3/3$:

```text
  rough cost in multiplications:
     n   Cramer by cofactors   elimination
     2                     6             3
     3                    24             9
     5                   720            42
    10              39916800           333
```

So use it to understand, or for tiny fixed-size systems such as
line-intersection code in 2D graphics. Otherwise call `solve`. The
library has `cramer(a, b)` in `package:dart_eng_math/algebra_tools.dart`.
It throws a `StateError` when $\det A = 0$.

## 12. Eigenvectors: directions that only stretch

Most arrows change direction when a matrix acts on them. A few special
ones don't: they just get longer or shorter. Take
$A = \begin{pmatrix}2&1\\1&2\end{pmatrix}$:

```text
A = [   2   1 ]
    [   1   2 ]
A·[1, 0]  = [2, 1]
A·[1, 1]  = [3, 3]
A·[1, -1] = [1, -1]
```

$(1, 0)$ gets turned. $(1, 1)$ comes out as $(3, 3)$: same direction, 3
times as long. $(1, -1)$ comes out unchanged (stretched by 1). Those are the
**eigenvectors** ("eigen" is German for "own": the matrix's own
directions), and the stretch factors are the **eigenvalues**, written
$\lambda$ (lambda):

$$A\mathbf{v} = \lambda\mathbf{v}$$

Left side: apply the matrix. Right side: just scale by a number. They're
equal only along those special directions.

### Power iteration: apply, rescale, repeat

Start with almost any vector and keep applying $A$. Each step stretches the
$(1, 1)$ part by 3 and the $(1, -1)$ part by only 1, so the biggest stretch
wins and the vector swings round to the dominant eigenvector. Rescale to
length 1 each time so the numbers don't blow up:

```dart
var v = [1.0, 0.0];
for (var step = 0; step < 6; step++) {
  final w = a.apply(v);
  lambda = dot(v, w) / dot(v, v); // how much v got stretched
  v = normalize(w);               // keep the direction, length 1
}
```

```text
step 1: v = [0.8944, 0.4472]   λ estimate = 2.0000
step 2: v = [0.7809, 0.6247]   λ estimate = 2.8000
step 3: v = [0.7328, 0.6805]   λ estimate = 2.9756
step 4: v = [0.7158, 0.6983]   λ estimate = 2.9973
step 5: v = [0.7100, 0.7042]   λ estimate = 2.9997
step 6: v = [0.7081, 0.7061]   λ estimate = 3.0000
library powerIteration: λ = 3.0000  v = [0.7071, 0.7071]  after 2 iterations
```

$(0.7071, 0.7071)$ is $(1, 1)$ rescaled to length 1. The library
starts from all 1s, which happens to be the answer here, so it stops after
2 iterations.

### Markov chains: the steady state is an eigenvector

A **Markov chain** moves between states with fixed probabilities. Here:
if today is sunny, tomorrow is sunny with probability 0.9; if rainy, 0.5.
Each day is one matrix step, so the forecast is power iteration:

```text
weather chain: sunny → sunny 0.9, rainy → sunny 0.5
  day  0: P(sunny, rainy) = [0.0000, 1.0000]
  day  1: P(sunny, rainy) = [0.5000, 0.5000]
  day  2: P(sunny, rainy) = [0.7000, 0.3000]
  day  5: P(sunny, rainy) = [0.8248, 0.1752]
  day 10: P(sunny, rainy) = [0.8332, 0.1668]
  day 20: P(sunny, rainy) = [0.8333, 0.1667]
  stationaryDistribution() = {sunny: 0.8333, rainy: 0.1667}
  Pᵀ·π = [0.8333, 0.1667] = π: an eigenvector with λ = 1
```

Wherever you start, the forecast settles to the **steady state** $\pi$
(pi): sunny $5/6$ of the time. Stepping it changes nothing, so it's an
eigenvector with $\lambda = 1$. (The matrix is transposed because each row
of $P$ lists where you go *from* a state.) `stationaryDistribution()` gets
it in one go by solving a linear system, as in section 9. More in
[markov-chains.md](markov-chains.md#long-run-behaviour-stationarydistribution).

### PageRank: the steady state of a random surfer

Treat web pages as states. A surfer follows a random link 85% of the time
and jumps to a random page otherwise. The long-run share of time on each
page is its **PageRank**: the dominant eigenvector of that "Google
matrix".

```dart
pageRank([[1, 2], [2], [0], [2]]); // page 0 links to 1 and 2, and so on
```

```text
PageRank, links [[1, 2], [2], [0], [2]]:
  pageRank(links)               = [0.3725, 0.1958, 0.3941, 0.0375]
  powerIteration(Google matrix) = [0.3725, 0.1958, 0.3941, 0.0375]   (rescaled to sum to 1)
```

Page 2 wins: three pages link to it. Page 3 has no incoming links, so it
only gets the random jumps. See
[linear-algebra.md](linear-algebra.md#eigenvectors-poweriteration-pagerank)
for the API.

## Why developers care

| You want to… | Linear algebra view |
|---|---|
| Find similar documents, products or images | cosine similarity of embeddings (section 3) |
| Run a neural network layer | matrix × vector, then a non-linearity; a GPU is a matrix-multiply machine |
| Move, rotate and scale sprites, UI and 3D models | a transformation matrix; chains collapse into one product (sections 6–7) |
| Solve "these totals, find the unknowns" | `solve` on $A\mathbf{x} = \mathbf{b}$, not `inverse` (sections 9–10) |
| Check whether a system has a unique answer | $\det A \neq 0$ (section 11) |
| Rank pages, users or functions in a graph | PageRank, power iteration (section 12) |
| Predict long-run behaviour (funnels, caches, weather) | Markov steady state: an eigenvector with $\lambda = 1$ |
| Compress or visualise embeddings (PCA) | keep the eigenvectors with the biggest eigenvalues |
| Compute Fibonacci or any linear recurrence fast | `Matrix.pow`, see [linear-algebra.md](linear-algebra.md#matrix-power-olog-n-linear-recurrences) |

## Exercises

Every numeric answer is printed in section 13 of the script.

1. A search box turns the query into the embedding $\mathbf{q} = (1, 2, 2)$.
   Three help articles have embeddings $A = (2, 1, 2)$, $B = (0, 3, 4)$ and
   $C = (4, 8, 8)$. Rank them by dot product, then by cosine similarity.
   Why do the two rankings differ?

   <details><summary>Answer</summary>

   $\lVert\mathbf{q}\rVert = 3$. The lengths of $A$, $B$ and $C$ are 3, 5
   and 12. Divide each dot product by the two lengths:
   $8/9$, $14/15$ and $36/36$.

   ```text
   Ex 1: doc A [2.0, 1.0, 2.0]  dot = 8.0  cosine = 0.8889
   Ex 1: doc B [0.0, 3.0, 4.0]  dot = 14.0  cosine = 0.9333
   Ex 1: doc C [4.0, 8.0, 8.0]  dot = 36.0  cosine = 1.0000
   ```

   Both rankings put $C$ first here, but the dot product also rewards
   length: $C$ scores 36 mostly because it is long. $C = 4\mathbf{q}$, so it
   points the same way as the query and its cosine is exactly 1. Cosine
   similarity ignores length and compares direction only.

   </details>

2. A UI toolkit stretches a widget sideways with $S = \begin{pmatrix}3 & 0\\ 0 & 1\end{pmatrix}$
   and turns it a quarter turn anticlockwise with
   $R = \begin{pmatrix}0 & -1\\ 1 & 0\end{pmatrix}$. Work out $RS$. Where
   does the corner $p = (2, 1)$ end up if you scale first and then rotate?
   And if you rotate first and then scale?

   <details><summary>Answer</summary>

   $RS$ means "do $S$, then $R$". Scaling first sends $(2, 1)$ to $(6, 1)$,
   and the quarter turn sends that to $(-1, 6)$. Rotating first gives
   $(-1, 2)$, and the stretch makes it $(-3, 2)$.

   ```text
   Ex 2: R·S = [   0  -1 ]
               [   3   0 ]
   Ex 2: scale then rotate (R·S)p = [-1, 6]   rotate then scale (S·R)p = [-3, 2]
   ```

   Different corners: the order of the factors matters.

   </details>

3. A cloud provider sells small, medium and large servers at unknown
   hourly prices $s$, $m$ and $l$. Three one-hour bills arrive:

   - 2 small + 1 medium = 0.50
   - 1 small + 2 medium + 1 large = 1.50
   - 1 medium + 2 large = 1.90

   Write this as $A\mathbf{x} = \mathbf{b}$ and find the prices.

   <details><summary>Answer</summary>

   $A = \begin{pmatrix}2 & 1 & 0\\ 1 & 2 & 1\\ 0 & 1 & 2\end{pmatrix}$,
   $\mathbf{x} = (s, m, l)$ and $\mathbf{b} = (0.5, 1.5, 1.9)$. Since
   $\det A \neq 0$ there is exactly one answer. `solve` finds it, and
   multiplying back by $A$ gives the bills again.

   ```text
   Ex 3: det = 4.00   prices (small, medium, large) = [0.10, 0.30, 0.80]   check = [0.50, 1.50, 1.90]
   ```

   </details>

4. A game warps a texture with $\begin{pmatrix}3 & 1\\ 2 & 4\end{pmatrix}$.
   A decal on it covers 50 px². How big is it after the warp? A second
   effect uses $\begin{pmatrix}2 & 4\\ 1 & 2\end{pmatrix}$. Can you undo it?

   <details><summary>Answer</summary>

   The determinant is the area scale factor: $3\times4 - 1\times2 = 10$, so
   every area grows ten times.

   For the second matrix, $2\times2 - 4\times1 = 0$. Its second column is
   twice the first, so the whole plane is squashed onto one line. Many
   points land on the same spot, so there is no way back: no inverse.

   ```text
   Ex 4: det [[3, 1], [2, 4]] = 10.00   50 px² becomes 500.0 px²
   Ex 4: det [[2, 4], [1, 2]] = 0.00   (no inverse)
   ```

   </details>

5. A cinema's booking system logs two orders: 3 adult and 2 child tickets
   cost 16, and 1 adult and 4 child tickets cost 12. Use Cramer's rule to
   find the price of each ticket.

   <details><summary>Answer</summary>

   $A = \begin{pmatrix}3 & 2\\ 1 & 4\end{pmatrix}$ and
   $\mathbf{b} = (16, 12)$. Swap $\mathbf{b}$ into each column in turn and
   divide by $\det A$:

   $$\text{adult} = \frac{\det\begin{pmatrix}16 & 2\\ 12 & 4\end{pmatrix}}{\det A} = \frac{40}{10},
   \qquad \text{child} = \frac{\det\begin{pmatrix}3 & 16\\ 1 & 12\end{pmatrix}}{\det A} = \frac{20}{10}.$$

   ```text
   Ex 5: det A = 10.00   det [b | col 2] = 40.00   det [col 1 | b] = 20.00
   Ex 5: adult = 4.00   child = 2.00   cramer() = [4.00, 2.00]
   ```

   Check: $3\times4 + 2\times2 = 16$ and $4 + 4\times2 = 12$.

   </details>

6. An app has free and paid users. Each month 20% of free users upgrade
   and 10% of paid users drop back to free. Everyone else stays put. In the
   long run, what share of users is on each plan?

   <details><summary>Answer</summary>

   The transition matrix is
   $P = \begin{pmatrix}0.8 & 0.2\\ 0.1 & 0.9\end{pmatrix}$ (rows: from free,
   from paid). At the steady state the flow each way balances:
   $0.2f = 0.1p$, so $p = 2f$. With $f + p = 1$ that gives $f = 1/3$ and
   $p = 2/3$.

   ```text
   Ex 6: steady state = {free: 0.3333, paid: 0.6667}
   ```

   </details>

7. A small docs site has four pages. The home page (0) links to pages 1, 2
   and 3. Pages 1 and 2 link only back to home. Page 3 links to home and to
   page 2. Run `pageRank` on these links. Which page ranks highest, and why
   do pages 1 and 3 tie?

   <details><summary>Answer</summary>

   The links list is `[[1, 2, 3], [0], [0], [0, 2]]`.

   ```text
   Ex 7: pageRank([[1, 2, 3], [0], [0], [0, 2]]) = [0.4423, 0.1628, 0.2320, 0.1628]
   Ex 7: sum = 1.0000
   ```

   Home wins: every other page links to it. Page 2 comes second because it
   gets links from home *and* from page 3. Pages 1 and 3 have the same
   single incoming link (a third of home's vote), so they get the same
   score. The ranks add up to 1, as a steady state must.

   </details>

## Recap

1. A **vector** $\mathbf{v}$ is a `List<double>`; you can add vectors and
   scale them.
2. The **dot product** $\mathbf{a}\cdot\mathbf{b} = \sum_i a_ib_i$ is a loop
   that multiplies pairs and adds. It measures alignment:
   $\lVert\mathbf{a}\rVert\lVert\mathbf{b}\rVert\cos\theta$.
3. **Length** $\lVert\mathbf{v}\rVert = \sqrt{\mathbf{v}\cdot\mathbf{v}}$ is
   Pythagoras. Dividing it out gives **cosine similarity**.
4. A **matrix** is an $m\times n$ grid; $A_{ij}$ is row $i$, column $j$.
5. $A\mathbf{x}$ is a dot product per row, *and* a mix of the columns.
6. A matrix is a **function on points**: its columns are where the unit
   arrows land.
7. $AB$ means "do $B$, then $A$". **Order matters.** $I$ does nothing;
   $A^\mathsf{T}$ swaps rows and columns.
8. $A\mathbf{x} = \mathbf{b}$ is a system of equations. **Gaussian
   elimination** (`solve`) answers it; prefer it to $A^{-1}$.
9. $\det A$ is the **area scale factor**. $\det A = 0$ means space is
   squashed flat: no unique solution.
10. **Eigenvectors** satisfy $A\mathbf{v} = \lambda\mathbf{v}$: they only
    stretch. **Power iteration** finds the biggest one, and that's how
    Markov steady states and PageRank are computed.
