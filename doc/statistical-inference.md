# Statistical inference from scratch

Runnable companion: [bin/inference_intuition.dart](../bin/inference_intuition.dart)
(every number on this page is printed by it) ·
Before this: [statistics-from-scratch.md](statistics-from-scratch.md)
(mean, variance, $\sigma$, the bell curve) ·
Related: [statistics.md](statistics.md) (library API),
[binomial-applications.md](binomial-applications.md) (counting successes),
source: [lib/inference.dart](../lib/inference.dart)

No statistics beyond averages is assumed. By the end, these lines should
read like code:

$$r = \frac{\sum (x_i-\bar x)(y_i-\bar y)}{\sqrt{\sum (x_i-\bar x)^2\,\sum (y_i-\bar y)^2}},\qquad \text{SE} = \frac{\sigma}{\sqrt n},\qquad t = \frac{\bar x - \mu_0}{s/\sqrt n},\qquad \chi^2 = \sum\frac{(O-E)^2}{E}$$

```sh
dart run bin/inference_intuition.dart
```

## The one-line version

You measured something twice and the numbers differ. **Is the difference
real, or is it just noise?** Inference answers with one move: imagine a
boring world where nothing changed, work out (or simulate) what that world
usually produces, and see how unusual your real result looks there. The
fraction of boring worlds that look at least as extreme as yours is the
**p-value**.

| Question you ask at work | Tool on this page |
|---|---|
| "Do these two metrics move together?" | correlation $r$ (section 1) |
| "How much slower per extra KB?" | least-squares line (section 3) |
| "How precise is my benchmark average?" | standard error, confidence interval (sections 4–5) |
| "Did the new checkout convert better?" | two-proportion z-test (section 6) |
| "Did the deploy make latency worse?" | Welch's t-test (section 8) |
| "Are errors spread evenly across regions?" | chi-square test (section 10) |
| "None of the above fits my data" | permutation test (section 11) |

## Symbol cheat sheet

| Symbol | Plain meaning | In code |
|---|---|---|
| $n$ | how many values in the sample | `xs.length` |
| $\bar x$ | "x bar": the sample mean; the bar means "averaged" | `mean(xs)` |
| $\mu$ | "mu", Greek m for **m**ean: the true mean of the whole population, usually unknown | |
| $\mu_0$ | "mu nought": the mean the null hypothesis claims, e.g. a target | `hypothesisedMean` |
| $s$, $\sigma$ | spread: sample standard deviation $s$; true one $\sigma$ ("sigma", Greek s for **s**pread) | `standardDeviation(xs)` |
| $r$ | correlation coefficient, from $-1$ to $1$ (r for "regression", where it was first used) | `pearsonCorrelation(xs, ys)` |
| $\hat y$ | "y hat": a *predicted* value; the hat means "estimated" | `intercept + slope * x` |
| $R^2$ | fraction of the wobble in $y$ a line explains | `linearRegression(xs, ys).r2` |
| SE | standard error: how much $\bar x$ itself jumps around from sample to sample | `s / sqrt(n)` |
| CI | confidence interval: $\bar x \pm$ margin | `meanConfidenceInterval(xs)` |
| $H_0$ | "H nought", the **null hypothesis**: "nothing changed", "no link" | |
| $H_1$ | the alternative: "something changed" | `TestAlternative` |
| $p$ | p-value: probability of a result at least this extreme if $H_0$ were true | `result.pValue` |
| $\alpha$ | "alpha": the alarm threshold for $p$, often 0.05; also the false-alarm rate | `isSignificant(alpha)` |
| $\beta$ | "beta": the miss rate when something really changed; power $= 1-\beta$ | |
| $z$ | a z-score: distance from the expected value in standard errors, using the normal curve | `twoProportionZTest(...)` |
| $t$ | the same idea when the spread is estimated from a small sample | `oneSampleTTest`, `welchTTest` |
| df | degrees of freedom: how many independent pieces of information the spread estimate rests on | `degreesOfFreedom` |
| $\chi^2$ | "chi-squared" (chi rhymes with sky): total squared surprise in a table of counts | `chiSquareGoodnessOfFit`, `chiSquareIndependence` |
| $O$, $E$ | observed and expected count in one cell | |
| $\sum$ | add up over all items | a `for` loop with `+=` |

## 1. Correlation: do two things move together?

Take ten API calls, their payload size and their response time:

```text
payload KB  = [12, 25, 31, 40, 48, 55, 63, 72, 80, 95]
response ms = [48, 61, 60, 75, 79, 90, 94, 108, 110, 131]
r(KB, ms)              = 0.9939
r(KB, seconds)         = 0.9939   (units do not matter)
r(KB, −ms)             = -0.9939   (flip one axis, flip the sign)
```

Read the formula as a vote. For each point, compute how far $x$ is from its
mean and how far $y$ is from its mean, and multiply:

- both above average, or both below: the product is **positive** (a vote
  for "they rise together");
- one above, one below: the product is **negative** (a vote for "one rises
  as the other falls").

The top of the fraction adds up the votes. The bottom rescales the total so
that $r$ always lands between $-1$ and $1$, whatever the units. So:

| $r$ | Meaning |
|---|---|
| close to $1$ | points lie near a rising straight line |
| close to $-1$ | points lie near a falling straight line |
| close to $0$ | no *straight-line* pattern (there may still be a curve) |

```dart
pearsonCorrelation(kb, ms); // 0.9939
```

### Correlation is not causation

The script invents two weeks of hourly data in which traffic drives both CPU
use and the number of errors. CPU never causes errors in this simulation.
Yet:

```text
336 hours: r(CPU %, errors) = 0.9147   r(users, CPU %) = 0.9668   r(users, errors) = 0.9474
after removing the traffic effect: r(CPU residual, error residual) = -0.0148
```

CPU and errors look strongly linked because a third thing, traffic, pushes
both. That hidden third thing is a **confounder**. Subtract what traffic
explains from each metric (keep only the leftovers, called **residuals**)
and the link disappears. Before you "fix" CPU to cut errors, ask what else
moves both.

## 2. The pitfall: same $r$, different stories

$r$ only measures how well a **straight line** fits. Four small made-up
datasets show how badly one number can summarise a picture:

```text
A noisy line    r =  0.943   fitted slope =  0.818
B U-shape       r =  0.000   fitted slope =  0.000
C one outlier   r =  0.929   fitted slope =  0.661
D one typo      r =  0.528   fitted slope =  1.007
```

- **A** is what you hope for: points scattered around a line.
- **B** is a perfect relationship, $y = (x - 5.5)^2$, but it's a U shape.
  The left half votes "falling", the right half votes "rising", and they
  cancel to $r = 0$. Think of cache size against latency when a cache that
  is too large starts thrashing memory.
- **C** is nine points with no pattern at all plus one far-away point.
  That single point manufactures an $r$ almost as high as A's.
- **D** is a perfect line ($y = 2x$) with one typo in the last row. One bad
  value drags $r$ down to 0.53.

**Always plot before you trust $r$.** A and C have nearly the same $r$ and
nothing else in common.

## 3. Least squares: the best straight line

You want a rule $\hat y = a + b\,x$ that predicts response time from payload
size. Here $b$ is the slope (extra ms per KB) and $a$ the intercept (the
time for an empty payload). For each point, the line **misses** by the
vertical gap $y - \hat y$. Which line is best?

**Least squares** says: pick $a$ and $b$ to make the sum of **squared**
misses as small as possible:

$$\text{SSE}(a, b) = \sum_i \big(y_i - (a + b\,x_i)\big)^2$$

(SSE = sum of squared errors.) Nudge the best line in any direction and the
total gets worse. The cost is a bowl, and the best line sits at the bottom:

```text
best line: ms ≈ 33.88 + 0.9927·KB
best line           sum of squared misses = 74.2
slope + 0.1         sum of squared misses = 406.5
slope − 0.1         sum of squared misses = 406.5
intercept + 5       sum of squared misses = 324.2
intercept − 5       sum of squared misses = 324.2
```

At the bottom of a bowl the ground is flat, so "a tiny nudge changes
nothing". Writing that condition down for $a$ and for $b$ and solving gives
the two formulas every library uses:

$$b = \frac{\sum (x_i-\bar x)(y_i-\bar y)}{\sum (x_i-\bar x)^2},\qquad a = \bar y - b\,\bar x$$

The slope's top line is the same vote as in $r$. The intercept formula says
the best line always passes through the average point $(\bar x, \bar y)$.

<details>
<summary>Where the formulas come from (optional)</summary>

The slope of SSE with respect to $a$ is $-2\sum(y_i - a - b x_i)$. Setting it
to 0 gives $\sum y_i = n a + b\sum x_i$, i.e. $a = \bar y - b\bar x$.
Substitute that into the slope with respect to $b$,
$-2\sum x_i(y_i - a - b x_i) = 0$, and rearrange to get the formula for $b$.
Differentiation is covered in [derivatives.md](derivatives.md).

</details>

**Why squared, and not just the size of each miss?**

1. Squares are smooth, so the bowl has a single flat bottom you can solve
   for exactly. Absolute values make a bowl with corners, and sometimes a
   whole flat valley of equally good lines.
2. Squares punish one big miss more than several small ones, so the line
   won't ignore any point badly.
3. It's the same choice that makes the mean the "best single number". The
   flip side is that outliers pull hard:

```text
latencies [20, 22, 23, 25, 160]: best c for Σ(x − c)² = 50.0 (mean 50.0)   best c for Σ|x − c| = 23.0 (median 23.0)
```

### $R^2$: how much did the line explain?

Compare the line's squared misses with those of the laziest possible
predictor, a flat line at $\bar y$:

$$R^2 = 1 - \frac{\text{SSE of the line}}{\text{SSE of the flat line at } \bar y}$$

```text
flat line at ȳ = 85.6: squared misses = 6078.4   R² = 1 − 74.2/6078.4 = 0.9878   r² = 0.9878
```

$R^2 = 0.9878$: the line removes almost 99% of the wobble. For a straight
line fit, $R^2$ is exactly $r^2$.

```dart
final fit = linearRegression(kb, ms); // (slope: 0.9927, intercept: 33.88, r2: 0.9878)
```

## 4. Samples wobble: the sampling distribution of the mean

You can't time every request ever, so you take a **sample** and compute its
mean $\bar x$. Take another sample and you get a slightly different $\bar x$.
How much do these sample means wobble?

The script invents a lopsided latency population with true mean
$\mu = 50$ ms and spread $\sigma = 30$ ms. It draws 5000 samples of size $n$,
averages each, and measures the spread of those 5000 averages:

```text
n =  4: mean of the 5000 means = 49.86   sd of the means = 14.94   σ/√n = 15.00
n = 16: mean of the 5000 means = 50.20   sd of the means = 7.68   σ/√n = 7.50
n = 64: mean of the 5000 means = 49.97   sd of the means = 3.80   σ/√n = 3.75
```

The pile of sample means is called the **sampling distribution of the
mean**. Two facts:

1. It's centred on the true $\mu$, so sample means are fair on average.
2. Its spread, the **standard error**, is

$$\text{SE} = \frac{\sigma}{\sqrt n}$$

**Why $\sqrt n$ and not $n$?** Random errors partly cancel. Variances of
independent values add, so the *sum* of $n$ values has variance $n\sigma^2$
and standard deviation $\sqrt n\,\sigma$. The mean divides the sum by $n$:
$\sqrt n\,\sigma / n = \sigma/\sqrt n$. The practical rule: **to halve the
error, collect four times the data.** That's why benchmarks get expensive
when you want tight numbers.

(And the pile of means looks like a bell even though the population was
lopsided: that's the central limit theorem, from
[statistics-from-scratch.md](statistics-from-scratch.md#12-the-central-limit-theorem-why-bells-are-everywhere).)

## 5. Confidence intervals: the net we throw

The true mean $\mu$ is a fish we can't see. Each sample lets us throw a net:

$$\bar x \pm t \times \frac{s}{\sqrt n}$$

The multiplier $t$ is chosen so that the method catches the fish 95% of the
time (section 7 explains where it comes from). The script knows the truth
($\mu = 200$ ms) and throws 10,000 nets from samples of 10:

```text
sample 1: x̄ = 212.0   95% CI = [193.4, 230.6]   caught μ
sample 2: x̄ = 206.5   95% CI = [193.3, 219.7]   caught μ
sample 3: x̄ = 206.6   95% CI = [183.0, 230.3]   caught μ
sample 4: x̄ = 195.2   95% CI = [185.1, 205.4]   caught μ
sample 5: x̄ = 199.4   95% CI = [183.4, 215.4]   caught μ
over 10000 samples: t-based nets caught μ 94.9% of the time; 1.96-based nets 91.7%
```

What "95% confidence" **does** mean: the net-throwing *method* catches the
true value in about 95% of samples.

What it **doesn't** mean:

- Not "there's a 95% chance $\mu$ is in *this* interval". The fish isn't
  moving; any single net either caught it or didn't.
- Not "95% of requests take between 193 and 231 ms". The interval is about
  the *mean*, not about individual requests.

Notice how each net has a different width: the width depends on $s$, which
is estimated from each small sample. Using the normal curve's 1.96 instead
of $t$ gives nets that are too small, and they miss about 8% of the time
instead of 5%.

```dart
final ci = meanConfidenceInterval(samples);        // 95% by default
print('${ci.mean} ± ${ci.marginOfError}');          // also ci.lower, ci.upper
```

## 6. p-values: "how surprising, if nothing changed?"

An A/B test. The new checkout page (A) and the old one (B) each get 4000
visitors:

```text
A: 6.20%   B: 5.00%   gap = 1.20 percentage points
z = 2.334   two-sided p (formula) = 0.0196
simulated 4000 "nothing changed" worlds: 84 had a gap ≥ 1.20 points either way → p ≈ 0.0210
```

The recipe for every hypothesis test:

1. **State the null hypothesis $H_0$.** Here: "both pages convert at the
   same true rate; the 1.2-point gap is luck."
2. **Imagine the $H_0$ world.** If both rates were equal, the best guess
   for the shared rate is the pooled one, $448/8000 = 5.6\%$.
3. **Ask how often that world produces a gap at least as big as ours.**
   The script literally simulates it: 4000 pretend experiments where both
   pages convert at 5.6%. Only 84 of them, about 2%, show a gap of 1.2
   points or more.
4. **That fraction is the p-value.** Small $p$ means "luck alone rarely
   does this", which is evidence against $H_0$.

The formula version, the **two-proportion z-test**, gets almost the same
answer without simulating. It divides the gap by its standard error, the
typical size of a gap from luck alone:

$$z = \frac{\hat p_A - \hat p_B}{\sqrt{\hat p(1-\hat p)\left(\frac{1}{n_A} + \frac{1}{n_B}\right)}}$$

where $\hat p_A, \hat p_B$ are the observed rates and $\hat p$ is the pooled
rate. $z = 2.33$ says "the gap is 2.33 standard errors wide", and the normal
curve says gaps that wide happen about 2% of the time.

```dart
twoProportionZTest(successesA: 248, trialsA: 4000, successesB: 200, trialsB: 4000);
// statistic (z) 2.334, pValue 0.0196
```

**What $p = 0.02$ does *not* mean:** it isn't "a 2% chance that the pages
are equal", and it isn't "98% chance A is better". It's a statement about
the data assuming $H_0$, not about $H_0$ itself. It also says nothing about
whether 1.2 points is worth the engineering cost.

**Two-sided or one-sided?** "Either way" (two-sided) counts big gaps in
both directions, which is the honest default. A one-sided test only counts
one direction. Choose it *before* looking at the data, and only when the
other direction would not change your decision.

## 7. Student's t: why small samples need wider nets

A z-score divides by the *true* spread $\sigma$. In real life you only have
$s$, estimated from the same small sample. With few values, $s$ is often
too small by luck, which makes the ratio look more impressive than it is.
The **t-statistic** has the same shape as a z-score:

$$t = \frac{\bar x - \mu_0}{s/\sqrt n}$$

but it's compared against **Student's t distribution**, a bell with fatter
tails that allows for the extra uncertainty. How fat depends on the
**degrees of freedom**, $\text{df} = n - 1$. (Why minus one? Once you know
the mean, the last deviation is forced, because deviations from the mean
always sum to zero. Only $n - 1$ of them are free.)

```text
df =  1: 95% two-sided cut-off t = 12.706
df =  2: 95% two-sided cut-off t = 4.303
df =  4: 95% two-sided cut-off t = 2.776
df =  9: 95% two-sided cut-off t = 2.262
df = 29: 95% two-sided cut-off t = 2.045
df = 99: 95% two-sided cut-off t = 1.984
df =  ∞: 95% two-sided cut-off     = 1.960 (the normal 1.96)
```

With 2 values you need to go out 12.7 standard errors to be 95% sure; with
100 values the t curve is practically the normal curve.

**Where the name comes from.** William Sealy Gosset worked out this
distribution around 1908 while testing small batches of barley and beer at
the Guinness brewery in Dublin. Guinness didn't want staff publishing under
their own names, so he signed the paper "Student". The letter $t$ was
attached later, when Ronald Fisher reworked the maths.

### One-sample t-test: does this endpoint meet its target?

The target is a mean latency of 120 ms. Twelve measurements:

```text
endpoint ms = [128, 115, 131, 140, 122, 119, 135, 127, 133, 118, 126, 138]
x̄ = 127.67   s = 8.07   s/√n = 2.330   t = 3.290   df = 11   one-sided p (mean > 120) = 0.00360
```

$H_0$: "the true mean is 120". The sample mean is 3.29 standard errors
above it. If $H_0$ were true, that would happen by luck about 0.4% of the
time, so the endpoint is very probably slower than its target.

```dart
oneSampleTTest(endpoint, 120, alternative: TestAlternative.greater);
```

The library computes the t distribution's tail areas from the
**regularised incomplete beta function**, a standard special function
evaluated by a fast-converging continued fraction. You don't need its
details; the tests check it against standard t tables (for example $t = 2$
with 10 df gives a two-sided $p$ of 0.0734).

## 8. Welch's t-test: did the deploy make latency worse?

Now there are two independent samples: twelve requests before a deploy and
twelve after.

```text
before ms = [212, 198, 205, 220, 201, 215, 208, 199, 210, 204, 217, 206]
after ms  = [221, 209, 240, 215, 252, 212, 233, 204, 236, 211, 228, 219]
x̄ before = 207.92 (s = 7.09)   x̄ after = 223.33 (s = 14.55)
t = 3.300   Welch df = 15.94   one-sided p (after worse) = 0.00227   two-sided p = 0.00454
```

The t-statistic is again "difference divided by its standard error":

$$t = \frac{\bar x_{\text{after}} - \bar x_{\text{before}}}{\sqrt{\dfrac{s^2_{\text{after}}}{n_{\text{after}}} + \dfrac{s^2_{\text{before}}}{n_{\text{before}}}}}$$

Under the square root, each group contributes its own squared standard
error, and they add because independent wobbles add as variances (section
4). **Welch's** version doesn't assume both groups have the same spread,
which matters here: after the deploy, latency is both higher *and* twice as
jumpy. The price is a fractional df (15.94 here) from the
Welch–Satterthwaite formula, which the library computes for you. Prefer
Welch's test over the older "equal variances" t-test by default.

```dart
welchTTest(after, before, alternative: TestAlternative.greater); // p = 0.00227
```

## 9. Wrong answers: errors, power and p-hacking

A test is an alarm, and alarms can be wrong in two ways:

| | Nothing really changed | Something really changed |
|---|---|---|
| **alarm** ($p < \alpha$) | **type I error**, false positive (rate $\alpha$) | correct: caught it (rate = power) |
| **no alarm** | correct | **type II error**, false negative (rate $\beta$) |

The threshold $\alpha$ *is* your false-alarm rate: with $\alpha = 0.05$, one
in twenty "nothing changed" comparisons still fires.

**Power** is the chance of catching a real change. It grows with sample
size. The script simulates a real 10 ms slowdown hidden in 25 ms of noise:

```text
no real change, one check at α = 0.05: false alarm rate = 4.8%
20 checks per build, nothing changed: builds with ≥ 1 alarm = 64.4%   formula 1 − 0.95^20 = 64.2%   with Bonferroni (α/20) = 4.9%
real slowdown of 10 ms (σ = 25 ms), n =  10 per group: power = 14.1%
real slowdown of 10 ms (σ = 25 ms), n =  30 per group: power = 33.4%
real slowdown of 10 ms (σ = 25 ms), n = 100 per group: power = 80.6%
```

With 10 requests per side you'd miss this regression six times out of
seven. "No significant difference" from a small test is **not** proof that
nothing changed; it may just mean the test was too weak to see it.

### Multiple comparisons: why your CI alerts are flaky

A performance dashboard checks 20 metrics on every build, each at
$\alpha = 0.05$. Even when nothing changed, the chance that *at least one*
fires is

$$1 - (1 - 0.05)^{20} \approx 64\%$$

so most builds raise a false alarm. The same trap is called **p-hacking**
when it's done to data by hand: try enough metrics, segments or time
windows, and something will cross $p < 0.05$ by luck. Fixes:

- **Bonferroni:** with $m$ checks, use $\alpha/m$ for each. Simple and
  strict (above: 64.4% → 4.9%).
- Decide the metric and the test *before* looking at the results.
- Treat a surprising win as a hypothesis, and re-run the experiment to
  confirm it.

## 10. Chi-square: tests for counts in categories

Some data isn't measurements but **counts in boxes**: HTTP error codes per
region, rolls of a die, browsers per bug report. The question is whether
the counts match what you'd expect.

$$\chi^2 = \sum_{\text{cells}} \frac{(O - E)^2}{E}$$

Decoded, piece by piece:

- $O - E$: how far each box's observed count is from its expected count.
- squared: so gaps above and below both count as surprise.
- divided by $E$: to put each gap on a fair scale. Being 10 off matters a
  lot when you expected 20 and barely at all when you expected 2000.
- $\sum$: total surprise across all boxes.

$\chi$ is the Greek letter chi. The statistic is "chi-squared" because it's
a sum of squared, scaled gaps. Big $\chi^2$ = counts far from expected. The
chi-square distribution says how big $\chi^2$ gets by luck alone, given the
degrees of freedom (the number of boxes that are free to vary once the
totals are fixed).

### Are error codes independent of region?

```text
region   500   502   503   504   (observed counts)
EU      120    45    30    25
US      150    60    35    35
APAC     60    70    25    25
expected if region and code were unrelated:
EU    106.8  56.6  29.1  27.5
US    135.9  72.1  37.1  35.0
APAC   87.4  46.3  23.8  22.5
χ² = 28.88   df = (3 − 1)(4 − 1) = 6   p = 0.000064
```

If region didn't matter, each region would see the overall mix of codes in
proportion to its own size: **expected = row total × column total ÷ grand
total**. APAC has 70 `502`s where about 46 were expected, and the tiny $p$
says that's not luck. Worth checking the APAC gateway. For an $r \times c$
table, df $= (r-1)(c-1)$.

```dart
chiSquareIndependence(table); // statistic 28.88, degreesOfFreedom 6
```

### Is this die fair?

The same test checks a single list of counts against expected proportions
(**goodness of fit**), with df = number of boxes − 1:

```text
fair die,   600 rolls: [109, 96, 119, 102, 86, 88]   χ² = 8.02   p = 0.1551
loaded die, 600 rolls: [80, 89, 109, 88, 91, 143]   χ² = 26.76   p = 0.000064
5% cut-offs: df = 1 → 3.841 (p = 0.0500)   df = 5 → 11.070 (p = 0.0500)
```

Even the fair die's counts look uneven (86 to 119), but a $\chi^2$ of 8.02
with 5 df happens 15% of the time by luck. The loaded die would almost
never do that. Use the same test for "are requests spread evenly across
shards?" or "does the load balancer favour one node?".

```dart
chiSquareGoodnessOfFit(counts, [1, 1, 1, 1, 1, 1]); // weights are rescaled
```

Rule of thumb: the chi-square approximation is reliable when every expected
count is at least 5.

## 11. Permutation test: shuffle the labels

Every test above relies on a formula and some assumptions (roughly bell
shaped data, big enough counts). The **permutation test** needs only a
loop, which makes it the programmer's universal test.

The idea: if the deploy changed nothing, the labels "before" and "after"
are meaningless. So **shuffle them**. Pool all 24 latencies, deal 12 to
each pile at random, and compute the difference in means. Repeat 10,000
times. The p-value is the fraction of random dealings at least as extreme
as the real one:

```dart
final pooled = [...after, ...before];
var extreme = 0;
for (var k = 0; k < 10000; k++) {
  pooled.shuffle(random);
  final gap = mean(pooled.sublist(0, 12)) - mean(pooled.sublist(12));
  if (gap.abs() >= realGap.abs()) extreme++;
}
final p = (extreme + 1) / (10000 + 1);
```

```text
difference in means = 15.42 ms   permutation p (two-sided, 10000 shuffles) = 0.0035   Welch two-sided p = 0.0045
difference in medians = 13.00 ms   permutation p = 0.0025
```

It agrees with Welch's test, without assuming bell-shaped data. And you can
swap in **any statistic**: the median, the p95, a ratio, a custom score.
Simulated "nothing changed" worlds work for all of them. The "+1" on the top
and bottom counts the real labelling as one of the possible dealings, so the
answer is never an impossible $p = 0$.

```dart
permutationTest(after, before, iterations: 10000, random: Random(11));
```

## Why developers care

| You want to… | Tool | Library |
|---|---|---|
| Check whether two metrics are linked | $r$, then plot it | `pearsonCorrelation` |
| Predict cost per extra unit of load | least-squares slope | `linearRegression` |
| Report a benchmark with error bars | $\bar x \pm t\cdot s/\sqrt n$ | `meanConfidenceInterval` |
| Decide whether an A/B test won | two-proportion z-test | `twoProportionZTest` |
| Gate a deploy on a latency regression | Welch's t-test, one-sided | `welchTTest` |
| Check a single service against a target | one-sample t-test | `oneSampleTTest` |
| Spot an error type that clusters in one region | chi-square independence | `chiSquareIndependence` |
| Check load balancing or a random generator | chi-square goodness of fit | `chiSquareGoodnessOfFit` |
| Test any statistic (median, p95) with no assumptions | permutation test | `permutationTest` |
| Stop flaky perf alerts | Bonferroni $\alpha/m$, pre-registered metrics | |
| Get raw tail probabilities | t and $\chi^2$ distributions | `studentTCdf`, `studentTQuantile`, `chiSquarePValue` |

## Exercises

Every numeric answer is printed in section 12 of the companion script.

**1.** A team records deploys per week $x = [1, 2, 3, 4, 5, 6]$ and incidents
that week $y = [3, 5, 4, 7, 8, 9]$. Find the least-squares slope and
intercept, $r$ and $R^2$. Does this show that deploying causes incidents?

<details><summary>Answer</summary>

Slope $= 1.2$, intercept $= 1.8$, $r = 0.9487$, $R^2 = 0.9$. So
$\hat y = 1.8 + 1.2x$: about 1.2 extra incidents per extra deploy. It does
**not** show causation. Busy weeks may bring both more deploys and more
incidents (a confounder: more feature work, more traffic).

</details>

**2.** Request latency has $\sigma = 40$ ms. What is the standard error of
the mean of 100 requests? How many requests do you need for a standard
error of 1 ms?

<details><summary>Answer</summary>

$\text{SE} = 40/\sqrt{100} = 4$ ms. For 1 ms you need $\sqrt n = 40$, so
$n = 1600$: four times less error costs sixteen times the data.

</details>

**3.** Eight CI build times in minutes: $[7.2, 6.8, 7.9, 7.4, 6.5, 8.1, 7.0,
7.3]$. Give a 95% confidence interval for the mean build time.

<details><summary>Answer</summary>

$\bar x = 7.275$, $s = 0.5339$, df $= 7$, $t = 2.365$. Margin
$= 2.365 \times 0.5339/\sqrt 8 = 0.4463$, so the interval is
$[6.829, 7.721]$ minutes.

</details>

**4.** Sign-up page A converts 150 of 2000 visitors, page B 120 of 2000.
Compute $z$ and the two-sided p-value. Is the difference significant at
$\alpha = 0.05$? What would you do next?

<details><summary>Answer</summary>

$z = 1.891$, $p = 0.0587$: not significant at 0.05. That does not prove the
pages are equal. The test may lack power. Run it longer (more visitors)
with the stopping point decided in advance, rather than peeking until it
crosses 0.05.

</details>

**5.** A monitoring system runs 50 independent health checks, each alerting
at $\alpha = 0.01$. On a healthy system, what is the chance of at least one
alert? What per-check threshold does Bonferroni suggest?

<details><summary>Answer</summary>

$1 - 0.99^{50} = 0.3950$, about 40% of the time. Bonferroni: alert only when
$p < 0.01/50 = 0.0002$.

</details>

**6.** A "random" shard picker is called 120 times and the six shards are
chosen $[25, 17, 15, 23, 24, 16]$ times. Is there evidence that it's
uneven?

<details><summary>Answer</summary>

Expected 20 each. $\chi^2 = (25 + 9 + 25 + 9 + 16 + 16)/20 = 5.00$ with
5 df, $p = 0.4159$. Counts like these are very ordinary for a fair picker:
no evidence of bias.

</details>

**7.** Cold-start times in ms with the old runtime $[310, 295, 330, 305,
320]$ and the new one $[280, 300, 270, 290, 285]$. Run Welch's t-test
(two-sided). Why is df not a whole number?

<details><summary>Answer</summary>

$t = 3.443$, df $= 7.73$, $p = 0.0093$: the new runtime is very probably
faster. df is fractional because Welch's test doesn't assume equal spreads;
the Welch–Satterthwaite formula blends the two groups' variances and sizes
into an "effective" df.

</details>

**8.** A permutation test with 9999 shuffles finds 37 shuffles at least as
extreme as the real data. What p-value should you report? With only 999
shuffles, what is the smallest p-value you could ever report, and why does
that matter when using Bonferroni?

<details><summary>Answer</summary>

$p = (37 + 1)/(9999 + 1) = 0.0038$. With 999 shuffles the smallest
possible value is $1/1000 = 0.001$. If Bonferroni asks for
$p < 0.0002$, 999 shuffles can never get there: use more iterations.

</details>

## Recap

1. **Correlation** $r$ measures how well a straight line fits, from $-1$ to
   $1$. It doesn't prove cause, and one outlier or a curve can fool it:
   plot first.
2. **Least squares** picks the line with the smallest sum of squared
   vertical misses. Squares give a smooth bowl with exact formulas, at the
   price of sensitivity to outliers. $R^2$ is the fraction of wobble
   explained.
3. Sample means wobble with **standard error** $\sigma/\sqrt n$: four times
   the data halves the error.
4. A **95% confidence interval** is a net: the method catches the truth 95%
   of the time. It isn't a 95% statement about one interval.
5. A **p-value** is how often a "nothing changed" world looks at least as
   extreme as your data. Simulate it when in doubt.
6. Small samples use **Student's t** (fatter tails, df $= n-1$) instead of
   the normal curve. Use **Welch's** test to compare two groups.
7. $\alpha$ is your false-alarm rate, **power** your hit rate. Many checks
   multiply false alarms: correct with $\alpha/m$.
8. **Chi-square** totals the scaled squared surprise in a table of counts.
9. When no formula fits, **shuffle the labels**: the permutation test works
   for any statistic.
