import 'dart:math' as math;

/// Forward-mode automatic differentiation with dual numbers.
///
/// A dual number a + b·ε (with ε² = 0) carries a value and its derivative.
/// Ordinary arithmetic on duals applies the chain rule automatically, so
/// running *your existing code* on duals gives exact derivatives — no
/// symbolic algebra and no step-size error.
///
/// ```dart
/// derivativeAt((x) => x * x * x + x.sin(), 2); // 3·2² + cos 2
/// ```
///
/// Dart's `num` operators cannot accept a [Dual], so put the dual on the
/// left (`x * 3`, not `3 * x`) or wrap constants with `Dual(3)`.
class Dual {
  final double value;
  final double derivative;

  const Dual(this.value, [this.derivative = 0]);

  /// The independent variable: derivative 1.
  Dual.variable(num value) : value = value.toDouble(), derivative = 1;

  static Dual _lift(Object other) => switch (other) {
    Dual d => d,
    num n => Dual(n.toDouble()),
    _ => throw ArgumentError.value(other, 'other', 'must be num or Dual'),
  };

  Dual operator +(Object other) {
    final b = _lift(other);
    return Dual(value + b.value, derivative + b.derivative);
  }

  Dual operator -(Object other) {
    final b = _lift(other);
    return Dual(value - b.value, derivative - b.derivative);
  }

  Dual operator -() => Dual(-value, -derivative);

  Dual operator *(Object other) {
    final b = _lift(other);
    return Dual(value * b.value, derivative * b.value + value * b.derivative);
  }

  Dual operator /(Object other) {
    final b = _lift(other);
    return Dual(
      value / b.value,
      (derivative * b.value - value * b.derivative) / (b.value * b.value),
    );
  }

  /// this^exponent, where exponent is a num or a [Dual].
  Dual pow(Object exponent) {
    if (exponent is num) {
      final n = exponent.toDouble();
      return Dual(
        math.pow(value, n).toDouble(),
        n * math.pow(value, n - 1) * derivative,
      );
    }
    final e = _lift(exponent);
    final result = math.pow(value, e.value).toDouble();
    return Dual(
      result,
      result * (e.derivative * math.log(value) + e.value * derivative / value),
    );
  }

  Dual _chain(double f, double fPrime) => Dual(f, fPrime * derivative);

  Dual sin() => _chain(math.sin(value), math.cos(value));
  Dual cos() => _chain(math.cos(value), -math.sin(value));
  Dual tan() {
    final c = math.cos(value);
    return _chain(math.tan(value), 1 / (c * c));
  }

  Dual exp() {
    final e = math.exp(value);
    return _chain(e, e);
  }

  Dual log() => _chain(math.log(value), 1 / value);
  Dual sqrt() {
    final s = math.sqrt(value);
    return _chain(s, 0.5 / s);
  }

  Dual tanh() {
    final t = _tanh(value);
    return _chain(t, 1 - t * t);
  }

  Dual sigmoid() {
    final s = _sigmoid(value);
    return _chain(s, s * (1 - s));
  }

  Dual relu() => _chain(math.max(0, value), value > 0 ? 1 : 0);
  Dual abs() => _chain(value.abs(), value.sign);

  @override
  String toString() => 'Dual($value, d=$derivative)';
}

double _tanh(double x) {
  if (x > 20) return 1;
  if (x < -20) return -1;
  final e2 = math.exp(2 * x);
  return (e2 - 1) / (e2 + 1);
}

double _sigmoid(double x) =>
    x >= 0 ? 1 / (1 + math.exp(-x)) : math.exp(x) / (1 + math.exp(x));

/// Exact f'(x) by forward-mode autodiff: one evaluation of [f].
double derivativeAt(Dual Function(Dual x) f, num x) =>
    f(Dual.variable(x)).derivative;

/// Jacobian matrix J[i][j] = ∂fᵢ/∂xⱼ by forward mode: one pass of [f] per
/// input (cheap when there are few inputs and many outputs).
List<List<double>> jacobianAt(
  List<Dual> Function(List<Dual> x) f,
  List<num> x,
) {
  final columns = [
    for (var j = 0; j < x.length; j++)
      f([
        for (var i = 0; i < x.length; i++)
          Dual(x[i].toDouble(), i == j ? 1 : 0),
      ]).map((d) => d.derivative).toList(),
  ];
  if (columns.isEmpty) return [];
  return [
    for (var i = 0; i < columns.first.length; i++)
      [for (var j = 0; j < x.length; j++) columns[j][i]],
  ];
}

/// Reverse-mode automatic differentiation (backpropagation).
///
/// Every operation records its inputs and local derivatives, building a
/// computation graph. [backward] walks it once from the output, so the
/// gradient with respect to *all* inputs costs about one extra evaluation —
/// regardless of how many inputs there are. This is how PyTorch, JAX and
/// TensorFlow train neural networks.
///
/// ```dart
/// final r = gradientAt((v) => v[0] * v[1] + v[0].sin(), [2, 3]);
/// r.gradient; // [3 + cos 2, 2]
/// ```
class GradNode {
  final double value;

  /// ∂output/∂this after [backward] has run on the output.
  double grad = 0;

  final List<GradNode> _parents;
  final List<double> _local; // ∂this/∂parent, aligned with _parents

  /// A leaf node: an input or a constant.
  GradNode(num value)
    : value = value.toDouble(),
      _parents = const [],
      _local = const [];

  GradNode._(this.value, this._parents, this._local);

  static GradNode _lift(Object other) => switch (other) {
    GradNode n => n,
    num v => GradNode(v),
    _ => throw ArgumentError.value(other, 'other', 'must be num or GradNode'),
  };

  GradNode operator +(Object other) {
    final b = _lift(other);
    return GradNode._(value + b.value, [this, b], const [1, 1]);
  }

  GradNode operator -(Object other) {
    final b = _lift(other);
    return GradNode._(value - b.value, [this, b], const [1, -1]);
  }

  GradNode operator -() => GradNode._(-value, [this], const [-1]);

  GradNode operator *(Object other) {
    final b = _lift(other);
    return GradNode._(value * b.value, [this, b], [b.value, value]);
  }

  GradNode operator /(Object other) {
    final b = _lift(other);
    return GradNode._(
      value / b.value,
      [this, b],
      [1 / b.value, -value / (b.value * b.value)],
    );
  }

  GradNode pow(Object exponent) {
    if (exponent is num) {
      final n = exponent.toDouble();
      return GradNode._(
        math.pow(value, n).toDouble(),
        [this],
        [n * math.pow(value, n - 1)],
      );
    }
    final e = _lift(exponent);
    final result = math.pow(value, e.value).toDouble();
    return GradNode._(
      result,
      [this, e],
      [e.value * math.pow(value, e.value - 1), result * math.log(value)],
    );
  }

  GradNode _unary(double f, double fPrime) => GradNode._(f, [this], [fPrime]);

  GradNode sin() => _unary(math.sin(value), math.cos(value));
  GradNode cos() => _unary(math.cos(value), -math.sin(value));
  GradNode exp() {
    final e = math.exp(value);
    return _unary(e, e);
  }

  GradNode log() => _unary(math.log(value), 1 / value);
  GradNode sqrt() {
    final s = math.sqrt(value);
    return _unary(s, 0.5 / s);
  }

  GradNode tanh() {
    final t = _tanh(value);
    return _unary(t, 1 - t * t);
  }

  GradNode sigmoid() {
    final s = _sigmoid(value);
    return _unary(s, s * (1 - s));
  }

  GradNode relu() => _unary(math.max(0, value), value > 0 ? 1 : 0);
  GradNode abs() => _unary(value.abs(), value.sign);

  /// Sum of many nodes as a single graph node (keeps long sums shallow).
  static GradNode sum(Iterable<GradNode> nodes) {
    final list = nodes.toList();
    return GradNode._(
      list.fold(0.0, (s, n) => s + n.value),
      list,
      List.filled(list.length, 1.0),
    );
  }

  /// Backpropagation: sets [grad] on every node this output depends on.
  ///
  /// Nodes are visited in reverse topological order so each node's gradient
  /// is complete before it is pushed to its parents. The traversal is
  /// iterative, so graphs millions of operations deep do not overflow the
  /// call stack.
  void backward() {
    final order = <GradNode>[];
    final visited = Set<GradNode>.identity();
    final stack = <(GradNode, bool)>[(this, false)];
    while (stack.isNotEmpty) {
      final (node, expanded) = stack.removeLast();
      if (expanded) {
        order.add(node);
        continue;
      }
      if (!visited.add(node)) continue;
      stack.add((node, true));
      for (final p in node._parents) {
        if (!visited.contains(p)) stack.add((p, false));
      }
    }
    for (final n in order) {
      n.grad = 0;
    }
    grad = 1;
    for (final node in order.reversed) {
      for (var i = 0; i < node._parents.length; i++) {
        node._parents[i].grad += node.grad * node._local[i];
      }
    }
  }

  @override
  String toString() => 'GradNode($value, grad=$grad)';
}

/// Value and exact gradient of a scalar function of many inputs, by
/// reverse-mode autodiff (one forward pass + one backward pass).
({double value, List<double> gradient}) gradientAt(
  GradNode Function(List<GradNode> x) f,
  List<num> x,
) {
  final inputs = [for (final v in x) GradNode(v)];
  final output = f(inputs);
  output.backward();
  return (value: output.value, gradient: [for (final n in inputs) n.grad]);
}

/// Hessian matrix H[i][j] = ∂²f/∂xᵢ∂xⱼ: central differences of the exact
/// reverse-mode gradient, symmetrised. Accurate to about 1e-8 relative.
List<List<double>> hessianAt(
  GradNode Function(List<GradNode> x) f,
  List<num> x,
) {
  final n = x.length;
  final h = List<List<double>>.generate(n, (_) => List.filled(n, 0));
  for (var j = 0; j < n; j++) {
    final step = 6.055454452393343e-6 * math.max(1, x[j].abs());
    final plus = [for (var i = 0; i < n; i++) i == j ? x[i] + step : x[i]];
    final minus = [for (var i = 0; i < n; i++) i == j ? x[i] - step : x[i]];
    final gp = gradientAt(f, plus).gradient;
    final gm = gradientAt(f, minus).gradient;
    for (var i = 0; i < n; i++) {
      h[i][j] = (gp[i] - gm[i]) / (2 * step);
    }
  }
  for (var i = 0; i < n; i++) {
    for (var j = i + 1; j < n; j++) {
      final avg = (h[i][j] + h[j][i]) / 2;
      h[i][j] = avg;
      h[j][i] = avg;
    }
  }
  return h;
}
