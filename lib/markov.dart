import 'dart:math' as math;

import 'linear_algebra.dart';

/// A finite Markov chain: the next state depends only on the current one.
///
/// `transitions[i][j]` is the probability of moving from `states[i]` to
/// `states[j]`; each row must sum to 1.
class MarkovChain<S> {
  final List<S> states;
  final List<List<double>> transitions;
  final Map<S, int> _index;

  MarkovChain(List<S> states, List<List<num>> transitions)
    : states = List.unmodifiable(states),
      transitions = List.unmodifiable([
        for (final row in transitions)
          List<double>.unmodifiable([for (final p in row) p.toDouble()]),
      ]),
      _index = {for (var i = 0; i < states.length; i++) states[i]: i} {
    if (_index.length != states.length) {
      throw ArgumentError('States must be unique');
    }
    if (transitions.length != states.length ||
        transitions.any((r) => r.length != states.length)) {
      throw ArgumentError(
        'Transition matrix must be ${states.length}×${states.length}',
      );
    }
    for (var i = 0; i < states.length; i++) {
      final row = this.transitions[i];
      if (row.any((p) => p < 0)) {
        throw ArgumentError('Negative probability in row ${states[i]}');
      }
      final sum = row.fold(0.0, (s, p) => s + p);
      if ((sum - 1).abs() > 1e-9) {
        throw ArgumentError('Row ${states[i]} sums to $sum, not 1');
      }
    }
  }

  /// Builds a chain from nested maps; missing transitions are 0.
  factory MarkovChain.fromMap(Map<S, Map<S, num>> p) {
    final states = <S>{
      ...p.keys,
      for (final row in p.values) ...row.keys,
    }.toList();
    return MarkovChain(states, [
      for (final from in states) [for (final to in states) p[from]?[to] ?? 0],
    ]);
  }

  int _indexOf(S state) =>
      _index[state] ?? (throw ArgumentError('Unknown state $state'));

  /// One step: distribution over states after a single transition.
  List<double> step(List<num> distribution) {
    final n = states.length;
    final next = List<double>.filled(n, 0);
    for (var i = 0; i < n; i++) {
      if (distribution[i] == 0) continue;
      for (var j = 0; j < n; j++) {
        next[j] += distribution[i] * transitions[i][j];
      }
    }
    return next;
  }

  /// Probability of being in each state after [steps] steps from [start].
  Map<S, double> distributionAfter(S start, int steps) {
    var dist = List<double>.filled(states.length, 0)..[_indexOf(start)] = 1;
    for (var s = 0; s < steps; s++) {
      dist = step(dist);
    }
    return {for (var i = 0; i < states.length; i++) states[i]: dist[i]};
  }

  /// Long-run fraction of time spent in each state: the π with πP = π and
  /// Σπ = 1. Throws [StateError] if it is not unique (the chain splits into
  /// separate closed groups of states).
  Map<S, double> stationaryDistribution() {
    final n = states.length;
    // Solve (Pᵀ − I)π = 0, replacing the last equation with Σπ = 1.
    final a = Matrix.zeros(n, n);
    for (var i = 0; i < n; i++) {
      for (var j = 0; j < n; j++) {
        a.set(i, j, transitions[j][i] - (i == j ? 1 : 0));
      }
    }
    for (var j = 0; j < n; j++) {
      a.set(n - 1, j, 1);
    }
    try {
      final pi = a.solve([for (var i = 0; i < n; i++) i == n - 1 ? 1 : 0]);
      return {for (var i = 0; i < n; i++) states[i]: pi[i]};
    } on StateError {
      throw StateError('No unique stationary distribution');
    }
  }

  /// Expected number of steps to first reach [target] from each state
  /// (0 for the target itself). Throws [StateError] if the target is not
  /// reachable from every state.
  Map<S, double> expectedStepsTo(S target) {
    final t = _indexOf(target);
    final others = [
      for (var i = 0; i < states.length; i++)
        if (i != t) i,
    ];
    if (others.isEmpty) return {target: 0};
    // h_i = 1 + Σ_{j≠t} P_ij·h_j  =>  (I − Q)h = 1
    final a = Matrix.zeros(others.length, others.length);
    for (var r = 0; r < others.length; r++) {
      for (var c = 0; c < others.length; c++) {
        a.set(r, c, (r == c ? 1 : 0) - transitions[others[r]][others[c]]);
      }
    }
    final List<double> h;
    try {
      h = a.solve(List.filled(others.length, 1));
    } on StateError {
      throw StateError('$target is not reachable from every state');
    }
    return {
      target: 0,
      for (var r = 0; r < others.length; r++) states[others[r]]: h[r],
    };
  }

  /// A random walk of [steps] transitions starting at [start].
  List<S> simulate(S start, int steps, {math.Random? random}) {
    random ??= math.Random();
    var current = _indexOf(start);
    final path = [start];
    for (var s = 0; s < steps; s++) {
      var u = random.nextDouble();
      final row = transitions[current];
      var next = row.length - 1;
      for (var j = 0; j < row.length; j++) {
        u -= row[j];
        if (u < 0) {
          next = j;
          break;
        }
      }
      current = next;
      path.add(states[current]);
    }
    return path;
  }
}
