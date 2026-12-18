# Algebra toolkit from scratch

Runnable companion: [bin/algebra_toolkit_intuition.dart](../bin/algebra_toolkit_intuition.dart)
(every number on this page is printed by it) ·
Related: [laplace.md](laplace.md) (partial fractions in the library),
[limits.md](limits.md) (asymptotes), [equations.md](equations.md) (finding
roots), [engineering-math-for-cs.md](engineering-math-for-cs.md#1-number-systems)
(number systems), [maths-notation.md](maths-notation.md) (reading symbols)

No algebra beyond "solve $2x + 3 = 7$" is assumed. This page collects five
small tools that the other pages lean on without stopping to explain:

```sh
dart run bin/algebra_toolkit_intuition.dart
```

## The one-line version

| Tool | What it really is | You already do it when… |
|---|---|---|
| Inequalities | range checks, `lo < x && x < hi` | validating input, alert thresholds |
| $\lvert x - a\rvert < b$ | "x is within $b$ of $a$" | comparing floats with an epsilon, SLO bands |
| Polynomial division | long division on a coefficient list | computing a CRC checksum |
| Partial fractions | splitting one hard fraction into a sum of easy ones | (inverse Laplace transforms, integrals) |
| Number bases | place value with a multiplier other than 10 | reading hex colours, `chmod 755`, bit masks |
| Graph transformations | CSS `translate` and `scale`, for plots | tweaking an easing curve |

## Symbol cheat sheet

| Symbol | Plain meaning | In code |
|---|---|---|
| $<$, $>$ | strictly less / greater than | `<`, `>` |
| $\le$, $\ge$ | less / greater than **or equal** (a line under the sign = "or equal") | `<=`, `>=` |
| $\lvert x\rvert$ | absolute value: distance from 0, never negative | `x.abs()` |
| $(a, b)$ | open interval: all numbers between $a$ and $b$, ends **excluded** | `a < x && x < b` |
| $[a, b]$ | closed interval: ends **included** | `a <= x && x <= b` |
| $\infty$, $-\infty$ | "no end" on that side of an interval | `double.infinity` |
| $\Leftrightarrow$ | "means exactly the same as" | |
| $p(x)$ | a polynomial: $a_nx^n + \dots + a_1x + a_0$ | `Polynomial([an, …, a1, a0])` |
| $\deg p$ | degree: the highest power | `p.degree` |
| $1011_2$, $7EA_{16}$ | a subscript names the base | `fromBase('1011', 2)` |
| `0x`, `0o`, `0b` | prefixes for hex, octal, binary in code | `0x7ea` in Dart |
| $f^{-1}$ | the inverse of $f$: the function that undoes it (**not** $1/f$) | `decode` for `encode` |
| $f(x + c)$ | $f$ fed a shifted input | `f(x + c)` |

The $\le$ sign is just $<$ with half of $=$ underneath. The subscript on
$7EA_{16}$ is there because the same digits mean different numbers in
different bases: $10_2$ is two, $10_{16}$ is sixteen.

## 1. Inequalities are range checks

An **inequality** says one side is smaller (or bigger) than the other. You
solve it like an equation, by doing the same thing to both sides, with one
catch. Adding, subtracting, or multiplying by a positive number keeps the
order. **Multiplying or dividing by a negative number reverses it:**

```text
3 < 5   add 10: 13 < 15   times 2: 6 < 10   times −2: -6 > -10
-1 < 4   add 10: 9 < 14   times 2: -2 < 8   times −2: 2 > -8
-6 < -2   add 10: 4 < 8   times 2: -12 < -4   times −2: 12 > 4
```

**Why:** multiplying by $-1$ mirrors the number line around 0. The number
that was further right ends up further left. $3$ is right of $-1$; after the
mirror, $-3$ is left of $1$. So the arrow must turn round.

Solving $-2x + 7 > 1$: subtract 7 to get $-2x > -6$, then divide by $-2$
and flip, giving $x < 3$. Always test a few values to check:

```text
−2x + 7 > 1  →  −2x > −6  →  x < 3   (divided by −2, so > became <)
test −2x + 7 > 1 at  1: yes   2: yes   2.9: yes   3: no   4: no   10: no
```

The answer is a **range**, not a single number. In interval notation it's
$(-\infty, 3)$: everything below 3, with 3 itself left out (round bracket).

## 2. $\lvert x - a\rvert < b$: "within tolerance $b$ of $a$"

$\lvert x - a\rvert$ is the **distance** between $x$ and $a$ on the number
line, whichever is bigger. So

$$\lvert x - a\rvert < b \quad\Leftrightarrow\quad a - b < x < a + b$$

reads "$x$ is less than $b$ away from $a$". It's a band of width $2b$
centred on $a$. A latency target of 200 ms with 15 ms of slack:

```text
latency SLO band: |x − 200.0| < 15.0  ⇔  185.0 < x < 215.0
x = 183.0  |x − 200| = 17.0  outside: alert
x = 190.0  |x − 200| = 10.0  inside the band
x = 214.0  |x − 200| = 14.0  inside the band
x = 216.0  |x − 200| = 16.0  outside: alert
```

The same shape is how you compare floating-point numbers. Never test `==`;
test "close enough":

```text
0.1 + 0.2 == 0.3: false   |(0.1 + 0.2) − 0.3| < 1e-9: true
```

Section 7 explains why `0.1 + 0.2` misses. The opposite,
$\lvert x - a\rvert > b$, means "further than $b$ away": two separate
ranges, $x < a - b$ **or** $x > a + b$.

## 3. Harder inequalities: sign charts

For $x^2$ terms or fractions you can't just rearrange. You'd have to divide
by something whose sign you don't know. Use this instead:

1. Move everything to one side, so the question is "where is this
   **positive** (or negative)?"
2. Find the **critical points**: where the expression is 0 (roots of the
   top) or undefined (roots of the bottom).
3. Between two neighbouring critical points the sign **can't change**. To
   change sign it would have to pass through 0 or a gap. So test **one**
   value in each gap.

That's a **sign chart**. Profit from running $x$ servers might be
$p(x) = -x^2 + 12x - 20$: too few and you lose sales, too many and hosting
eats the margin. When is $p(x) > 0$?

```text
profit p(x) = -x^2 + 12x - 20,  critical points [2.0, 10.0]
  (−∞, 2.00): −
  (2.00, 10.00): +
  (10.00, ∞): −
so p(x) > 0 for 2 < x < 10 servers
```

**A fraction.** A batch job costs 40 ms of fixed overhead plus 5 ms per
request. The average per request is $\frac{5x + 40}{x}$. When is it at most
9 ms? It's tempting to multiply both sides by $x$, but section 1 says that
flips the sign when $x$ is negative. So move everything to one side instead:

$$\frac{5x + 40}{x} - 9 \le 0 \quad\Leftrightarrow\quad \frac{40 - 4x}{x} \le 0$$

```text
(40 − 4x)/x: critical points 0 (undefined) and 10 (zero)
  (−∞, 0.00): −
  (0.00, 10.00): +
  (10.00, ∞): −
brute force over x = 1..14: average ≤ 9 ms for x = [10, 11, 12, 13, 14]
```

Batch sizes are positive, and $x = 10$ is allowed because of the "or
equal". So: **batches of 10 or more**. ($x = 0$ is never allowed: it makes
the bottom zero.)

```dart
import 'package:dart_eng_math/algebra_tools.dart';

signChart(Polynomial([-1, 12, -20]));               // [(−∞,2): −, (2,10): +, (10,∞): −]
signChart(Polynomial([-4, 40]), Polynomial([1, 0])); // the fraction above
```

## 4. Polynomial division: long division on a list

A polynomial is a coefficient list: $x^3 - 6x^2 + 11x - 6$ is
`[1, -6, 11, -6]`. Dividing one polynomial by another works like the long
division you did at school. Divide the leading terms, subtract that
multiple, bring down the next term, repeat.

### Synthetic division: dividing by $x - a$ is a loop

For the common divisor $x - a$, long division collapses to a loop: bring
down the first coefficient, then **multiply by $a$ and add the next
coefficient**, over and over. The running values are the quotient's
coefficients. The last one is the remainder:

```dart
var acc = 0.0;
for (final c in p.coefficients) {
  acc = acc * a + c; // each acc is the next coefficient of the quotient
}
// acc is now the remainder
```

```text
p(x) = x^3 - 6x^2 + 11x - 6
synthetic division by (x − 4): running values [1.0, -2.0, 3.0, 6.0]   remainder 6.0   p(4) = 6.0
synthetic division by (x − 1): running values [1.0, -5.0, 6.0, 0.0]   remainder 0.0   p(1) = 0.0
```

That loop is **Horner's rule**, the fastest way to evaluate a polynomial,
which is why the remainder always equals $p(a)$:

- **Remainder theorem:** dividing $p(x)$ by $x - a$ leaves remainder
  $p(a)$.
- **Factor theorem:** so $p(a) = 0$ exactly when $x - a$ divides $p$ with
  nothing left over. **A root and a factor are the same fact.**

Once you've found one root, divide it out and you're left with a smaller
polynomial:

```text
p(1) = 0, so (x − 1) is a factor: p = (x − 1)(x^2 - 5x + 6), remainder 0
roots of x^2 - 5x + 6: [2.0, 3.0], so p = (x − 1)(x − 2)(x − 3)
```

Dividing by a longer polynomial works the same way, and the remainder has
a lower degree than the divisor:

```text
(2x^4 + 3x^3 - x + 5) ÷ (x^2 + 1) = 2x^2 + 3x - 2, remainder -4x + 7
check at x = 2: p(2) = 59.0   q(2)·d(2) + r(2) = 59.0
```

```dart
final (:quotient, :remainder) = dividePolynomial(p, Polynomial([1, -1]));
```

Where you'll meet it: **CRC checksums** are exactly this division. The bits
of a file are the coefficients, and the checksum is the remainder (with
arithmetic where $1 + 1 = 0$). See [codes.md](codes.md#crc-32-integrity-of-files-and-packets).
The library's `inverseLaplace` uses this same loop to strip off each pole
it finds.

## 5. Partial fractions: one hard fraction into easy ones

Adding fractions makes one big fraction:
$\frac{2}{s+1} + \frac{1}{s+2} = \frac{3s+5}{(s+1)(s+2)}$. **Partial
fractions** run that backwards. Why bother? Because the small pieces are in
every lookup table. $\frac{1}{s+1}$ is the Laplace transform of $e^{-t}$,
and it integrates to a logarithm. The big fraction is in no table. So
"split, then look up each piece" is how
[inverse Laplace transforms](laplace.md#inverse-transform-partial-fractions-inverselaplace)
and many integrals are done.

### Distinct linear factors: the cover-up method

$$\frac{3s + 5}{(s + 1)(s + 2)} = \frac{A}{s + 1} + \frac{B}{s + 2}$$

To find $A$, multiply both sides by $(s + 1)$ and set $s = -1$. The $B$
term vanishes, leaving $A$ = the original fraction with its $(s + 1)$
**covered up**, evaluated at $s = -1$:

$$A = \frac{3(-1) + 5}{(-1) + 2} = 2,\qquad B = \frac{3(-2) + 5}{(-2) + 1} = 1$$

Always check numerically at a few points:

```text
(3s + 5)/((s + 1)(s + 2)) = A/(s + 1) + B/(s + 2):  A = 2.0, B = 1.0
  s = 0.0  original 2.500000   pieces 2.500000
  s = 1.5  original 1.085714   pieces 1.085714
  s = 7.0  original 0.361111   pieces 0.361111
  inverse Laplace of the pieces: 2*exp(-t) + exp(-2*t)
```

The last line is `RationalFunction.inverseLaplace()` in
[lib/laplace.dart](../lib/laplace.dart). It does this split for you, then
reads each piece from the table: $\frac{2}{s+1}\to 2e^{-t}$ and
$\frac{1}{s+2}\to e^{-2t}$.

### Repeated factors

If a factor appears twice, $(s + 1)^2$, you need a piece for each power:

$$\frac{s + 3}{(s + 1)^2(s + 2)} = \frac{A}{s + 1} + \frac{B}{(s + 1)^2} + \frac{C}{s + 2}$$

Cover-up still gives the top power ($B$, covering all of $(s + 1)^2$) and
$C$. For the leftover $A$, look at very large $s$: there the original
behaves like $\frac{1}{s^2}$, so $s$ times it tends to 0. Multiplying the
right-hand side by $s$ gives $A + C$ in the same limit, so $A + C = 0$.

```text
(s + 3)/((s + 1)²(s + 2)): A = -1.0, B = 2.0, C = 1.0
  s = 0.0  original 1.500000   pieces 1.500000
  s = 2.0  original 0.138889   pieces 0.138889
```

### Quadratic factors that don't split

$s^2 + 4$ has no real roots, so it stays whole. Its piece gets a linear
top, $Bs + C$:

$$\frac{5}{(s + 1)(s^2 + 4)} = \frac{A}{s + 1} + \frac{Bs + C}{s^2 + 4}$$

Cover-up gives $A = 1$. Then multiply out
$5 = A(s^2 + 4) + (Bs + C)(s + 1)$ and match powers of $s$. There's no
$s^2$ on the left, so $A + B = 0$. Comparing the plain numbers gives
$4A + C = 5$.

```text
5/((s + 1)(s² + 4)): A = 1.0, B = -1.0, C = 1.0
  s = 0.0  original 1.250000   pieces 1.250000
  s = 3.0  original 0.096154   pieces 0.096154
  inverse Laplace: 0.5*sin(2*t) - cos(2*t) + exp(-t)
```

A quadratic piece becomes sines and cosines: a wobble. The rule of thumb:
**top degree = bottom degree − 1** for each piece. If the original top's
degree isn't below the bottom's, do the polynomial division from section 4
first.

## 6. Number bases: place value with a different multiplier

In 2026, each position is worth ten times the one to its right:
$2026 = 2\cdot1000 + 0\cdot100 + 2\cdot10 + 6\cdot1$. Base 10 isn't
special (we have ten fingers). **Base $b$ uses the same idea with $b$ in
place of 10**, and needs $b$ digit symbols. Hex (base 16) borrows a–f for
10–15.

**To read** a number in base $b$, go left to right: total = total × $b$ +
next digit. That's the same Horner loop as section 4.

**To write** a number in base $b$, divide by $b$ repeatedly. Each
remainder is the next digit, from right to left:

```text
2026 = 2·1000 + 0·100 + 2·10 + 6·1
2026 ÷ 16 = 126 r 10;  126 ÷ 16 = 7 r 14;  7 ÷ 16 = 0 r 7  → read remainders upwards: 7, 14, 10
toBase(2026, 16) = 7ea   toBase(2026, 8) = 3752   toBase(2026, 2) = 11111101010
```

**Shortcut between binary, octal and hex.** $16 = 2^4$, so one hex digit is
exactly 4 bits. $8 = 2^3$, so one octal digit is exactly 3 bits. Group the
bits from the right and convert each group on its own:

```text
groups of 4: 0111 1110 1010 → 7 e a
groups of 3: 011 111 101 010 → 3 7 5 2
fromBase('7ea', 16) = 2026   fromBase('zz', 36) = 1295   toBase(−42, 2) = -101010
```

That's why programmers use hex: it's binary, four bits per character.
`0xff` is a full byte and `#7ea` could be a CSS colour. (Real hardware
stores negatives as two's complement; `toBase` just writes a minus sign.)

## 7. Fractions in binary: why 0.1 isn't exact

After the point, base 10 positions are worth $\frac{1}{10}, \frac{1}{100},
\dots$; base 2 positions are worth $\frac12, \frac14, \frac18, \dots$ To
convert a fraction, **multiply by the base**. The whole number that pops
out is the next digit; keep the rest and repeat:

```text
0.625: ×2 = 1.25 → digit 1;  ×2 = 0.5 → digit 0;  ×2 = 1.0 → digit 1
fractionToBase(0.625, 2) = 0.101
```

$0.625 = \frac12 + \frac18$, so it ends. But try $0.1$:

```text
fractionToBase(0.1, 2, 24) = 0.000110011001100110011001…
fractionToBase(0.1, 16, 12) = 0.199999999999…
0.1 is stored as 0.10000000000000000555
```

The pattern `0011` repeats forever. A fraction ends in base 2 only if its
bottom, in lowest terms, is a power of 2. $\frac{1}{10}$ has a factor 5, so
it never ends, just as $\frac13 = 0.333\ldots$ never ends in base 10. A
`double` keeps 53 bits and rounds the rest. So `0.1`, `0.2` and `0.3` are
all slightly off, by different amounts, and `0.1 + 0.2 == 0.3` is false.
Money should be stored as whole cents for this reason. More in
[engineering-math-for-cs.md](engineering-math-for-cs.md#1-number-systems).

## 8. Bit tricks

Place value in base 2 makes some operations a single CPU instruction:

```text
x = 44 = 101100
x << 1 = 88 (×2)   x >> 2 = 11 (÷4, rounded down)
x & (x − 1) = 101000 (lowest 1 bit cleared)
x & −x = 100 (lowest 1 bit alone)
power of two?  64: true   96: false
x % 8 = 4   x & 7 = 4 (same for powers of two)
chmod 755 = 111101101 → owner rwx, group r-x, others r-x;  group can write? false
```

- **Shifting** left by $k$ multiplies by $2^k$, just as appending a 0 in
  base 10 multiplies by 10.
- **`x & (x - 1)`**: subtracting 1 turns the lowest 1 bit into 0 and the
  0s below it into 1s. AND-ing with the original wipes exactly that bit.
  It's 0 only for powers of two (a single 1 bit). Hash tables use it to
  check sizes.
- **`x & (2^k - 1)`** keeps the last $k$ bits, which is `x % 2^k` for
  non-negative `x`, without a division. Ring buffers use it to wrap indexes.
- **Unix permissions** are octal because each digit is exactly 3 bits:
  read, write, execute.

## 9. Graph transformations: CSS transforms for plots

A **graph** of $f$ plots every point $(x, f(x))$. Four edits move or
reshape the whole plot. Watch where the lowest point of $f(x) = x^2$ goes:

```text
f(x)        lowest point at x =  0.0, y = 0.0   value at x = 2: 4.0
f(x) + 2    lowest point at x =  0.0, y = 2.0   value at x = 2: 6.0
f(x − 3)    lowest point at x =  3.0, y = 0.0   value at x = 2: 1.0
f(x + 3)    lowest point at x = -3.0, y = 0.0   value at x = 2: 25.0
3·f(x − 1)  lowest point at x =  1.0, y = 0.0   value at x = 2: 3.0
```

| Edit | Effect on the plot | CSS-ish |
|---|---|---|
| $f(x) + c$ | up by $c$ | `translateY(c)` (with y pointing up) |
| $f(x - c)$ | **right** by $c$ | `translateX(c)` |
| $a\cdot f(x)$ | stretched vertically by $a$ (flipped if $a < 0$) | `scaleY(a)` |
| $f(ax)$ | **squeezed** horizontally by $a$ | `scaleX(1/a)` |

Changes **outside** $f$ act on the output and do what they say. Changes
**inside** act on the input and do the **opposite**. $f(x - 3)$ needs
$x = 3$ to feed $f$ the 0 it used to get at $x = 0$, so everything happens
3 units later: a right shift. Likewise $f(2x)$ reaches each value at half
the $x$:

```text
f(2x) at x = 1.0: 4.0  equals f at x = 2.0: 4.0  (half as far out)
f(2x) at x = 2.0: 16.0  equals f at x = 4.0: 16.0  (half as far out)
```

This is how one easing curve is reused for any start time, duration and
distance in an animation library. It's also why the delayed signal
$f(t - a)$ on [laplace-transform.md](laplace-transform.md) starts **later**.

## 10. Even, odd and inverse functions

**Even:** $f(-x) = f(x)$, so the plot is a mirror image across the vertical
axis. **Odd:** $f(-x) = -f(x)$, so turning the plot half a turn about the
origin leaves it unchanged. Most functions are neither:

```text
x²      f(0.7) =  0.4900   f(−0.7) =  0.4900   even
cos x   f(0.7) =  0.7648   f(−0.7) =  0.7648   even
x³      f(0.7) =  0.3430   f(−0.7) = -0.3430   odd
sin x   f(0.7) =  0.6442   f(−0.7) = -0.6442   odd
x² + x  f(0.7) =  1.1900   f(−0.7) = -0.2100   neither
```

Why care: symmetry halves the work. An odd function's area from $-a$ to $a$
is 0, and a Fourier series of an even signal has no sine terms
([fourier-series.md](fourier-series.md)).

**Inverse functions** undo: $f^{-1}(f(x)) = x$. Think `decode(encode(x))`.

```text
Celsius → Fahrenheit → Celsius: 37 → 98.6 → 37.0
x² sends both 3 and −3 to 9.0: no inverse unless you keep x ≥ 0; then √9 = 3.0
```

To find one, write $y = f(x)$ and solve for $x$. An inverse **exists only
if no two inputs share an output**. Otherwise, given the output, you can't
tell which input to return. Squaring, rounding, hashing and lossy
compression all fail that test. Sometimes you can rescue it by restricting
the inputs: $\sqrt{\ }$ is the inverse of $x^2$ for $x \ge 0$ only. On a
graph, the plot of $f^{-1}$ is the plot of $f$ mirrored in the line
$y = x$, because it swaps inputs and outputs.

## 11. Continuity, jumps and asymptotes

A function is **continuous** if you can draw it without lifting the pen:
nudging the input only nudges the output. A tiered price that drops the
rate for heavy users is not:

```text
tiered price: 99.99 GB → 9.999   100 GB → 10.000   100.01 GB → 8.001   (jump)
```

Using a bit **more** makes the bill **smaller**. That kind of
discontinuity is a bug magnet: customers notice it, and optimisers exploit
it. [limits.md](limits.md#3-one-sided-limits-and-when-a-limit-doesnt-exist)
has the formal test (left and right limits must agree).

An **asymptote** is a line the plot approaches but never settles on. For
$r(x) = \frac{2x + 1}{x - 1}$:

```text
near x = 1: r(0.99) = -298.0   r(1.01) = 302.0   r(0.9999) = -29998.0
large x: r(100) = 2.0303   r(10000) = 2.0003   r(−10000) = 1.9997   → 2
```

- **Vertical asymptote** at $x = 1$: the bottom is 0 there and the top
  isn't, so the value shoots off to $\pm\infty$.
- **Horizontal asymptote** $y = 2$: for huge $x$ the $+1$ and $-1$ stop
  mattering, and $\frac{2x}{x} = 2$. In general, compare the leading terms
  ([limits.md](limits.md#4-limits-at-infinity)). Throughput that levels off
  as you add workers has this shape.

## 12. A curve-sketching checklist

To sketch an unfamiliar $y = f(x)$, or sanity-check a plot your code drew,
work down this list. Here it is on $y = x^3 - 3x$:

1. **Intercepts.** Put $x = 0$ to get where it crosses the vertical axis.
   Solve $f(x) = 0$ for where it crosses the horizontal axis.
2. **Symmetry.** Is it even, odd or neither?
3. **Turning points.** Where the slope is 0
   ([derivatives.md](derivatives.md)).
4. **Ends.** What happens for huge positive and negative $x$? The highest
   power wins.
5. **Gaps and asymptotes.** Where is a bottom 0? What does it level off to?

```text
y-intercept: y(0) = 0.0
x-intercepts (roots): -1.732, 0.000, 1.732
symmetry: y(−2) = -2.0, y(2) = 2.0 → odd (half-turn about the origin)
turning point: x = -1.0, y = 2.0 (maximum)
turning point: x = 1.0, y = -2.0 (minimum)
ends: y(−100) = -999700.0, y(100) = 999700.0 (x³ dominates)
asymptotes: none (a polynomial has no denominator)
```

So: it comes up from the bottom left, peaks at $(-1, 2)$, falls through the
origin to a dip at $(1, -2)$, and climbs off to the top right, crossing
zero at $\pm\sqrt3$ and 0. Five facts, and the shape is pinned down.

## Why developers care

| Tool | Where it shows up |
|---|---|
| Inequalities, sign charts | capacity planning ("how many servers keep us profitable?"), batching thresholds, validation rules |
| $\lvert x - a\rvert < b$ | float comparison, SLO bands, test tolerances (`closeTo`), debouncing |
| Polynomial division | CRC checksums, Reed–Solomon codes (QR codes, RAID), deflating roots in solvers |
| Partial fractions | inverse Laplace transforms in control and animation, integrating rational functions |
| Number bases | hex dumps, colours, permissions, Base64, bit masks, floating-point surprises |
| Graph transformations | easing curves, chart axes, normalising data ($\frac{x - \mu}{\sigma}$ is a shift then a squeeze) |
| Inverses | encode/decode pairs, undo stacks, unit conversions; knowing when one can't exist |
| Continuity, asymptotes | pricing tiers, rate limiters, scaling limits |

## Exercises

1. Solve $5 - 3x \le 11$.

   <details><summary>Answer</summary>

   Subtract 5: $-3x \le 6$. Divide by $-3$ and **flip**: $x \ge -2$.

   </details>

2. A health check passes when $\lvert\text{latency} - 120\rvert \le 25$
   (ms). Which of 90, 100, 145 and 150 pass?

   <details><summary>Answer</summary>

   The band is $95 \le \text{latency} \le 145$, so 100 and 145 pass (145
   is right on the edge, allowed by "or equal").

   </details>

3. Solve $x^2 - 5x + 4 < 0$ with a sign chart.

   <details><summary>Answer</summary>

   Roots 1 and 4. The chart is $+$, $-$, $+$, so $1 < x < 4$.

   </details>

4. Without dividing, what's the remainder when $x^3 + 2x^2 - 5x + 7$ is
   divided by $x - 2$?

   <details><summary>Answer</summary>

   By the remainder theorem it's $p(2) = 8 + 8 - 10 + 7 = 13$.

   </details>

5. Split $\frac{5s + 3}{s(s + 1)}$ into partial fractions.

   <details><summary>Answer</summary>

   Cover up $s$, put $s = 0$: $\frac{3}{1} = 3$. Cover up $s + 1$, put
   $s = -1$: $\frac{-2}{-1} = 2$. So $\frac{3}{s} + \frac{2}{s + 1}$. Check
   at $s = 2$: both sides are $2.166667$.

   </details>

6. Convert $101101_2$ to decimal and hex, and 300 to binary.

   <details><summary>Answer</summary>

   $32 + 8 + 4 + 1 = 45$. Group as `0010 1101`, which is `2d` in hex.
   300 is `100101100` in binary.

   </details>

7. $f$ has its lowest point at $(0, 0)$. Where is the lowest point of
   $g(x) = f(x - 4) + 1$? Is $x^3 + x$ even, odd or neither?

   <details><summary>Answer</summary>

   Inside $-4$ shifts right by 4, outside $+1$ lifts by 1: $(4, 1)$. And
   $x^3 + x$ is odd: at $\pm1.5$ it gives $4.875$ and $-4.875$.

   </details>

8. Find the inverse of $f(x) = 3x - 6$, then $f^{-1}(9)$.

   <details><summary>Answer</summary>

   $y = 3x - 6 \Rightarrow x = \frac{y + 6}{3}$, so $f^{-1}(9) = 5$. Check:
   $f(5) = 9$.

   </details>

The script's last section prints every answer.

## Recap

1. Inequalities are range checks. Solve like equations, but **flip the
   sign** when multiplying or dividing by a negative, because that mirrors
   the number line.
2. $\lvert x - a\rvert < b$ means "within $b$ of $a$": the band
   $a - b < x < a + b$.
3. For polynomial or fractional inequalities, find the critical points and
   test one value in each gap: a **sign chart**.
4. Dividing by $x - a$ is Horner's loop. The remainder is $p(a)$, so a
   root and a factor are the same fact.
5. Partial fractions split a fraction into table-sized pieces. Use cover-up
   for linear factors, one piece per power for repeated factors, and a
   linear top over unsplittable quadratics.
6. Bases are place value with a different multiplier. Divide repeatedly to
   convert; group 3 or 4 bits for octal or hex.
7. A fraction ends in binary only if its bottom is a power of 2, so `0.1`
   is rounded.
8. Outside edits to $f$ act on the output as written. Inside edits act on
   the input in reverse.
9. Inverses undo, and exist only when no two inputs share an output.
   Continuity means no jumps; asymptotes are where a plot heads but never
   arrives.
