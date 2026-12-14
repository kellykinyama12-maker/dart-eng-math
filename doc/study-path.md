# How to study this library, step by step

Work through the library in layers. Each page assumes only the ones before
it, and every "from scratch" page has a companion script in `bin/` that
prints every number on the page. Run the script alongside the page.

Roughly 6–10 weeks at an hour a day. See [shortcuts by goal](#shortcuts-by-goal)
if you only need one area.

## Before you start

```sh
cd dart-eng-math
dart pub get
dart test                       # everything should pass
dart run example/example.dart   # a quick tour
```

## How to study each page (same loop every time)

1. **Read "The one-line version" and the symbol table first.** Keep the
   table open while you read.
2. **Run the companion script** next to the page. Every number on the page
   comes from it.
3. **Change one number and predict the output before you rerun it.** This
   step is where most of the learning happens.
4. **Open the matching `lib/*.dart` file** and find the loop that
   implements the formula.
5. **Read the matching test in `test/`** to see the edge cases the author
   worried about.
6. **Write one small thing of your own**, such as a 5-line function using
   the idea.

## Stage 1: Learn to read the symbols (1–2 days)

| Read | Run |
|---|---|
| [maths-notation.md](maths-notation.md): the single most useful page; it makes everything after it readable | `dart run bin/notation_intuition.dart` |
| [logic-and-sets.md](logic-and-sets.md): ∧ ∨ → ∀ ∃ ∈ ∪ as code | `dart run bin/logic_intuition.dart` |
| "Library conventions" in [README.md](README.md#library-conventions): coefficient lists highest power first, roots always `Complex` | — |

## Stage 2: Counting and integers, no calculus (3–4 days)

| Read | Run |
|---|---|
| [binomial-from-scratch.md](binomial-from-scratch.md) → [binomial-theorem.md](binomial-theorem.md) → [binomial-applications.md](binomial-applications.md) | `dart run bin/binomial_intuition.dart` |
| [modular-arithmetic.md](modular-arithmetic.md) → [number-theory.md](number-theory.md) → [codes.md](codes.md) | `dart run bin/modular_intuition.dart` |
| [logic.md](logic.md), [graphs.md](graphs.md) | `dart run bin/discrete_example.dart` |

**Exercise:** implement Luhn and toy RSA yourself, then compare with the
library's versions.

## Stage 3: Numbers and equations (2–3 days)

| Read | Run |
|---|---|
| [complex-numbers.md](complex-numbers.md) → [equations.md](equations.md) → [root-finding.md](root-finding.md) | `dart run bin/equations_example.dart` |

**Exercise:** use bisection to find the highest load that still meets a
latency target.

## Stage 4: Calculus, the core (1–2 weeks; go slowly)

Read these in order. Every later stage depends on this one.

| Read | Run |
|---|---|
| 1. [limits.md](limits.md) | `dart run bin/limits_intuition.dart` |
| 2. [derivatives.md](derivatives.md) | — |
| 3. [fundamental-theorem.md](fundamental-theorem.md) | `dart run bin/fundamental_theorem_intuition.dart` |
| 4. [integration.md](integration.md) | `dart run bin/integration_intuition.dart` |
| 5. [calculus.md](calculus.md): symbolic differentiation, autodiff, backprop | `dart run bin/calculus_example.dart` |
| 6. [numerical-calculus.md](numerical-calculus.md) | `dart run bin/modules_example.dart` |

**Exercise:** integrate a requests-per-second metric to get a total, then
fit a line with gradient descent.

## Stage 5: Series and Euler (4–5 days)

| Read | Run |
|---|---|
| ["Where power series come from"](series.md#where-power-series-come-from-the-intuition) in series.md, including where the polynomial form comes from | `dart run bin/power_series_intuition.dart` |
| [euler-formula.md](euler-formula.md) | `dart run bin/euler_formula_intuition.dart` |
| The rest of [series.md](series.md) | `dart run bin/series_laplace_example.dart` |

**Exercise:** write your own `sin(x)` using range reduction plus 6 terms of
the series, and measure its error against `math.sin`.

## Stage 6: Signals and systems (1–2 weeks)

| Read | Run |
|---|---|
| 1. [fourier-series.md](fourier-series.md) | `dart run bin/fourier_series_intuition.dart` |
| 2. [fourier-transform.md](fourier-transform.md) | `dart run bin/fourier_transform_intuition.dart` |
| 3. [fourier.md](fourier.md): FFT, convolution | `dart run bin/modules_example.dart` |
| 4. [laplace-transform.md](laplace-transform.md) | `dart run bin/laplace_intuition.dart` |
| 5. [laplace.md](laplace.md) | `dart run bin/series_laplace_example.dart` |

**Exercise:** find the daily cycle in fake hourly traffic, and check
whether a spring's settings make it stable.

## Stage 7: Data and matrices (1 week)

This stage doesn't need calculus, so you can run it in parallel with any
stage from Stage 2 onwards.

| Read | Run |
|---|---|
| [statistics-from-scratch.md](statistics-from-scratch.md) → [statistics.md](statistics.md) | `dart run bin/statistics_intuition.dart` |
| [linear-algebra-from-scratch.md](linear-algebra-from-scratch.md) → [linear-algebra.md](linear-algebra.md) → [markov-chains.md](markov-chains.md) | `dart run bin/linear_algebra_intuition.dart` |
| [interpolation.md](interpolation.md) | `dart run bin/discrete_example.dart` |

## Stage 8: Apply it

- [cs-examples.md](cs-examples.md) has 18 real scenarios
  (`dart run bin/cs_examples.dart`). Try each one yourself before reading
  the solution.
- [engineering-math-for-cs.md](engineering-math-for-cs.md) is your ongoing
  reference sheet.
- The free textbooks in [references/](../references/README.md) are for
  going deeper on any one topic.

## Shortcuts by goal

| Goal | Minimum route |
|---|---|
| ML / AI | Stage 1 → [limits](limits.md) → [derivatives](derivatives.md) → [calculus](calculus.md) (autodiff) → [statistics](statistics-from-scratch.md) → [linear algebra](linear-algebra-from-scratch.md) |
| Backend / SRE | Stage 1 → [fundamental theorem](fundamental-theorem.md) → [integration](integration.md) → [statistics](statistics-from-scratch.md) → [Fourier](fourier.md) (seasonality) → [Laplace](laplace-transform.md) (autoscaler stability) |
| Security / crypto | Stage 1 → [modular arithmetic](modular-arithmetic.md) → [number theory](number-theory.md) → [codes](codes.md) |
| Games / graphics | Stage 1 → [complex numbers](complex-numbers.md) → [Euler](euler-formula.md) → [linear algebra](linear-algebra-from-scratch.md) → [interpolation](interpolation.md) → [numerical calculus](numerical-calculus.md) |
| Audio / signals | Stage 1 → [series](series.md) → [Euler](euler-formula.md) → the Fourier pages → [Laplace](laplace-transform.md) |

## Tips

- **Don't skip the from-scratch pages** even if the API page looks shorter.
  The API pages assume you already know the symbols.
- **Any stage can wait for 2–3 days.** Calculus (Stage 4) is the exception:
  do it in order, because every later stage depends on it.
- **Keep a "symbols I learned" list** and check it against the cheat sheet
  in [maths-notation.md](maths-notation.md).
