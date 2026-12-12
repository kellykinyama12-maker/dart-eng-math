/// A Boolean function of named variables, e.g.
/// `(v) => v['admin']! && !v['suspended']!`.
typedef BoolFunction = bool Function(Map<String, bool> values);

/// Output style for [simplifyBoolean].
enum BooleanStyle {
  /// `(a && !b) || c`
  dart,

  /// `a·¬b + c`
  math,
}

/// Assignment for row [row] of a truth table: the first variable is the most
/// significant bit, so rows run 000, 001, 010, ...
Map<String, bool> _assignment(List<String> variables, int row) => {
  for (var j = 0; j < variables.length; j++)
    variables[j]: (row >> (variables.length - 1 - j)) & 1 == 1,
};

void _checkVariables(List<String> variables) {
  if (variables.toSet().length != variables.length) {
    throw ArgumentError('Variable names must be unique');
  }
  if (variables.length > 16) {
    throw ArgumentError('At most 16 variables (2^16 rows) are supported');
  }
}

/// Every input combination and the function's output.
List<(Map<String, bool>, bool)> truthTable(
  List<String> variables,
  BoolFunction f,
) {
  _checkVariables(variables);
  return [
    for (var row = 0; row < 1 << variables.length; row++)
      (_assignment(variables, row), f(_assignment(variables, row))),
  ];
}

/// Truth table as aligned text (1 = true, 0 = false).
String formatTruthTable(
  List<String> variables,
  BoolFunction f, {
  String output = 'out',
}) {
  final widths = [for (final v in variables) v.length];
  final header = [...variables, output].join(' | ');
  final rows = [
    for (final (values, result) in truthTable(variables, f))
      [
        for (var j = 0; j < variables.length; j++)
          (values[variables[j]]! ? '1' : '0').padRight(widths[j]),
        result ? '1' : '0',
      ].join(' | '),
  ];
  return [header, '-' * header.length, ...rows].join('\n');
}

/// Row numbers where [f] is true.
List<int> minterms(List<String> variables, BoolFunction f) {
  _checkVariables(variables);
  return [
    for (var row = 0; row < 1 << variables.length; row++)
      if (f(_assignment(variables, row))) row,
  ];
}

/// First input where [f] and [g] disagree, or null if they are equivalent.
/// Use it to check that a refactored condition still means the same thing.
Map<String, bool>? findCounterexample(
  List<String> variables,
  BoolFunction f,
  BoolFunction g,
) {
  _checkVariables(variables);
  for (var row = 0; row < 1 << variables.length; row++) {
    final values = _assignment(variables, row);
    if (f(values) != g(values)) return values;
  }
  return null;
}

bool areEquivalent(List<String> variables, BoolFunction f, BoolFunction g) =>
    findCounterexample(variables, f, g) == null;

/// An input that makes [f] true, or null if none exists (brute force).
Map<String, bool>? satisfy(List<String> variables, BoolFunction f) {
  final rows = minterms(variables, f);
  return rows.isEmpty ? null : _assignment(variables, rows.first);
}

bool isTautology(List<String> variables, BoolFunction f) =>
    minterms(variables, f).length == 1 << variables.length;

/// Minimal sum-of-products for [f] using the Quine–McCluskey method:
/// find all prime implicants, take the essential ones, then cover the rest
/// greedily (minimal or near-minimal).
///
/// Cost grows exponentially with the number of variables; fine for the
/// handful of flags in a typical condition.
String simplifyBoolean(
  List<String> variables,
  BoolFunction f, {
  BooleanStyle style = BooleanStyle.dart,
}) {
  final n = variables.length;
  final ones = minterms(variables, f);
  if (ones.isEmpty) return 'false';
  if (ones.length == 1 << n) return 'true';

  // An implicant (bits, mask): mask bits are "don't care"; bits under the
  // mask are kept at 0 so equal implicants compare equal.
  var current = {for (final m in ones) (m, 0)};
  final primes = <(int, int)>{};
  while (current.isNotEmpty) {
    final combined = <(int, int)>{};
    final used = <(int, int)>{};
    final list = current.toList();
    for (var i = 0; i < list.length; i++) {
      for (var j = i + 1; j < list.length; j++) {
        final (b1, m1) = list[i];
        final (b2, m2) = list[j];
        if (m1 != m2) continue;
        final diff = b1 ^ b2;
        if (diff != 0 && diff & (diff - 1) == 0) {
          combined.add((b1 & ~diff, m1 | diff));
          used
            ..add(list[i])
            ..add(list[j]);
        }
      }
    }
    primes.addAll(current.difference(used));
    current = combined;
  }

  bool covers((int, int) imp, int m) => (m & ~imp.$2) == imp.$1;
  int literalCount((int, int) imp) =>
      n - imp.$2.toRadixString(2).replaceAll('0', '').length;

  final remaining = ones.toSet();
  final chosen = <(int, int)>[];
  // Essential prime implicants: the only cover for some minterm.
  for (final m in ones) {
    final covering = [
      for (final p in primes)
        if (covers(p, m)) p,
    ];
    if (covering.length == 1 && !chosen.contains(covering.first)) {
      chosen.add(covering.first);
    }
  }
  for (final p in chosen) {
    remaining.removeWhere((m) => covers(p, m));
  }
  // Greedy cover for the rest: most new minterms, then fewest literals.
  while (remaining.isNotEmpty) {
    final candidates = primes.where((p) => !chosen.contains(p)).toList()
      ..sort((a, b) {
        final gain =
            remaining.where((m) => covers(b, m)).length -
            remaining.where((m) => covers(a, m)).length;
        return gain != 0 ? gain : literalCount(a) - literalCount(b);
      });
    final best = candidates.first;
    chosen.add(best);
    remaining.removeWhere((m) => covers(best, m));
  }

  chosen.sort((a, b) {
    final byLiterals = literalCount(a) - literalCount(b);
    return byLiterals != 0 ? byLiterals : b.$1.compareTo(a.$1);
  });

  final and = style == BooleanStyle.dart ? ' && ' : '·';
  final or = style == BooleanStyle.dart ? ' || ' : ' + ';
  final not = style == BooleanStyle.dart ? '!' : '¬';
  final terms = [
    for (final (bits, mask) in chosen)
      [
        for (var j = 0; j < n; j++)
          if ((mask >> (n - 1 - j)) & 1 == 0)
            '${(bits >> (n - 1 - j)) & 1 == 1 ? '' : not}${variables[j]}',
      ],
  ];
  final parenthesise = style == BooleanStyle.dart && terms.length > 1;
  return terms
      .map(
        (t) => parenthesise && t.length > 1 ? '(${t.join(and)})' : t.join(and),
      )
      .join(or);
}
