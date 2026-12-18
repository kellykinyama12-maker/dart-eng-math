# Statistics symbols from scratch

Runnable companion: [bin/statistics_intuition.dart](../bin/statistics_intuition.dart)
(every number on this page is printed by it) ·
Related: [statistics.md](statistics.md) (library API and uses),
[binomial-applications.md](binomial-applications.md) (counting successes),
[integration.md](integration.md#6-probability-is-area) (probability is area),
[euler-formula.md](euler-formula.md) (where $e$ comes from)

No statistics is assumed. By the end, these lines should read like code:

$$\bar x = \frac{1}{n}\sum x_i,\qquad s^2 = \frac{\sum (x_i - \bar x)^2}{n-1},\qquad P(A\mid B) = \frac{P(B\mid A)\,P(A)}{P(B)},\qquad f(x) = \frac{1}{\sigma\sqrt{2\pi}}\,e^{-\frac{(x-\mu)^2}{2\sigma^2}}$$

```sh
dart run bin/statistics_intuition.dart
```

## The one-line version

Statistics is **loops over a list of numbers**. $\bar x$ is the average of
the list. $\sigma$ is the typical distance from that average.
$P(A \mid B)$ means "filter the rows where $B$ is true, then count the
$A$'s". The bell curve is what you get when you add up lots of small random
things.

Most of the scary symbols are Greek letters chosen as the first letter of a
word: $\mu$ (m) for **m**ean, $\sigma$ (s) for **s**tandard deviation,
$\Sigma$ (capital S) for **s**um.

## Symbol cheat sheet

| Symbol | Plain meaning | In code |
|---|---|---|
| $x_i$ | the $i$-th value in your list | `xs[i]` |
| $n$ | how many values you have | `xs.length` |
| $\sum$ | "sigma", capital Greek S for **sum**: add them all up | a `for` loop with `+=` |
| $\bar x$ | "x bar": the mean of **your sample** | `mean(xs)` |
| $\mu$ | "mu", Greek m for **mean**: the mean of **everything** (the population) | usually unknown; $\bar x$ estimates it |
| $x - \bar x$ | a **deviation**: how far one value is from the mean | `x - mean(xs)` |
| $s^2$ | sample **variance**: average squared deviation, dividing by $n-1$ | `variance(xs)` |
| $\sigma^2$ | "sigma squared": population variance, dividing by $n$ | `variance(xs, sample: false)` |
| $s$, $\sigma$ | **standard deviation**: square root of the variance | `standardDeviation(xs)` |
| $X$ | a **random variable**: a number you only know after the dice roll | `rollDie(random)` |
| $E[X]$ | **expected value**: probability-weighted average, the long-run mean | `Σ value * probability` |
| $\mathrm{Var}(X)$ | variance of a random variable, $E[(X-\mu)^2]$ | same loop, squared |
| $P(A)$ | probability of $A$: fraction of rows where $A$ is true | `rows.where(a).length / rows.length` |
| $P(A \text{ and } B)$ | fraction of rows where **both** are true (also written $P(A \cap B)$) | `where((r) => a(r) && b(r))` |
| $P(A \mid B)$ | "probability of $A$ **given** $B$": filter to $B$ rows, then count $A$ | `rows.where(b).where(a)` |
| $e$ | 2.71828…, the growth constant | `math.e`, `math.exp(x)` |
| $\pi$ | 3.14159…, from circles | `math.pi` |
| $z$ | **z-score**: how many standard deviations from the mean | `zScore(x, mean, sd)` |
| $p_{50}$, $p_{95}$, $p_{99}$ | **percentiles**: the value 50%, 95%, 99% of data is below | `percentile(xs, 95)` |
| $N(\mu, \sigma^2)$ | a normal (bell-shaped) distribution with mean $\mu$ and variance $\sigma^2$ | `normalPdf(x, mean:, sd:)` |

## 1. The mean: $\bar x$ and $\mu$

Eight response times in milliseconds. Add them up and divide by how many
there are:

$$\bar x = \frac{1}{n}\sum_{i=1}^{n} x_i = \frac{x_1 + x_2 + \dots + x_n}{n}$$

Read $\sum_{i=1}^{n} x_i$ as `for (var i = 1; i <= n; i++) sum += x[i];`.
The bar over $x$ is just a mark that means "averaged".

```text
latencies (ms) = [12.0, 15.0, 11.0, 14.0, 13.0, 16.0, 12.0, 11.0]
n = 8   Σx = 104.0   x̄ = Σx / n = 13.0   mean(xs) = 13.0
```

Why two symbols for the mean?

- $\bar x$ is the mean of **the data you have**: a sample, say today's
  requests.
- $\mu$ is the mean of **all the data that could ever exist**: the
  population, every request your service will ever handle.

You can almost never compute $\mu$. You compute $\bar x$ and use it as an
estimate. A useful convention: **Latin letters ($\bar x$, $s$) are
computed from a sample; Greek letters ($\mu$, $\sigma$) are the true
values for the population.**

## 2. Variance: why we square the deviations

How spread out are the values? Start with each value's **deviation**, its
distance from the mean, $x_i - \bar x$. The obvious move is to average
the deviations. It fails, every time:

```text
deviations x − x̄   = [-1.0, 2.0, -2.0, 1.0, 0.0, 3.0, -1.0, -2.0]
sum of deviations  = 0.0
squared deviations = [1.0, 4.0, 4.0, 1.0, 0.0, 9.0, 1.0, 4.0]
Σ(x − x̄)² = 24.0   / n = 3.0000   / (n − 1) = 3.4286
variance(xs, sample: false) = 3.0000   variance(xs) = 3.4286
```

The deviations always sum to 0: that is what "mean" means, the balance
point. Values above it cancel values below it. **Squaring** fixes that.
Every squared deviation is positive, and big misses count extra (a
deviation of 3 counts 9, not 3). The average squared deviation is the
**variance**:

$$\sigma^2 = \frac{\sum (x_i - \mu)^2}{n}\qquad\qquad s^2 = \frac{\sum (x_i - \bar x)^2}{n - 1}$$

The left one is for a whole population; the right one is for a sample.
Why not use the absolute value $|x - \bar x|$ instead of squaring? You can
(it's called the mean absolute deviation), but squares have nicer maths:
they have a smooth derivative, and the variances of independent things
simply add up. That second fact is what powers section 12.

## 3. Why $n - 1$: dividing by $n$ underestimates

Why does the sample formula divide by $n - 1$? Test it. A fair die has a
true variance of $\sigma^2 = 35/12 \approx 2.9167$ (section 5 derives
this). The script takes 100,000 small samples, computes each sample's
variance both ways, and averages the results:

```text
n =  2: avg of Σ/n = 1.4617   avg of Σ/(n−1) = 2.9234   true σ² = 2.9167   (n−1)/n·σ² = 1.4583
n =  5: avg of Σ/n = 2.3355   avg of Σ/(n−1) = 2.9194   true σ² = 2.9167   (n−1)/n·σ² = 2.3333
n = 30: avg of Σ/n = 2.8178   avg of Σ/(n−1) = 2.9150   true σ² = 2.9167   (n−1)/n·σ² = 2.8194
one sample [1, 2, 1, 3, 3]: x̄ = 2.0   Σ(x − x̄)² = 4.00   Σ(x − μ)² = 15.25
```

Dividing by $n$ is consistently too small, by a factor of exactly
$\frac{n-1}{n}$. Dividing by $n - 1$ lands on the true value. This fix is
called **Bessel's correction**.

The last line shows why. The deviations should be measured from the true
mean $\mu = 3.5$, but you don't know it, so you use $\bar x$. And $\bar x$
is computed *from the same sample*, so it sits right in the middle of it.
No other centre gives a smaller sum of squares: here 4.00 from $\bar x$
against 15.25 from $\mu$. Using $\bar x$ always makes the spread look a
little smaller than it really is. Dividing by a slightly smaller number,
$n - 1$, makes up for it exactly.

The fix matters most for small samples. At $n = 30$ the two answers are
already close. In the library, `variance(xs)` divides by $n - 1$ by default;
pass `sample: false` if your list really is the whole population.

## 4. Standard deviation $\sigma$: back to the original units

Variance has a problem: it is in **squared units**. Latencies in ms give a
variance in ms², which nobody can picture. The square root undoes the
squaring and gets back to milliseconds:

$$\sigma = \sqrt{\sigma^2}\qquad\qquad s = \sqrt{s^2}$$

```text
variance s² = 3.4286 ms²   s = √s² = 1.8516 ms   standardDeviation(xs) = 1.8516 ms
RunningStats (one pass, O(1) memory): count = 8  mean = 13.0  sd = 1.8516
```

Read the **standard deviation** as "a typical distance from the mean". Here
requests usually land within about 2 ms of 13 ms.

`RunningStats` computes the same numbers while values stream past, without
storing them. It uses Welford's method, which stays accurate for huge
values; see [statistics.md](statistics.md#runningstats-welfords-algorithm).

## 5. Expected value $E[X]$: a probability-weighted average

A **random variable** $X$ is a number you only learn after something random
happens: the face of a die, the number of errors next minute. Its
**expected value** $E[X]$ is the average you'd get in the long run. Weight
each possible value by its probability and add up:

$$E[X] = \sum_x x \cdot P(X = x)$$

For a fair die each face has probability $\frac16$:

$$E[X] = 1\cdot\tfrac16 + 2\cdot\tfrac16 + \dots + 6\cdot\tfrac16 = 3.5$$

**Variance** uses the same idea. It is the expected squared deviation, with
$\mu = E[X]$:

$$\mathrm{Var}(X) = E\big[(X - \mu)^2\big] = \sum_x (x - \mu)^2\cdot P(X = x)$$

That is section 2's formula with probabilities in place of "divide by $n$".

```text
fair die: E[X] = 3.5000   Var(X) = E[(X − μ)²] = 2.9167
average of     10 rolls = 2.6000   variance = 3.8222
average of   1000 rolls = 3.5520   variance = 2.8421
average of 100000 rolls = 3.5018   variance = 2.9291
loaded die (six half the time): E[X] = 4.5000
errors per minute ~ Poisson(λ = 4): Σ k·P(K = k) = 4.0000
```

Three things to notice:

1. You can never roll a 3.5. The expected value is an *average*, not a
   likely outcome.
2. Real averages wander for small samples (2.6 after 10 rolls) and settle
   on $E[X]$ as the sample grows. This is the **law of large numbers**.
3. The same loop works for any distribution. A loaded die moves $E[X]$ to
   4.5. For error counts that follow a **Poisson** distribution with rate
   $\lambda$ ("lambda", the average per minute), the weighted sum with
   `poissonProbability(k, 4)` gives back exactly 4.

## 6. $P(A)$, $P(A \text{ and } B)$, $P(A \mid B)$: counting rows

Probability is a fraction of rows in a table. Here is a CI history: 200
runs, 120 on Linux (6 failed) and 80 on Windows (12 failed).

| | failed | passed | total |
|---|---|---|---|
| linux | 6 | 114 | 120 |
| windows | 12 | 68 | 80 |
| total | 18 | 182 | 200 |

```dart
typedef CiRun = ({String os, bool failed});

double fraction(List<CiRun> rows, bool Function(CiRun) test) =>
    rows.where(test).length / rows.length;

final windowsRuns = runs.where(isWindows).toList(); // the "| windows" filter
fraction(runs, isFailed);          // P(fail)
fraction(windowsRuns, isFailed);   // P(fail | windows)
```

```text
200 CI runs: 80 on windows, 18 failed, 12 both
P(fail)               = 0.0900
P(windows)            = 0.4000
P(windows and fail)   = 0.0600
P(fail | windows)     = 0.1500   (12 of the 80 windows rows)
P(windows | fail)     = 0.6667   (12 of the 18 failed rows)
P(windows and fail) / P(windows) = 0.1500
```

- $P(A)$: rows where $A$ is true, divided by **all** rows.
- $P(A \text{ and } B)$: rows where both are true, divided by **all** rows.
- $P(A \mid B)$, read **"the probability of $A$ given $B$"**: keep only the
  rows where $B$ is true, then count $A$ among them. The vertical bar is a
  `WHERE` clause. The denominator shrinks to the filtered rows.

That gives the formal definition, which the last line checks:

$$P(A \mid B) = \frac{P(A \text{ and } B)}{P(B)}$$

Order matters. $P(\text{fail} \mid \text{windows}) = 0.15$ ("Windows runs
fail 15% of the time") is a different question from
$P(\text{windows} \mid \text{fail}) = 0.67$ ("two thirds of failures are
on Windows"). Mixing these two up is the most common probability mistake.

## 7. Bayes' theorem from counting

An alert fires. Is it a real incident? Say:

- A real incident happens in 0.1% of minutes. This is the **base rate**, or
  **prior**: $P(\text{real}) = 0.001$.
- The detector catches 99% of real incidents: $P(\text{alert} \mid \text{real}) = 0.99$.
- It also fires wrongly in 1% of quiet minutes: $P(\text{alert} \mid \text{quiet}) = 0.01$.

"99% accurate" sounds great. Count it out over 100,000 minutes:

```text
incident minutes = 100   quiet minutes = 99900
true alerts = 99   false alerts = 999   total alerts = 1098
P(real | alert) = 99 / 1098 = 0.0902
bayesPosterior(prior: 0.001, tpr: 0.99, fpr: 0.01) = 0.0902
```

**Only 9% of alerts are real.** The 1% false alarm rate applies to a huge
number of quiet minutes, so false alerts outnumber true ones 10 to 1. This
is **alert fatigue**, and it is caused by the low base rate, not a bad
detector.

The counting *is* Bayes' theorem. Write the filter from section 6 both
ways round. The "both" count is the same either way:

$$P(\text{real and alert}) = P(\text{alert} \mid \text{real})\,P(\text{real}) = P(\text{real} \mid \text{alert})\,P(\text{alert})$$

Divide by $P(\text{alert})$:

$$\boxed{P(\text{real} \mid \text{alert}) = \frac{P(\text{alert} \mid \text{real})\,P(\text{real})}{P(\text{alert})}}$$

The bottom line counts all alerts, true plus false:
$P(\text{alert}) = 0.99 \times 0.001 + 0.01 \times 0.999$. That is the
"99 + 999 = 1098" above. Bayes' theorem turns a probability you know
($P(\text{alert} \mid \text{real})$, from testing the detector) into the
one you want ($P(\text{real} \mid \text{alert})$, when it fires at 3 am).

The same maths applies to a red CI build. Is it a real bug or a flaky
test? Assume tests catch a real bug 95% of the time:

```text
flaky test: red build, what is the chance of a real bug?
  P(bug) = 0.02  P(red | no bug) = 0.05   ->  P(bug | red) = 0.2794
  P(bug) = 0.02  P(red | no bug) = 0.005  ->  P(bug | red) = 0.7950
  P(bug) = 0.2   P(red | no bug) = 0.05   ->  P(bug | red) = 0.8261
  P(bug) = 0.2   P(red | no bug) = 0.005  ->  P(bug | red) = 0.9794
```

When only 2% of changes have bugs and 5% of clean runs flake, a red build
means a bug only 28% of the time, so people learn to just press "retry".
There are two ways out. **Cut the false-positive rate** (fix flaky tests,
5% → 0.5%), or **raise the prior** (only alert on suspicious changes,
2% → 20%). See also [cs-examples.md](cs-examples.md#13-ci-pipelines-flaky-tests).

## 8. Independence

Two events are **independent** if knowing one tells you nothing about the
other: $P(A \mid B) = P(A)$. Put that into section 6's formula and you get
the multiplication rule:

$$A, B \text{ independent} \iff P(A \text{ and } B) = P(A)\cdot P(B)$$

```text
two dice: P(6 and 6) = 0.0275   P(6)·P(6) = 0.0276   1/36 = 0.0278
CI runs:  P(windows and fail) = 0.0600   P(windows)·P(fail) = 0.0360   P(fail | windows) = 0.1500 ≠ P(fail) = 0.0900
```

Two separate dice are independent: $\frac16 \cdot \frac16 = \frac1{36}$.
OS and failure are not: Windows runs fail more often, so multiplying gives
the wrong answer (0.036 instead of 0.06).

This matters whenever you multiply probabilities. "Each replica fails 1% of
the time, so all three fail together $0.01^3 = 0.0001\%$ of the time" is
only true if the failures are independent. Shared power, a shared bad
deploy or a shared region make them dependent, and the real risk is far
higher. [binomial-applications.md](binomial-applications.md) builds on
independent events.

## 9. The normal distribution formula, piece by piece

The **normal distribution** (bell curve, Gaussian) is written

$$f(x) = \frac{1}{\sigma\sqrt{2\pi}}\;e^{-\frac{(x-\mu)^2}{2\sigma^2}}$$

$f(x)$ is a **density**: the height of the curve at $x$. Probabilities are
*areas* under it (see [integration.md](integration.md#6-probability-is-area)).
Build it up one piece at a time.

**Piece 1: $e^{-x^2}$ makes a bell.** $x^2$ is 0 at the centre and grows
fast both ways. The minus sign and $e^{\dots}$ turn "grows fast" into
"shrinks fast": $e^{0} = 1$, and $e^{-\text{big}}$ is almost 0.

```text
x = 0.0   x² = 0.0    e^(−x²) = 1.0000   e^(−x²/2) = 1.0000
x = 0.5   x² = 0.25   e^(−x²) = 0.7788   e^(−x²/2) = 0.8825
x = 1.0   x² = 1.0    e^(−x²) = 0.3679   e^(−x²/2) = 0.6065
x = 2.0   x² = 4.0    e^(−x²) = 0.0183   e^(−x²/2) = 0.1353
x = 3.0   x² = 9.0    e^(−x²) = 0.0001   e^(−x²/2) = 0.0111
```

Same value at $+x$ and $-x$ (squaring hides the sign), highest in the
middle, flat tails: a bell. The $\frac12$ in $e^{-x^2/2}$ widens it a
little, so that its spread (standard deviation) is exactly 1.

**Piece 2: $(x - \mu)$ moves the peak.** The top of the bell is where the
exponent is 0, which is now $x = \mu$ instead of $x = 0$. Subtracting
$\mu$ slides the whole curve right by $\mu$.

**Piece 3: $\div\,\sigma$ sets the width.** $\frac{(x-\mu)^2}{\sigma^2} = \left(\frac{x-\mu}{\sigma}\right)^2$
measures distance from the centre in units of $\sigma$. With
$\sigma = 4$, you must go 4 times as far to drop by the same amount, so
the bell is 4 times wider.

**Piece 4: $\frac{1}{\sigma\sqrt{2\pi}}$ makes the area 1.** All
probabilities together must add up to 1 (100%). The bare bell doesn't
manage that. Its area turns out to be $\sqrt{2\pi}$, and stretching it by
$\sigma$ multiplies the area by $\sigma$. So divide by exactly
$\sigma\sqrt{2\pi}$. The script measures the areas with a 200,000-step
loop (an integral, see
[fundamental-theorem.md](fundamental-theorem.md)):

```text
area under e^(−x²/2) = 2.506628   √(2π) = 2.506628
μ = 50.0, σ = 4.0: peak of the bell at x = 1.0 (x = μ)   area without the constant = 10.026513   σ√(2π) = 10.026513
area of 1/(σ√(2π))·bell = 1.000000
at x = 53: by hand = 0.075284   normalPdf(53, mean: 50, sd: 4) = 0.075284
```

Why $\pi$, which comes from circles? Multiply a bell in $x$ by a bell in
$y$ and you get $e^{-(x^2+y^2)/2}$, which depends only on the distance
from the origin, so it is perfectly round. Circles bring $\pi$. You don't
need the proof; the loop above confirms the number.

```dart
double myPdf(double x) {
  final z = (x - mu) / sigma;
  return math.exp(-z * z / 2) / (sigma * math.sqrt(2 * math.pi));
}
normalPdf(53, mean: 50, sd: 4); // same thing, from the library
```

## 10. z-scores and the 68–95–99.7 rule

Piece 3 already did the important step. The **z-score**

$$z = \frac{x - \mu}{\sigma}$$

says **how many standard deviations $x$ is from the mean**. It converts any
normal curve into the standard one ($\mu = 0$, $\sigma = 1$), so one table
of facts covers them all. The best known fact is the **68–95–99.7 rule**:

```text
response of 62 ms when μ = 50, σ = 4: z = 3.0  (3 standard deviations above)
simulated 200000 values: x̄ = 49.9985   s = 4.0103
within ±1σ: simulated 68.21%   normalCdf(1) − normalCdf(−1) = 68.27%
within ±2σ: simulated 95.40%   normalCdf(2) − normalCdf(−2) = 95.45%
within ±3σ: simulated 99.71%   normalCdf(3) − normalCdf(−3) = 99.73%
```

For normal data, about 68% of values are within 1 $\sigma$ of the mean, 95%
within 2 and 99.7% within 3. So $|z| > 3$ happens only about 3 times in
1,000. That makes it a simple anomaly alarm. `normalCdf(x)` is the area to
the left of $x$, so subtracting two of them gives the area in between.

## 11. Percentiles vs the mean for latency

The rules in section 10 assume a symmetric bell. **Latency is not a
bell.** Most requests are fast; a few are very slow (a cache miss, a GC
pause, a retry). The script simulates 10,000 such requests:

```text
mean = 27.1 ms   p50 (median) = 19.8 ms   p95 = 73.3 ms   p99 = 120.9 ms
requests faster than the mean: 64.9%   sd = 25.9 ms
mean − 2·sd = -24.8 ms: a negative latency, so the bell-curve rules do not fit this data
a page making 100 requests hits at least one slower than p99 with probability 1 − 0.99¹⁰⁰ = 0.6340
```

A **percentile** $p_{k}$ is the value that $k$% of the data is below. Sort
the list and read off the value at that position:

- $p_{50}$, the **median**: the typical request, 19.8 ms.
- $p_{95}$, $p_{99}$: the slow tail, 73.3 ms and 120.9 ms.

The slow tail drags the mean up to 27.1 ms, slower than 65% of requests.
"Mean ± 2 standard deviations" even predicts negative latency. Skewed data
breaks the bell-curve rules. That is why SLOs are written as percentiles,
"p99 < 200 ms", not averages. And the tail is not rare for users: a page
that makes 100 requests hits at least one request slower than $p_{99}$ 63%
of the time.

```dart
percentile(latency, 99); // linear interpolation, like NumPy and Excel
median(latency);         // = percentile(latency, 50)
```

## 12. The central limit theorem: why bells are everywhere

If latency isn't normal, why does the bell curve matter? Because of
**averages**. One die is flat: every face is equally likely. Average two
dice and the middle becomes more likely, because there are more ways to
make 3.5 (1+6, 2+5, 3+4, …) than to make 1 (only 1+1). Average 30 dice and
you get a bell:

```text
n = 1: mean of averages = 3.508   sd = 1.708   σ/√n = 1.708
  1.00 | #######
  2.00 | #######
  3.00 | #######
  4.00 | #######
  5.00 | #######
  6.00 | #######

n = 2: mean of averages = 3.497   sd = 1.205   σ/√n = 1.208
  1.00 | ##
  1.50 | ####
  2.00 | #######
  2.50 | #########
  3.00 | ###########
  3.50 | #############
  4.00 | ###########
  4.50 | #########
  5.00 | #######
  5.50 | ####
  6.00 | ##

n = 30: mean of averages = 3.500   sd = 0.311   σ/√n = 0.312
  2.50 |
  2.75 | ###
  3.00 | ##############
  3.25 | ########################################
  3.50 | ##############################################
  3.75 | #######################################
  4.00 | ##############
  4.25 | ###
  4.50 |
```

(The script also prints $n = 4$, and the empty rows outside 2.50–4.50 for
$n = 30$.)

The **central limit theorem** says: average $n$ independent random values,
and for large enough $n$ the average follows a normal distribution, whatever
the shape of the original values. Its centre is $\mu$ and its spread is

$$\frac{\sigma}{\sqrt n}$$

The simulated spreads match that column closely. The $\sqrt n$ comes from
section 2's "variances of independent things add": the sum of $n$ dice has
variance $n\sigma^2$, so its standard deviation is $\sqrt n\,\sigma$, and
dividing by $n$ to get the average leaves $\sigma/\sqrt n$.

This is why measurement noise, heights and *averaged* latencies look like
bells: each is many small effects added together. It also tells you the
cost of precision: to halve the error of an average, you need **4 times**
as many samples.

## Why developers care

| You want to… | Symbol / tool | Library |
|---|---|---|
| Report latency honestly | percentiles $p_{50}$, $p_{95}$, $p_{99}$, not the mean | `percentile`, `median` |
| Compute metrics on a stream without storing it | $\bar x$, $s$ in one pass | `RunningStats` |
| Flag an unusual value | $\lvert z\rvert > 3$, if the data is roughly normal | `zScore` |
| Know how many alerts are real | Bayes: $P(\text{real} \mid \text{alert})$ | `bayesPosterior` |
| Decide if a red build is flaky | base rate vs false-positive rate | `bayesPosterior` |
| Estimate redundancy risk | multiply only if independent | [binomial-applications.md](binomial-applications.md) |
| Size a benchmark | error of a mean shrinks like $\sigma/\sqrt n$ | `standardDeviation` |
| Model errors per minute | $E[X] = \lambda$ for Poisson counts | `poissonProbability`, `poissonCdf` |
| Get a probability from a bell | area under the curve | `normalPdf`, `normalCdf` |

More examples and the full API are in [statistics.md](statistics.md).

## Exercises

Every numeric answer is printed in section 13 of the script.

1. Five CI builds took 42, 38, 45, 40 and 300 seconds (one hit a cold
   cache). What are the mean and the median? Which one should a dashboard
   headline as "a typical build"?

   <details><summary>Answer</summary>

   The mean is $465 / 5$; the median is the middle value once sorted
   (38, 40, **42**, 45, 300):

   ```text
   Ex 1: build times [42, 38, 45, 40, 300] s   mean = 93.0   median = 42.0
   ```

   One slow outlier more than doubles the mean, and no build actually took
   about 93 s. The median describes the typical build; report the outlier
   separately (as a high percentile).

   </details>

2. Five API responses had payload sizes 4, 8, 6, 5 and 7 KB. Compute the
   sample variance and standard deviation by hand, then the population
   version.

   <details><summary>Answer</summary>

   $\bar x = 30/5 = 6$. Deviations are $-2, 2, 0, -1, 1$; squared they are
   $4, 4, 0, 1, 1$, summing to 10. Divide by $n - 1 = 4$ for the sample and
   by $n = 5$ for the population:

   ```text
   Ex 2: payloads [4, 8, 6, 5, 7] KB   x̄ = 6.0   s² = 2.5000   s = 1.5811   σ² (÷n) = 2.0000
   ```

   </details>

3. A client retries a request up to 3 times in total. Each attempt
   succeeds with probability 0.9, independently. What is the expected number
   of attempts per request?

   <details><summary>Answer</summary>

   One attempt with probability 0.9; two when the first fails and the
   second works, $0.1 \times 0.9 = 0.09$; three whenever the first two fail,
   $0.1^2 = 0.01$, whatever the third does. So
   $E[X] = 1(0.9) + 2(0.09) + 3(0.01)$:

   ```text
   Ex 3: E[attempts] with up to 3 tries = 1.1100
   ```

   Retries add 11% load on average, which is cheap. In an outage, when
   success drops towards 0, the same policy triples the load.

   </details>

4. Out of 200 deploys, 50 went out on a Friday. 10 of the Friday deploys
   and 15 of the others were rolled back. Find $P(\text{rollback})$,
   $P(\text{rollback} \mid \text{Friday})$ and
   $P(\text{Friday} \mid \text{rollback})$. Are day and rollback
   independent?

   <details><summary>Answer</summary>

   Count rows: 25 rollbacks of 200; 10 of the 50 Friday rows; 10 of the 25
   rollback rows.

   ```text
   Ex 4: P(rollback) = 0.1250   P(rollback | friday) = 0.2000   P(friday | rollback) = 0.4000
         P(friday and rollback) = 0.0500   P(friday)·P(rollback) = 0.0313
   ```

   Not independent: a Friday deploy is rolled back 20% of the time against
   12.5% overall, and the joint probability is not the product.

   </details>

5. A fraud model flags 98% of fraudulent payments and 2% of legitimate
   ones. 0.5% of payments are fraud. When it flags a payment, how likely is
   it to be fraud?

   <details><summary>Answer</summary>

   Imagine 100,000 payments: 500 are fraud, of which 490 get flagged;
   99,500 are legitimate, of which 1,990 get flagged.

   ```text
   Ex 5: per 100000 payments: flagged fraud = 490   flagged legit = 1990   P(fraud | flagged) = 0.1976
   ```

   Only about one flag in five is real, despite "98% accurate". The low base
   rate means legitimate payments supply most of the flags.

   </details>

6. A health check's latency is roughly normal with $\mu = 200$ ms and
   $\sigma = 15$ ms. You alert when a reading exceeds 245 ms. What is the
   z-score of the threshold, and with 10,000 healthy checks a day, how many
   false alarms do you expect?

   <details><summary>Answer</summary>

   $z = (245 - 200)/15 = 3$. The area to the right of 3 is
   `1 - normalCdf(3)`:

   ```text
   Ex 6: z = 3.0   P(Z > 3) = 0.00135   expected false alarms in 10000 checks = 13.5
   ```

   About 13 pages a day from a healthy service. Either raise the threshold or
   require several consecutive breaches.

   </details>

7. One benchmark run of a function has a standard deviation of 12 ms. What
   is the standard error of the mean of 16 runs? How many runs do you need to
   get it down to 1.5 ms?

   <details><summary>Answer</summary>

   The spread of an average is $\sigma/\sqrt n$, so 16 runs give
   $12/4$. Solving $12/\sqrt n = 1.5$ gives $\sqrt n = 8$:

   ```text
   Ex 7: standard error with 16 runs = 3.0 ms   runs for 1.5 ms = (12 / 1.5)² = 64
   ```

   Halving the error from 3 ms to 1.5 ms takes 4 times as many runs.

   </details>

## Recap

1. $\bar x$ is the mean of your sample; $\mu$ is the true mean of
   everything. Latin letters are computed, Greek letters are the truth.
2. **Variance** is the average squared deviation. Squaring stops positives
   and negatives cancelling.
3. Divide by $n - 1$ for a sample (**Bessel's correction**), because
   deviations from $\bar x$ come out too small. Dividing by $n$
   underestimates by a factor of $\frac{n-1}{n}$.
4. **Standard deviation** $\sigma = \sqrt{\text{variance}}$ is back in the
   original units: a typical distance from the mean.
5. $E[X] = \sum x\,P(x)$ is a probability-weighted average, the long-run
   mean; $\mathrm{Var}(X) = E[(X-\mu)^2]$.
6. $P(A \mid B)$ = filter to the $B$ rows, then count $A$. It is not the
   same as $P(B \mid A)$.
7. **Bayes**: $P(A \mid B) = P(B \mid A)\,P(A)/P(B)$. With a low base rate,
   most alerts are false.
8. **Independent** means $P(A \text{ and } B) = P(A)\,P(B)$; only then
   may you multiply.
9. The normal formula is a bell $e^{-z^2/2}$, shifted by $\mu$, stretched
   by $\sigma$, and divided by $\sigma\sqrt{2\pi}$ so the area is 1.
10. $z = (x - \mu)/\sigma$; 68–95–99.7% of normal data lies within 1, 2, 3
    standard deviations.
11. Skewed data like latency needs percentiles, not the mean.
12. **Central limit theorem**: averages of many independent values become
    normal, with spread $\sigma/\sqrt n$.
