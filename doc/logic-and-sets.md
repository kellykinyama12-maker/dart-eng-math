# Logic and set symbols from scratch

Runnable companion: [bin/logic_intuition.dart](../bin/logic_intuition.dart)
(every number on this page is printed by it) ·
Related: [logic.md](logic.md) (library API: truth tables, equivalence,
simplification),
[engineering-math-for-cs.md](engineering-math-for-cs.md#2-boolean-algebra-and-logic)
(laws and notation),
[binomial-theorem.md](binomial-theorem.md#ncrn-k-counting-subsets)
(counting subsets),
[cs-examples.md](cs-examples.md#16-test-planning-feature-flag-combinations)
(feature-flag combinations)

No maths is assumed. By the end, this line should read like code:

$$\neg\,\forall x\in S:\ p(x) \;\Longleftrightarrow\; \exists x\in S:\ \neg p(x)$$

It says `!s.every(p) == s.any((x) => !p(x))`: "not all of them pass" means
"at least one of them fails".

```sh
dart run bin/logic_intuition.dart
```

## The one-line version

**Logic symbols are boolean operators with unusual shapes** ($\land$ is
`&&`, $\lor$ is `||`, $\neg$ is `!`), and **set symbols are the methods on
Dart's `Set`** ($\in$ is `contains`, $\cup$ is `union`, $\cap$ is
`intersection`).

They are two views of one idea. A set can be described as "every item for
which some condition is true". So `&&` on conditions is $\cap$ on sets,
`||` is $\cup$, and `!` is "everything else". A SQL `WHERE` clause, a
feature-flag rule and a permissions bitmask are all the same thing.

## Symbol cheat sheet

| Symbol | Plain meaning | In code |
|---|---|---|
| $p, q, r$ | a **proposition**: a statement that is true or false | a `bool` |
| $\neg p$ | not $p$ | `!p` |
| $p \land q$ | $p$ and $q$: both are true | `p && q` |
| $p \lor q$ | $p$ or $q$: at least one is true (both counts) | `p \|\| q` |
| $p \oplus q$ | exclusive or: exactly one is true | `p != q`, `p ^ q` |
| $p \to q$ | "implies": if $p$ then $q$ | `!p \|\| q` |
| $p \leftrightarrow q$ | "if and only if": both the same | `p == q` |
| $\equiv$, $\Leftrightarrow$ | "means the same as", for every input | `areEquivalent(...)` |
| $\forall x: p(x)$ | for all $x$, $p(x)$ is true | `xs.every(p)` |
| $\exists x: p(x)$ | there exists an $x$ with $p(x)$ true | `xs.any(p)` |
| $\{\dots\}$ | a set: distinct items, no order | `{1, 2, 3}` |
| $x \in A$ | $x$ is a member of $A$ | `a.contains(x)` |
| $x \notin A$ | $x$ is not a member of $A$ | `!a.contains(x)` |
| $A \subseteq B$ | every item of $A$ is also in $B$ | `b.containsAll(a)` |
| $A \cup B$ | union: in $A$ or $B$ (or both) | `a.union(b)` |
| $A \cap B$ | intersection: in both | `a.intersection(b)` |
| $A \setminus B$, $A - B$ | difference: in $A$ but not in $B$ | `a.difference(b)` |
| $A^c$, $\overline{A}$ | complement: everything (in $U$) not in $A$ | `universe.difference(a)` |
| $U$ | the universe: everything under discussion | all users, all rows |
| $\emptyset$ | the empty set | `<T>{}` |
| $\lvert A\rvert$ | size of $A$ | `a.length` |
| $\mathcal{P}(S)$ | power set: every subset of $S$ | bitmask loop (section 10) |
| $A \times B$ | Cartesian product: every pair $(a, b)$ | nested loops, `CROSS JOIN` |
| $\{x \in U : p(x)\}$ | "the $x$ in $U$ such that $p(x)$" | `universe.where(p).toSet()` |

### Where the shapes come from

- $\lor$ is a stylised **v**, from the Latin *vel*, "or". Latin had two
  words for "or". *Vel* meant "one or the other or both", the **inclusive
  or**. That is exactly what `||` does.
- $\land$ is $\lor$ turned upside down, because "and" is the mirror image
  of "or" (De Morgan's laws in section 6 make that precise). A handy
  memory aid: it is the partner of *vel*, the Latin *et*, "and".
- $\neg$ looks like a minus sign with a hook: "take the opposite".
- $\oplus$ is a plus in a circle. Xor is addition where $1 + 1$ wraps
  round to $0$ (adding bits without the carry).
- $\to$ points from the condition to what must follow.
  $\leftrightarrow$ points both ways: each implies the other.
- $\forall$ is an upside-down **A**, for **A**ll. $\exists$ is a backwards
  **E**, for **E**xists.
- $\in$ is a Greek epsilon, $\varepsilon$, for *est* / *ἐστί*, "is":
  $x \in A$ reads "$x$ is (one of the) $A$".
- $\cup$ is a cup that collects everything from both sets; $\cap$ is the
  same cup upside down, covering only the overlap.
- $\subseteq$ is shaped like $\le$: "smaller than or equal to", for sets.
- $\emptyset$ comes from the Scandinavian letter **Ø**: a zero with a
  slash.
- $\mathcal{P}$ is a curly **P** for **p**ower set. $\times$ is
  multiplication, because $\lvert A\times B\rvert = \lvert A\rvert\cdot\lvert B\rvert$.

## 1. Not, and, or

A **proposition** is a statement that is either true or false, like "the
user is an admin". In code it is a `bool`. Write 1 for true and 0 for
false. The three basic operators are defined by listing every case:

```text
p | ¬p
------
0 | 1
1 | 0

p | q | p ∧ q
-------------
0 | 0 | 0
0 | 1 | 0
1 | 0 | 0
1 | 1 | 1

p | q | p ∨ q
-------------
0 | 0 | 0
0 | 1 | 1
1 | 0 | 1
1 | 1 | 1
```

These are **truth tables**. The library prints them for any condition:

```dart
print(formatTruthTable(['p', 'q'], (v) => v['p']! && v['q']!, output: 'p ∧ q'));
```

Note the last row of $p \lor q$: both true gives true. Everyday English
"soup or salad?" usually means one, not both. Logic's $\lor$ never means
that. The "one but not both" version has its own symbol (section 3).

## 2. A truth table is a loop over $2^n$ inputs

Each input is true or false: 2 choices. With $n$ inputs there are
$2 \times 2 \times \dots \times 2 = 2^n$ combinations. To visit them all,
count from $0$ to $2^n - 1$ in binary and read each bit as one input:

```dart
for (var row = 0; row < 1 << 3; row++) {   // 1 << 3 is 2^3 = 8
  final a = (row >> 2) & 1 == 1;
  final b = (row >> 1) & 1 == 1;
  final c = row & 1 == 1;
}
```

```text
row 0 = 000  ->  a = 0, b = 0, c = 0
row 1 = 001  ->  a = 0, b = 0, c = 1
row 2 = 010  ->  a = 0, b = 1, c = 0
row 3 = 011  ->  a = 0, b = 1, c = 1
row 4 = 100  ->  a = 1, b = 0, c = 0
row 5 = 101  ->  a = 1, b = 0, c = 1
row 6 = 110  ->  a = 1, b = 1, c = 0
row 7 = 111  ->  a = 1, b = 1, c = 1
n =  1 inputs -> 2^n = 2 rows
n =  2 inputs -> 2^n = 4 rows
n =  3 inputs -> 2^n = 8 rows
n =  4 inputs -> 2^n = 16 rows
n = 10 inputs -> 2^n = 1024 rows
n = 16 inputs -> 2^n = 65536 rows
truthTable(majority) has 8 rows; true on rows minterms = [3, 5, 6, 7]
```

`truthTable` and `minterms` run this exact loop. `minterms` lists the row
numbers where the condition is true; here "at least two of a, b, c" is
true on rows `011`, `101`, `110` and `111`.

This is the key trick of the whole page: **a condition on a few booleans
can be checked completely, by trying every input.** No cleverness needed.

## 3. Xor ($\oplus$) is `!=`, iff ($\leftrightarrow$) is `==`

$p \oplus q$, "exclusive or", is true when **exactly one** is true. That is
the same as "they differ", so it is `p != q` (or `p ^ q` on bools).

$p \leftrightarrow q$, "$p$ if and only if $q$" (often written **iff**), is
true when they are **the same**: `p == q`.

```text
p | q | p ⊕ q
-------------
0 | 0 | 0
0 | 1 | 1
1 | 0 | 1
1 | 1 | 0

p | q | p ↔ q
-------------
0 | 0 | 1
0 | 1 | 0
1 | 0 | 0
1 | 1 | 1
p ⊕ q same as p != q?  true
p ↔ q same as ¬(p ⊕ q)?  true
```

Each column is the other one flipped. `areEquivalent` checks claims like
these by trying every row (see [logic.md](logic.md#verifying-refactors-areequivalent-findcounterexample)).

## 4. Implies ($\to$): a contract

$p \to q$ reads "if $p$ then $q$", or "$p$ implies $q$". Its truth table
surprises almost everyone:

```text
p | q | p → q
-------------
0 | 0 | 1
0 | 1 | 1
1 | 0 | 0
1 | 1 | 1
```

Why is "false implies anything" true? Read $p \to q$ as a **contract**, or
a precondition in an API doc:

> If the request is authenticated, then it is logged.

Ask "which request breaks this promise?" for each case:

```text
r1: authenticated = true   logged = true   contract kept
r2: authenticated = true   logged = false  contract BROKEN
r3: authenticated = false  logged = true   contract kept
r4: authenticated = false  logged = false  contract kept
```

Only `r2` breaks it: authenticated but not logged. The contract says
nothing about unauthenticated requests, so `r3` and `r4` can't violate it.
$p \to q$ is not a claim that $p$ happens, or that $q$ is *caused* by $p$.
It's only "never $p$ without $q$". In code:

$$p \to q \;\equiv\; \neg p \lor q$$

```dart
bool implies(bool p, bool q) => !p || q;
assert(implies(request.authenticated, request.logged)); // a contract check
```

Two related statements are easy to confuse:

```text
p → q equivalent to ¬q → ¬p (contrapositive)?  true
p → q equivalent to q → p (converse)?  false   counterexample: {p: false, q: true}
p ↔ q equivalent to (p → q) ∧ (q → p)?  true
```

- The **contrapositive** $\neg q \to \neg p$ ("if it wasn't logged, it
  wasn't authenticated") means the same thing.
- The **converse** $q \to p$ ("if it was logged, it was authenticated") is
  a different rule: a logged, unauthenticated request breaks it.
- **Iff** is implication in both directions. That's why its arrow has two
  heads.

## 5. Tautology, contradiction, dead code

- A **tautology** is true on every row. As an `if` condition it's
  redundant.
- A **contradiction** is false on every row. The branch is **dead code**:
  it can never run.

```text
p ∨ ¬p is a tautology?  true
p ∧ ¬p satisfiable?  satisfy -> null   (null = contradiction)
if (isGuest && isAdmin && !(isGuest || isStaff)) can run?  satisfy -> null
```

`isTautology` checks every row. `satisfy` returns an input that makes the
condition true, or `null` if there is none. The last condition needs
`isGuest` to be true and, inside the `!(...)`, false at the same time, so
that branch is dead. (More in [logic.md](logic.md#satisfiability-satisfy-istautology).)

## 6. De Morgan's laws

Augustus De Morgan wrote down the two rules for pushing a "not" inside
brackets:

$$\neg(p \land q) \equiv \neg p \lor \neg q \qquad\qquad \neg(p \lor q) \equiv \neg p \land \neg q$$

In code: **move the `!` inside, and swap `&&` with `||`.** "Not (both)"
means "at least one isn't". "Not (either)" means "neither". The truth
table proves both laws, row by row:

```text
p | q | ¬(p ∧ q) | ¬p ∨ ¬q | ¬(p ∨ q) | ¬p ∧ ¬q
0 | 0 |    1     |    1    |    1     |    1
0 | 1 |    1     |    1    |    0     |    0
1 | 0 |    1     |    1    |    0     |    0
1 | 1 |    0     |    0    |    0     |    0
wrong refactor !(p && q) -> !p && !q, counterexample: {p: false, q: true}
```

The classic bug is moving the `!` inside without swapping the operator.
`findCounterexample` names the exact input that breaks it.

### Simplifying an if-condition

Negated guard clauses pile up during refactors:

```dart
if (!(!loggedIn || banned) && !(banned || readOnly)) save();
```

Apply De Morgan to each bracket. $\neg(\neg L \lor B) = L \land \neg B$
and $\neg(B \lor R) = \neg B \land \neg R$. Together:
$L \land \neg B \land \neg B \land \neg R$, and saying "not banned" twice
is the same as once. `simplifyBoolean` does this for you, and
`areEquivalent` proves the rewrite safe:

```text
if (!(!loggedIn || banned) && !(banned || readOnly)) save();
simplified: if (loggedIn && !banned && !readOnly) save();
equivalent? true
```

## 7. Distributivity and short-circuit evaluation

$\land$ spreads over $\lor$, just as $\times$ spreads over $+$ in
$a(b + c) = ab + ac$. Unlike ordinary arithmetic, it also works the other
way round:

$$p \land (q \lor r) \equiv (p \land q) \lor (p \land r) \qquad p \lor (q \land r) \equiv (p \lor q) \land (p \lor r)$$

```text
p ∧ (q ∨ r) = (p ∧ q) ∨ (p ∧ r)?  true
p ∨ (q ∧ r) = (p ∨ q) ∧ (p ∨ r)?  true
simplifyBoolean(p && (q || r)) = (p && q) || (p && r)
```

`simplifyBoolean` always answers as an OR of ANDs, so it distributes for
you.

In logic, $p \land q$ and $q \land p$ mean the same thing. **In code, order
matters for cost.** `&&` stops as soon as the left side is false, and `||`
stops as soon as the left side is true. This is **short-circuit
evaluation**. The script checks 1,000 users with a cheap `isAdmin` flag and
an expensive check:

```text
expensive && isAdmin: allowed 11, expensive calls 1000
isAdmin && expensive: allowed 11, expensive calls 18
```

Same answer, 18 expensive calls instead of 1,000. Put the cheap test, or
the one most likely to decide the result, first. Short-circuiting also
makes guards like `user != null && user.isAdmin` safe: the right side
never runs on `null`.

## 8. For all ($\forall$) and there exists ($\exists$)

$\forall x: p(x)$ means "for every $x$, $p(x)$ is true". $\exists x: p(x)$
means "there is at least one $x$ with $p(x)$ true". Often the collection
is written in: $\forall x \in S$.

$$\forall x\in S: p(x) \;\to\; \texttt{s.every(p)} \qquad \exists x\in S: p(x) \;\to\; \texttt{s.any(p)}$$

$\forall$ is a big $\land$ over the whole list, and $\exists$ is a big
$\lor$. So De Morgan applies, and a $\neg$ in front **flips the
quantifier and moves inside**:

$$\neg\forall x: p(x) \equiv \exists x: \neg p(x) \qquad \neg\exists x: p(x) \equiv \forall x: \neg p(x)$$

"Not every request was fast" means "some request was slow". "No request
was fast" means "every request was slow".

```text
latencies = [120, 85, 340, 95, 60], p(x) = x < 200
∀x: p(x)   every(fast)            = false
∃x: p(x)   any(fast)              = true
¬∀x: p(x)  !every(fast)           = true   ∃x: ¬p(x)  any((x) => !fast(x))   = true
¬∃x: p(x)  !any(fast)             = false  ∀x: ¬p(x)  every((x) => !fast(x)) = false
witness for ∃x: ¬p(x): 340
empty list: every(fast) = true, any(fast) = false
¬∀ = ∃¬ checked on 448 bool lists: holds on 448
```

Two things to notice:

- To prove "not all are fast", you only need **one witness**: 340 ms.
  That's what a failing test case is.
- On an **empty list**, `every` is true and `any` is false. "All zero
  requests were fast" has no counterexample, so it holds. This is the same
  "false implies anything" from section 4:
  $\forall x: (x \in S \to p(x))$ with nothing in $S$.

## 9. Sets

A **set** is a collection of distinct items. Order and repeats don't
matter, so $\{1, 1, 2\} = \{2, 1\}$. Dart's `Set` behaves the same way:

```text
U = {ana, ben, cat, dev, eve, fay}
B = beta = {ana, ben, cat}   P = paying = {cat, dev, eve}
'ana' ∈ B: true   'dev' ∉ B: true
clicks = [1, 1, 2, 2, 2]   clicks.toSet() = {1, 2}
{'cat'} ⊆ B: true   B ⊆ U: true   B ⊆ P: false
B ∪ P = {ana, ben, cat, dev, eve}
B ∩ P = {cat}
B ∖ P = {ana, ben}
P ∖ B = {dev, eve}
Bᶜ = U ∖ B = {dev, eve, fay}
B ∩ {'zed'} = {} = ∅   |∅| = 0   isEmpty: true   ∅ ⊆ B: true
|U| = 6  |B| = 3  |P| = 3  |B ∪ P| = 5  |B ∩ P| = 1
```

```dart
final beta = {'ana', 'ben', 'cat'};
final paying = {'cat', 'dev', 'eve'};
beta.contains('ana');          // 'ana' ∈ B
paying.containsAll(beta);      // B ⊆ P
beta.union(paying);            // B ∪ P
beta.intersection(paying);     // B ∩ P
beta.difference(paying);       // B ∖ P
universe.difference(beta);     // Bᶜ
```

- $\in$ is about **one item**; $\subseteq$ is about a **whole set**. Note
  the direction: $A \subseteq B$ is `b.containsAll(a)`.
- Difference is not symmetric: $B \setminus P \ne P \setminus B$.
- The **complement** only makes sense relative to a **universe** $U$,
  "everything we're talking about": all users, all rows of the table.
- $\emptyset \subseteq A$ for every $A$: the empty set has no member that
  could be missing from $A$. It's the empty-list `every` from section 8
  again.

## 10. The power set $\mathcal{P}(S)$

The **power set** $\mathcal{P}(S)$ is the set of **all subsets** of $S$,
including $\emptyset$ and $S$ itself. Each item is either in or out of a
subset, 2 choices per item, so

$$\lvert\mathcal{P}(S)\rvert = 2^{\lvert S\rvert}$$

Section 2's bitmask loop enumerates it. Bit $i$ set means "item $i$ is
in":

```dart
for (var mask = 0; mask < 1 << items.length; mask++) {
  final subset = [
    for (var i = 0; i < items.length; i++)
      if ((mask >> i) & 1 == 1) items[i],
  ];
}
```

```text
mask 000 -> ∅
mask 001 -> {cheese}
mask 010 -> {ham}
mask 011 -> {cheese, ham}
mask 100 -> {olives}
mask 101 -> {cheese, olives}
mask 110 -> {ham, olives}
mask 111 -> {cheese, ham, olives}
|𝒫(S)| = 8 = 2^3
10 feature flags: 2^10 = 1024 combinations; by number switched on (nCr): [1, 10, 45, 120, 210, 252, 210, 120, 45, 10, 1]
```

A truth table and a power set are the same list: a row of a truth table
is "the set of inputs that are true". With 10 feature flags there are
1,024 possible configurations. `nCr(10, k)` counts those with exactly $k$
flags on, and the counts add up to 1,024 (see
[binomial-theorem.md](binomial-theorem.md#ncrn-k-counting-subsets)).

## 11. The Cartesian product $A \times B$

$A \times B$ is the set of every **pair** $(a, b)$ with $a \in A$ and
$b \in B$. It's named after René Descartes, whose $(x, y)$ grid is
$\mathbb{R} \times \mathbb{R}$. In code it's a nested loop; in SQL it's a
`CROSS JOIN`:

```dart
final matrix = [
  for (final b in browsers)
    for (final s in screens) (b, s),
];
```

```text
(chrome, mobile)
(chrome, desktop)
(firefox, mobile)
(firefox, desktop)
(safari, mobile)
(safari, desktop)
|A × B| = 6 = 3 · 2
```

$\lvert A\times B\rvert = \lvert A\rvert\cdot\lvert B\rvert$, which is
where the $\times$ symbol comes from. A CI test matrix is a Cartesian
product, and so is an accidental `JOIN` without an `ON` clause: two
10,000-row tables give 100,000,000 rows.

## 12. Venn diagrams and inclusion–exclusion

A **Venn diagram** draws each set as a circle (boxes here) inside the universe
$U$). Overlaps are intersections:

```
U (everyone)
     ┌─────── M ───────┐
     │                 │
     │  only M   ┌─────┼──────── S ───┐
     │           │ M∩S │              │
     └───────────┼─────┘    only S    │
                 │                    │
                 └────────────────────┘
   neither: outside both boxes
```

Suppose you want the number of users in **either** of two segments,
mobile ($M$) or subscribed ($S$). Adding the two counts counts the overlap
twice, so subtract it once:

$$\lvert M \cup S\rvert = \lvert M\rvert + \lvert S\rvert - \lvert M \cap S\rvert$$

```text
|M| = 4486 mobile users   |S| = 2925 subscribers   |M ∩ S| = 1333 both
|M| + |S| = 7411  (overlap counted twice)   |M| + |S| − |M ∩ S| = 6078   actual |M ∪ S| = 6078
only M: 3153   only S: 1592   both: 1333   neither: 3922
three segments: 4486 + 2925 + 2508 − 1333 − 1134 − 729 + 338 = 7061   actual |M ∪ S ∪ E| = 7061
fraction in M or S: 0.6078   if independent: 1 − (1 − 0.45)(1 − 0.30) = 0.6150
```

This is **inclusion–exclusion**. With three segments (adding Europe, $E$):
add the singles, subtract the pairs, add back the triple, because the
centre was added three times and subtracted three times. It's how you
combine segment counts from an analytics dashboard without double
counting. The last line is the same rule for probabilities,
$P(M \cup S) = P(M) + P(S) - P(M \cap S)$, using the 45% and 30% rates the
script generated the users with.

## 13. Logic, sets, SQL and bitmasks are one idea

Write the set of users matching a condition as $\{x \in U : p(x)\}$, "the
$x$ in $U$ such that $p(x)$". Then every logic operator has a set twin:

| Logic | Set | SQL | Dart | Bitmask |
|---|---|---|---|---|
| $p \land q$ | $P \cap Q$ | `WHERE p AND q` | `where((x) => p(x) && q(x))` | `a & b` |
| $p \lor q$ | $P \cup Q$ | `WHERE p OR q` | `where((x) => p(x) \|\| q(x))` | `a \| b` |
| $\neg p$ | $P^c$ | `WHERE NOT p` | `where((x) => !p(x))` | `~a` |
| $p \land \neg q$ | $P \setminus Q$ | `WHERE p AND NOT q` | `a.difference(b)` | `a & ~b` |
| $p \oplus q$ | symmetric difference | `WHERE p <> q` | `p(x) != q(x)` | `a ^ b` |
| $\forall x: p(x) \to q(x)$ | $P \subseteq Q$ | no rows in `p AND NOT q` | `q.containsAll(p)` | `(a & b) == a` |
| false, true | $\emptyset$, $U$ | `WHERE FALSE`, no `WHERE` | `{}`, `universe` | `0`, all ones |

```text
WHERE mobile AND subscribed: 1333   M ∩ S: 1333
WHERE mobile OR subscribed:  6078   M ∪ S: 6078
WHERE NOT mobile:            5514   Mᶜ: 5514
every u: (u ∈ M ∩ S) → (u ∈ M) is true   M ∩ S ⊆ M is true
```

So De Morgan's laws hold for sets too:
$(A \cap B)^c = A^c \cup B^c$. "Users not in both segments" are "users
missing from at least one".

A **bitmask** is a tiny set: one bit per possible item. Permission flags
are the standard example:

```dart
const read = 1, write = 2, delete = 4, admin = 8;
final editor = read | write;
final canEdit = (editor & need) == need; // need ⊆ editor
```

```text
editor              = 0011 {read, write}
moderator           = 0101 {read, delete}
editor | moderator  = 0111 {read, write, delete}   (∪)
editor & moderator  = 0001 {read}   (∩)
editor & ~moderator = 0010 {write}   (∖)
need 0011 {read, write} ⊆ editor? true   ⊆ moderator? false
```

Unix file modes (`chmod 755`) and network flags such as TCP's SYN/ACK bits
work the same way.

## Why developers care

| Where | Symbols in disguise | Tool on this page |
|---|---|---|
| Refactoring `if` conditions | $\neg$, $\land$, $\lor$, De Morgan | `areEquivalent`, `simplifyBoolean` |
| Finding unreachable branches | contradiction | `satisfy` returns `null` |
| API contracts, `assert`, preconditions | $p \to q$ | `assert(!p \|\| q)` |
| Tests and monitoring ("all requests < 200 ms") | $\forall$, $\exists$, a witness | `every`, `any`, `firstWhere` |
| SQL `WHERE`, search filters | $\cap$, $\cup$, complement | `where`, `Set` methods |
| Feature flags, A/B segments | $\cap$, $\lvert A \cup B\rvert$ | inclusion–exclusion |
| Permissions, Unix modes | bitmasks as sets, $\subseteq$ | `&`, `\|`, `~` |
| Test matrices, config combinations | $A \times B$, $\mathcal{P}(S)$, $2^n$ | nested loops, bitmask loop |

## Exercises

Every computed answer is printed in section 14 of the script.

1. A condition reads five feature flags `a` to `e` but only tests
   `a && b`. How many rows does its full truth table have, and on how
   many of them is it true?

   <details><summary>Answer</summary>

   Five booleans give $2^5$ rows. Fixing `a` and `b` to true leaves the
   other three free: $2^3$ rows.

   ```text
   Ex 1: rows = 32, rows where a && b = 8
   ```

   </details>

2. A payment rule says "amount > 1000 $\to$ two-factor auth was used".
   Which of these payments break it: p1 (250, no 2FA), p2 (1800, 2FA),
   p3 (4200, no 2FA), p4 (90, 2FA), p5 (1000, no 2FA)?

   <details><summary>Answer</summary>

   Only a true left side with a false right side breaks an implication.
   p1, p4 and p5 are not over 1000 (1000 is not $> 1000$), so they promise
   nothing; p2 keeps the promise.

   ```text
   Ex 2: payments breaking (amount > 1000) → twoFactor: [p3]
   ```

   </details>

3. Clean up `if (!(expired || !verified))`. A colleague suggests
   `!expired || verified`. Is that right?

   <details><summary>Answer</summary>

   De Morgan: push the `!` in, flip `||` to `&&`, and cancel the double
   negation. The colleague forgot to flip the operator; an unverified,
   unexpired token shows the difference.

   ```text
   Ex 3: simplified: !expired && verified   same as !expired && verified? true   same as !expired || verified? false, counterexample {expired: false, verified: false}
   ```

   </details>

4. Can the branch `if (cached && !stale && (stale || !cached))` ever run?
   And is `cached || !cached || stale` worth testing at all?

   <details><summary>Answer</summary>

   With `cached` true and `stale` false, the bracket is
   `false || false`. So the first is a contradiction (dead code, `satisfy`
   finds no input) and the second contains $p \lor \neg p$, so it is a
   tautology (a redundant check).

   ```text
   Ex 4: cached && !stale && (stale || !cached) satisfiable? null   cached || !cached || stale tautology? true
   ```

   </details>

5. An alert promises $\forall r: \mathit{lag}(r) \le 100$ ms over replica
   lags $[12, 48, 7, 230, 19, 410]$. Write its negation with $\exists$,
   decide both, and list every witness.

   <details><summary>Answer</summary>

   $\neg\forall r: \mathit{lag} \le 100$ is $\exists r: \mathit{lag} > 100$.
   `every` fails, `any` with the flipped test succeeds, and `where` lists
   the witnesses.

   ```text
   Ex 5: ∀ healthy = false   ∃ unhealthy = true   witnesses = [230, 410]
   ```

   </details>

6. Newsletter list $N = \lbrace$ana, ben, cat, dev, eve$\rbrace$; the
   unsubscribe list is $U = \lbrace$ben, eve, gus$\rbrace$. Who gets the
   email? Who is on both lists? Is $U \subseteq N$?

   <details><summary>Answer</summary>

   Send to $N \setminus U$ (`difference`). The overlap is $N \cap U$.
   gus unsubscribed without ever being on $N$, so $U \not\subseteq N$.

   ```text
   Ex 6: N ∖ U = {ana, cat, dev}   |N ∖ U| = 3   N ∩ U = {ben, eve}   U ⊆ N? false
   ```

   </details>

7. Last month 1200 people used the iOS app, 800 used the web app and 300
   used both. How many distinct users? Adding API clients (500 users;
   150 also on iOS, 100 also on web, 40 on all three), how many now?

   <details><summary>Answer</summary>

   Two sets: add, then subtract the overlap once. Three sets: add the
   singles, subtract the three pairs, add back the triple
   ($1200 + 800 + 500 - 300 - 150 - 100 + 40$).

   ```text
   Ex 7: |I ∪ W| = 1200 + 800 − 300 = 1700   |I ∪ W ∪ A| = 1990
   ```

   </details>

8. A test plan crosses 3 browsers, 2 screen sizes and every on/off
   combination of 3 optional flags. How many runs? Separately, a role
   has `read | write | admin`; an action needs `read | delete`. Is the
   requirement a subset of the role, and what is missing?

   <details><summary>Answer</summary>

   The flags contribute $\lvert\mathcal{P}(S)\rvert = 2^3$, multiplied in
   as a Cartesian product. For the mask, $\subseteq$ is
   `(role & need) == need`, and the gap is `need & ~role`.

   ```text
   Ex 8: test runs = 3 · 2 · 2^3 = 48   need 0101 {read, delete} ⊆ role 1011 {read, write, admin}? false   missing = 0100 {delete}
   ```

   </details>

## Recap

1. $\neg$, $\land$, $\lor$ are `!`, `&&`, `||`. $\lor$ is inclusive, from
   Latin *vel*; $\land$ is its upside-down partner.
2. A **truth table** lists all $2^n$ inputs; a loop from 0 to $2^n - 1$
   reads them off as bits. For a few booleans, checking every input
   *proves* a claim.
3. $\oplus$ is `!=`; $\leftrightarrow$ is `==`.
4. $p \to q$ is a **contract**, `!p || q`: only "$p$ without $q$" breaks
   it, so false implies anything.
5. A **tautology** is always true (redundant check); a **contradiction** is
   never true (dead code).
6. **De Morgan**: move the `!` inside and swap `&&` with `||`. Verify
   refactors with `areEquivalent`; simplify with `simplifyBoolean`.
7. $\land$ and $\lor$ distribute over each other. `&&` and `||`
   short-circuit, so put the cheap test first.
8. $\forall$ is `every`, $\exists$ is `any`, and
   $\neg\forall = \exists\neg$. One witness disproves "all"; `every` on an
   empty list is true.
9. Sets: $\in$ `contains`, $\subseteq$ `containsAll`, $\cup$ `union`,
   $\cap$ `intersection`, $\setminus$ `difference`, complement against a
   universe, $\emptyset$ empty, $\lvert S\rvert$ `length`.
10. $\lvert\mathcal{P}(S)\rvert = 2^{\lvert S\rvert}$ (bitmask loop) and
    $\lvert A\times B\rvert = \lvert A\rvert\cdot\lvert B\rvert$ (nested
    loops, `CROSS JOIN`).
11. $\lvert A\cup B\rvert = \lvert A\rvert + \lvert B\rvert - \lvert A\cap B\rvert$:
    don't count the overlap twice.
12. $\land \leftrightarrow \cap \leftrightarrow$ `AND` $\leftrightarrow$
    `&`, $\lor \leftrightarrow \cup \leftrightarrow$ `OR`
    $\leftrightarrow$ `|`, $\neg \leftrightarrow$ complement
    $\leftrightarrow$ `NOT` $\leftrightarrow$ `~`.
