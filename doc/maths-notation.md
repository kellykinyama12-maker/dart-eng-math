# Maths notation decoder from scratch

Runnable companion: [bin/notation_intuition.dart](../bin/notation_intuition.dart)
(every number on this page is printed by it) ·
Related: [the short notation table](README.md#reading-maths-notation-as-code),
[logic.md](logic.md) (truth tables),
[number-theory.md](number-theory.md#modular-arithmetic-clock-maths) (mod),
[statistics.md](statistics.md#describing-data-latency-benchmarks-metrics) (μ and σ),
[fundamental-theorem.md](fundamental-theorem.md) (Δ, $\frac{dy}{dx}$, $\int$)

No maths background is assumed. By the end, this line should read like code:

$$\sigma = \sqrt{\frac{1}{n}\sum_{i=1}^{n}(x_i - \mu)^2}$$

```sh
dart run bin/notation_intuition.dart
```

## The one-line version

Maths notation is a very old, very terse programming language. **Almost
every symbol is an abbreviation of a word**, often in Greek or Latin:

- $\Sigma$ is the Greek capital **S**, for **S**um.
- $\forall$ is an upside-down **A**, for **A**ll.
- $\exists$ is a backwards **E**, for **E**xists.

And almost every formula is a loop, an `if`, a function or a variable in
disguise. Mathematicians write by hand on blackboards, so they compress
everything: one letter per variable, one squiggle per keyword. Once you know
the keywords, you can translate line by line.

| Maths | Programming |
|---|---|
| a symbol like $\Sigma$, $\forall$, $\in$ | a keyword or built-in function |
| a letter like $x$, $n$, $\mu$ | a variable (always one letter, sometimes Greek) |
| a subscript $a_i$ | an index `a[i]` |
| a definition $f(x) := 2x + 1$ | a function declaration |
| a theorem | a test that passes for every input |

## Symbol cheat sheet

Come back to this table whenever a symbol looks strange. Each one is
explained in the sections below.

| Symbol | Plain meaning | In code |
|---|---|---|
| $\sum_{i=1}^{n} f(i)$ | add up $f(i)$ for $i$ from 1 to $n$ (inclusive) | `for (var i = 1; i <= n; i++) sum += f(i);` |
| $\prod_{i=1}^{n} f(i)$ | multiply together $f(i)$ for $i$ from 1 to $n$ | `for (var i = 1; i <= n; i++) prod *= f(i);` |
| $a_i$ | item $i$ of the list $a$ (maths usually counts from 1) | `a[i - 1]` |
| $A_{ij}$ | row $i$, column $j$ of the table $A$ | `A[i - 1][j - 1]` |
| $x^2$, $x^n$ | $x$ times itself, $n$ times | `x * x`, `math.pow(x, n)` |
| $x^{-1}$ | one over $x$ | `1 / x` |
| $f^{(n)}$, $x^{(i)}$ | brackets: *not* a power. $n$-th derivative; example number $i$ | `f.derivative('x', n)`, `examples[i]` |
| $n!$ | "n factorial": $1\cdot2\cdots n$, and $0! = 1$ | a running product |
| $\lvert x\rvert$ | size: absolute value, length of a vector, size of a set | `x.abs()`, `z.modulus`, `s.length` |
| $\lfloor x\rfloor$, $\lceil x\rceil$ | round down, round up | `x.floor()`, `x.ceil()` |
| $a \bmod n$ | remainder after dividing by $n$, in $0..n-1$ | `a % n` (in Dart) |
| $\pm$ | "plus or minus": two answers | a record `(x1, x2)` |
| $x \in S$, $x \notin S$ | $x$ is (is not) in the collection $S$ | `s.contains(x)`, `!s.contains(x)` |
| $A \subseteq B$ | everything in $A$ is also in $B$ | `b.containsAll(a)` |
| $A \cup B$, $A \cap B$, $A \setminus B$ | union, intersection, difference | `a.union(b)`, `a.intersection(b)`, `a.difference(b)` |
| $\lbrace x \in S \mid P(x)\rbrace$ | "all $x$ in $S$ such that $P(x)$" | `{for (final x in s) if (p(x)) x}` |
| $\mathbb{N}, \mathbb{Z}, \mathbb{R}, \mathbb{C}$ | whole numbers ≥ 0, integers, reals, complex numbers | `int` (≥ 0), `int`, `double`, `Complex` |
| $\forall x \in S: P(x)$ | "for all": $P$ is true for every $x$ | `s.every(p)` |
| $\exists x \in S: P(x)$ | "there exists": $P$ is true for at least one $x$ | `s.any(p)` |
| $\neg p$, $p \land q$, $p \lor q$ | not, and, or | `!p`, `p && q`, `p \|\| q` |
| $p \Rightarrow q$ | "implies": if $p$ then $q$ | `!p \|\| q` |
| $p \Leftrightarrow q$, "iff" | "if and only if": same truth value | `p == q` |
| $f: A \to B$ | $f$ takes an $A$ and returns a $B$ | `B f(A x)` |
| $x \mapsto 2x$ | "maps to": an anonymous function | `(x) => 2 * x` |
| $g \circ f$ | "g after f": run $f$, then $g$ | `(x) => g(f(x))` |
| $f^{-1}$ | the inverse function: undoes $f$ | a function with `fInverse(f(x)) == x` |
| $f'$, $f''$ | "f prime": the derivative (slope) of $f$; double prime is the 2nd | `Expr.derivative('x')` |
| $=$ | is equal (a claim), or "solve for" | `assert(a == b)` |
| $:=$ | is defined as | `final x = …;` |
| $\equiv$ | identical for *every* input; or same remainder (mod $n$) | a test over all inputs; `a % n == b % n` |
| $\approx$ | approximately equal | `(a - b).abs() < tolerance` |
| $\propto$ | proportional to: equal up to a fixed multiplier | `a == k * b` for some constant `k` |
| $\infty$ | grows without bound; a loop that never stops | `double.infinity`, `while (true)` |
| $\log_2 x$, $\ln x$, $\log x$ | "2 to the what is $x$?"; base $e$; base 10 or $e$ or 2 (depends on author) | `math.log(x) / math.ln2`, `math.log(x)` |
| $e$ | 2.71828…, the natural growth constant | `math.e` |
| $\pi$ | 3.14159…, half a turn in radians | `math.pi` |
| $\Delta x$ | "change in $x$": $x_\text{new} - x_\text{old}$ | `x2 - x1` |

## 1. Σ and ∏: sums and products are for loops

$\Sigma$ is the Greek capital letter **sigma**, the Greek **S**. Euler
started using it for **S**um in 1755. The pieces around it are a loop
header:

```
   5
   Σ   i²      ==   for (var i = 1; i <= 5; i++) sum += i * i;
  i=1
```

- **Below**: the loop variable and where it starts ($i = 1$).
- **Above**: where it stops. This bound is **inclusive** (`<=`, not `<`).
- **To the right**: the loop body. Whatever it evaluates to gets added.

$\prod$ is the Greek capital **pi**, the Greek **P**, for **P**roduct. Same
loop, but `*=` instead of `+=`:

```dart
var sum = 0;
for (var i = 1; i <= 5; i++) sum += i * i;   // Σ_{i=1}^{5} i²
var product = 1;
for (var i = 1; i <= 5; i++) product *= i;   // ∏_{i=1}^{5} i
```

```text
Σ_{i=1}^{5} i²  = 1 + 4 + 9 + 16 + 25 = 55
∏_{i=1}^{5} i   = 1 · 2 · 3 · 4 · 5 = 120
empty range (i from 1 to 0): sum = 0, product = 1
Σ_{x ∈ prices} x  = 20   (loop over a collection, not a range)
Σ_{i=1}^{3} Σ_{j=1}^{4} i·j = 60   (two nested loops)
```

Three things to notice:

1. **An empty sum is 0 and an empty product is 1.** Those are just the
   starting values of the accumulator. If the loop body never runs, you get
   the starting value back. That is why $0! = 1$ (section 3).
2. **The bottom can name a collection instead of a range.** $\sum_{x \in S}$
   means `for (final x in s)`. Sometimes the bounds are dropped completely,
   $\sum_i a_i$, meaning "over every valid $i$".
3. **Two $\Sigma$s in a row are nested loops.** $\sum_i \sum_j$ is
   `for (i…) for (j…)`.

The loop variable's name doesn't matter. $\sum_{i=1}^{5} i^2$ and
$\sum_{k=1}^{5} k^2$ are the same, just as renaming a loop variable doesn't
change a program. Maths calls it a **dummy variable**.

## 2. Subscripts and superscripts: indexes vs powers

A **subscript** is written low and small, like $a_i$. A **superscript** is
written high and small, like $x^2$. They do different jobs.

**Subscripts are almost always indexes.** $a_i$ is `a[i]`. Two subscripts,
$A_{ij}$ or $A_{i,j}$, index a 2D table: row $i$, column $j$. The one trap:
maths usually counts from 1, so $a_1$ is `a[0]` and the last item $a_n$ is
`a[n - 1]`.

```text
a = [4, 8, 15, 16, 23, 42],  n = 6
a_1 = a[0] = 4,  a_3 = a[2] = 15,  a_n = a[n − 1] = 42
A = [[1, 2, 3], [4, 5, 6]]:  A_23 (row 2, column 3) = A[1][2] = 6
```

Subscripts are also used as plain labels: $x_0$ is "the starting $x$",
$v_\text{max}$ is "the maximum $v$". Treat them like suffixes in a variable
name: `x0`, `vMax`.

**Superscripts are usually powers.** $x^2$ is `x * x`. A negative power
means "one over": $x^{-1} = 1/x$. A fractional power is a root:
$x^{1/2} = \sqrt{x}$.

```text
x = 4.0:  x² = 16.0,  x⁻¹ = 1/x = 0.25,  x^(1/2) = √x = 2.0
```

**But a superscript is sometimes an index, not a power.** Watch for these:

| You see | It means | Not |
|---|---|---|
| $f^{(n)}$, with brackets | the $n$-th derivative of $f$ | $f$ to the power $n$ |
| $x^{(i)}$ in a machine-learning paper | training example number $i$ | $x$ to the power $i$ |
| $\sin^2 x$ | $(\sin x)^2$: a power, applied to the *result* | $\sin(\sin x)$ |
| $f^{-1}$, on a function | the inverse function (section 6) | $1/f$ |

```text
sin²(0.5) means (sin 0.5)² = 0.2298, not sin(sin 0.5) = 0.4613
f(x) = x^3:  f′ = 3*x^2,  f″ = f⁽²⁾ = 6*x,  f⁽³⁾ = 6
```

Yes, $\sin^2 x$ and $f^{-1}$ follow opposite rules. This is a historical
accident; you just have to learn both.

## 3. Small operators: n!, |x|, ⌊x⌋, ⌈x⌉, mod, ±

**$n!$, "n factorial"**, is $1 \cdot 2 \cdot 3 \cdots n$: a $\prod$ loop.
Christian Kramp introduced the exclamation mark in 1808. A handy
mnemonic: the numbers grow so fast they deserve one. $0! = 1$ because it's an empty
product. Factorials count arrangements: $n!$ ways to order $n$ things. The
"choose" number $\binom{n}{k} = \frac{n!}{k!\,(n-k)!}$ counts ways to pick
$k$ things from $n$ (see [binomial-theorem.md](binomial-theorem.md)).

```text
0! = 1,  1! = 1,  2! = 2,  3! = 6,  4! = 24,  5! = 120,  6! = 720
C(5, 2) = 5!/(2!·3!) = 10   library nCr(5, 2) = 10
```

**$\lvert x\rvert$, two vertical bars**, means "the size of $x$". What size
means depends on the type, like an overloaded method:

| $x$ is a… | $\lvert x\rvert$ means | In code |
|---|---|---|
| number | absolute value: distance from 0 | `x.abs()` |
| complex number / 2D vector | length (modulus) | `z.modulus` |
| set | number of elements | `s.length` |

```text
|−7| = 7,  |3 + 4i| = 5.0,  |{a, b, c}| = 3
```

**$\lfloor x\rfloor$ and $\lceil x\rceil$, floor and ceiling**, round down
and round up. The symbols are the bottom half and the top half of square
brackets. Kenneth Iverson introduced them in 1962. He also designed the
programming language APL, so these are programmers' symbols.

```text
x =  2.7:  ⌊x⌋ = 2,  ⌈x⌉ = 3
x = -2.7:  ⌊x⌋ = -3,  ⌈x⌉ = -2
−7 ~/ 2 = -3 (truncates)  but ⌊−7/2⌋ = -4
```

Floor rounds towards minus infinity, not towards zero. Dart's `~/`
truncates towards zero, so it differs for negative numbers.

**$a \bmod n$** is the remainder after dividing by $n$, always in
$0, 1, \dots, n-1$. "Mod" is short for Latin *modulus*, "a small measure".
Dart's `%` matches maths. C, Java and JavaScript's `%` doesn't for negative
numbers (Dart's `remainder` copies them):

```text
17 mod 5 = 2,  −7 mod 3 = 2 (Dart %),  (−7).remainder(3) = -1 (like % in C, Java, JS)
```

**$\pm$, "plus or minus"**, means "two answers: one with $+$, one with
$-$". Solving $x^2 - 5x + 6 = 0$ gives $x = \frac{5 \pm 1}{2}$:

```text
x² − 5x + 6 = 0  →  x = (5 ± 1)/2  →  3.0 and 2.0
```

```dart
final (r1, r2) = quadratic(0, 1, -5, 6); // returns both answers as a record
```

## 4. Sets: ∈, ⊆ and set-builder notation

A **set** is a collection with no duplicates and no order: a Dart `Set`. It
is written with curly braces, $S = \lbrace 2, 3, 5, 7\rbrace$, just like a
Dart set literal.

**$\in$, "is an element of"**, is a stylised Greek **epsilon** ($\epsilon$).
Giuseppe Peano chose it in 1889 as the first letter of the Greek word
*ἐστί*, "is". So $3 \in S$ reads "3 is in $S$". A slash through any symbol
negates it: $\notin$ is "is not in", $\neq$ is "is not equal".

**$\subseteq$, "is a subset of"**, means everything on the left is also on
the right. It looks like $\leq$ bent sideways, and works the same way: the
left is "smaller than or equal to" the right.

```text
S = {2, 3, 5, 7}
3 ∈ S: true,  4 ∉ S: true,  |S| = 4
{3, 5} ⊆ S: true,  {3, 4} ⊆ S: false
```

**Set-builder notation** builds a set from a condition. The vertical bar
(or sometimes a colon) reads "**such that**":

$$\lbrace x \in \mathbb{N} \mid x < 30 \text{ and } x \text{ is prime}\rbrace$$

reads "all $x$ in $\mathbb{N}$ such that $x < 30$ and $x$ is prime". It is a
collection literal with a `for` and an `if`, which is exactly what Dart
(and Python list comprehensions, and SQL's `SELECT … WHERE`) gives you:

```dart
final primes = {for (var k = 0; k < 30; k++) if (isPrime(k)) k};
final squares = {for (var k = 1; k <= 5; k++) k * k};   // { x² | x ∈ {1, …, 5} }
```

```text
{ x ∈ ℕ | x < 30 and x is prime } = {2, 3, 5, 7, 11, 13, 17, 19, 23, 29}
{ x² | x ∈ {1, …, 5} } = {1, 4, 9, 16, 25}
S ∪ E = {2, 3, 5, 7, 4, 6, 8},  S ∩ E = {2},  S \ E = {3, 5, 7}
```

The last line uses $E = \lbrace 2, 4, 6, 8\rbrace$. $\cup$ (**union**, a
cup: everything in either) and $\cap$ (**intersection**, a cap: only what's
in both) are easy to tell apart: $\cup$ is shaped like the U in Union.
$A \setminus B$ is "A without B".

The double-struck letters are the standard number types. They're bold
letters written on a blackboard, where you can't easily write bold:

| Symbol | Name | Where the letter comes from | Dart |
|---|---|---|---|
| $\mathbb{N}$ | natural numbers 0, 1, 2, … (some authors start at 1) | **N**atural | non-negative `int` |
| $\mathbb{Z}$ | integers …, −1, 0, 1, … | German ***Z**ahlen*, "numbers" | `int` |
| $\mathbb{Q}$ | fractions | **Q**uotient | — |
| $\mathbb{R}$ | real numbers | **R**eal | `double` |
| $\mathbb{C}$ | complex numbers | **C**omplex | `Complex` |

$\mathbb{R}^2$ means "pairs of reals", i.e. a 2D point: `(double, double)`.

## 5. Logic: ∀, ∃, ⇒, ⇔

**$\forall$ is an upside-down A, for "for All"**. Gerhard Gentzen
introduced it in 1935, by analogy with $\exists$. **$\exists$ is a
backwards E, for "there Exists"**, introduced by Peano in 1897. They are
`every` and `any`:

```dart
s.every((x) => x > 1);    // ∀x ∈ S: x > 1       "every x in S is greater than 1"
s.any((x) => x.isEven);   // ∃x ∈ S: x is even   "some x in S is even"
```

```text
∀x ∈ S: x > 1     → true
∀x ∈ S: x is odd  → false
∃x ∈ S: x is even → true
on the empty set: ∀ → true,  ∃ → false
```

The empty-set line surprises people, but it's the same as the empty sum in
section 1: `every` starts at `true` and looks for a counterexample; `any`
starts at `false` and looks for an example. With nothing to look at, you
get the starting value. Logicians call this **vacuously true**.

You'll also see $\exists!$, "there exists exactly one", and $\neg$, $\land$,
$\lor$ for `!`, `&&` and `||`. ($\land$ looks like the A in **A**nd if you
squint; $\lor$ comes from Latin *vel*, "or".)

**$\Rightarrow$, "implies"**, means "if the left is true, the right is
true". It says nothing when the left is false, so the whole statement is
only false in one row: left true, right false. In code: `!p || q`.

**$\Leftrightarrow$, "if and only if"**, means both directions: the two
sides are always equal. In code: `p == q`. Written as words, "if and only
if" is shortened to **iff** (with two f's: it's not a typo).

```text
p ⇒ q  (in code: !p || q)
p | q | p⇒q
-----------
0 | 0 | 1
0 | 1 | 1
1 | 0 | 0
1 | 1 | 1
p ⇔ q  (in code: p == q)
p | q | p⇔q
-----------
0 | 0 | 1
0 | 1 | 0
1 | 0 | 0
1 | 1 | 1
```

The library's [logic module](logic.md) can check by brute force which
rewrites are safe. "If $p$ then $q$" is the same as "if not $q$ then not
$p$" (the **contrapositive**), but *not* the same as "if $q$ then $p$" (the
**converse**):

```dart
areEquivalent(['p', 'q'], (v) => implies(v['p']!, v['q']!),
    (v) => implies(!v['q']!, !v['p']!));   // true
findCounterexample(['p', 'q'], (v) => implies(v['p']!, v['q']!),
    (v) => implies(v['q']!, v['p']!));     // {p: false, q: true}
```

```text
(p ⇒ q) ≡ (¬q ⇒ ¬p): true
(p ⇒ q) ≡ (q ⇒ p): false, counterexample {p: false, q: true}
```

"Every admin is logged in" doesn't mean "everyone logged in is an admin".
Mixing up an implication and its converse is one of the commonest bugs in
both proofs and permission checks.

## 6. Functions: f: A → B, ∘, f⁻¹, f′

**$f: A \to B$ is a type signature.** It says "$f$ takes a value of type
$A$ and returns a value of type $B$". The rule itself is usually given
separately:

$$f: \mathbb{R} \to \mathbb{R}, \quad f(x) = 2x + 1$$

```dart
double f(double x) => 2 * x + 1; // ℝ is double: double in, double out
```

$A$ is called the **domain** (allowed inputs) and $B$ the **codomain**
(output type). $x \mapsto 2x + 1$, with a tailed arrow, is a lambda:
`(x) => 2 * x + 1`.

**$g \circ f$ is composition**: a new function that runs $f$, then feeds the
result into $g$. Read the ring $\circ$ as "**after**": "$g$ after $f$". The
**right-hand function runs first**, because that's the order in $g(f(x))$:

```text
f(x) = 2x + 1, g(x) = x²
(g ∘ f)(3) = g(f(3)) = g(7) = 49.0
(f ∘ g)(3) = f(g(3)) = f(9) = 19.0   (order matters)
```

It's the same as a pipeline `x | f | g` in a shell, written right to left.

**$f^{-1}$ is the inverse function**: the one that undoes $f$, so
$f^{-1}(f(x)) = x$. If $f$ is "double and add 1", $f^{-1}$ is "subtract 1
and halve". The library's `linear(y, a, b)` solves $ax + b = y$, which is
exactly $f^{-1}$ for $f(x) = ax + b$:

```text
f⁻¹(y) = (y − 1)/2:  f(3) = 7.0,  f⁻¹(7) = 3.0,  library linear(7, 2, 1) = 3.0
but 1/f(3) = 0.1429, which is something else
```

Not every function has an inverse. $g(x) = x^2$ sends both 3 and −3 to 9,
so "undo $g$ on 9" has no single answer. It's like hashing: you can't
reverse a function that throws information away.

**$f'$, "f prime"**, is the derivative: how fast $f$ changes, i.e. its
slope. The prime mark is from Joseph-Louis Lagrange (1797). $f''$ is the
derivative of the derivative. (Outside calculus, a prime just means "a
related, new version": $x'$ is often "the next $x$", like `xNext`.)

```text
f′(x) = 2   (f grows by 2 for each 1 step in x)
```

See [fundamental-theorem.md](fundamental-theorem.md) for where the other
derivative notation, $\frac{dy}{dx}$, comes from.

## 7. The equals family: =, :=, ≡, ≈, ∝ and ∞

Maths has many kinds of "equals", where programming has `=` and `==`.
Robert Recorde invented the $=$ sign in 1557, choosing two parallel lines
"because no two things can be more equal".

| Symbol | Meaning | Programming equivalent |
|---|---|---|
| $=$ | these two sides are equal (a claim), or "find $x$ that makes this true" | `assert(a == b)`, or a solver |
| $:=$ | **is defined as**: introduces a new name | `final x = …;` |
| $\equiv$ | **is identical to**: equal for *every* input; or, with (mod $n$), "same remainder" | a test that passes for all inputs |
| $\approx$ | **approximately equal** | `(a - b).abs() < tolerance` |
| $\propto$ | **proportional to**: equal after multiplying by some fixed number | `a == k * b`, `k` unknown |

Maths $=$ is never assignment. $x = x + 1$ is a false claim, not an update.
When a maths text wants an update it writes $x := x + 1$, $x \leftarrow
x + 1$, or $x' = x + 1$.

```text
0.1 + 0.2 == 0.3 → false   (so = on doubles is risky)
0.1 + 0.2 ≈ 0.3  → true   (|a − b| < 1e-9)
(x + 1)² ≡ x² + 2x + 1 for x in −3..3: true
17 ≡ 2 (mod 5): true
```

$\equiv$ has three bars, one more than $=$: "more equal than equal".
Carl Friedrich Gauss used it in 1801 for "same remainder", the
**congruence** you use in hashing and clock arithmetic (see
[number-theory.md](number-theory.md#modular-arithmetic-clock-maths)).

$\propto$ says "they grow together". The area of a circle is $\pi r^2$, so
area $\propto r^2$: double the radius and the area goes up 4×. The fixed
multiplier, here $\pi$, is dropped because only the shape of the growth
matters. Big-O, $O(n^2)$, is the same idea.

```text
r = 1.0: area πr² =  3.1416, area / r² = 3.1416   (area ∝ r²)
r = 2.0: area πr² = 12.5664, area / r² = 3.1416   (area ∝ r²)
r = 4.0: area πr² = 50.2655, area / r² = 3.1416   (area ∝ r²)
```

**$\infty$, infinity**, was introduced by John Wallis in 1655. It is not a
number you can reach. $\sum_{k=1}^{\infty}$ means "a loop that never
stops", and the answer is the value the running total settles towards. A
computer stops early and checks that the total has stopped changing:

```text
Σ_{k=1}^{∞} 1/2^k never ends; stop after n terms and watch:
  n = 1   sum = 0.500000
  n = 2   sum = 0.750000
  n = 5   sum = 0.968750
  n = 10  sum = 0.999023
  n = 20  sum = 0.999999
1 / 0.0 = Infinity,  double.infinity > 1e308: true
```

So $\sum_{k=1}^{\infty} \frac{1}{2^k} = 1$. Floating point does have an
`Infinity` value, but it's a "too big to store" marker, not the maths idea.
Writing $\lim_{n \to \infty}$ ("the limit as $n$ goes to infinity") means
"what the answer settles to as $n$ grows".

## 8. Greek letters: variable names with conventions

Mathematicians ran out of Latin letters, so they borrowed Greek ones. A
Greek letter is **just a variable name**, but each one has conventional
uses, like `i` for a loop index or `e` for an exception. Often the Greek
letter is the "same" letter as the Latin word it stands for: $\mu$ is Greek
**m** for **m**ean, $\sigma$ is Greek **s** for **s**tandard deviation,
$\Delta$ is Greek **D** for **D**ifference.

| Letter | Name | Greek for | Usual meaning |
|---|---|---|---|
| $\alpha$, $\beta$, $\gamma$ | alpha, beta, gamma | a, b, g | "first, second, third" parameter; angles; $\alpha$ = learning rate or significance level in ML/statistics |
| $\delta$, $\Delta$ | delta (small, capital) | d, D | **D**ifference: $\Delta x = x_\text{new} - x_\text{old}$; $\delta$ is a small change |
| $\epsilon$, $\varepsilon$ | epsilon | e | a tiny amount: tolerance, **e**rror; machine epsilon `2.2e-16` |
| $\theta$ | theta | th | an angle; in ML, "all the model's parameters" |
| $\lambda$ | lambda | l | a **rate** (events per second); eigenvalue; anonymous function (lambda calculus) |
| $\mu$ | mu | m | **m**ean (average); also "micro", one millionth: μs |
| $\pi$ | pi | p | 3.14159…, from Greek *perimetros*, "perimeter"; capital $\Pi$ = **p**roduct |
| $\sigma$, $\Sigma$ | sigma | s | $\sigma$ = **s**tandard deviation, $\sigma^2$ = variance; $\Sigma$ = **s**um (or a covariance matrix) |
| $\phi$, $\varphi$ | phi | ph | phase (a time shift of a wave); the golden ratio 1.618… |
| $\omega$, $\Omega$ | omega | o (long) | angular frequency (it looks like a curly w, for "wave"); $\Omega$ = ohms, or big-O's lower-bound partner |

In code they're ordinary variables:

```dart
final mu = mean(latencies);                                // μ
final sigma = standardDeviation(latencies, sample: false); // σ
poissonProbability(0, 3);  // λ = 3: chance of zero events in a second
final step = alpha * 2 * (guess - 3); // α: step size for minimising (x − 3)²
guess -= step;                        // x := x − α·f′(x)
if (step.abs() < epsilon) break;      // ε: stop when the change is tiny
```

```text
latencies (ms) = [120, 135, 110, 150, 135]
μ = mean = 130.0,  σ = standardDeviation(sample: false) = 13.7840
λ = 3 requests/s:  P(0 requests in a second) = e^(−λ) = 0.0498
Δ latency between first and last = 135 − 120 = 15 ms
minimise (x − 3)² with α = 0.25, ε = 0.000001: x = 2.999999 after 22 steps
```

Two more squiggles that look Greek but aren't letters:

- **$\int$, the integral sign**, is a stretched **S** (the old "long s",
  ſ), for Latin *summa*, "sum". Leibniz drew it in 1675. It's a $\Sigma$
  over infinitely many tiny pieces (see
  [fundamental-theorem.md](fundamental-theorem.md)).
- **$\partial$, "partial" or "del"**, is a curly **d**. $\frac{\partial f}{\partial x}$ is a
  derivative with respect to one input while the others are held fixed.
- **$\sqrt{x}$, square root**, is a stylised **r**, for Latin *radix*,
  "root".

## 9. log, ln, log₂ and e

**A logarithm undoes a power.** $\log_b x$ answers "$b$ to the power *what*
gives $x$?". Since $2^{10} = 1024$, $\log_2 1024 = 10$. The small number is
the **base**.

| Written | Base | Where you meet it | Dart |
|---|---|---|---|
| $\log_2 x$, $\lg x$ | 2 | bits, halving, binary search, tree depth | `math.log(x) / math.ln2` |
| $\ln x$ | $e$ | calculus, growth and decay; Latin *logarithmus naturalis*, "natural log" | `math.log(x)` |
| $\log_{10} x$ | 10 | decibels, orders of magnitude | `math.log(x) / math.ln10` |
| $\log x$ | **depends on the author**: 10 in engineering, $e$ in maths papers, 2 in CS | check the context | |

Inside big-O the base doesn't matter: $O(\log n)$ is the same class
whatever the base, because changing base only multiplies by a constant
($\propto$ again).

```text
log₂ 1024 = 10.0   because 2^10 = 1024
log₁₀ 1000 = 3.0   because 10^3 = 1000
ln e = math.log(math.e) = 1.0
bits for 1000 ids: ⌈log₂ 1000⌉ = 10, library bitsNeeded(1000) = 10
binary search over 1,000,000 items: ⌈log₂ 10⁶⌉ = 20 comparisons
```

**$e$**, 2.71828…, is named after Leonhard Euler (and is the first letter of
"exponential"). It's what you get by growing 100% with the growth added
back in continuously: $(1 + \frac{1}{n})^n$ as $n$ gets huge.

```text
n = 1        (1 + 1/n)^n = 2.000000
n = 10       (1 + 1/n)^n = 2.593742
n = 1000     (1 + 1/n)^n = 2.716924
n = 1000000  (1 + 1/n)^n = 2.718280
e = math.e = 2.718282
```

$e^x$ is also written $\exp(x)$, which is `math.exp(x)`. See
[euler-formula.md](euler-formula.md) and
[series.md](series.md#4-three-worked-examples) for why $e$ shows up
everywhere.

## 10. Words maths writers abbreviate

Maths prose is compressed too. These appear constantly in papers and
textbooks:

| Written | Stands for | Meaning | Programming feel |
|---|---|---|---|
| iff | if and only if | both directions hold: $\Leftrightarrow$ | `==` on booleans |
| s.t. | such that | introduces a condition, like the $\mid$ in set-builder | `where`, `if` |
| w.r.t. | with respect to | "which variable are we changing?" e.g. "derivative w.r.t. $x$" | the `'x'` in `derivative('x')` |
| i.e. | Latin *id est*, "that is" | says the same thing again, more precisely | a comment restating the code |
| e.g. | Latin *exempli gratia*, "for example" | one example, not the full list | a sample test case |
| cf. | Latin *confer*, "compare" | go and look at this other thing | a "see also" link |
| WLOG | without loss of generality | "I'll handle one case; the others are the same by symmetry" | handling `a <= b` after a swap |
| QED, ∎ | Latin *quod erat demonstrandum*, "which was to be shown" | end of a proof | `return` |
| ∴, ∵ | therefore, because | links the steps of an argument | |

## 11. Putting it together: decoding a whole formula

Here's the standard deviation, the "typical distance from the average". It
measures how spread out latencies are:

$$\sigma = \sqrt{\frac{1}{n}\sum_{i=1}^{n}(x_i - \mu)^2}$$

Read it **inside out**, the way you'd evaluate nested function calls:

| Piece | Read as | Code |
|---|---|---|
| $x_i$ | item $i$ of the data (section 2) | `xs[i]` |
| $\mu$ | the mean (section 8) | `mean(xs)` |
| $x_i - \mu$ | how far item $i$ is from the mean | `xs[i] - mu` |
| $(\dots)^2$ | squared, so negatives don't cancel positives | `d * d` |
| $\sum_{i=1}^{n}$ | add them all up (section 1) | `for` loop with `+=` |
| $\frac{1}{n}$ | divide by how many: an average | `/ xs.length` |
| $\sqrt{\ }$ | square root, to undo the squaring's units (ms² → ms) | `math.sqrt` |
| $\sigma =$ | name the result $\sigma$ (section 8) | `final sigma =` |

```dart
final mu = mean(xs);
var total = 0.0;
for (var i = 0; i < xs.length; i++) {
  total += (xs[i] - mu) * (xs[i] - mu);
}
final sigma = math.sqrt(total / xs.length);
```

```text
μ                 = 130.0
x_i − μ           = [-10.0, 5.0, -20.0, 20.0, 5.0]
(x_i − μ)²        = [100.0, 25.0, 400.0, 400.0, 25.0]
Σ (x_i − μ)²      = 950.0
(1/n) Σ …         = 190.0
σ = √(…)          = 13.7840
library standardDeviation(xs, sample: false) = 13.7840
```

That's the whole method for any formula: **name each symbol, find the
innermost piece, and work outwards.** When a symbol isn't in this page,
it's almost always an abbreviation of a word; search for its name.

## Where the funny symbols come from

| Symbol | Origin | Mnemonic |
|---|---|---|
| $\Sigma$ | Greek capital S; Euler, 1755 | **S**um |
| $\Pi$ | Greek capital P | **P**roduct |
| $\int$ | long s (ſ); Leibniz, 1675 | **S**umma, a smooth $\Sigma$ |
| $\Delta$, $\delta$ | Greek D | **D**ifference |
| $\partial$ | curly d | a "partial" **d**erivative |
| $\sqrt{\ }$ | stylised r | **r**adix, Latin "root" |
| $\in$ | Greek epsilon; Peano, 1889 | *ἐστί*, "is" (an **e**lement) |
| $\forall$ | upside-down A; Gentzen, 1935 | for **A**ll |
| $\exists$ | backwards E; Peano, 1897 | there **E**xists |
| $\cup$, $\cap$ | cup and cap | $\cup$ for **U**nion |
| $\mathbb{N}, \mathbb{Z}, \mathbb{R}, \mathbb{C}$ | blackboard bold letters | **N**atural, **Z**ahlen, **R**eal, **C**omplex |
| $n!$ | Kramp, 1808 | "surprise at how big it gets" |
| $\lfloor\ \rfloor$, $\lceil\ \rceil$ | Iverson (inventor of APL), 1962 | half brackets: floor and ceiling |
| $=$ | Recorde, 1557 | two equal parallel lines |
| $\equiv$ | Gauss, 1801 (congruence) | three lines: "more equal than equal" |
| $\infty$ | Wallis, 1655 | a loop with no end |
| $\pi$ | Greek p; William Jones, 1706, popularised by Euler | **p**erimeter |
| $e$ | Euler | **e**xponential |
| $\ln$ | Latin | **l**ogarithmus **n**aturalis |
| $i$ | Euler | **i**maginary ($j$ in electrical engineering, where $i$ is current) |
| $f'$ | Lagrange, 1797 | a tick for "changed version" |
| $\mu, \sigma$ | Greek m, s | **m**ean, **s**tandard deviation |

## Why developers care

| Where | Notation you'll meet | What it is in code |
|---|---|---|
| Algorithm analysis, Big-O | $O(n \log n)$, $\sum_{i=1}^{n} i = \frac{n(n+1)}{2}$, $\lceil \log_2 n\rceil$ | loop counts, binary search depth |
| Machine learning papers | $\theta$, $\alpha$, $x^{(i)}$, $\sum$, $\frac{\partial L}{\partial \theta}$ | weights, learning rate, example $i$, a batch loop, a gradient |
| Statistics and monitoring | $\mu$, $\sigma$, $\lambda$, $P(A \mid B)$ | mean, spread, request rate, conditional probability ([statistics.md](statistics.md)) |
| Type systems, functional programming | $f: A \to B$, $g \circ f$, $\lambda x.\,x+1$ | signatures, `compose`, lambdas |
| Databases, queries | $\lbrace x \in R \mid P(x)\rbrace$, $\cup$, $\cap$, $\exists$ | `SELECT … WHERE`, `UNION`, `INTERSECT`, `EXISTS` |
| Specs, formal methods, tests | $\forall$, $\exists$, $\Rightarrow$, $\Leftrightarrow$ | property-based tests, invariants, assertions ([logic.md](logic.md)) |
| Hashing, cryptography | $a \equiv b \pmod n$, $\lvert S\rvert$ | `%`, bucket counts ([number-theory.md](number-theory.md)) |
| Graphics, signals | $\theta$, $\omega$, $\varphi$, $e^{i\theta}$, $\pi$ | angles, frequencies, rotations ([euler-formula.md](euler-formula.md)) |

## Exercises

Every computed answer is printed in section 11 of the script.

1. A job runner waits $2i + 1$ seconds before retry number $i$. How long
   does it wait in total over $\sum_{i=1}^{4} (2i + 1)$, that is, four
   retries?

   <details><summary>Answer</summary>

   Unroll the loop: $i = 1, 2, 3, 4$ gives $3, 5, 7, 9$. The top bound is
   inclusive, so retry 4 counts.

   ```text
   Ex 1: Σ_{i=1}^{4} (2i + 1) = 3 + 5 + 7 + 9 = 24 s
   ```

   </details>

2. A search returns 437 hits, shown 20 per page. How many pages are
   there? Hit number 250 (counting from 0) lands on which page, and in
   which slot of that page?

   <details><summary>Answer</summary>

   A partly filled last page still counts, so round up:
   $\lceil 437/20\rceil$. The page is $\lfloor 250/20\rfloor + 1$ (pages
   numbered from 1) and the slot is $250 \bmod 20$ (slots from 0).

   ```text
   Ex 2: pages = ⌈437/20⌉ = 22,  item 250: page ⌊250/20⌋ + 1 = 13, slot 250 mod 20 = 10
   ```

   </details>

3. A request passes through a load balancer, an API and a database in
   series, with availabilities $a_1 = 0.999$, $a_2 = 0.995$,
   $a_3 = 0.99$. The whole chain is up only when all three are, so its
   availability is $\prod_{i=1}^{3} a_i$. Evaluate it and turn the
   remainder into hours of downtime per year.

   <details><summary>Answer</summary>

   $\prod$ is a loop that starts at 1 and multiplies. The downtime is
   $(1 - \prod a_i) \times 365 \times 24$ hours.

   ```text
   Ex 3: ∏ a_i = 0.999 · 0.995 · 0.99 = 0.984065  (downtime ≈ 139.6 h/year)
   ```

   </details>

4. User ids 1 to 50 are spread over 7 shards by $x \bmod 7$. Write out
   $\lbrace x \in \lbrace 1, \dots, 50\rbrace \mid x \bmod 7 = 3\rbrace$, the ids on shard 3,
   and give its size $\lvert S\rvert$.

   <details><summary>Answer</summary>

   Set-builder is a collection-`for` with an `if`: keep each id whose
   remainder is 3. They are 7 apart, starting at 3.

   ```text
   Ex 4: { x ∈ 1..50 | x mod 7 = 3 } = {3, 10, 17, 24, 31, 38, 45},  |S| = 7
   ```

   </details>

5. A health probe collected the status codes $[200, 201, 503, 200, 429]$.
   Decide: (a) $\forall c: c < 500$; (b) $\exists c: c = 429$;
   (c) $\forall c: c \ge 500 \Rightarrow c = 503$.

   <details><summary>Answer</summary>

   (a) is `every` and one witness, 503, makes it false. (b) is `any`.
   (c) checks `!(c >= 500) || c == 503` for every code: only 503 has
   $c \ge 500$, and it satisfies the right-hand side.

   ```text
   Ex 5: ∀c: c < 500 → false (witness 503),  ∃c: c = 429 → true,  ∀c: c ≥ 500 ⇒ c = 503 → true
   ```

   </details>

6. A checkout has $\mathit{vat}(x) = 1.2x$ and
   $\mathit{discount}(x) = x - 5$. Compute
   $(\mathit{vat} \circ \mathit{discount})(50)$ and
   $(\mathit{discount} \circ \mathit{vat})(50)$, then
   $\mathit{vat}^{-1}(54)$.

   <details><summary>Answer</summary>

   The right-hand function runs first. Discount then tax:
   $1.2 \times 45$. Tax then discount: $60 - 5$. The inverse divides by
   1.2 and recovers the pre-tax price.

   ```text
   Ex 6: (vat ∘ discount)(50) = 54.00,  (discount ∘ vat)(50) = 55.00,  vat⁻¹(54) = 45.00
   ```

   </details>

7. A sorted table holds 5000 rows. What is the worst-case number of
   comparisons for binary search, $\lceil \log_2 5000\rceil$, and how many
   bits does a row id need?

   <details><summary>Answer</summary>

   $2^{12} = 4096 < 5000 \le 8192 = 2^{13}$, so $\log_2 5000$ is a little
   over 12, and rounding up gives both answers.

   ```text
   Ex 7: ⌈log₂ 5000⌉ = 13,  bitsNeeded(5000) = 13,  log₂ 5000 = 12.2877
   ```

   </details>

8. A dashboard reports the "mean absolute deviation"
   $\frac{1}{n}\sum_{i=1}^{n} \lvert x_i - \mu\rvert$ of the ping times
   $x = [40, 55, 70, 35]$ ms. Decode it inside out, evaluate it, and
   compare it with $\sigma$.

   <details><summary>Answer</summary>

   $\mu$ is the mean; subtract it from each $x_i$, take `abs`, sum with
   a loop, divide by $n = 4$. $\sigma$ squares before averaging, which
   weights the 20 ms outlier more, so it comes out larger.

   ```text
   Ex 8: μ = 50.0,  |x_i − μ| = [10.0, 5.0, 20.0, 15.0],  (1/n) Σ |x_i − μ| = 12.5,  σ = 13.6931
   ```

   </details>

## Recap

1. **Most symbols are abbreviations of words**: $\Sigma$ = Sum,
   $\Pi$ = Product, $\int$ = summa, $\Delta$ = Difference,
   $\forall$ = All, $\exists$ = Exists, $\in$ = "is" (element).
2. **$\Sigma$ and $\Pi$ are `for` loops**; bounds are inclusive; an empty
   sum is 0 and an empty product is 1.
3. **Subscripts are indexes** ($a_i$ = `a[i]`, usually 1-based).
   **Superscripts are powers**, except in brackets ($f^{(n)}$, $x^{(i)}$)
   or on a function ($f^{-1}$).
4. **$\lvert x\rvert$ is "size"**: `abs`, `modulus` or `length` depending on
   the type. $\lfloor\ \rfloor$ and $\lceil\ \rceil$ round down and up;
   mod is Dart's `%`.
5. **Sets are Dart `Set`s**: $\in$ is `contains`, $\subseteq$ is
   `containsAll`, and set-builder $\lbrace x \mid P(x)\rbrace$ is a
   collection-`for` with an `if`.
6. **$\forall$ is `every`, $\exists$ is `any`**; $p \Rightarrow q$ is
   `!p || q`; $\Leftrightarrow$ ("iff") is `==`.
7. **$f: A \to B$ is a type signature**; $g \circ f$ runs $f$ first;
   $f^{-1}$ undoes $f$; $f'$ is the slope.
8. **$=$ is a claim, $:=$ is a definition**, $\equiv$ holds for every
   input, $\approx$ needs a tolerance, $\propto$ ignores a constant
   multiplier, $\infty$ is a loop that never stops.
9. **Greek letters are variable names** with conventions:
   $\mu$ mean, $\sigma$ spread, $\lambda$ rate, $\alpha$ step size,
   $\epsilon$ tolerance, $\theta$ angle or parameters.
10. **To read any formula, work inside out**, one symbol at a time.
