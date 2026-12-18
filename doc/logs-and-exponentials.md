# Logarithms, exponentials and progressions from scratch

Runnable companion: [bin/logs_intuition.dart](../bin/logs_intuition.dart)
(every number on this page is printed by it) ·
Related: [series.md](series.md#where-power-series-come-from-the-intuition)
(where $e^x$ comes from),
[euler-formula.md](euler-formula.md#5-second-derivation-compound-interest-goes-round-a-circle)
(compound interest and $e$),
[statistics.md](statistics.md#relationships-correlation-and-regression)
(`linearRegression`, `complexityExponent`),
[number-theory.md](number-theory.md) (`bitsNeeded`),
[statistics-from-scratch.md](statistics-from-scratch.md)

No maths is assumed beyond multiplying. By the end, these lines should read
like code:

$$\log_2 1{,}000{,}000 \approx 20 \qquad y = y_0 e^{kt} \qquad \sum_{k=0}^{n-1} a r^k = a\,\frac{r^n - 1}{r - 1}$$

```sh
dart run bin/logs_intuition.dart
```

## The one-line version

A **power** answers "start at 1 and multiply by $b$, $n$ times: what do I
get?" A **logarithm** asks the same thing backwards: "how many times must I
multiply by $b$ to reach $x$?" For base 2 that is **"how many times can I
halve this until one is left?"**, which is the depth of a binary search,
the height of a balanced tree and the number of bits in an ID.

| Question | Code | Maths name | Symbol |
|---|---|---|---|
| multiply by 2, ten times | `1 << 10` | power | $2^{10} = 1024$ |
| how many halvings take 1024 to 1? | a `while (n > 1)` loop | logarithm | $\log_2 1024 = 10$ |
| add 200 ms each retry | `wait += 200` | arithmetic progression | $a + kd$ |
| double the wait each retry | `wait *= 2` | geometric progression | $a r^k$ |

## Symbol cheat sheet

| Symbol | Plain meaning | In code |
|---|---|---|
| $b^n$ | "$b$ to the power $n$": 1 multiplied by $b$, $n$ times. $b$ is the **base**, $n$ the **exponent** (Latin *exponere*, "to put out", because it sits up and out) | `math.pow(b, n)`, `1 << n` for $b = 2$ |
| $b^{-n}$ | $1 / b^n$: divide instead of multiply | `math.pow(b, -n)` |
| $b^{1/n}$, $\sqrt[n]{b}$ | the number that, multiplied by itself $n$ times, gives $b$ | `math.pow(b, 1 / n)`, `math.sqrt(b)` |
| $\log_b x$ | "log base $b$ of $x$": how many times you multiply by $b$ to reach $x$ | `math.log(x) / math.log(b)` |
| $\log_2 x$ | halvings until 1; bits needed | `log2(x)`, `bitsNeeded(n)` |
| $\log_{10} x$ | about one less than the digit count | `log10(x)` |
| $e$ | 2.71828…, the limit of compound interest; the base whose growth rate equals its value | `math.e` |
| $\ln x$ | "natural log", $\log_e x$ (from Latin *logarithmus naturalis*) | `math.log(x)` (Dart's `log` is $\ln$!) |
| $e^x$, $\exp(x)$ | $e$ to the power $x$ | `math.exp(x)` |
| $k$ | growth rate per unit time; negative means decay | `k` |
| $y_0$ | starting value, at $t = 0$ | `y0` |
| $T_{1/2}$ | half-life: time to halve; also doubling time when growing | `math.ln2 / k.abs()` |
| $\lceil x\rceil$, $\lfloor x\rfloor$ | ceiling (round up), floor (round down) | `x.ceil()`, `x.floor()` |
| $\sum_{k=0}^{n-1}$ | add up the terms for $k = 0, 1, \dots, n-1$ | `for (var k = 0; k < n; k++) sum += …` |
| $d$, $r$ | common difference (add) and common ratio (multiply) of a progression | `d`, `r` |
| $\lvert r\rvert$ | absolute value: $r$ without its sign | `r.abs()` |

**Where "logarithm" comes from.** John Napier published the idea in 1614.
He built the word from Greek *logos* (ratio, reckoning) and *arithmos*
(number): a "ratio-number". Each time a quantity is multiplied by a fixed
ratio, its logarithm goes up by one fixed step. His aim was practical:
turn long multiplications for astronomy and navigation into additions.

## 1. Powers: count the multiplications

$b^n$ means: start at 1, multiply by $b$, and do that $n$ times.

```text
2^5: start 1, ×2 -> 2, ×2 -> 4, ×2 -> 8, ×2 -> 16, ×2 -> 32
2^3 · 2^4 = 8 · 16 = 128 = 2^7 = 128
```

Every exponent law is just counting:

- **Multiply = add the counts.** $2^3 \cdot 2^4$ is 3 doublings followed by
  4 more, which is 7 doublings: $b^m \cdot b^n = b^{m+n}$.
- **Divide = subtract the counts.** Dividing by $b$ undoes one
  multiplication: $b^m / b^n = b^{m-n}$.
- **Power of a power = multiply the counts.** $(b^m)^n$ repeats $m$
  multiplications $n$ times: $(b^m)^n = b^{mn}$.

Now walk down the ladder by dividing by 2 each step:

```text
walking down by dividing by 2:
  2^ 3 = 8
  2^ 2 = 4
  2^ 1 = 2
  2^ 0 = 1
  2^-1 = 0.5
  2^-2 = 0.25
  2^-3 = 0.125
```

Two "odd" rules fall out with no extra effort:

- $b^0 = 1$. Zero multiplications leave you at the starting value, 1.
- $b^{-n} = 1/b^n$. Negative counts mean "keep dividing past the start".

**Fractional exponents** keep the add-the-counts rule working. If
$2^{1/2} \cdot 2^{1/2}$ must equal $2^{1/2 + 1/2} = 2^1 = 2$, then
$2^{1/2}$ has to be the number that squares to 2, which is $\sqrt 2$:

```text
2^0.5 = 1.414214   2^0.5 · 2^0.5 = 2.000000
8^(1/3) = 2.000000   (8^(2/3) = 4.000000)
```

$8^{2/3}$ reads "cube root of 8, then square it": $2^2 = 4$.

## 2. The logarithm: "how many times do I multiply?"

$$\log_b x = n \quad\text{means exactly}\quad b^n = x$$

It's the inverse of the power, the way `decode` undoes `encode`. You
already compute it whenever you halve a range:

```text
halving 1,000,000 down to 1 takes 20 steps
log2(1,000,000) = 19.9316   bitsNeeded(1000000) = 20
```

The logarithm isn't a whole number (19.93), because $2^{19}$ is too small
and $2^{20}$ overshoots. Real code rounds **up**: binary search needs at
most 20 probes, a balanced tree with a million keys is about 20 levels deep,
and 20 bits can label a million things. `bitsNeeded` from the library
computes $\lceil \log_2 n\rceil$ with integer bit tricks, so no floating
point is involved:

```text
           2 items: log2 =  1.00, bitsNeeded =  1
         256 items: log2 =  8.00, bitsNeeded =  8
        1000 items: log2 =  9.97, bitsNeeded = 10
       65536 items: log2 = 16.00, bitsNeeded = 16
  1000000000 items: log2 = 29.90, bitsNeeded = 30
balanced binary tree with 1,000,000 keys: depth ≈ 20 levels
```

**Why it matters:** squaring the input (a thousand → a million) only
doubles the logarithm (10 → 20). That's why $O(\log n)$ algorithms barely
notice growth.

**$\log_{10}$ counts digits.** A number with $d$ digits sits between
$10^{d-1}$ and $10^d$, so its digit count is $\lfloor\log_{10} x\rfloor + 1$:

```text
         7: log10 = 0.8451  floor + 1 = 1  digits = 1
        42: log10 = 1.6232  floor + 1 = 2  digits = 2
       999: log10 = 2.9996  floor + 1 = 3  digits = 3
      1000: log10 = 3.0000  floor + 1 = 3  digits = 4
     12345: log10 = 4.0915  floor + 1 = 5  digits = 5
  31415926: log10 = 7.4971  floor + 1 = 8  digits = 8
```

Look at the row for 1000. In floating point, `math.log(1000) / math.ln10`
comes out a hair below 3, so the floor gives 2 and the formula says 3
digits. Logs are perfect on paper and fragile at exact powers in code. For
whole numbers, prefer integer tools such as `'$n'.length` or
`n.bitLength` (which is what `bitsNeeded` uses).

## 3. Log laws: a product becomes a sum

Write $x = b^m$ and $y = b^n$, so $m = \log_b x$ and $n = \log_b y$.
Section 1 says $x \cdot y = b^{m+n}$. Taking the log of both sides:

$$\log(x \cdot y) = \log x + \log y \qquad \log(x / y) = \log x - \log y \qquad \log(x^p) = p\log x$$

Each law is an exponent law in disguise. This is Napier's trick:
**multiplying is hard, adding is easy, and logs turn one into the other.**

```text
log10(37) + log10(52) = 1.5682 + 1.7160 = 3.2842
10^3.2842 = 1924.0000   37 · 52 = 1924.0
log2(1024^3) = 3 · log2(1024) = 30.0
log10(1/1000) = −log10(1000) = -3.0
```

A **slide rule** is this law in wood. Its scales are marked so that the
distance from the left end to the label $x$ is proportional to $\log x$.
Sliding one scale along the other adds two distances, which multiplies the
labels. Engineers multiplied this way for over three hundred years.

### Why ML code adds log-probabilities

The chance of a long sequence of independent events is a product of many
small numbers. A `double` cannot go below about $10^{-308}$, so the product
quietly becomes 0. The sum of logs is an ordinary number:

```text
400 events of probability 0.01: product = 0.0   sum of ln = -1842.068
as a power of ten: 10^-800.0
```

That's why language models, spam filters and HMMs report
**log-likelihoods**, and why the library's `collisionProbability` adds logs
in its loop instead of multiplying. Comparing two models still works,
because $\log$ only ever goes up when its input goes up: the bigger
probability always has the bigger log.

## 4. Change of base: every log is the same curve

Dart's `math.log` is the natural log, $\ln$ (base $e$, see section 5). To
get any other base, divide:

$$\log_b x = \frac{\ln x}{\ln b}$$

Why: if $b^n = x$, take $\ln$ of both sides, $n \ln b = \ln x$, and divide
by $\ln b$. Two one-line helpers cover almost everything:

```dart
double log2(num x) => math.log(x) / math.ln2;
double log10(num x) => math.log(x) / math.ln10;
```

```text
x = 8.0       ln =  2.0794  log2 =  3.0000  log10 = 0.9031  log2/log10 = 3.3219
x = 1000.0    ln =  6.9078  log2 =  9.9658  log10 = 3.0000  log2/log10 = 3.3219
x = 1000000.0 ln = 13.8155  log2 = 19.9316  log10 = 6.0000  log2/log10 = 3.3219
1 / log10(2) = 3.3219  (the same ratio every time)
```

The ratio between two bases never changes. Changing the base just rescales
the logarithm by a constant, and Big-O ignores constants, so people write
$O(\log n)$ without saying which base.

## 5. $e$ and $\ln$: why "natural"?

Put 1 unit in an account paying 100% a year. Paid once, you end with 2.
Split it into $n$ payments of $\frac{1}{n}$ each, and each payment also
earns interest on earlier ones, giving $(1 + \frac1n)^n$:

```text
compound       1 times: (1 + 1/n)^n = 2.000000
compound       2 times: (1 + 1/n)^n = 2.250000
compound      12 times: (1 + 1/n)^n = 2.613035
compound     365 times: (1 + 1/n)^n = 2.714567
compound    8760 times: (1 + 1/n)^n = 2.718127
compound 1000000 times: (1 + 1/n)^n = 2.718280
math.e = 2.718282   PowerSeries.exp(15)(1) = 2.718282
```

More frequent compounding helps less and less, and the result settles on
$e = 2.71828\ldots$. The same number appears as the series
$1 + 1 + \frac{1}{2!} + \frac{1}{3!} + \dots$ (that's `PowerSeries.exp`);
[series.md](series.md#4-three-worked-examples) derives it, and
[euler-formula.md](euler-formula.md#5-second-derivation-compound-interest-goes-round-a-circle)
pushes the compounding idea into 2D.

**Why "natural".** Measure the slope of $b^x$ at $x = 0$ for a few bases:

```text
slope of 2.000^x at x = 0: 0.6931   ln(base) = 0.6931
slope of 2.718^x at x = 0: 1.0000   ln(base) = 1.0000
slope of 10.000^x at x = 0: 2.3026   ln(base) = 2.3026
```

Every exponential's growth rate carries a fudge factor, $\ln b$. Only for
$b = e$ is that factor exactly 1, so **the slope of $e^x$ is $e^x$
itself**. As a result, in $e^{kt}$ the number $k$ is the growth rate,
with no conversion. Physics, calculus and finance all use $e$ for this
reason, and Dart's `math.log` is base $e$ for the same reason.

## 6. Solving for an unknown exponent

A database holds 40 GB and grows 8% a month. The disk holds 1000 GB. When
is it full? The unknown $n$ is stuck in the exponent:

$$40 \cdot 1.08^n = 1000 \;\Rightarrow\; 1.08^n = 25 \;\Rightarrow\; n \ln 1.08 = \ln 25 \;\Rightarrow\; n = \frac{\ln 25}{\ln 1.08}$$

The recipe is always the same: isolate the power, take logs of both sides,
then use $\log(x^p) = p \log x$ to bring the exponent down where you can
divide.

```text
40 · 1.08^n = 1000  ->  n = ln(25) / ln(1.08) = 41.82 months
check: 40 · 1.08^42 = 1013.6 GB
doublings from 40 to 1000 GB: log2(25) = 4.64
```

So after about 42 months it's full. Another view: it must grow 25-fold,
which is $\log_2 25 \approx 4.6$ doublings.

## 7. Exponential growth and decay: $y = y_0 e^{kt}$

Anything that changes **in proportion to its current size** follows

$$y(t) = y_0\, e^{kt}$$

where $y_0$ is the value at $t = 0$ and $k$ is the rate: positive grows,
negative decays. The time to halve (or double) is the same for every
starting value:

$$T_{1/2} = \frac{\ln 2}{\lvert k\rvert} \qquad\text{equivalently}\qquad k = -\frac{\ln 2}{T_{1/2}}$$

**Cache popularity score.** Many caches and feeds keep a score that fades
over time so that old hits count less. With a 10-minute half-life:

```text
cache score, half-life 10 min: k = -0.06931 per min
  t =  0 min: score = 100.00
  t = 10 min: score = 50.00
  t = 20 min: score = 25.00
  t = 30 min: score = 12.50
  t = 60 min: score = 1.56
```

Six half-lives leave $1/2^6 = 1/64$ of the score.

**Cooling.** A hot CPU cools towards room temperature. It's the *gap* to
room temperature that decays: $T(t) = T_\text{room} + (T_0 - T_\text{room})e^{-kt}$.

```text
CPU cooling from 85 °C in a 22 °C room, k = 0.05 per s:
  t =  0 s: 85.0 °C
  t = 10 s: 60.2 °C
  t = 30 s: 36.1 °C
  t = 60 s: 25.1 °C
  time to reach 30 °C: 41.3 s
```

**Capacitor discharge.** $V(t) = V_0 e^{-t/RC}$; the product $RC$ (resistance
times capacitance) is the **time constant**. After one $RC$ about 37% is
left; after five, under 1%, which hardware designers treat as "done":

```text
capacitor 5 V, RC = 2 ms: after 1 RC 1.839 V, after 5 RC 0.034 V
  time to drop below 0.8 V: 3.665 ms
```

**User growth.** "15% a week" means multiply by 1.15 each week. As a
continuous rate that is $k = \ln 1.15$:

```text
users growing 15%/week: k = ln(1.15) = 0.1398 per week, doubling time = 4.96 weeks
```

## 8. The rule of 72

"Divide 72 by the percentage rate to get the doubling time." Why? The exact
doubling time at $r\%$ per period is $\ln 2 / \ln(1 + r/100)$. For small
$r$, $\ln(1 + r/100) \approx r/100$, giving $100 \ln 2 / r \approx 69.3/r$.
But $\ln(1+x)$ is always a little *less* than $x$, so the true time is a
little longer; bumping 69.3 up to 72 corrects for that near 8%. And 72
divides evenly by 1, 2, 3, 4, 6, 8, 9 and 12, which makes it easy to use in
your head:

```text
  r%   exact   72/r   69.3/r
   1   69.66  72.00   69.30
   2   35.00  36.00   34.65
   4   17.67  18.00   17.32
   6   11.90  12.00   11.55
   8    9.01   9.00    8.66
  10    7.27   7.20    6.93
  12    6.12   6.00    5.77
  20    3.80   3.60    3.46
```

## 9. Log scales and straight lines

On a **log axis**, equal distances mean equal *ratios*, not equal
differences. That's why latency histograms use buckets that double:

```text
latency buckets (ms): [1, 2, 4, 8, 16, 32, 64, 128, 256, 512, 1024]
```

Eleven buckets span 1 ms to 1 s with the same *relative* precision
everywhere. A fixed 100 ms bucket width would lump every fast request
together. Big-O comparison plots use log axes for the same reason: $n$,
$n^2$ and $2^n$ fit on one chart.

### Linearising: fit a curve with a straight line

Taking logs turns two common curves into straight lines:

| Model | Take $\ln$ | Straight line in | Slope gives |
|---|---|---|---|
| $y = a \cdot b^x$ (exponential) | $\ln y = \ln a + x \ln b$ | $x$ vs $\ln y$ | $b = e^{\text{slope}}$ |
| $y = a \cdot x^n$ (power law) | $\ln y = \ln a + n \ln x$ | $\ln x$ vs $\ln y$ | $n = \text{slope}$ |

Then ordinary `linearRegression` from the library does the rest. Weekly
user counts (with seeded noise added):

```dart
final fit = linearRegression(weeks, [for (final u in users) math.log(u)]);
final growthPerWeek = math.exp(fit.slope);
```

```text
weekly users: [491.0, 653.0, 852.0, 1083.0, 1449.0, 1825.0, 2403.0, 3086.0, 4019.0]
fit ln(users) = 6.2134 + 0.2611·week  ->  a = 499.4, b = 1.2983, r² = 0.99972
```

The data was generated with $a = 500$, $b = 1.3$, and the fit recovers
both. $r^2$ close to 1 says the straight line fits the logged data well.

**Estimating an algorithm's complexity.** If time $\approx c\,n^k$, the
log–log slope is $k$. `complexityExponent` does exactly that fit:

```text
timings (ms): [0.30, 1.24, 4.73, 19.95, 73.88, 308.64]
log-log slope via complexityExponent = 1.993   (≈ 2, so O(n²))
pure n·log2(n) timings give exponent 1.117  (a bit above 1)
```

Use input sizes that double (or grow by 10×) so the points are evenly
spread on the log axis. An $n \log n$ algorithm shows up as "slightly more
than 1", because $\log n$ grows so slowly.

## 10. Inequalities with logs

Since logs only go up as their input goes up, taking logs of both sides of
an inequality keeps its direction. The trap is the next step: the log of a
number **below 1 is negative**, and dividing by a negative flips the sign.

```text
2^n ≥ 1e9  ->  n ≥ log2(1e9) = 29.897  ->  n = 30
0.9^n < 0.001  ->  n·ln 0.9 < ln 0.001  ->  n > 65.563  (ln 0.9 < 0, sign flips)  ->  n = 66
check: 0.9^65 = 0.001061  0.9^66 = 0.000955
```

The second line answers a real question: "each independent attempt fails
with probability 0.9; how many attempts until the chance that *all* of them
fail drops below 0.1%?" Always check the answer by plugging it back in.

## 11. Arithmetic progressions: add the same amount

An **arithmetic progression** adds a fixed step $d$ each time:
$a, a + d, a + 2d, \dots$; term $k$ (counting from 0) is $a + kd$.
**Linear backoff** is one: wait 200 ms, then 400, then 600…

```text
waits (ms): [200, 400, 600, 800, 1000, 1200, 1400, 1600]
loop sum = 7200   n·(first + last)/2 = 7200
pairs: [1800, 1800, 1800, 1800, 1800, 1800, 1800, 1800]
```

**Gauss's pairing trick.** Write the list forwards and then backwards
underneath, and add each column. The first column is first + last; every
next column loses one $d$ on top and gains one $d$ below, so every column
has the same total. There are $n$ columns, and you counted each term twice:

$$S_n = \frac{n\,(\text{first} + \text{last})}{2} = \frac{n\,\big(2a + (n-1)d\big)}{2}$$

```text
1 + 2 + … + 100 = 5050
```

That's also why a nested loop `for i < n: for j < i` does about $n^2/2$
steps: it sums $0 + 1 + \dots + (n-1)$.

## 12. Geometric progressions: multiply by the same ratio

A **geometric progression** multiplies by a fixed ratio $r$:
$a, ar, ar^2, \dots$. **Exponential backoff** is one, with $r = 2$.

To add one up, call the sum $S$ and **multiply by $r$ and subtract**:

$$\begin{aligned}
S &= a + ar + ar^2 + \dots + ar^{n-1} \\
rS &= \phantom{a + {}} ar + ar^2 + \dots + ar^{n-1} + ar^n \\
rS - S &= ar^n - a \quad\Rightarrow\quad S = a\,\frac{r^n - 1}{r - 1}
\end{aligned}$$

All the middle terms cancel, the same telescoping move as in
[fundamental-theorem.md](fundamental-theorem.md#2-why-the-subtraction-works-the-middle-cancels).

```text
backoff (ms): [100, 200, 400, 800, 1600, 3200, 6400, 12800]
loop sum = 25500   a(r^n − 1)/(r − 1) = 25500
with full jitter (seeded): [11, 146, 197, 387, 1286, 2640, 500, 8451]
```

Note that the last wait (12,800) is about half of the total (25,500): with
doubling, **the final term roughly equals everything before it put
together**. **Jitter** fixes a different problem. If a thousand clients
fail at the same moment and all back off by exactly 100, 200, 400 ms, they
retry in lock-step and knock the server over again. "Full jitter" sleeps a
random time between 0 and the (capped) backoff, which spreads them out:

```dart
final sleep = random.nextDouble() * math.min(base * math.pow(2, attempt), capMs);
```

### Infinite sums when $\lvert r\rvert < 1$

If $\lvert r\rvert < 1$ then $r^n \to 0$, and the formula becomes

$$a + ar + ar^2 + \dots = \frac{a}{1 - r}$$

Zeno's paradox: to cross a room you first walk half, then half of what's
left, and so on forever. Yet the steps add up to the whole room:

```text
Zeno 1/2 + 1/4 + …: partial sums [0.5000, 0.7500, 0.8750, 0.9375, 0.9688, 0.9844]
  sumSeries -> 1.000000   a/(1 − r) = 1.000000
```

**Amortised array doubling.** A growable list (Dart `List`, Java
`ArrayList`, C++ `vector`) doubles its capacity when full and copies every
element across. The copies are $1 + 2 + 4 + \dots$ up to about $n$, a
geometric sum below $2n$, so each `add` costs $O(1)$ on average:

```text
array doubling to 1000000 items: total copies = 1048575  (1.049 per item, always < 2)
```

## Why developers care

| Where | What's really going on |
|---|---|
| Binary search, B-trees, heaps | depth $\approx \log_2 n$: halvings until one is left |
| IDs, enums, hash bits | `bitsNeeded(n)` $= \lceil\log_2 n\rceil$ bits |
| ML, spam filters, HMMs | add log-probabilities so products don't underflow to 0 |
| Capacity planning | solve $y_0 (1 + r)^n = \text{limit}$ for $n$ with logs |
| Cache scores, rate limiters, EWMA | exponential decay with a half-life |
| Retries | linear (arithmetic) or exponential (geometric) backoff, plus jitter |
| `List.add`, hash-table resize | geometric growth makes the cost amortised $O(1)$ |
| Benchmarks | log–log slope = complexity exponent (`complexityExponent`) |
| Dashboards | log axes and doubling histogram buckets for latency |

## Exercises

1. Simplify $2^5 \cdot 2^3 / 2^4$ by counting multiplications. Then work
   out $8^{2/3}$ and $16^{-1/2}$.

   <details><summary>Answer</summary>

   $2^{5+3-4} = 2^4 = 16$. $8^{2/3} = (\sqrt[3]{8})^2 = 2^2 = 4$.
   $16^{-1/2} = 1/\sqrt{16} = 1/4 = 0.25$.

   ```text
   E1: 2^5 · 2^3 / 2^4 = 16   8^(2/3) = 4.0   16^(−1/2) = 0.25
   ```

   </details>

2. A sorted table holds 5,000,000 user IDs. At most how many probes does
   binary search need, and how many bits does it take to give each user a
   distinct number?

   <details><summary>Answer</summary>

   $\log_2 5{,}000{,}000 \approx 22.25$, so round up: 23 probes and 23 bits.

   ```text
   E2: log2(5,000,000) = 22.253   bitsNeeded(5000000) = 23
   ```

   </details>

3. A text model gives each of 40 tokens probability 0.05. What is the
   total log-probability (natural log), and what is the probability itself?
   Would a loop multiplying `double`s survive 400 such tokens?

   <details><summary>Answer</summary>

   $40 \ln 0.05 \approx -119.83$, so the probability is
   $e^{-119.83} \approx 9.1 \times 10^{-53}$. With 400 tokens the log sum
   is ten times bigger, and the probability falls far below the smallest
   `double`: the product becomes 0 (as in section 3), but the log sum is
   fine.

   ```text
   E3: 40 · ln(0.05) = -119.829   probability = 9.095e-53
   ```

   </details>

4. A trending score has a half-life of 15 minutes. Find $k$ in
   $y = y_0 e^{kt}$, and the fraction of the score left after one hour.

   <details><summary>Answer</summary>

   $k = -\ln 2 / 15 \approx -0.04621$ per minute. One hour is 4 half-lives,
   so $1/2^4 = 0.0625$ remains.

   ```text
   E4: k = -0.04621 per min   after 60 min: 0.0625
   ```

   </details>

5. A logs table is 150 GB and grows 12% a month. The volume holds 2000 GB.
   After how many months is it full? Compare the rule of 72's doubling time
   with the exact one.

   <details><summary>Answer</summary>

   $150 \cdot 1.12^n = 2000$ gives $n = \ln(2000/150)/\ln 1.12 \approx 22.86$,
   so it's full during month 23. Doubling: exact 6.12 months, rule of 72
   says 6.

   ```text
   E5: n = ln(2000/150)/ln(1.12) = 22.86 months   exact doubling = 6.12   72/12 = 6.0
   ```

   </details>

6. A client retries 10 times. Compare the total waiting time for linear
   backoff (500, 1000, …, 5000 ms) and exponential backoff (100, 200, 400,
   … ms), using the sum formulas rather than a loop.

   <details><summary>Answer</summary>

   Linear: $10 \cdot (500 + 5000)/2 = 27{,}500$ ms. Exponential:
   $100 \cdot (2^{10} - 1)/(2 - 1) = 102{,}300$ ms. The geometric one starts
   gentler, but by the end it has waited almost four times as long.

   ```text
   E6: linear total = 27500 ms   exponential total = 102300 ms
   ```

   </details>

7. A sort takes 3.0, 12.5, 49.0 and 201.0 ms for $n$ = 1000, 2000, 4000,
   8000. Estimate its complexity exponent with a log–log fit.

   <details><summary>Answer</summary>

   Each doubling of $n$ multiplies the time by about 4 $= 2^2$. The fitted
   slope of $\ln t$ against $\ln n$ is about 2, so it behaves like $O(n^2)$.

   ```text
   E7: exponent = 2.017
   ```

   </details>

8. A poller waits 500 ms, then halves its wait every attempt (500, 250,
   125, …). If it never stopped, what is the total waiting time? From which
   attempt $n$ (counting the first wait as $n = 0$) is the wait below
   0.001 ms?

   <details><summary>Answer</summary>

   Infinite geometric sum: $500/(1 - 0.5) = 1000$ ms. For the wait:
   $500 \cdot 0.5^n < 0.001$ gives $n \ln 0.5 < \ln(0.001/500)$. Since
   $\ln 0.5 < 0$ the sign flips: $n > 18.93$, so $n = 19$.

   ```text
   E8: forever total = 500/(1 − 0.5) = 1000.0 ms   wait < 0.001 ms needs n > 18.932 -> n = 19
   ```

   </details>

## Recap

1. $b^n$ counts multiplications. From that alone: $b^m b^n = b^{m+n}$,
   $b^0 = 1$, $b^{-n} = 1/b^n$, $b^{1/2} = \sqrt b$.
2. $\log_b x$ asks "how many times?". $\log_2$ counts halvings and bits;
   $\log_{10}$ counts digits. Round up in code, and beware floating point
   at exact powers.
3. Logs turn products into sums, which powers slide rules and
   log-probabilities.
4. $\log_b x = \ln x / \ln b$: all bases differ by a constant, so Big-O
   ignores the base. Dart's `math.log` is $\ln$.
5. $e$ is where compounding settles; it's "natural" because the slope of
   $e^x$ is $e^x$, so $k$ in $e^{kt}$ is the plain growth rate.
6. Unknown exponent? Isolate the power, take logs, divide.
7. $y = y_0 e^{kt}$ with $T_{1/2} = \ln 2/\lvert k\rvert$; rule of 72 for quick
   doubling times.
8. Logs straighten exponential and power-law data, so linear regression
   recovers growth rates and complexity exponents.
9. Arithmetic sums: $n(\text{first} + \text{last})/2$. Geometric sums:
   $a(r^n - 1)/(r - 1)$, and $a/(1 - r)$ forever when $\lvert r\rvert < 1$.
