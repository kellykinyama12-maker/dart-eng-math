# Boolean logic

Source: [lib/logic.dart](../lib/logic.dart) ·
Tour: [bin/discrete_example.dart](../bin/discrete_example.dart) ·
Laws and notation: [engineering-math-for-cs.md](engineering-math-for-cs.md#2-boolean-algebra-and-logic)

> New to ∧, ∨, ¬, → or set symbols? Start with
> [logic-and-sets.md](logic-and-sets.md).

Every `if` statement is Boolean algebra. This module treats a condition as a
function you can **enumerate, compare and simplify**, which is useful for
refactoring permission checks, feature-flag rules and validation logic
safely.

## Conditions as functions

```dart
// typedef BoolFunction = bool Function(Map<String, bool> values);
bool canEdit(Map<String, bool> v) =>
    v['admin']! || (v['owner']! && !v['locked']!);
```

With $n$ variables there are $2^n$ possible inputs, so every question below
can be answered **exhaustively** by checking them all. That is practical up
to the 16-variable limit (65,536 rows), which is far more flags than any
readable condition should have.

## Truth tables: `truthTable`, `formatTruthTable`, `minterms`

```dart
print(formatTruthTable(['admin', 'owner', 'locked'], canEdit, output: 'allow'));
```

Rows run in binary-counting order, with the first variable as the most
significant bit. `minterms` returns the row numbers where the function is
true, the compact form the simplifier works on.

Use the printed table in code review and design docs: it's an exhaustive
spec that non-programmers can check.

## Verifying refactors: `areEquivalent`, `findCounterexample`

```dart
findCounterexample(['a', 'b'],
    (v) => !(v['a']! && v['b']!),   // original
    (v) => !v['a']! && !v['b']!);   // "refactor"
// {a: false, b: true}: the refactor is wrong. De Morgan says !a || !b.
```

This is **exhaustive property-based testing** for conditions. Put it in a
unit test whenever you restructure complex logic, and the counterexample
tells you exactly which input broke.

## Satisfiability: `satisfy`, `isTautology`

- `satisfy(vars, f)` returns an input that makes `f` true, or `null` if none
  exists. A `null` means **dead code**: the branch can never run.
- `isTautology(vars, f)` returns true if `f` is always true, which means the
  check is **redundant**.

Real SAT solvers (used in package version resolution, hardware verification
and test generation) answer the same question for millions of variables with
clever search. Brute force is fine for a single condition.

## Simplification: `simplifyBoolean` (Quine–McCluskey)

```dart
simplifyBoolean(['admin', 'owner', 'locked'], messyRule);
// admin || (owner && !locked)
simplifyBoolean(vars, f, style: BooleanStyle.math); // admin + owner·¬locked
```

It produces a minimal (or near-minimal) **sum of products**: an OR of ANDs,
using as few terms and literals as it can find. The method is the
algorithmic version of a Karnaugh map:

1. **Start from minterms.** Each true row is a term using every variable,
   for example `a && !b && c` = row `101`.
2. **Merge neighbours.** Two terms that differ in exactly one variable
   combine, and that variable drops out: `101` + `111` → `1-1`
   (`a && c`). Repeat until nothing merges. Terms that never merged are
   **prime implicants**.
3. **Cover.** Take every *essential* prime (the only one covering some
   row), then greedily add primes covering the most remaining rows.

**Complexity:** exponential in the number of variables (the problem is
NP-hard in general). It's instant for the 2–8 flags typical in application
code.

**Using the output:** the result is a valid Dart expression with explicit
parentheses. Check it with `areEquivalent` before replacing the original
(the module's tests do exactly this).

## Laws worth remembering

| Law | Code form | Typical refactor |
|---|---|---|
| De Morgan | `!(a && b) == !a \|\| !b` | inverting a guard clause |
| Absorption | `a \|\| (a && b) == a` | removing a redundant inner check |
| Combining | `(a && b) \|\| (a && !b) == a` | the variable `b` was irrelevant |
| Consensus | `(a && b) \|\| (!a && c) \|\| (b && c)` drops `(b && c)` | removing a covered case |

`simplifyBoolean` applies all of these automatically.
