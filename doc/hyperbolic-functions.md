# Hyperbolic functions from scratch

Runnable companion: [bin/hyperbolic_intuition.dart](../bin/hyperbolic_intuition.dart)
(every number on this page is printed by it) ·
Related: [euler-formula.md](euler-formula.md) (where $\cos$ and $\sin$ meet $e^x$),
[series.md](series.md#where-power-series-come-from-the-intuition),
[derivatives.md](derivatives.md), [integration.md](integration.md),
[calculus.md](calculus.md) (library API)

No maths background is assumed. By the end, these three lines should read
like code:

$$\cosh x = \frac{e^x + e^{-x}}{2},\qquad \sinh x = \frac{e^x - e^{-x}}{2},\qquad \tanh x = \frac{\sinh x}{\cosh x}$$

```sh
dart run bin/hyperbolic_intuition.dart
```

## The one-line version

$e^x$ is lopsided: huge on the right, almost zero on the left. **Split it
into a mirror-symmetric half and a flip-symmetric half, and those halves are
$\cosh$ and $\sinh$.** They behave like $\cos$ and $\sin$ with the minus
signs taken away: the point $(\cosh t, \sinh t)$ runs along a *hyperbola*
the way $(\cos t, \sin t)$ runs round a circle.

You meet them as the shape of every hanging cable, as the `tanh` activation
in neural networks, as soft clipping in audio plug-ins, and as the way
speeds combine in relativity.

## Symbol cheat sheet

| Symbol | Plain meaning | In code |
|---|---|---|
| $e$ | 2.71828…, the growth constant (see [series.md](series.md#4-three-worked-examples)) | `math.e` |
| $e^x$, $\exp x$ | $e$ to the power $x$; always positive | `math.exp(x)` |
| $e^{-x}$ | $1/e^x$: $e^x$ mirrored left-to-right | `math.exp(-x)` |
| $\cosh x$ | "cosh" (rhymes with *posh*): hyperbolic cosine, the even half of $e^x$ | `Expr.parse('cosh(x)')` |
| $\sinh x$ | said "shine" or "sinch": hyperbolic sine, the odd half of $e^x$ | `Expr.parse('sinh(x)')` |
| $\tanh x$ | said "than" or "tanch": $\sinh x/\cosh x$, squashed into $(-1, 1)$ | `Expr.parse('tanh(x)')` |
| $\operatorname{arsinh}$, $\sinh^{-1}$ | the inverse: "which $x$ has this $\sinh$?" The *ar* is for *area* (section 2) | `asinh(x)`, alias `arsinh(x)` |
| $\operatorname{arcosh}$, $\operatorname{artanh}$ | inverses of $\cosh$ and $\tanh$ | `acosh(x)`, `atanh(x)` |
| $\ln$ | natural logarithm, the inverse of $e^x$ | `math.log(x)` |
| $i$ | a number with $i\cdot i = -1$ (see [complex-numbers.md](complex-numbers.md)) | `Complex(0, 1)` |
| $f(-x)$ | the function's value at the mirror-image input | `f(-x)` |
| $\frac{d}{dx}$ | "the derivative of", i.e. the slope function | `Expr.derivative('x')` |
| $\int \dots dx$ | "the integral of", a sum of tiny pieces | `Expr.antiderivative('x')` |
| $n!$ | $1\cdot2\cdot3\cdots n$, with $0! = 1$ | a running product |
| $\sigma(x)$ | sigma: the logistic sigmoid $1/(1+e^{-x})$ | `1 / (1 + math.exp(-x))` |

The **h** stands for **hyperbolic**. The names were chosen in the 1700s
because these functions do for the hyperbola what $\sin$ and $\cos$ do for
the circle. The inverse is written $\sinh^{-1}$ in many books, which does
**not** mean $1/\sinh$; that's why many people prefer the *ar-* names.

## 1. The even and odd halves of $e^x$

A function is **even** if it gives the same answer at $x$ and $-x$ (its
graph is a mirror image across the vertical axis, like $x^2$). It's **odd**
if flipping the input flips the sign of the output (like $x^3$).

Most functions are neither. But **every** function splits into one even
part and one odd part:

$$f(x) = \underbrace{\frac{f(x) + f(-x)}{2}}_{\text{even part}} + \underbrace{\frac{f(x) - f(-x)}{2}}_{\text{odd part}}$$

Add the two fractions and the $f(-x)$ terms cancel, leaving $f(x)$. Swap
$x$ for $-x$ and the first fraction stays the same while the second
changes sign. For a polynomial the split is simply "even powers vs odd
powers":

```text
f(x) = 3 + 2x + x² + 4x³ at x = 2: f = 43.0, even part = 7.0 (3 + x²), odd part = 36.0 (2x + 4x³)
```

Do the same to $f(x) = e^x$ and the two halves get names:

$$\cosh x = \frac{e^x + e^{-x}}{2}\ \text{(even)},\qquad \sinh x = \frac{e^x - e^{-x}}{2}\ \text{(odd)},\qquad \cosh x + \sinh x = e^x$$

```dart
double sinh(double x) => (math.exp(x) - math.exp(-x)) / 2;
double cosh(double x) => (math.exp(x) + math.exp(-x)) / 2;
double tanh(double x) => sinh(x) / cosh(x);
```

```text
    x        eˣ    cosh x    sinh x   cosh+sinh
 -2.0    0.1353    3.7622   -3.6269      0.1353
 -1.0    0.3679    1.5431   -1.1752      0.3679
  0.0    1.0000    1.0000    0.0000      1.0000
  1.0    2.7183    1.5431    1.1752      2.7183
  2.0    7.3891    3.7622    3.6269      7.3891
cosh(−1.5) = 2.3524   cosh(1.5) = 2.3524
sinh(−1.5) = -2.1293  sinh(1.5) = 2.1293
```

The cosh column is a palindrome; the sinh column flips sign. Their sum is
always $e^x$. That's the whole definition. Everything else on this page
follows from it.

## 2. Why "hyperbolic": the hyperbola $x^2 - y^2 = 1$

For any angle $t$, the point $(\cos t, \sin t)$ lies on the unit circle,
because $\cos^2 t + \sin^2 t = 1$. Here's the twin fact. Square the
definitions:

$$\cosh^2 t - \sinh^2 t = \frac{(e^t + e^{-t})^2 - (e^t - e^{-t})^2}{4} = \frac{4\,e^t e^{-t}}{4} = 1$$

(The $e^{2t}$ and $e^{-2t}$ terms cancel, and $e^t e^{-t} = 1$.) So the
point $(\cosh t, \sinh t)$ always lies on the curve $x^2 - y^2 = 1$, which
is a **hyperbola**:

```text
t = 0.5  (cosh t, sinh t) = (1.1276, 0.5211)  x² − y² = 1.000000   (cos t, sin t): x² + y² = 1.000000
t = 1.0  (cosh t, sinh t) = (1.5431, 1.1752)  x² − y² = 1.000000   (cos t, sin t): x² + y² = 1.000000
t = 2.0  (cosh t, sinh t) = (3.7622, 3.6269)  x² − y² = 1.000000   (cos t, sin t): x² + y² = 1.000000
```

What plays the role of the "angle" $t$? On a unit circle, the slice of pie
from the $x$-axis to angle $t$ has area $t/2$. On the hyperbola, the slice
swept from the origin out to $(\cosh t, \sinh t)$ **also** has area $t/2$.
The script measures it with a loop:

```text
area of the hyperbolic slice for t = 1: 0.500000  (t/2 = 0.500000, same rule as a circle slice)
```

So $t$ is "twice an area", and that's where the *ar* in $\operatorname{arsinh}$
comes from: the inverse function hands you back an **area**, not an *arc*
(which is why it's not written *arc*sinh, although that spelling is common
too).

## 3. Shapes

```text
    x    cosh x    sinh x    tanh x
 -3.0   10.0677  -10.0179   -0.9951
 -1.0    1.5431   -1.1752   -0.7616
  0.0    1.0000    0.0000    0.0000
  1.0    1.5431    1.1752    0.7616
  3.0   10.0677   10.0179    0.9951
x = 10: cosh = 11013.23, sinh = 11013.23, eˣ/2 = 11013.23, tanh = 0.999999996
```

- **$\cosh$** is a U shape with its lowest point at $(0, 1)$. It's never
  below 1.
- **$\sinh$** is an S that passes through $(0, 0)$, rising steeply in both
  directions. It takes every real value exactly once.
- **$\tanh$** is an S squashed between $-1$ and $1$: it gets close to them
  but never reaches them.
- For large $x$, the $e^{-x}$ part is negligible, so
  $\cosh x \approx \sinh x \approx e^x/2$ and $\tanh x \approx 1$.

```text
    |                           **************  y = 1
    |                        ***
    |                      **
    |                     *
  0 |--------------------*--------------------
    |                   *
    |                 **
    |              ***
    |**************                             y = −1
     x from −4 to 4
```

Unlike $\cos$ and $\sin$, none of these repeat. They're built from
exponentials, not from going round and round.

## 4. The catenary: every hanging cable is a $\cosh$ curve

Hang a chain, a network cable or a power line between two poles. The shape
it settles into is called a **catenary** (from the Latin for *chain*), and
it is exactly

$$y = a\cosh\frac{x}{a},\qquad a = \frac{\text{horizontal tension}}{\text{weight per metre}}$$

Why $\cosh$? At every point the cable is balanced: the horizontal pull is
the same everywhere, and the vertical pull must hold up the weight of the
cable between there and the lowest point. "The slope grows in proportion to
the length of cable so far" turns out to be an equation that $\sinh$ (the
slope of $\cosh$) solves exactly. A bigger $a$ means a tighter, flatter
cable.

For two poles at the same height, a span $L$ apart, the sag in the middle
and the cable length are

$$\text{sag} = a\left(\cosh\frac{L}{2a} - 1\right),\qquad \text{length} = 2a\sinh\frac{L}{2a}$$

Take an 80 m span of fibre cable weighing 1.2 N per metre:

```text
a =  50 m  tension =   60 N  sag = 16.872 m  length = 88.811 m  parabola sag L²/8a = 16.000 m
a = 100 m  tension =  120 N  sag =  8.107 m  length = 82.150 m  parabola sag L²/8a = 8.000 m
a = 200 m  tension =  240 N  sag =  4.013 m  length = 80.534 m  parabola sag L²/8a = 4.000 m
a = 400 m  tension =  480 N  sag =  2.002 m  length = 80.133 m  parabola sag L²/8a = 2.000 m
```

Two things to notice. Halving the sag doubles the tension: a dead-straight
cable would need infinite pull. And for tight cables, the much simpler
parabola formula $L^2/8a$ is nearly right; for slack ones it isn't.

The usual engineering question runs backwards: "I can allow 2 m of sag;
what tension must the installer apply?" There's no formula that solves
$a(\cosh\frac{L}{2a} - 1) = 2$ for $a$, so the script uses
[bisection](root-finding.md) (binary search on $a$):

```text
for a sag of 2.0 m over 80.0 m: a = 400.333 m, tension = 480.4 N, cable length = 80.1332 m
```

Flip the curve upside down and every bit of tension becomes compression:
that's the ideal shape for an arch that carries only its own weight. The
Gateway Arch in St. Louis is a (slightly flattened, weighted) inverted
catenary, and so are many brick kilns and stone arches.

## 5. Identities, and Osborne's rule

Every trig identity has a hyperbolic twin, sometimes with a sign changed:

| Circle | Hyperbola |
|---|---|
| $\cos^2 x + \sin^2 x = 1$ | $\cosh^2 x - \sinh^2 x = 1$ |
| $\cos(a+b) = \cos a\cos b - \sin a\sin b$ | $\cosh(a+b) = \cosh a\cosh b + \sinh a\sinh b$ |
| $\cos 2x = \cos^2 x - \sin^2 x$ | $\cosh 2x = \cosh^2 x + \sinh^2 x$ |
| $\sin 2x = 2\sin x\cos x$ | $\sinh 2x = 2\sinh x\cosh x$ |

```text
x = 2.5  cosh² − sinh² = 1.000000000   cos² + sin² = 1.000000000
cos(a+b) = cos a·cos b − sin a·sin b  -> cosh(a+b) = 1.668519, cosh a·cosh b + sinh a·sinh b = 1.668519
cos 2x = cos²x − sin²x            -> cosh(2·0.7) = 2.150898, cosh² + sinh² = 2.150898
sin 2x = 2 sin x·cos x            -> sinh(2·0.7) = 1.904302, 2 sinh·cosh = 1.904302
```

**Osborne's rule** says how to convert: replace each $\cos$ by $\cosh$ and
each $\sin$ by $\sinh$, then **flip the sign of any term containing a
product of two $\sin$s** (including $\sin^2$, and $\tan^2 = \sin^2/\cos^2$).

It isn't a coincidence. [Euler's formula](euler-formula.md#cos-and-sin-are-two-opposite-spins)
gives

$$\cos\theta = \frac{e^{i\theta} + e^{-i\theta}}{2},\qquad \sin\theta = \frac{e^{i\theta} - e^{-i\theta}}{2i}$$

Put an *imaginary* angle $\theta = ix$ in. Then $i\theta = i\cdot ix = -x$,
and the $i$s disappear:

$$\cos(ix) = \frac{e^{-x} + e^{x}}{2} = \cosh x,\qquad \sin(ix) = \frac{e^{-x} - e^{x}}{2i} = i\sinh x$$

The script does this with `Complex` numbers:

```text
cos(i·0.8) = 1.337435 + 0.000000i   cosh(0.8) = 1.337435
sin(i·0.8) = 0.000000 + 0.888106i   sinh(0.8) = 0.888106
```

So $\cosh$ and $\sinh$ are *the same functions* as $\cos$ and $\sin$, fed
an imaginary input. Any trig identity stays true at $ix$. When you rewrite
it, each $\sin$ brings along a factor $i$, and two of them multiply to
$i^2 = -1$. That $-1$ is the sign flip in Osborne's rule. A single $\sin$
on both sides (as in $\sin 2x = 2\sin x\cos x$) gives one $i$ on each side,
which cancels, so no flip.

## 6. Derivatives: no minus sign

For a circle, $\frac{d}{dx}\sin x = \cos x$ but $\frac{d}{dx}\cos x =
-\sin x$. For the hyperbolic functions there is **no minus sign**. You can
see why from the definition: the slope of $e^x$ is $e^x$, and the slope of
$e^{-x}$ is $-e^{-x}$, so

$$\frac{d}{dx}\sinh x = \frac{e^x + e^{-x}}{2} = \cosh x,\qquad \frac{d}{dx}\cosh x = \frac{e^x - e^{-x}}{2} = \sinh x$$

The library knows all of them, including the chain rule:

```text
d/dx sinh(x)    = cosh(x)
d/dx cosh(x)    = sinh(x)
d/dx tanh(x)    = 1 - tanh(x)^2
d/dx cosh(3*x)  = 3*sinh(3*x)
d/dx x*sinh(x)  = sinh(x) + x*cosh(x)
d/dx asinh(x)   = 1/sqrt(x^2 + 1)
d/dx acosh(x)   = 1/sqrt(x^2 - 1)
d/dx atanh(x)   = 1/(1 - x^2)
check at x = 1.2: (cosh(x+h) − cosh(x−h))/2h = 1.509461   sinh(1.2) = 1.509461
second derivatives: cos'' = -cos(x)   cosh'' = cosh(x)
```

That last line is the real difference in personality. $\cos'' = -\cos$
says "accelerate back towards zero": a spring, which wobbles forever.
$\cosh'' = +\cosh$ says "accelerate away from zero": a ball balanced on a
hilltop, which runs off. Whenever an equation of the form $y'' = k^2y$
turns up (heat leaking along a cooling fin, voltage along a long cable or
transmission line, a hanging chain), the answer is built from $\cosh kx$
and $\sinh kx$.

## 7. Integrals

Run the derivative rules backwards: $\int\cosh x\,dx = \sinh x$ and
$\int\sinh x\,dx = \cosh x$ (plus a constant; see
[integration.md](integration.md#4-antiderivatives-undoing-differentiation)).
The library also handles a linear inside ($\int\sinh(4x-1)\,dx$: divide by
the 4), polynomial times $\sinh$/$\cosh$ by parts, and $\cosh^2$/$\sinh^2$
via $\cosh 2x$:

```dart
Expr.parse('x*cosh(x)').antiderivative('x');      // x*sinh(x) - cosh(x)
Expr.parse('cosh(x)').definiteIntegral('x', 0, 1); // 1.175201… = sinh(1)
```

```text
∫ cosh(x)       dx = sinh(x)
∫ sinh(x)       dx = cosh(x)
∫ sinh(4*x - 1) dx = cosh(4*x - 1)/4
∫ x*cosh(x)     dx = x*sinh(x) - cosh(x)
∫ cosh(x)^2     dx = (sinh(2*x)/2 + x)/2
∫ tanh(x)       dx = ln(exp(x) + exp(-x))
∫ asinh(x)      dx = x*asinh(x) - sqrt(x^2 + 1)
∫₀¹ cosh x dx = 1.175201   sinh(1) = 1.175201
```

(The $\tanh$ answer equals $\ln(2\cosh x)$, which is $\ln\cosh x$ plus the
constant $\ln 2$.)

The cable length formula from section 4 comes from an integral too. The
length of a curve is $\int\sqrt{1 + (\text{slope})^2}\,dx$. For a catenary
the slope is $\sinh(x/a)$, and $1 + \sinh^2 = \cosh^2$, so the square root
vanishes and the length is just $\int\cosh(x/a)\,dx = a\sinh(x/a)$:

```text
cable length for a = 100.0, span = 80.0: loop over √(1 + sinh²) = 82.150465   2a·sinh(L/2a) = 82.150465
```

## 8. Inverse functions: solve a quadratic in $e^x$

"Given $y = \sinh x$, find $x$." Write $u = e^x$, so $e^{-x} = 1/u$:

$$y = \frac{u - 1/u}{2}\quad\Longrightarrow\quad u^2 - 2y\,u - 1 = 0$$

That's a quadratic in $u$. Its roots are $u = y \pm \sqrt{y^2 + 1}$. Only
the $+$ root is positive, and $e^x$ is always positive, so

$$\operatorname{arsinh} y = \ln\left(y + \sqrt{y^2 + 1}\right)$$

```text
y = -2.0  roots u =    0.2361,   -4.2361  arsinh y = ln(u) =   -1.4436  sinh(arsinh y) = -2.0000
y =  3.0  roots u =    6.1623,   -0.1623  arsinh y = ln(u) =    1.8184  sinh(arsinh y) = 3.0000
```

The same trick gives the other two:

- $\cosh x = y$ gives $u^2 - 2yu + 1 = 0$, so
  $\operatorname{arcosh} y = \ln\left(y + \sqrt{y^2 - 1}\right)$ for
  $y \ge 1$. ($\cosh$ is a U, so $-x$ is an answer too; the formula picks
  the positive one.)
- $\tanh x = y$ gives $e^{2x} = \frac{1+y}{1-y}$, so
  $\operatorname{artanh} y = \frac12\ln\frac{1+y}{1-y}$ for $-1 < y < 1$.

```text
arcosh(2) = 1.316958  Expr acosh(2) = 1.316958  cosh of it = 2.000000
artanh(0.5) = 0.549306  Expr atanh(0.5) = 0.549306  tanh of it = 0.500000
```

The inverses are in the library as `asinh`, `acosh`, `atanh` (the parser
also accepts `arsinh`, `arcsinh` and friends).

## 9. Series: $\sin$ and $\cos$ without the alternating signs

From [series.md](series.md#4-three-worked-examples),
$e^x = \sum x^n/n!$. Keep only the even powers and you get $\cosh$; keep
only the odd ones and you get $\sinh$:

$$\cosh x = 1 + \frac{x^2}{2!} + \frac{x^4}{4!} + \dots \qquad \sinh x = x + \frac{x^3}{3!} + \frac{x^5}{5!} + \dots$$

Compare $\cos x = 1 - \frac{x^2}{2!} + \frac{x^4}{4!} - \dots$: the same
terms, minus the alternating signs. (In [Euler's formula](euler-formula.md#4-sort-the-terms-the-derivation)
those signs came from powers of $i$. No $i$, no alternating signs.) The
library's `PowerSeries.sinh` and `PowerSeries.cosh` hold these
coefficients:

```text
sinh coefficients: 0.000000 1.000000 0.000000 0.166667 0.000000 0.008333 0.000000 0.000198 0.000000 0.000003
partial sums of sinh(1): 1.000000, 1.166667, 1.175000, 1.175198, 1.175201   sinh(1) = 1.175201
cosh series at x = 2 with 10 terms = 3.761905   cosh(2) = 3.762196
```

With all signs positive, nothing cancels, so for large $x$ you need more
terms than for $\cos$ (which is why real libraries compute $\sinh$ from
`exp` instead).

## 10. Solving $a\cosh x + b\sinh x = c$

Swap both functions for exponentials and multiply through by $2e^x$:

$$a(e^{2x} + 1) + b(e^{2x} - 1) = 2c\,e^x \quad\Longrightarrow\quad (a + b)\,u^2 - 2c\,u + (a - b) = 0,\quad u = e^x$$

Solve the quadratic, throw away any root $u \le 0$ (since $e^x > 0$), and
take $x = \ln u$:

```dart
List<double> solveCoshSinh(double a, double b, double c) {
  final (u1, u2) = quadratic(0, a + b, -2 * c, a - b);
  return [
    for (final u in [u1, u2])
      if (u.isReal && u.real > 0) math.log(u.real),
  ];
}
```

```text
3·cosh x + 2·sinh x = 5: x = 0.6389, -2.2484   check: 5.0000, 5.0000
2·cosh x + 1·sinh x = 1: x = none
1·cosh x + 1·sinh x = 4: x = 1.3863   check: 4.0000
lowest value of 2·cosh x + 1·sinh x = √(2² − 1²) = 1.7321 > 1, so no solution
```

There can be two answers, none, or one. When $a > |b|$ the left side is a
U shape with lowest value $\sqrt{a^2 - b^2}$, so any $c$ below that has no
solution. ($\cosh x + \sinh x$ is just $e^x$, which gives one answer,
$\ln 4$.)

## 11. Where you'll meet them as a developer

### `tanh` as a neural network activation

A neuron adds up its inputs, then squashes the total through an
*activation function*. $\tanh$ is a popular choice: it maps any number into
$(-1, 1)$, is centred on 0, and its slope is cheap to compute from its own
output: $\frac{d}{dx}\tanh x = 1 - \tanh^2 x$. Training uses that slope
(the *gradient*) to decide how much to adjust each weight.

The logistic sigmoid $\sigma(x) = 1/(1 + e^{-x})$ is $\tanh$ in disguise,
shifted and rescaled to $(0, 1)$: $\sigma(x) = \frac{1 + \tanh(x/2)}{2}$.

```text
    x    tanh x  1 − tanh²     σ(x)  (1+tanh(x/2))/2
 -4.0   -0.9993     0.0013   0.0180           0.0180
  0.0    0.0000     1.0000   0.5000           0.5000
  2.0    0.9640     0.0707   0.8808           0.8808
  4.0    0.9993     0.0013   0.9820           0.9820
```

The gradient column is the **vanishing gradient** problem: once
$|x| > 3$ or so, the slope is almost 0 and learning stalls. That's one
reason deep networks moved to ReLU in hidden layers. $\tanh$ is still the
standard squashing function inside LSTM and GRU cells.

### Soft clipping in audio

When a sample is too loud for the output range $[-1, 1]$, hard clipping
chops it flat. The sharp corner adds harsh high harmonics. Passing the
signal through $\tanh$ instead bends it smoothly towards $\pm1$: quiet
samples pass almost unchanged (the slope at 0 is 1), and loud ones are
squeezed but never exceed the limit. Guitar distortion and "tape
saturation" plug-ins are built on curves like this.

```text
input   hard clip   tanh soft clip
  0.1      0.1000           0.0997
  0.9      0.9000           0.7163
  1.2      1.0000           0.8337
  4.0      1.0000           0.9993
```

### Special relativity: rapidity

In relativity, speeds (written as fractions of light speed $c$) don't
simply add: a probe launched at $0.6c$ from a ship moving at $0.6c$ does
not go at $1.2c$. What *does* add is the **rapidity** $\varphi =
\operatorname{artanh}(v/c)$. Add the rapidities, then take $\tanh$ to get
back to a speed. Since $\tanh$ never reaches 1, nothing reaches light
speed:

```text
0.1 c + 0.1 c: naive sum = 0.2 c   tanh(artanh u + artanh v) = 0.1980 c   (u+v)/(1+uv) = 0.1980 c
0.6 c + 0.6 c: naive sum = 1.2 c   tanh(artanh u + artanh v) = 0.8824 c   (u+v)/(1+uv) = 0.8824 c
0.9 c + 0.9 c: naive sum = 1.8 c   tanh(artanh u + artanh v) = 0.9945 c   (u+v)/(1+uv) = 0.9945 c
```

At everyday speeds the answer is almost the plain sum. The last column is
the textbook velocity-addition formula; it's the $\tanh$ addition identity
$\tanh(a+b) = \frac{\tanh a + \tanh b}{1 + \tanh a\tanh b}$ (Osborne's
rule applied to the $\tan$ version). In this picture, changing speed is a
"hyperbolic rotation", the hyperbola's version of turning round a circle.

## Why developers care

| Where | What the hyperbolic functions do there |
|---|---|
| Machine learning | `tanh` activation; gradient $1 - \tanh^2$; sigmoid $= (1 + \tanh(x/2))/2$ |
| Audio, DSP | `tanh` soft clipping and saturation; smooth limiters |
| Infrastructure, civil engineering | sag, tension and length of power lines, network cables, suspension bridge cables; arch shapes |
| Electronics, telecoms | voltage along long transmission lines and cables is a mix of $\cosh$ and $\sinh$ |
| Thermal design | temperature along a heat-sink fin follows $\cosh$ |
| Physics engines, games | relativistic velocity addition via rapidity; curves that "run away" ($y'' = k^2y$) |
| Maths libraries | `asinh`, `acosh`, `atanh` come from one log formula each; `Expr` parses, differentiates and integrates all six |

## Exercises

Every answer below is printed in the script's last section,
"14. Exercise answers".

1. Using only $e^2 \approx 7.3891$ and a calculator, find $\cosh 2$ and
   $\sinh 2$, then check that $\cosh^2 2 - \sinh^2 2 = 1$.

   <details><summary>Answer</summary>

   $e^{-2} = 1/7.3891 \approx 0.1353$, so $\cosh 2 = (7.3891 + 0.1353)/2 \approx 3.7622$
   and $\sinh 2 = (7.3891 - 0.1353)/2 \approx 3.6269$.

   ```text
   Ex 1: e² = 7.3891, cosh 2 = 3.7622, sinh 2 = 3.6269, cosh² − sinh² = 1.000000
   ```

   </details>

2. Split $f(x) = 2^x$ into its even and odd parts and evaluate both at
   $x = 3$. Which hyperbolic function is the even part?

   <details><summary>Answer</summary>

   Even part $(2^3 + 2^{-3})/2 = (8 + 0.125)/2$, odd part $(8 - 0.125)/2$.
   Since $2^x = e^{x\ln 2}$, the even part is $\cosh(x\ln 2)$ and the odd
   part is $\sinh(x\ln 2)$.

   ```text
   Ex 2: 2ˣ at x = 3: even part = 4.0625, odd part = 3.9375, cosh(3·ln 2) = 4.0625
   ```

   </details>

3. Differentiate $x\sinh(3x)$ and evaluate the result at $x = 0.5$.

   <details><summary>Answer</summary>

   Product rule plus chain rule: $\sinh 3x + 3x\cosh 3x$.

   ```text
   Ex 3: d/dx x·sinh(3x) = sinh(3*x) + 3*x*cosh(3*x), at x = 0.5: 5.6579
   ```

   </details>

4. A CCTV cable hangs between two poles 40 m apart with $a = 50$ m. How
   much does it sag, and how much longer than 40 m must it be?

   <details><summary>Answer</summary>

   Sag $= 50(\cosh 0.4 - 1)$, length $= 100\sinh 0.4$.

   ```text
   Ex 4: sag = 4.0536 m, length = 41.0752 m, extra cable = 1.0752 m
   ```

   </details>

5. Solve $4\cosh x - 2\sinh x = 5$.

   <details><summary>Answer</summary>

   With $a = 4, b = -2, c = 5$: $2u^2 - 10u + 6 = 0$, i.e.
   $u^2 - 5u + 3 = 0$, so $u = (5 \pm \sqrt{13})/2$. Both are positive, so
   there are two solutions $x = \ln u$.

   ```text
   Ex 5: 4·cosh x − 2·sinh x = 5: e^x = 4.3028, 0.6972, x = 1.4593, -0.3606
   ```

   </details>

6. A `tanh` neuron is considered "saturated" when its gradient
   $1 - \tanh^2 x$ falls below 0.01. Beyond which $x$ does that happen?

   <details><summary>Answer</summary>

   $1 - t^2 = 0.01$ gives $t = \sqrt{0.99}$, so
   $x = \operatorname{artanh}\sqrt{0.99}$.

   ```text
   Ex 6: 1 − tanh² = 0.01 when tanh x = 0.994987, x = 2.9932
   ```

   </details>

7. Use the log formula to compute $\operatorname{arsinh} 3$, and check the
   answer by applying $\sinh$.

   <details><summary>Answer</summary>

   ```text
   Ex 7: arsinh(3) = ln(3 + √10) = 1.8184, sinh of it = 3.000000
   ```

   </details>

8. A spacecraft moving at $0.8c$ launches a probe forwards at $0.5c$
   (relative to itself). How fast is the probe going? Use rapidities.

   <details><summary>Answer</summary>

   $\operatorname{artanh} 0.8 + \operatorname{artanh} 0.5$, then $\tanh$
   of the total. Check: $(0.8 + 0.5)/(1 + 0.4) = 1.3/1.4$.

   ```text
   Ex 8: 0.8c + 0.5c = 0.9286 c, rapidities 1.0986 + 0.5493 = 1.6479
   ```

   </details>

## Recap

1. $\cosh$ and $\sinh$ are the **even and odd halves of $e^x$**:
   $\cosh x = (e^x + e^{-x})/2$, $\sinh x = (e^x - e^{-x})/2$, and
   $\tanh = \sinh/\cosh$. Every function splits this way.
2. $(\cosh t, \sinh t)$ lies on the hyperbola $x^2 - y^2 = 1$, just as
   $(\cos t, \sin t)$ lies on the circle; hence the name.
3. A hanging cable is $y = a\cosh(x/a)$: sag $a(\cosh\frac{L}{2a} - 1)$,
   length $2a\sinh\frac{L}{2a}$.
4. $\cos(ix) = \cosh x$ and $\sin(ix) = i\sinh x$, which explains every
   sign change in the identities (Osborne's rule).
5. $\sinh' = \cosh$ and $\cosh' = \sinh$, with **no minus sign**;
   $\tanh' = 1 - \tanh^2$.
6. The inverses come from a quadratic in $e^x$:
   $\operatorname{arsinh} y = \ln(y + \sqrt{y^2+1})$, and the same trick
   solves $a\cosh x + b\sinh x = c$.
7. You'll meet them as `tanh` in neural networks and audio, in cable and
   arch design, and in relativity's rapidity.
