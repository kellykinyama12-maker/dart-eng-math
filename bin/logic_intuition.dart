// Logic and set symbols for programmers.
//
// Run with: dart run bin/logic_intuition.dart
// Longer write-up: doc/logic-and-sets.md
//
// THE ONE-LINE VERSION
// Logic symbols are boolean operators with funny shapes (∧ is &&, ∨ is ||,
// ¬ is !), and set symbols are the methods on Dart's Set (∈ is contains,
// ∪ is union, ∩ is intersection). The two are the same idea: a set is
// "every item for which some condition is true", so && on conditions is ∩
// on sets, || is ∪, and ! is "everything else".
//
// SECTIONS
//   1. ¬, ∧, ∨: not, and, or as truth tables.
//   2. A truth table is a loop over all 2^n inputs (a bitmask).
//   3. ⊕ and ↔: xor is !=, iff is ==.
//   4. → implies: a contract that only a broken promise can violate.
//   5. Tautology, contradiction and dead code.
//   6. De Morgan's laws, and simplifying an if-condition.
//   7. Distributivity and short-circuit evaluation.
//   8. ∀ and ∃: every and any, and how ¬ flips them.
//   9. Sets: {…}, ∈, ∉, ⊆, ∪, ∩, ∖, complement, ∅, |S|.
//  10. The power set: every subset, enumerated by a bitmask.
//  11. The Cartesian product A × B: nested loops, SQL CROSS JOIN.
//  12. Venn diagrams and inclusion–exclusion: counting users.
//  13. Logic = sets = SQL WHERE = permission bitmasks.
//  14. Exercise answers.
import 'dart:math' as math;

import 'package:dart_eng_math/dart_eng_math.dart';

void section(String title) => print('\n=== $title ===');

String fixed(num x, [int digits = 4]) => x.toStringAsFixed(digits);

String bit(bool b) => b ? '1' : '0';

String setText(Iterable<Object> s) => '{${s.join(', ')}}';

void main() {
  // ---------------------------------------------------------------------
  // 1. ¬, ∧, ∨
  //
  // A proposition is a statement that is either true or false, like
  // "the user is an admin". In code it is a bool. The three basic
  // operators:
  //   ¬p     not p        !p
  //   p ∧ q  p and q      p && q   (true only when both are true)
  //   p ∨ q  p or q       p || q   (true when at least one is true)
  // ∨ is the "inclusive or": both true counts as true, like ||.
  // ---------------------------------------------------------------------
  section('1. ¬ (not), ∧ (and), ∨ (or)');
  print(formatTruthTable(['p'], (v) => !v['p']!, output: '¬p'));
  print('');
  print(
    formatTruthTable(['p', 'q'], (v) => v['p']! && v['q']!, output: 'p ∧ q'),
  );
  print('');
  print(
    formatTruthTable(['p', 'q'], (v) => v['p']! || v['q']!, output: 'p ∨ q'),
  );

  // ---------------------------------------------------------------------
  // 2. TRUTH TABLES ARE LOOPS
  //
  // With n inputs there are 2 × 2 × … × 2 = 2^n combinations. Count from
  // 0 to 2^n − 1 in binary and read each bit as one input: that visits
  // every combination exactly once. truthTable() does the same.
  // ---------------------------------------------------------------------
  section('2. A truth table is a loop over 2^n bitmasks');
  const names = ['a', 'b', 'c'];
  for (var row = 0; row < 1 << names.length; row++) {
    final a = (row >> 2) & 1 == 1;
    final b = (row >> 1) & 1 == 1;
    final c = row & 1 == 1;
    print(
      'row $row = ${row.toRadixString(2).padLeft(3, '0')}  ->  '
      'a = ${bit(a)}, b = ${bit(b)}, c = ${bit(c)}',
    );
  }
  for (final n in [1, 2, 3, 4, 10, 16]) {
    print('n = ${n.toString().padLeft(2)} inputs -> 2^n = ${1 << n} rows');
  }
  bool majority(Map<String, bool> v) =>
      [v['a']!, v['b']!, v['c']!].where((x) => x).length >= 2;
  print(
    'truthTable(majority) has ${truthTable(names, majority).length} rows; '
    'true on rows minterms = ${minterms(names, majority)}',
  );

  // ---------------------------------------------------------------------
  // 3. ⊕ AND ↔
  //
  // p ⊕ q  "exclusive or": true when exactly one is true.   p != q, p ^ q
  // p ↔ q  "if and only if": true when both are the same.   p == q
  // They are each other's negation.
  // ---------------------------------------------------------------------
  section('3. ⊕ (xor) is !=, ↔ (iff) is ==');
  print(
    formatTruthTable(['p', 'q'], (v) => v['p']! ^ v['q']!, output: 'p ⊕ q'),
  );
  print('');
  print(
    formatTruthTable(['p', 'q'], (v) => v['p']! == v['q']!, output: 'p ↔ q'),
  );
  print(
    'p ⊕ q same as p != q?  '
    '${areEquivalent(['p', 'q'], (v) => v['p']! ^ v['q']!, (v) => v['p']! != v['q']!)}',
  );
  print(
    'p ↔ q same as ¬(p ⊕ q)?  '
    '${areEquivalent(['p', 'q'], (v) => v['p']! == v['q']!, (v) => !(v['p']! ^ v['q']!))}',
  );

  // ---------------------------------------------------------------------
  // 4. → IMPLIES
  //
  // p → q means "if p then q". Read it as a contract:
  //   "if the request is authenticated then it is logged".
  // The only way to break it is an authenticated request that was NOT
  // logged. Unauthenticated requests make no promise, so they can't break
  // it: false → anything is true. Hence p → q is the same as !p || q.
  // ---------------------------------------------------------------------
  section('4. → (implies): a contract');
  bool implies(bool p, bool q) => !p || q;
  print(
    formatTruthTable(
      ['p', 'q'],
      (v) => implies(v['p']!, v['q']!),
      output: 'p → q',
    ),
  );
  final requests = [
    (id: 'r1', authenticated: true, logged: true),
    (id: 'r2', authenticated: true, logged: false),
    (id: 'r3', authenticated: false, logged: true),
    (id: 'r4', authenticated: false, logged: false),
  ];
  for (final r in requests) {
    final ok = implies(r.authenticated, r.logged);
    print(
      '${r.id}: authenticated = ${r.authenticated.toString().padRight(5)}  '
      'logged = ${r.logged.toString().padRight(5)}  '
      'contract ${ok ? 'kept' : 'BROKEN'}',
    );
  }
  print(
    'p → q equivalent to ¬q → ¬p (contrapositive)?  '
    '${areEquivalent(['p', 'q'], (v) => implies(v['p']!, v['q']!), (v) => implies(!v['q']!, !v['p']!))}',
  );
  print(
    'p → q equivalent to q → p (converse)?  '
    '${areEquivalent(['p', 'q'], (v) => implies(v['p']!, v['q']!), (v) => implies(v['q']!, v['p']!))}'
    '   counterexample: '
    '${findCounterexample(['p', 'q'], (v) => implies(v['p']!, v['q']!), (v) => implies(v['q']!, v['p']!))}',
  );
  print(
    'p ↔ q equivalent to (p → q) ∧ (q → p)?  '
    '${areEquivalent(['p', 'q'], (v) => v['p']! == v['q']!, (v) => implies(v['p']!, v['q']!) && implies(v['q']!, v['p']!))}',
  );

  // ---------------------------------------------------------------------
  // 5. TAUTOLOGY, CONTRADICTION, DEAD CODE
  //
  // A tautology is true on every row (the check is redundant). A
  // contradiction is false on every row (the branch never runs).
  // ---------------------------------------------------------------------
  section('5. Tautology, contradiction, dead code');
  print(
    'p ∨ ¬p is a tautology?  '
    '${isTautology(['p'], (v) => v['p']! || !v['p']!)}',
  );
  print(
    'p ∧ ¬p satisfiable?  satisfy -> '
    '${satisfy(['p'], (v) => v['p']! && !v['p']!)}   (null = contradiction)',
  );
  bool deadBranch(Map<String, bool> v) =>
      v['isGuest']! && v['isAdmin']! && !(v['isGuest']! || v['isStaff']!);
  print(
    'if (isGuest && isAdmin && !(isGuest || isStaff)) can run?  satisfy -> '
    '${satisfy(['isGuest', 'isAdmin', 'isStaff'], deadBranch)}',
  );

  // ---------------------------------------------------------------------
  // 6. DE MORGAN'S LAWS
  //
  //   ¬(p ∧ q) = ¬p ∨ ¬q        !(p && q) == !p || !q
  //   ¬(p ∨ q) = ¬p ∧ ¬q        !(p || q) == !p && !q
  // Push the ! inside and flip && <-> ||. Checked here row by row, then
  // used to clean up a negated guard clause.
  // ---------------------------------------------------------------------
  section("6. De Morgan's laws");
  print('p | q | ¬(p ∧ q) | ¬p ∨ ¬q | ¬(p ∨ q) | ¬p ∧ ¬q');
  for (var row = 0; row < 4; row++) {
    final p = (row >> 1) & 1 == 1;
    final q = row & 1 == 1;
    print(
      '${bit(p)} | ${bit(q)} |    ${bit(!(p && q))}     |    ${bit(!p || !q)}    '
      '|    ${bit(!(p || q))}     |    ${bit(!p && !q)}',
    );
  }
  print(
    'wrong refactor !(p && q) -> !p && !q, counterexample: '
    '${findCounterexample(['p', 'q'], (v) => !(v['p']! && v['q']!), (v) => !v['p']! && !v['q']!)}',
  );
  const vars = ['loggedIn', 'banned', 'readOnly'];
  bool guard(Map<String, bool> v) =>
      !(!v['loggedIn']! || v['banned']!) && !(v['banned']! || v['readOnly']!);
  print('if (!(!loggedIn || banned) && !(banned || readOnly)) save();');
  print('simplified: if (${simplifyBoolean(vars, guard)}) save();');
  print(
    'equivalent? '
    '${areEquivalent(vars, guard, (v) => v['loggedIn']! && !v['banned']! && !v['readOnly']!)}',
  );

  // ---------------------------------------------------------------------
  // 7. DISTRIBUTIVITY AND SHORT-CIRCUITING
  //
  //   p ∧ (q ∨ r) = (p ∧ q) ∨ (p ∧ r)     like a·(b + c) = a·b + a·c
  //   p ∨ (q ∧ r) = (p ∨ q) ∧ (p ∨ r)     (this one has no algebra twin)
  // In maths ∧ and ∨ are symmetric. In code && and || stop early: the
  // right side is skipped when the left already decides the answer.
  // Put the cheap or likely-deciding test first.
  // ---------------------------------------------------------------------
  section('7. Distributivity and short-circuit evaluation');
  const pqr = ['p', 'q', 'r'];
  print(
    'p ∧ (q ∨ r) = (p ∧ q) ∨ (p ∧ r)?  '
    '${areEquivalent(pqr, (v) => v['p']! && (v['q']! || v['r']!), (v) => (v['p']! && v['q']!) || (v['p']! && v['r']!))}',
  );
  print(
    'p ∨ (q ∧ r) = (p ∨ q) ∧ (p ∨ r)?  '
    '${areEquivalent(pqr, (v) => v['p']! || (v['q']! && v['r']!), (v) => (v['p']! || v['q']!) && (v['p']! || v['r']!))}',
  );
  print(
    'simplifyBoolean(p && (q || r)) = '
    '${simplifyBoolean(pqr, (v) => v['p']! && (v['q']! || v['r']!))}',
  );
  final random = math.Random(1);
  final users = [
    for (var i = 0; i < 1000; i++) (isAdmin: random.nextDouble() < 0.02, id: i),
  ];
  var expensiveCalls = 0;
  bool expensiveCheck(int id) {
    expensiveCalls++;
    return id.isEven;
  }

  var allowedA = 0;
  for (final u in users) {
    if (expensiveCheck(u.id) && u.isAdmin) allowedA++;
  }
  final callsExpensiveFirst = expensiveCalls;
  expensiveCalls = 0;
  var allowedB = 0;
  for (final u in users) {
    if (u.isAdmin && expensiveCheck(u.id)) allowedB++;
  }
  print(
    'expensive && isAdmin: allowed $allowedA, expensive calls '
    '$callsExpensiveFirst',
  );
  print(
    'isAdmin && expensive: allowed $allowedB, expensive calls '
    '$expensiveCalls',
  );

  // ---------------------------------------------------------------------
  // 8. ∀ AND ∃
  //
  // ∀x: p(x)   "for all x, p(x)"          list.every(p)
  // ∃x: p(x)   "there exists x with p(x)"  list.any(p)
  // ∀ is a big AND over the list; ∃ is a big OR. So De Morgan applies:
  //   ¬∀x: p(x) = ∃x: ¬p(x)     !list.every(p) == list.any((x) => !p(x))
  //   ¬∃x: p(x) = ∀x: ¬p(x)     !list.any(p)   == list.every((x) => !p(x))
  // On an empty list, every is true (nothing to fail) and any is false.
  // ---------------------------------------------------------------------
  section('8. ∀ (every) and ∃ (any), and how ¬ flips them');
  final latenciesMs = [120, 85, 340, 95, 60];
  bool fast(int ms) => ms < 200;
  print('latencies = $latenciesMs, p(x) = x < 200');
  print('∀x: p(x)   every(fast)            = ${latenciesMs.every(fast)}');
  print('∃x: p(x)   any(fast)              = ${latenciesMs.any(fast)}');
  print(
    '¬∀x: p(x)  !every(fast)           = ${!latenciesMs.every(fast)}   '
    '∃x: ¬p(x)  any((x) => !fast(x))   = ${latenciesMs.any((x) => !fast(x))}',
  );
  print(
    '¬∃x: p(x)  !any(fast)             = ${!latenciesMs.any(fast)}  '
    '∀x: ¬p(x)  every((x) => !fast(x)) = ${latenciesMs.every((x) => !fast(x))}',
  );
  print('witness for ∃x: ¬p(x): ${latenciesMs.firstWhere((x) => !fast(x))}');
  print(
    'empty list: every(fast) = ${<int>[].every(fast)}, '
    'any(fast) = ${<int>[].any(fast)}',
  );
  var lists = 0, lawHolds = 0;
  for (var mask = 0; mask < 1 << 6; mask++) {
    for (var length = 0; length <= 6; length++) {
      final xs = [for (var i = 0; i < length; i++) (mask >> i) & 1 == 1];
      lists++;
      if (!xs.every((x) => x) == xs.any((x) => !x)) lawHolds++;
    }
  }
  print('¬∀ = ∃¬ checked on $lists bool lists: holds on $lawHolds');

  // ---------------------------------------------------------------------
  // 9. SETS
  //
  // A set is a bag of distinct items; order and repeats don't matter.
  //   {…}       a set literal                 {1, 2, 3}
  //   x ∈ A     x is in A                     A.contains(x)
  //   x ∉ A     x is not in A                 !A.contains(x)
  //   A ⊆ B     every item of A is in B       B.containsAll(A)
  //   A ∪ B     union: in A or in B           A.union(B)
  //   A ∩ B     intersection: in A and in B   A.intersection(B)
  //   A ∖ B     difference: in A but not B    A.difference(B)
  //   Aᶜ        complement: everything else   U.difference(A)
  //   ∅         the empty set                 <T>{}
  //   |A|       size                          A.length
  // ---------------------------------------------------------------------
  section('9. Sets: ∈, ⊆, ∪, ∩, ∖, complement, ∅, |S|');
  final universe = {'ana', 'ben', 'cat', 'dev', 'eve', 'fay'};
  final beta = {'ana', 'ben', 'cat'};
  final paying = {'cat', 'dev', 'eve'};
  print('U = ${setText(universe)}');
  print('B = beta = ${setText(beta)}   P = paying = ${setText(paying)}');
  print(
    "'ana' ∈ B: ${beta.contains('ana')}   'dev' ∉ B: ${!beta.contains('dev')}",
  );
  final clicks = [1, 1, 2, 2, 2];
  print('clicks = $clicks   clicks.toSet() = ${setText(clicks.toSet())}');
  print(
    "{'cat'} ⊆ B: ${beta.containsAll({'cat'})}   "
    'B ⊆ U: ${universe.containsAll(beta)}   B ⊆ P: ${paying.containsAll(beta)}',
  );
  print('B ∪ P = ${setText(beta.union(paying))}');
  print('B ∩ P = ${setText(beta.intersection(paying))}');
  print('B ∖ P = ${setText(beta.difference(paying))}');
  print('P ∖ B = ${setText(paying.difference(beta))}');
  print('Bᶜ = U ∖ B = ${setText(universe.difference(beta))}');
  final empty = beta.intersection({'zed'});
  print(
    "B ∩ {'zed'} = ${setText(empty)} = ∅   |∅| = ${empty.length}   "
    'isEmpty: ${empty.isEmpty}   ∅ ⊆ B: ${beta.containsAll(empty)}',
  );
  print(
    '|U| = ${universe.length}  |B| = ${beta.length}  |P| = ${paying.length}  '
    '|B ∪ P| = ${beta.union(paying).length}  '
    '|B ∩ P| = ${beta.intersection(paying).length}',
  );

  // ---------------------------------------------------------------------
  // 10. THE POWER SET
  //
  // 𝒫(S) is the set of all subsets of S. Each item is either in or out
  // of a subset: 2 choices per item, so |𝒫(S)| = 2^|S|. Same bitmask
  // loop as section 2: bit i set means "item i is in".
  // ---------------------------------------------------------------------
  section('10. Power set 𝒫(S): every subset, by bitmask');
  final toppings = ['cheese', 'ham', 'olives'];
  final powerSet = <List<String>>[];
  for (var mask = 0; mask < 1 << toppings.length; mask++) {
    final subset = [
      for (var i = 0; i < toppings.length; i++)
        if ((mask >> i) & 1 == 1) toppings[i],
    ];
    powerSet.add(subset);
    print(
      'mask ${mask.toRadixString(2).padLeft(3, '0')} -> '
      '${subset.isEmpty ? '∅' : setText(subset)}',
    );
  }
  print('|𝒫(S)| = ${powerSet.length} = 2^${toppings.length}');
  final flags = 10;
  print(
    '$flags feature flags: 2^$flags = ${1 << flags} combinations; by number '
    'switched on (nCr): ${[for (var k = 0; k <= flags; k++) nCr(flags, k)]}',
  );

  // ---------------------------------------------------------------------
  // 11. THE CARTESIAN PRODUCT
  //
  // A × B is every pair (a, b) with a ∈ A and b ∈ B: a nested loop, or
  // SQL's CROSS JOIN. |A × B| = |A|·|B|.
  // ---------------------------------------------------------------------
  section('11. Cartesian product A × B: nested loops, CROSS JOIN');
  final browsers = ['chrome', 'firefox', 'safari'];
  final screens = ['mobile', 'desktop'];
  final matrix = [
    for (final b in browsers)
      for (final s in screens) (b, s),
  ];
  for (final pair in matrix) {
    print(pair);
  }
  print('|A × B| = ${matrix.length} = ${browsers.length} · ${screens.length}');

  // ---------------------------------------------------------------------
  // 12. VENN DIAGRAMS AND INCLUSION–EXCLUSION
  //
  // |A ∪ B| = |A| + |B| − |A ∩ B|. Adding the two segments counts the
  // overlap twice, so subtract it once. Three sets: add the singles,
  // subtract the pairs, add back the triple.
  // ---------------------------------------------------------------------
  section('12. Venn diagrams and inclusion–exclusion');
  final rng = math.Random(42);
  final allUsers = List.generate(10000, (i) => i);
  final mobile = {
    for (final u in allUsers)
      if (rng.nextDouble() < 0.45) u,
  };
  final subscribed = {
    for (final u in allUsers)
      if (rng.nextDouble() < 0.30) u,
  };
  final europe = {
    for (final u in allUsers)
      if (rng.nextDouble() < 0.25) u,
  };
  final a = mobile.length, b = subscribed.length;
  final ab = mobile.intersection(subscribed).length;
  print('|M| = $a mobile users   |S| = $b subscribers   |M ∩ S| = $ab both');
  print(
    '|M| + |S| = ${a + b}  (overlap counted twice)   '
    '|M| + |S| − |M ∩ S| = ${a + b - ab}   '
    'actual |M ∪ S| = ${mobile.union(subscribed).length}',
  );
  print(
    'only M: ${mobile.difference(subscribed).length}   '
    'only S: ${subscribed.difference(mobile).length}   both: $ab   '
    'neither: ${allUsers.length - mobile.union(subscribed).length}',
  );
  final c = europe.length;
  final ac = mobile.intersection(europe).length;
  final bc = subscribed.intersection(europe).length;
  final abc = mobile.intersection(subscribed).intersection(europe).length;
  print(
    'three segments: $a + $b + $c − $ab − $ac − $bc + $abc = '
    '${a + b + c - ab - ac - bc + abc}   actual |M ∪ S ∪ E| = '
    '${mobile.union(subscribed).union(europe).length}',
  );
  print(
    'fraction in M or S: ${fixed((a + b - ab) / allUsers.length)}   '
    'if independent: 1 − (1 − 0.45)(1 − 0.30) = '
    '${fixed(1 - (1 - 0.45) * (1 - 0.30))}',
  );

  // ---------------------------------------------------------------------
  // 13. LOGIC = SETS = SQL = BITMASKS
  //
  // The set of users matching a condition: {x ∈ U : p(x)}. Then
  //   {x : p(x) ∧ q(x)} = P ∩ Q    WHERE p AND q
  //   {x : p(x) ∨ q(x)} = P ∪ Q    WHERE p OR q
  //   {x : ¬p(x)}       = Pᶜ       WHERE NOT p
  //   p → q for every x  ⇔ P ⊆ Q
  // A bitmask is a tiny set of up to 64 items: one bit per item, so
  // | is ∪, & is ∩, & ~ is ∖, and (mask & need) == need is ⊆.
  // ---------------------------------------------------------------------
  section('13. Logic = sets = SQL WHERE = bitmasks');
  bool isMobile(int u) => mobile.contains(u);
  bool isSubscribed(int u) => subscribed.contains(u);
  final whereAnd = allUsers.where((u) => isMobile(u) && isSubscribed(u));
  final whereOr = allUsers.where((u) => isMobile(u) || isSubscribed(u));
  final whereNot = allUsers.where((u) => !isMobile(u));
  print(
    'WHERE mobile AND subscribed: ${whereAnd.length}   '
    'M ∩ S: ${mobile.intersection(subscribed).length}',
  );
  print(
    'WHERE mobile OR subscribed:  ${whereOr.length}   '
    'M ∪ S: ${mobile.union(subscribed).length}',
  );
  print(
    'WHERE NOT mobile:            ${whereNot.length}   '
    'Mᶜ: ${allUsers.toSet().difference(mobile).length}',
  );
  final mobileSubscribers = mobile.intersection(subscribed);
  print(
    'every u: (u ∈ M ∩ S) → (u ∈ M) is ${allUsers.every((u) => !mobileSubscribers.contains(u) || mobile.contains(u))}'
    '   M ∩ S ⊆ M is ${mobile.containsAll(mobileSubscribers)}',
  );

  const read = 1, write = 2, delete = 4, admin = 8;
  String perms(int m) =>
      '${m.toRadixString(2).padLeft(4, '0')} {${[if (m & read != 0) 'read', if (m & write != 0) 'write', if (m & delete != 0) 'delete', if (m & admin != 0) 'admin'].join(', ')}}';
  final editor = read | write;
  final moderator = read | delete;
  final need = read | write;
  print('editor              = ${perms(editor)}');
  print('moderator           = ${perms(moderator)}');
  print('editor | moderator  = ${perms(editor | moderator)}   (∪)');
  print('editor & moderator  = ${perms(editor & moderator)}   (∩)');
  print('editor & ~moderator = ${perms(editor & ~moderator & 15)}   (∖)');
  print(
    'need ${perms(need)} ⊆ editor? ${(editor & need) == need}   '
    '⊆ moderator? ${(moderator & need) == need}',
  );

  // ---------------------------------------------------------------------
  // 14. EXERCISE ANSWERS
  // ---------------------------------------------------------------------
  section('14. Exercise answers');
  const flags5 = ['a', 'b', 'c', 'd', 'e'];
  final ex1Rows = truthTable(flags5, (v) => v['a']! && v['b']!).length;
  final ex1True = minterms(flags5, (v) => v['a']! && v['b']!).length;
  print('Ex 1: rows = $ex1Rows, rows where a && b = $ex1True');

  final payments = [
    (id: 'p1', amount: 250, twoFactor: false),
    (id: 'p2', amount: 1800, twoFactor: true),
    (id: 'p3', amount: 4200, twoFactor: false),
    (id: 'p4', amount: 90, twoFactor: true),
    (id: 'p5', amount: 1000, twoFactor: false),
  ];
  final broken = [
    for (final p in payments)
      if (!implies(p.amount > 1000, p.twoFactor)) p.id,
  ];
  print('Ex 2: payments breaking (amount > 1000) → twoFactor: $broken');

  const ex3Vars = ['expired', 'verified'];
  bool ex3(Map<String, bool> v) => !(v['expired']! || !v['verified']!);
  print(
    'Ex 3: simplified: ${simplifyBoolean(ex3Vars, ex3)}   '
    'same as !expired && verified? '
    '${areEquivalent(ex3Vars, ex3, (v) => !v['expired']! && v['verified']!)}   '
    'same as !expired || verified? '
    '${areEquivalent(ex3Vars, ex3, (v) => !v['expired']! || v['verified']!)}, '
    'counterexample '
    '${findCounterexample(ex3Vars, ex3, (v) => !v['expired']! || v['verified']!)}',
  );

  const ex4Vars = ['cached', 'stale'];
  print(
    'Ex 4: cached && !stale && (stale || !cached) satisfiable? '
    '${satisfy(ex4Vars, (v) => v['cached']! && !v['stale']! && (v['stale']! || !v['cached']!))}   '
    'cached || !cached || stale tautology? '
    '${isTautology(ex4Vars, (v) => v['cached']! || !v['cached']! || v['stale']!)}',
  );

  final replicaLagMs = [12, 48, 7, 230, 19, 410];
  bool healthy(int ms) => ms <= 100;
  print(
    'Ex 5: ∀ healthy = ${replicaLagMs.every(healthy)}   '
    '∃ unhealthy = ${replicaLagMs.any((x) => !healthy(x))}   '
    'witnesses = ${replicaLagMs.where((x) => !healthy(x)).toList()}',
  );

  final newsletter = {'ana', 'ben', 'cat', 'dev', 'eve'};
  final unsubscribed = {'ben', 'eve', 'gus'};
  final sendTo = newsletter.difference(unsubscribed);
  print(
    'Ex 6: N ∖ U = ${setText(sendTo)}   |N ∖ U| = ${sendTo.length}   '
    'N ∩ U = ${setText(newsletter.intersection(unsubscribed))}   '
    'U ⊆ N? ${newsletter.containsAll(unsubscribed)}',
  );

  const ios = 1200, web = 800, both = 300;
  const api = 500, iosApi = 150, webApi = 100, all3 = 40;
  print(
    'Ex 7: |I ∪ W| = $ios + $web − $both = ${ios + web - both}   '
    '|I ∪ W ∪ A| = ${ios + web + api - both - iosApi - webApi + all3}',
  );

  final testRuns = browsers.length * screens.length * (1 << 3);
  const role = read | write | admin;
  const required = read | delete;
  print(
    'Ex 8: test runs = ${browsers.length} · ${screens.length} · 2^3 = '
    '$testRuns   need ${perms(required)} ⊆ role ${perms(role)}? '
    '${(role & required) == required}   missing = ${perms(required & ~role & 15)}',
  );
}
