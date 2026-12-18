# Power-series solutions of differential equations from scratch

Runnable companion: [bin/series_solutions_intuition.dart](../bin/series_solutions_intuition.dart)
(every number on this page is printed by it) ·
Before this: [Where power series come from](series.md#where-power-series-come-from-the-intuition),
[differential-equations.md](differential-equations.md),
[derivative-rules.md](derivative-rules.md) ·
Related: [binomial-from-scratch.md](binomial-from-scratch.md),
[numerical-calculus.md](numerical-calculus.md) (RK4),
[calculus.md](calculus.md) (`gaussLegendre`),
[root-finding.md](root-finding.md)

No maths beyond the pages above is assumed. By the end, these lines should
read like code:

$$y = \sum_{n=0}^{\infty} a_n x^n \;\Rightarrow\; a_n = \frac{a_{n-3}}{n(n-1)},\qquad J_0(x) = \sum_{k=0}^{\infty}\frac{(-1)^k}{(k!)^2}\Big(\frac{x}{2}\Big)^{2k}$$

```sh
dart run bin/series_solutions_intuition.dart
```

## The one-line version

Many differential equations have **no formula** for their answer. So guess
that the answer is a power series, $y = a_0 + a_1x + a_2x^2 + \dots$, with
unknown numbers $a_n$. Substitute the guess into the equation. For both
sides to be the same function, the number in front of each power of $x$
must agree. That rule always comes out as **"each $a_n$ from the earlier
ones"**: a recurrence. A recurrence is a loop, and a loop can run for as many
terms as you need.

| Step | What you do | Programmer view |
|---|---|---|
| guess | $y = \sum a_n x^n$ with unknown $a_n$ | an array of unknowns `a[]` |
| plug in | differentiate term by term, substitute | mechanical bookkeeping |
| match | the coefficient of each $x^m$ must agree on both sides | one equation per array slot |
| solve | rearrange into $a_n = (\text{earlier } a\text{'s})$ | `for (n = 2; …) a[n] = rule(n, a);` |
| use | add up $\sum a_n x^n$ for your $x$ | `partialSum(a, x, terms)` |

## Symbol cheat sheet

| Symbol | Plain meaning | In code |
|---|---|---|
| $y$, $y'$, $y''$ | the unknown function, its slope, the slope of its slope | `y`, `dy`, `d2y` |
| $y^{(n)}$ | the $n$-th derivative (brackets so it isn't read as a power) | differentiate `n` times |
| $y^{(n)}(0)$ | the $n$-th derivative measured at $x = 0$ | a number |
| $a_n$ | the $n$-th coefficient of the guessed series (the number in front of $x^n$) | `a[n]` |
| $\sum_{n=0}^{\infty} a_n x^n$ | add $a_n x^n$ for $n = 0, 1, 2, \dots$ | `partialSum(a, x, terms)` |
| recurrence | a rule giving $a_n$ from earlier coefficients | `SeriesRecurrence`, `(n, a) => …` |
| $n!$ | "n factorial", $1\cdot2\cdots n$, with $0! = 1$ | a running product |
| $\binom{n}{k}$ | "n choose k", the numbers in Pascal's triangle | `nCr(n, k)` |
| $R$ | radius of convergence: the series works for $\lvert x\rvert < R$ | |
| singular point | an $x$ where the factor in front of $y''$ is zero | here always $x = 0$ (or $\pm1$) |
| $r$ | the power in the Frobenius guess $x^r\sum a_n x^n$: how $y$ behaves next to a singular point | `r` |
| indicial equation | the small equation that decides $r$ (from "index", the power) | solve by hand |
| $\nu$ | "nu", a Greek n: the **order** of Bessel's equation, a fixed number per problem | `nu` |
| $\Gamma(x)$ | "gamma of x": the factorial stretched to non-whole numbers, $\Gamma(n+1) = n!$ | `gammaFunction(x)` |
| $J_\nu(x)$ | the Bessel function of order $\nu$: the well-behaved answer to Bessel's equation | `besselJ(n, x)`, `besselJReal(nu, x)` |
| $j_{\nu,k}$ | the $k$-th positive zero of $J_\nu$ | `besselJZeros(n, count)` |
| $\ell$ | "ell", the whole number in Legendre's equation | `l` |
| $P_n(x)$ | the Legendre polynomial of degree $n$ | `legendreP(n, x)` |
| $\beta$ | "beta", the modulation index of an FM signal | `beta` |
| $\lambda$, $D$ | wavelength of light, diameter of a lens opening | `550e-9`, `0.002` |

Most of these letters are conventions, not meanings. $J$ is the traditional
letter for Bessel functions, $P$ for Legendre polynomials, and $\Gamma$ was
chosen by Legendre himself in the early 1800s.

## 1. Trust the method: $y' = y$ gives back $e^x$

Start with an equation whose answer we already know. $y' = y$ says "the
slope equals the value". From
[series.md](series.md#where-power-series-come-from-the-intuition), the
answer with $y(0) = 1$ is $e^x$. Pretend we don't know that.

Guess $y = a_0 + a_1x + a_2x^2 + a_3x^3 + \dots$. Differentiate each term
(the slope of $x^n$ is $nx^{n-1}$, see [derivative-rules.md](derivative-rules.md)):

$$y' = a_1 + 2a_2x + 3a_3x^2 + \dots + n\,a_n x^{n-1} + \dots$$

Now line the two sides up power by power:

| power | left side $y'$ | right side $y$ | so |
|---|---|---|---|
| $x^0$ | $a_1$ | $a_0$ | $a_1 = a_0$ |
| $x^1$ | $2a_2$ | $a_1$ | $a_2 = a_1/2$ |
| $x^{n-1}$ | $n\,a_n$ | $a_{n-1}$ | $a_n = a_{n-1}/n$ |

That last row is the recurrence. In code it's one line:

```dart
final a = seriesSolutionCoefficients((n, a) => a[n - 1] / n, 1, 1, 20);
```

```text
a₀..a₆ = [1.000000, 1.000000, 0.500000, 0.166667, 0.041667, 0.008333, 0.001389]
1/n!   = [1.000000, 1.000000, 0.500000, 0.166667, 0.041667, 0.008333, 0.001389]
sum of 20 terms at x = 1:  2.718281828459   math.e =  2.718281828459
```

The loop rediscovered $a_n = 1/n!$, the series for $e^x$. We never needed
to know the answer in advance.

`seriesSolutionCoefficients(recurrence, a0, a1, count)` starts the list with
$a_0$ and $a_1$, then calls your rule for $n = 2, 3, \dots$ It passes the
coefficients found so far, so the rule can look back as far as it likes.

## 2. $y'' = -y$ gives back $\cos$ and $\sin$

$y'' = -y$ is a spring: the pull back is proportional to how far you are
from the middle. Differentiate the guess twice:
$y'' = \sum n(n-1)a_n x^{n-2}$. Matching the coefficient of $x^{n-2}$:

$$n(n-1)\,a_n = -a_{n-2}\quad\Longrightarrow\quad a_n = \frac{-a_{n-2}}{n(n-1)}$$

This rule jumps back **two** places, so it needs **two** starting values:
$a_0 = y(0)$ (where the spring starts) and $a_1 = y'(0)$ (how fast it's
moving). That's the general pattern: a second-order equation has two free
choices.

```text
a₀ = 1, a₁ = 0: [1.000000, 0.000000, -0.500000, 0.000000, 0.041667, 0.000000, -0.001389]
a₀ = 0, a₁ = 1: [0.000000, 1.000000, 0.000000, -0.166667, 0.000000, 0.008333, 0.000000]
x = 1.0  series  0.540302  cos x  0.540302   series  0.841471  sin x  0.841471
x = 2.0  series -0.416147  cos x -0.416147   series  0.909297  sin x  0.909297
x = 3.0  series -0.989992  cos x -0.989992   series  0.141120  sin x  0.141120
```

Start at rest at 1 and you get $\cos x$; start in the middle moving at
speed 1 and you get $\sin x$. The method passes both tests, so we can use
it where we *don't* know the answer.

## 3. Derivatives of a product: Leibniz's rule

Before the hard equations, one tool. Equations often contain products such
as $x\cdot y$. To find the $n$-th derivative of a product $u\cdot v$, use
**Leibniz's rule**:

$$(u\,v)^{(n)} = \sum_{k=0}^{n}\binom{n}{k}\,u^{(k)}\,v^{(n-k)}$$

Compare the binomial theorem from
[binomial-from-scratch.md](binomial-from-scratch.md#7-the-binomial-theorem-symbol-by-symbol):
$(a+b)^n = \sum\binom{n}{k}a^k b^{n-k}$. Same shape, with "power $k$"
replaced by "derivative number $k$". The reason is the same too: each of
the $n$ differentiations hits either $u$ or $v$ (that's the product rule),
and $\binom{n}{k}$ counts the ways to pick which $k$ of them hit $u$.

Check it on $u = x^2$, $v = e^x$ at $x = 0$. Every derivative of $e^x$ is 1
there. $x^2$ has derivatives $x^2, 2x, 2, 0, 0, \dots$, which are
$0, 0, 2, 0, \dots$ at 0. So only the $k = 2$ term survives:
$\binom{n}{2}\cdot2 = n(n-1)$. The script compares that with the series of
$x^2e^x$:

```text
n = 2  Pascal row [1, 2, 1]                  Leibniz sum =  2   n!·aₙ =  2
n = 3  Pascal row [1, 3, 3, 1]               Leibniz sum =  6   n!·aₙ =  6
n = 4  Pascal row [1, 4, 6, 4, 1]            Leibniz sum = 12   n!·aₙ = 12
n = 5  Pascal row [1, 5, 10, 10, 5, 1]       Leibniz sum = 20   n!·aₙ = 20
n = 6  Pascal row [1, 6, 15, 20, 15, 6, 1]   Leibniz sum = 30   n!·aₙ = 30
```

## 4. The Leibniz–Maclaurin method

There is a second route to the coefficients. A Maclaurin series stores the
derivatives at 0: $a_n = y^{(n)}(0)/n!$. So instead of matching powers,
**differentiate the equation itself $n$ times** and read off a rule for the
derivatives at 0.

Take $y'' = x\,y$ (section 5 explains where it comes from). Differentiate
both sides $n$ times. The left becomes $y^{(n+2)}$. On the right, Leibniz's
rule with $u = x$ keeps only two terms, because $x$ has just one non-zero
derivative:

$$(x\,y)^{(n)} = x\,y^{(n)} + n\,y^{(n-1)}$$

At $x = 0$ the first term vanishes, leaving a loop for the derivatives:

$$y^{(n+2)}(0) = n\,y^{(n-1)}(0)$$

```text
n = 0  y⁽ⁿ⁾(0) =  0.355028   y⁽ⁿ⁾(0)/n! =  0.35502805   recurrence aₙ =  0.35502805
n = 3  y⁽ⁿ⁾(0) =  0.355028   y⁽ⁿ⁾(0)/n! =  0.05917134   recurrence aₙ =  0.05917134
n = 4  y⁽ⁿ⁾(0) = -0.517639   y⁽ⁿ⁾(0)/n! = -0.02156828   recurrence aₙ = -0.02156828
```

Both routes give identical coefficients. Matching powers is usually less
work; Leibniz–Maclaurin is handy when you only need a few derivatives at
one point.

## 5. An equation with no formula: Airy's $y'' = x\,y$

$y'' = x\,y$ is **Airy's equation**. Read it as "a spring whose stiffness
depends on position". For $x < 0$ the pull is back towards the middle, so
the solution wiggles. For $x > 0$ the push is outwards, so the well-behaved
solution dies away. That switch from wiggling to fading is exactly what
happens:

- at the edge of a **rainbow**: bright and dark bands inside the bow, light
  fading out beyond it;
- when a quantum particle meets a wall it can't quite climb: it wiggles
  before the wall and **tunnels** a fading distance into it.

No combination of $\sin$, $e^x$, logs or powers solves it. Series to the
rescue. Plug in and match the coefficient of $x^{n-2}$:

$$\underbrace{n(n-1)\,a_n}_{\text{from } y''} = \underbrace{a_{n-3}}_{\text{from } x\cdot y}\qquad\text{and}\qquad a_2 = 0$$

$a_2 = 0$ because the right-hand side $x\,y$ has no $x^0$ term. With the
standard starting values $a_0 = 0.35503$ and $a_1 = -0.25882$ the answer
is called $\operatorname{Ai}(x)$, "Airy A-i".

```dart
final airy = seriesSolutionCoefficients(
  (n, a) => n == 2 ? 0 : a[n - 3] / (n * (n - 1)),
  0.355028053887817239, // Ai(0)
  -0.258819403792806798, // Ai'(0)
  120,
);
```

How do we know it's right without a formula? Solve the same equation a
completely different way: step along from 0 with the RK4 method (the
`rk4Step` recipe in [numerical-calculus.md](numerical-calculus.md), applied
to the pair $y, y'$), and compare:

```text
x = -8.0  series -0.0527050503  RK4 -0.0527050504  difference 6.7e-12
x = -6.0  series -0.3291451736  RK4 -0.3291451736  difference 5.6e-14
x = -4.0  series -0.0702655329  RK4 -0.0702655329  difference 3.4e-15
x = -2.0  series  0.2274074282  RK4  0.2274074282  difference 2.3e-15
x = -1.0  series  0.5355608833  RK4  0.5355608833  difference 2.7e-15
x =  0.0  series  0.3550280539  RK4  0.3550280539  difference 0.0e+0
x =  1.0  series  0.1352924163  RK4  0.1352924163  difference 1.0e-15
x =  2.0  series  0.0349241304  RK4  0.0349241304  difference 4.8e-15
x =  4.0  series  0.0009515639  RK4  0.0009515639  difference 3.8e-14
```

Two unrelated algorithms agree to 12+ digits. Wiggles on the left, fading
on the right, just as the spring picture predicted.

## 6. Radius of convergence: how far the series is good for

A series only helps if adding more terms settles on an answer. The range of
$x$ where it settles is $\lvert x\rvert < R$, and $R$ is the **radius of
convergence**.

Compare two equations. $(1 - x)\,y' = y$ with $y(0) = 1$ gives the
recurrence $a_{n} = a_{n-1}$: every coefficient is 1, the series of
$1/(1-x)$. Airy's series from section 5 is the other.

```text
 5 terms: x = 0.5 →  1.93750000   x = 1.5 → 1.319e+1   Airy x = −8 → -116.21383381
10 terms: x = 0.5 →  1.99804688   x = 1.5 → 1.133e+2   Airy x = −8 → -2198.99433373
20 terms: x = 0.5 →  1.99999809   x = 1.5 → 6.649e+3   Airy x = −8 →  70774.68109978
40 terms: x = 0.5 →  2.00000000   x = 1.5 → 2.211e+7   Airy x = −8 →  557.24923882
80 terms: x = 0.5 →  2.00000000   x = 1.5 → 2.445e+14   Airy x = −8 → -0.05270505
true values:  1/(1 − 0.5) =  2.00000000   1/(1 − 1.5) = -2.0   Ai(−8) = -0.05270505
```

- At $x = 0.5$ the first series settles on 2. At $x = 1.5$ it explodes,
  even though the true answer there is a perfectly ordinary $-2$.
- The first equation breaks at $x = 1$: the factor $(1 - x)$ in front of
  $y'$ becomes 0. **The series works up to the nearest such breaking
  point**, so $R = 1$.
- Airy's equation never breaks (nothing multiplies $y''$), so $R = \infty$.
  At $x = -8$ the partial sums swing to 70,000 before the factorial-sized
  denominators win and it settles. "Converges" doesn't mean "converges
  quickly", and big swings cost floating-point digits. That's one reason
  library code switches method for large $x$.

## 7. Frobenius: when the equation breaks at 0 itself

Now the main event. **Bessel's equation** of order $\nu$ is

$$x^2y'' + x\,y' + (x^2 - \nu^2)\,y = 0$$

$\nu$ ("nu") is a fixed number chosen by the problem: 0 for a drum struck
in the middle, 1 for a pattern with one dividing line across it, and so on.

The factor in front of $y''$ is $x^2$, which is zero at $x = 0$. So 0 is a
**singular point**, and section 6 warns that an ordinary series centred
there may fail. It does fail when $\nu$ isn't a whole number. The answer
can behave like $\sqrt{x}$ near 0, and no sum of whole powers of $x$ can
do that.

**Frobenius' idea: find the leading behaviour first.** Very close to 0,
$x^2y$ is tiny next to $\nu^2y$, so the equation is nearly
$x^2y'' + x\,y' - \nu^2y = 0$. Try a plain power $y = x^r$, with $r$
unknown. Then $x\,y' = r\,x^r$ and $x^2y'' = r(r-1)\,x^r$, so

$$r(r - 1) + r - \nu^2 = 0\quad\Longrightarrow\quad r^2 = \nu^2\quad\Longrightarrow\quad r = \pm\nu$$

That small equation is the **indicial equation** (it picks the "index", or
power, $r$). It says that **near the singular point the answer looks like
$x^{\nu}$ or $x^{-\nu}$**. So the guess becomes "that leading behaviour,
times an ordinary series":

$$y = x^r\sum_{n=0}^{\infty}a_n x^n$$

The $x^{-\nu}$ choice blows up at the centre. A drum skin can't be
infinitely displaced in the middle, so physical problems keep $r = +\nu$.
(The blowing-up partner is called $Y_\nu$; it matters for pipes and rings
that have no centre.)

The script checks the leading behaviour: $J_\nu(x)/x^\nu$ settles to a
constant as $x \to 0$:

```text
ν = 0.0  r = ±0.0  Jᵥ(x)/x^ν at x = 0.1, 0.01, 0.001:  0.99750156  0.99997500  0.99999975   → 1/(2^ν·Γ(ν+1)) =  1.00000000
ν = 0.5  r = ±0.5  Jᵥ(x)/x^ν at x = 0.1, 0.01, 0.001:  0.79655542  0.79787126  0.79788443   → 1/(2^ν·Γ(ν+1)) =  0.79788456
ν = 1.0  r = ±1.0  Jᵥ(x)/x^ν at x = 0.1, 0.01, 0.001:  0.49937526  0.49999375  0.49999994   → 1/(2^ν·Γ(ν+1)) =  0.50000000
ν = 2.5  r = ±2.5  Jᵥ(x)/x^ν at x = 0.1, 0.01, 0.001:  0.05315432  0.05319192  0.05319230   → 1/(2^ν·Γ(ν+1)) =  0.05319230
```

### $\Gamma$: factorial for non-whole numbers

That limit contains $\Gamma(\nu + 1)$. $\Gamma$ ("gamma") is the
factorial extended smoothly between the whole numbers: $\Gamma(n + 1) = n!$,
and it obeys the factorial's own rule $\Gamma(x + 1) = x\,\Gamma(x)$. It's
needed because $(\nu)!$ makes no sense for $\nu = 2.5$, but $\Gamma(3.5)$
does. `gammaFunction` uses the Lanczos approximation, a fixed formula with
nine tuned constants:

```text
Γ(1.0) =  1.0000000000
Γ(5.0) =  24.0000000000
Γ(0.5) =  1.7724538509
Γ(1.5) =  0.8862269255
√π      =  1.7724538509
```

$\Gamma(5) = 4! = 24$, and the curious $\Gamma(\tfrac12) = \sqrt\pi$.

## 8. Bessel's $J_0$ and $J_1$

Plug $y = \sum a_n x^{n+r}$ into Bessel's equation and match the
coefficient of $x^{n+r}$:

$$\big((n + r)^2 - \nu^2\big)\,a_n = -a_{n-2}$$

- $n = 0$: $(r^2 - \nu^2)\,a_0 = 0$. That's the indicial equation again.
- $n = 1$: $\big((1+r)^2 - \nu^2\big)\,a_1 = 0$, so $a_1 = 0$, and with it
  every odd coefficient.
- With $r = \nu$ the bracket simplifies to $n(n + 2\nu)$, so
  $a_n = -a_{n-2}/\big(n(n+2\nu)\big)$.

The traditional scaling is $a_0 = 1/(2^\nu\,\Gamma(\nu+1))$. That gives
**$J_0$** ($\nu = 0$, $a_0 = 1$) and **$J_1$** ($\nu = 1$,
$J_1 = x\cdot\sum a_nx^n$ with $a_0 = \tfrac12$):

```dart
final j0 = seriesSolutionCoefficients((n, a) => -a[n - 2] / (n * n), 1, 0, 80);
final j1 = seriesSolutionCoefficients((n, a) => -a[n - 2] / (n * (n + 2)), 0.5, 0, 80);
```

```text
J₀ coefficients a₀..a₆: [1.00000000, 0.00000000, -0.25000000, 0.00000000, 0.01562500, 0.00000000, -0.00043403]
J₁/x coefficients a₀..a₆: [0.50000000, 0.00000000, -0.06250000, 0.00000000, 0.00260417, 0.00000000, -0.00005425]
```

So $J_0(x) = 1 - \frac{x^2}{4} + \frac{x^4}{64} - \frac{x^6}{2304} + \dots$
Evaluating it, with a crude sideways plot of $J_0$ on the right:

```text
x =  0  J₀  1.00000000 (besselJ  1.00000000)  J₁  0.00000000  |                                    *
x =  1  J₀  0.76519769 (besselJ  0.76519769)  J₁  0.44005059  |                                *
x =  2  J₀  0.22389078 (besselJ  0.22389078)  J₁  0.57672481  |                        *
x =  3  J₀ -0.26005195 (besselJ -0.26005195)  J₁  0.33905896  |                *
x =  4  J₀ -0.39714981 (besselJ -0.39714981)  J₁ -0.06604333  |              *
x =  5  J₀ -0.17759677 (besselJ -0.17759677)  J₁ -0.32757914  |                 *
x =  6  J₀  0.15064526 (besselJ  0.15064526)  J₁ -0.27668386  |                      *
x =  7  J₀  0.30007927 (besselJ  0.30007927)  J₁ -0.00468282  |                         *
x =  8  J₀  0.17165081 (besselJ  0.17165081)  J₁  0.23463635  |                       *
x =  9  J₀ -0.09033361 (besselJ -0.09033361)  J₁  0.24531179  |                   *
x = 10  J₀ -0.24593576 (besselJ -0.24593576)  J₁  0.04347275  |                *
x = 11  J₀ -0.17119030 (besselJ -0.17119030)  J₁ -0.17678530  |                 *
x = 12  J₀  0.04768931 (besselJ  0.04768931)  J₁ -0.22344710  |                     *
```

$J_0$ looks like a cosine that slowly loses height, and $J_1$ like a
fading sine. The script also plugs $J_0$ back into the equation with
numerical derivatives; the leftover is zero up to finite-difference error:

```text
check x²y'' + xy' + x²y at x = 3.0: -5.0e-8 (≈ 0)
```

In the library, `besselJ(n, x)` sums this series for $\lvert x\rvert \le 12$.
Beyond that the terms grow large before they cancel (section 6 again), so it
switches to a backward recurrence between neighbouring orders that stays
accurate for any $x$. `besselJReal(nu, x)` is the plain series for
non-whole $\nu$, good to about $10^{-12}$ up to $x \approx 12$.

## 9. Zeros of $J_0$: the notes of a drum

Where does Bessel's equation come from? Write the wave equation for a round
drum skin in distance-from-centre coordinates, and the radial part is
Bessel's equation. For the simplest, ring-shaped vibrations, the skin's
height at distance $\rho$ from the centre is proportional to $J_0(k\rho)$.
The rim (radius $R$) is clamped, so $J_0(kR) = 0$: $kR$ **must be a zero
of $J_0$**. Pitch is proportional to $k$, so the drum's notes are in the
ratio of those zeros. `besselJZeros` scans for sign changes and refines
each one with bisection:

```text
zero 1:  2.404825557696  ratio to first  1.0000  200 Hz drum →  200.0 Hz
zero 2:  5.520078110286  ratio to first  2.2954  200 Hz drum →  459.1 Hz  gap  3.115253
zero 3:  8.653727912911  ratio to first  3.5985  200 Hz drum →  719.7 Hz  gap  3.133650
zero 4:  11.791534439015  ratio to first  4.9033  200 Hz drum →  980.7 Hz  gap  3.137807
zero 5:  14.930917708488  ratio to first  6.2087  200 Hz drum →  1241.7 Hz  gap  3.139383
π =  3.141593 (the gaps approach π)
string harmonics for comparison: 200, 400, 600, 800, 1000 Hz
```

A guitar string's overtones are whole-number multiples of its lowest note,
which the ear hears as one clear pitch. A drum's overtones sit at 2.30,
3.60, 4.90… times the lowest one, which is why a drum sounds like a thud
rather than a note. (Tabla and timpani makers reshape or load the head to
nudge these ratios towards whole numbers.)

## 10. FM radio sidebands and the blur of a round lens

**FM radio.** Wobble a carrier's frequency with a pure tone and the signal
spreads into the carrier plus pairs of **sidebands** at
carrier $\pm$ 1, 2, 3… times the tone frequency. The amplitude of the
$n$-th pair is exactly $J_n(\beta)$. $\beta$ ("beta", the modulation index)
is how far the frequency swings, divided by the tone frequency:

```text
β = 0.500  J₀..J₅ =  0.9385  0.2423  0.0306  0.0026  0.0002  0.0000   total power  1.0000000000
β = 1.000  J₀..J₅ =  0.7652  0.4401  0.1149  0.0196  0.0025  0.0002   total power  1.0000000000
β = 2.405  J₀..J₅ =  0.0000  0.5191  0.4318  0.1990  0.0647  0.0164   total power  1.0000000000
β = 5.000  J₀..J₅ = -0.1776 -0.3276  0.0466  0.3648  0.3912  0.2611   total power  1.0000000000
```

- Small $\beta$: nearly everything stays in the carrier.
- At $\beta = 2.405$, the first zero of $J_0$, **the carrier vanishes
  completely**. Radio engineers use this "carrier null" to calibrate
  transmitters: raise the wobble until the carrier line disappears on a
  spectrum analyser.
- Total power is always 1: the energy is moved around, never created.

**Lens blur.** A perfect lens with a round opening still can't focus a
point to a point. Light bends at the rim, and the image is a bright dot
with faint rings, called the **Airy disk** (the same George Airy, a
different problem). Its brightness profile is $\big(2J_1(x)/x\big)^2$:

```text
first zero of J₁ =  3.831706   divided by π =  1.2197   (the 1.22 in 1.22·λ/D)
x = 0.0000  brightness (2J₁(x)/x)² =  1.000000
x = 1.0000  brightness (2J₁(x)/x)² =  0.774578
x = 2.0000  brightness (2J₁(x)/x)² =  0.332612
x = 3.0000  brightness (2J₁(x)/x)² =  0.051094
x = 3.8317  brightness (2J₁(x)/x)² =  0.000000
x = 5.0000  brightness (2J₁(x)/x)² =  0.017169
```

The first dark ring sits at the first zero of $J_1$. Converting units gives
the famous resolution limit $\theta \approx 1.22\,\lambda/D$: wavelength
$\lambda$ over opening diameter $D$. It bounds how sharp any camera,
telescope or phone lens can be. Deblurring code in image processing uses
this shape as its blur kernel.

Other places Bessel functions turn up: heat flowing out of a hot pipe or
wire, signals in round waveguides and coaxial cables, and vibration of
anything circular (loudspeaker cones, hard-disk platters).

## 11. Legendre's equation: the series that stops

Problems on a sphere (planets, antenna radiation patterns, lighting on a
3D model) lead to **Legendre's equation**:

$$(1 - x^2)\,y'' - 2x\,y' + \ell(\ell + 1)\,y = 0$$

Here $\ell$ ("ell") is a whole number 0, 1, 2, … and $x$ plays the role of
$\cos(\text{angle})$, so it lives in $[-1, 1]$. The factor $(1 - x^2)$
vanishes at $\pm1$, so by section 6 a series about 0 is only promised to
work for $\lvert x\rvert < 1$. Match the coefficient of $x^k$:

$$a_{k+2} = \frac{k(k+1) - \ell(\ell+1)}{(k+2)(k+1)}\;a_k$$

Watch the top of that fraction. When $k$ reaches $\ell$ it is exactly 0, so
$a_{\ell+2} = 0$, and every later coefficient in that chain is 0 too.
Choose the starting values so the other chain is all zeros and **the
infinite series stops**: the answer is a polynomial. Scaled so that
$P(1) = 1$, it's the **Legendre polynomial $P_\ell$**:

```text
ℓ = 2  raw series [1.0000, 0.0000, -3.0000, 0.0000, 0.0000]   scaled [-0.5000, 0.0000, 1.5000]   legendreCoefficients [-0.5000, 0.0000, 1.5000]
ℓ = 3  raw series [0.0000, 1.0000, 0.0000, -1.6667, 0.0000, 0.0000]   scaled [0.0000, -1.5000, 0.0000, 2.5000]   legendreCoefficients [0.0000, -1.5000, 0.0000, 2.5000]
```

Coefficients are listed lowest power first, so $P_2(x) = \frac{3x^2 - 1}{2}$
and $P_3(x) = \frac{5x^3 - 3x}{2}$.

In practice nobody solves the equation each time. Neighbouring Legendre
polynomials are linked by a **three-term recurrence**, which is a loop
just like Fibonacci:

$$(k + 1)\,P_{k+1}(x) = (2k + 1)\,x\,P_k(x) - k\,P_{k-1}(x),\qquad P_0 = 1,\ P_1 = x$$

```dart
double legendreP(int n, double x) {
  var previous = 1.0, current = x; // P₀, P₁
  for (var k = 1; k < n; k++) {
    final next = ((2 * k + 1) * x * current - k * previous) / (k + 1);
    previous = current;
    current = next;
  }
  return n == 0 ? 1.0 : current;
}
```

```text
P0 = 1.000000  P1 = 0.500000  P2 = -0.125000  P3 = -0.437500  P4 = -0.289063  P5 = 0.089844
```

`legendreCoefficients(n)` runs the same loop on coefficient lists to give
the exact polynomial.

## 12. Rodrigues' formula and gravity models

A third route is **Rodrigues' formula**, a one-line definition:

$$P_n(x) = \frac{1}{2^n\,n!}\,\frac{d^n}{dx^n}\big(x^2 - 1\big)^n$$

Expand $(x^2 - 1)^n$ with the binomial theorem, differentiate the
coefficient list $n$ times, divide. It agrees with the recurrence:

```text
n = 2  Rodrigues [-0.5000, 0.0000, 1.5000]
n = 5  Rodrigues [0.0000, 1.8750, 0.0000, -8.7500, 0.0000, 7.8750]
```

So $P_5(x) = \frac{63x^5 - 70x^3 + 15x}{8}$.

**Why gravity models care.** The pull from a lump of mass depends on
$1/\text{distance}$. If the lump sits at distance $r'$ from the centre and
you're at distance $r$, with angle $\theta$ between the two directions,
then with $t = r'/r$ and $x = \cos\theta$:

$$\frac{1}{\sqrt{1 - 2xt + t^2}} = \sum_{n=0}^{\infty} t^n P_n(x)$$

```text
 1 terms of Σ tⁿPₙ(0.3), t = 0.5:  1.00000000   exact 1/√(1 − 2xt + t²) =  1.02597835
 2 terms of Σ tⁿPₙ(0.3), t = 0.5:  1.15000000   exact 1/√(1 − 2xt + t²) =  1.02597835
 4 terms of Σ tⁿPₙ(0.3), t = 0.5:  1.01093750   exact 1/√(1 − 2xt + t²) =  1.02597835
 8 terms of Σ tⁿPₙ(0.3), t = 0.5:  1.02655730   exact 1/√(1 − 2xt + t²) =  1.02597835
16 terms of Σ tⁿPₙ(0.3), t = 0.5:  1.02597891   exact 1/√(1 − 2xt + t²) =  1.02597835
```

Far away ($t$ small), a few terms suffice. That is how satellite
navigation describes the Earth's lumpy gravity: a list of coefficients, one
per Legendre term. The biggest correction, the Earth's bulge at the
equator, is the $P_2$ term.

## 13. The roots of $P_5$ are the Gauss–Legendre nodes

`gaussLegendre` in [calculus.md](calculus.md) integrates a function by
sampling it at five oddly specific points in $[-1, 1]$ and taking a
weighted sum. Those points aren't magic numbers. **They are the five roots
of $P_5$**, which `legendreRoots` finds with Newton's method:

```text
root -0.9061798459386640  calculus.dart node -0.9061798459386640  weight  0.2369268850561890
root -0.5384693101056831  calculus.dart node -0.5384693101056831  weight  0.4786286704993665
root  0.0000000000000000  calculus.dart node  0.0000000000000000  weight  0.5688888888888889
root  0.5384693101056831  calculus.dart node  0.5384693101056831  weight  0.4786286704993665
root  0.9061798459386640  calculus.dart node  0.9061798459386640  weight  0.2369268850561890
∫₋₁¹ x^8 dx: gaussLegendre  0.222222222222   exact  0.222222222222
∫₋₁¹ x^9 dx: gaussLegendre  0.000000000000   exact  0.000000000000
∫₋₁¹ x^10 dx: gaussLegendre  0.178886369363   exact  0.181818181818
```

The weights come from the slope of $P_5$ at each root,
$w = 2/\big((1 - x^2)\,P_5'(x)^2\big)$, and match the library's table to
the last digit or so. Placing the samples at these roots makes five samples
exact for every polynomial up to degree 9 ($2\cdot5 - 1$). The table shows
it: perfect for $x^8$ and $x^9$, slightly off for $x^{10}$. Equally spaced
samples (Simpson's rule) need far more points for the same accuracy.

## Why developers care

| Where | Equation | What the series gives you |
|---|---|---|
| Audio synthesis, drum and cymbal models | Bessel | mode frequencies from the zeros of $J_n$ |
| FM synthesis (classic synth chips), FM radio | Bessel | sideband levels $J_n(\beta)$ |
| Image processing, optics simulation | Bessel ($J_1$) | the Airy-disk blur kernel and the $1.22\lambda/D$ limit |
| Thermal models of cables and pipes | Bessel | temperature across a cylinder |
| Graphics lighting, antenna patterns, GPS gravity | Legendre | spherical expansions built from $P_n$ |
| Numerical integration | Legendre | Gauss–Legendre nodes and weights |
| Physics engines, quantum and optics code | Airy | a solution where no formula exists |

More generally: **when a library offers a "special function", a recurrence
like the ones on this page is usually inside it.** And the pattern of
"guess a form, plug in, match, get a loop" is how most such
implementations are first derived.

## Exercises

All answers are printed in the script's final "Exercise answers" section.

1. Find the recurrence for $y' = 2y$ with $y(0) = 1$. Write down
   $a_0 \dots a_4$, and add up the series at $x = 0.5$. Which number do you
   expect?

   <details><summary>Answer</summary>

   Matching $x^{n-1}$: $n\,a_n = 2a_{n-1}$, so $a_n = 2a_{n-1}/n$, with
   $a_1 = 2a_0$. The series is $e^{2x}$, so at $x = 0.5$ you get $e^1$.

   ```text
   E1: a₀..a₄ = [1.000000, 2.000000, 2.000000, 1.333333, 0.666667]
       sum at x = 0.5:  2.718282   e¹ =  2.718282
   ```

   </details>

2. Do the same for $y'' = y$ with $a_0 = 1$, $a_1 = 0$. How does the
   recurrence differ from section 2's spring? Evaluate at $x = 1$.

   <details><summary>Answer</summary>

   $a_n = +a_{n-2}/(n(n-1))$: the same as the spring without the minus
   sign, so no alternating signs. It's $\cosh x = (e^x + e^{-x})/2$, the
   shape of a hanging cable.

   ```text
   E2: a₀..a₆ = [1.000000, 0.000000, 0.500000, 0.000000, 0.041667, 0.000000, 0.001389]
       sum at x = 1:  1.543081   cosh 1 =  1.543081
   ```

   </details>

3. In Airy's recurrence $a_n = a_{n-3}/(n(n-1))$ with $a_2 = 0$, which
   coefficients are guaranteed to be zero, whatever $a_0$ and $a_1$ are?

   <details><summary>Answer</summary>

   Every third one starting from $a_2$: the rule copies the zero forward
   in steps of three.

   ```text
   E3: zero coefficients among a₀..a₁₄: a2, a5, a8, a11, a14
   ```

   </details>

4. Use Leibniz's rule to find the 4th derivative of $x^2\cos x$ at
   $x = 0$. Check it against the series of $\cos x$.

   <details><summary>Answer</summary>

   Only the $k = 2$ term survives at 0:
   $\binom42\cdot2\cdot\cos''(0) = 6\cdot2\cdot(-1) = -12$. Check:
   $x^2\cos x = x^2 - \tfrac12x^4 + \dots$, and $4!\cdot(-\tfrac12) = -12$.

   ```text
   E4: Leibniz C(4,2)·2·cos''(0) = -12   series check: 4!·(coefficient of x⁴ in x²·cos x) = -12
   ```

   </details>

5. A drum's lowest note is 200 Hz. What is its next ring-shaped mode? The
   modes with one nodal line across the drum use $J_1$ instead of $J_0$;
   what frequency is the lowest of those?

   <details><summary>Answer</summary>

   Scale by ratios of zeros: $200\times5.5201/2.4048$ and
   $200\times3.8317/2.4048$.

   ```text
   E5: second circular mode  459.1 Hz   one-diameter mode  318.7 Hz
   ```

   </details>

6. A phone camera has a 2 mm opening. What's the smallest angle it can
   resolve in green light ($\lambda = 550$ nm)?

   <details><summary>Answer</summary>

   $\theta = (j_{1,1}/\pi)\,\lambda/D$.

   ```text
   E6: θ =  1.2197 × 550e-9 / 0.002 =  335.4 microradians =  69.2 arcseconds
   ```

   About a fiftieth of a degree. No amount of megapixels beats this.

   </details>

7. Compute $P_3(0.5)$ with the three-term recurrence by hand
   ($P_0 = 1$, $P_1 = 0.5$, then $P_2$, then $P_3$). Then: for Bessel's
   equation with $\nu = 3$, what does the indicial equation give, and
   which choice suits a drum?

   <details><summary>Answer</summary>

   $P_2 = (3\cdot0.5\cdot0.5 - 1)/2 = -0.125$, then
   $P_3 = (5\cdot0.5\cdot(-0.125) - 2\cdot0.5)/3 = -0.4375$.
   For $\nu = 3$: $r^2 = 9$, so $r = \pm3$. The drum needs $r = +3$,
   since $x^{-3}$ blows up at the centre.

   ```text
   E7: P₃(0.5) = -0.4375   (5·0.5³ − 3·0.5)/2 = -0.4375   ν = 3 → r = ±3
   ```

   </details>

8. For $\nu = \tfrac12$, the Bessel function has a closed form,
   $J_{1/2}(x) = \sqrt{2/(\pi x)}\,\sin x$. Use `besselJReal` to confirm it at
   $x = 1$. Which ingredient of the series needs $\Gamma$ here?

   <details><summary>Answer</summary>

   The starting coefficient $a_0 = 1/(2^{1/2}\,\Gamma(\tfrac32))$. Its
   factorial is of a non-whole number, $\Gamma(1.5) = \sqrt\pi/2$.

   ```text
   E8: besselJReal(0.5, 1) =  0.67139671   √(2/π)·sin 1 =  0.67139671
   ```

   </details>

## Recap

1. **No formula? Guess a series.** Substitute $y = \sum a_nx^n$, match the
   coefficient of every power, and get a **recurrence**: a loop.
   `seriesSolutionCoefficients` runs it.
2. $y' = y$ and $y'' = -y$ give back $e^x$, $\cos$ and $\sin$, so the
   method can be trusted. A second-order equation needs two starting
   values.
3. **Leibniz's rule** $(uv)^{(n)} = \sum\binom{n}{k}u^{(k)}v^{(n-k)}$ is the
   binomial theorem for derivatives. Applying it to the equation gives the
   derivatives at 0 directly (Leibniz–Maclaurin).
4. **Airy's** $y'' = xy$ has no elementary answer. Its series matches RK4 to
   12+ digits.
5. The series is good up to the **nearest point where the equation
   breaks** (the radius of convergence), and large $x$ can lose digits to
   cancellation.
6. At a singular point, **Frobenius** multiplies the series by $x^r$. The
   indicial equation finds $r$, the leading behaviour near the singularity.
7. **Bessel's** equation gives $J_\nu$. Its zeros are drum notes, its
   values are FM sideband levels, and $J_1$ shapes lens blur. $\Gamma$ is
   the factorial for non-whole $\nu$.
8. **Legendre's** series stops, giving polynomials $P_n$ (via a three-term
   recurrence or Rodrigues' formula). They expand $1/\text{distance}$ for
   gravity, and the roots of $P_5$ are the `gaussLegendre` nodes.
