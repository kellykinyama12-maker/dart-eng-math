import 'dart:math' as math;

// ---------------------------------------------------------------------------
// Vectors (plain List<num>, so they interoperate with any numeric list)
// ---------------------------------------------------------------------------

void _checkSameLength(List<num> a, List<num> b) {
  if (a.length != b.length) {
    throw ArgumentError(
      'Vectors must have the same length '
      '(${a.length} != ${b.length})',
    );
  }
}

/// a · b = Σ aᵢbᵢ
double dot(List<num> a, List<num> b) {
  _checkSameLength(a, b);
  var sum = 0.0;
  for (var i = 0; i < a.length; i++) {
    sum += a[i] * b[i];
  }
  return sum;
}

/// Euclidean length |a|.
double norm(List<num> a) => math.sqrt(dot(a, a));

List<double> addVectors(List<num> a, List<num> b) {
  _checkSameLength(a, b);
  return [for (var i = 0; i < a.length; i++) (a[i] + b[i]).toDouble()];
}

List<double> subtractVectors(List<num> a, List<num> b) {
  _checkSameLength(a, b);
  return [for (var i = 0; i < a.length; i++) (a[i] - b[i]).toDouble()];
}

List<double> scaleVector(List<num> a, num k) => [
  for (final x in a) (x * k).toDouble(),
];

/// Unit vector in the direction of [a].
List<double> normalize(List<num> a) {
  final length = norm(a);
  if (length == 0) throw ArgumentError('Cannot normalize the zero vector');
  return scaleVector(a, 1 / length);
}

/// cos θ between two vectors, in [-1, 1]. The standard similarity measure
/// for embeddings and recommendation vectors.
double cosineSimilarity(List<num> a, List<num> b) {
  final denominator = norm(a) * norm(b);
  if (denominator == 0) throw ArgumentError('Zero vector has no direction');
  return dot(a, b) / denominator;
}

/// Euclidean distance |a - b|.
double distance(List<num> a, List<num> b) => norm(subtractVectors(a, b));

/// 3D cross product a × b: perpendicular to both, length = area of the
/// parallelogram they span.
List<double> cross(List<num> a, List<num> b) {
  if (a.length != 3 || b.length != 3) {
    throw ArgumentError('Cross product is defined for 3D vectors');
  }
  return [
    (a[1] * b[2] - a[2] * b[1]).toDouble(),
    (a[2] * b[0] - a[0] * b[2]).toDouble(),
    (a[0] * b[1] - a[1] * b[0]).toDouble(),
  ];
}

/// Projection of [a] onto [b]: the component of a along b.
List<double> project(List<num> a, List<num> b) =>
    scaleVector(b, dot(a, b) / dot(b, b));

/// 2D orientation test: > 0 if c is left of the line a→b, < 0 if right,
/// 0 if collinear. The building block of convex hulls and segment
/// intersection.
double orientation(List<num> a, List<num> b, List<num> c) =>
    ((b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])).toDouble();

// ---------------------------------------------------------------------------
// Matrices
// ---------------------------------------------------------------------------

/// Dense row-major matrix of doubles.
class Matrix {
  final int rows;
  final int cols;
  final List<double> _data;

  Matrix._(this.rows, this.cols, this._data);

  /// rows × cols matrix of zeros.
  Matrix.zeros(this.rows, this.cols)
    : _data = List<double>.filled(rows * cols, 0.0);

  factory Matrix.identity(int n) {
    final m = Matrix.zeros(n, n);
    for (var i = 0; i < n; i++) {
      m.set(i, i, 1);
    }
    return m;
  }

  factory Matrix.fromRows(List<List<num>> rows) {
    if (rows.isEmpty) throw ArgumentError('Matrix needs at least one row');
    final cols = rows.first.length;
    if (rows.any((r) => r.length != cols)) {
      throw ArgumentError('All rows must have the same length');
    }
    return Matrix._(rows.length, cols, [
      for (final r in rows)
        for (final x in r) x.toDouble(),
    ]);
  }

  /// 2D rotation by [theta] radians (counter-clockwise).
  factory Matrix.rotation2D(num theta) => Matrix.fromRows([
    [math.cos(theta), -math.sin(theta)],
    [math.sin(theta), math.cos(theta)],
  ]);

  bool get isSquare => rows == cols;

  double at(int i, int j) => _data[i * cols + j];

  void set(int i, int j, num value) => _data[i * cols + j] = value.toDouble();

  List<List<double>> toRows() => [
    for (var i = 0; i < rows; i++) _data.sublist(i * cols, (i + 1) * cols),
  ];

  Matrix copy() => Matrix._(rows, cols, List.of(_data));

  Matrix transpose() {
    final t = Matrix.zeros(cols, rows);
    for (var i = 0; i < rows; i++) {
      for (var j = 0; j < cols; j++) {
        t.set(j, i, at(i, j));
      }
    }
    return t;
  }

  Matrix operator +(Matrix other) => _elementwise(other, (a, b) => a + b);

  Matrix operator -(Matrix other) => _elementwise(other, (a, b) => a - b);

  Matrix _elementwise(Matrix other, double Function(double, double) op) {
    if (rows != other.rows || cols != other.cols) {
      throw ArgumentError('Matrix dimensions must match');
    }
    return Matrix._(rows, cols, [
      for (var i = 0; i < _data.length; i++) op(_data[i], other._data[i]),
    ]);
  }

  Matrix scaled(num k) => Matrix._(rows, cols, [for (final x in _data) x * k]);

  /// Matrix product, O(rows · cols · other.cols).
  Matrix operator *(Matrix other) {
    if (cols != other.rows) {
      throw ArgumentError(
        'Cannot multiply $rows×$cols by '
        '${other.rows}×${other.cols}',
      );
    }
    final result = Matrix.zeros(rows, other.cols);
    for (var i = 0; i < rows; i++) {
      for (var k = 0; k < cols; k++) {
        // i-k-j loop order walks both matrices row-wise: cache friendly.
        final a = at(i, k);
        if (a == 0) continue;
        for (var j = 0; j < other.cols; j++) {
          result._data[i * other.cols + j] += a * other.at(k, j);
        }
      }
    }
    return result;
  }

  /// Matrix × vector.
  List<double> apply(List<num> v) {
    if (v.length != cols) throw ArgumentError('Vector length must be $cols');
    return [
      for (var i = 0; i < rows; i++)
        [for (var j = 0; j < cols; j++) at(i, j) * v[j]]
            .fold(0.0, (s, x) => s + x),
    ];
  }

  /// Aⁿ by repeated squaring: O(log n) matrix multiplications.
  Matrix pow(int n) {
    _requireSquare();
    if (n < 0) return inverse().pow(-n);
    var result = Matrix.identity(rows);
    var base = this;
    while (n > 0) {
      if (n.isOdd) result = result * base;
      base = base * base;
      n >>= 1;
    }
    return result;
  }

  void _requireSquare() {
    if (!isSquare) throw StateError('Matrix must be square ($rows×$cols)');
  }

  /// LU decomposition with partial pivoting (PA = LU), or null if singular.
  _LU? _decompose() {
    _requireSquare();
    final n = rows;
    final a = toRows();
    final perm = List<int>.generate(n, (i) => i);
    var sign = 1;
    final scale = _data.fold(0.0, (m, x) => math.max(m, x.abs()));
    final tolerance = 1e-12 * (scale == 0 ? 1 : scale);

    for (var k = 0; k < n; k++) {
      var pivot = k;
      for (var i = k + 1; i < n; i++) {
        if (a[i][k].abs() > a[pivot][k].abs()) pivot = i;
      }
      if (a[pivot][k].abs() <= tolerance) return null;
      if (pivot != k) {
        final row = a[k];
        a[k] = a[pivot];
        a[pivot] = row;
        final p = perm[k];
        perm[k] = perm[pivot];
        perm[pivot] = p;
        sign = -sign;
      }
      for (var i = k + 1; i < n; i++) {
        a[i][k] /= a[k][k];
        for (var j = k + 1; j < n; j++) {
          a[i][j] -= a[i][k] * a[k][j];
        }
      }
    }
    return _LU(a, perm, sign);
  }

  /// det(A). 0 for singular matrices.
  double determinant() {
    final lu = _decompose();
    if (lu == null) return 0;
    var det = lu.sign.toDouble();
    for (var i = 0; i < rows; i++) {
      det *= lu.lu[i][i];
    }
    return det;
  }

  /// Solves A·x = b with Gaussian elimination (LU + partial pivoting).
  /// Throws [StateError] if A is singular.
  List<double> solve(List<num> b) {
    if (b.length != rows) throw ArgumentError('b must have length $rows');
    final lu = _decompose();
    if (lu == null) throw StateError('Matrix is singular');
    return lu.solve(b);
  }

  /// A⁻¹. Prefer [solve] when you only need A⁻¹·b: it is faster and more
  /// accurate.
  Matrix inverse() {
    final lu = _decompose();
    if (lu == null) throw StateError('Matrix is singular');
    final inv = Matrix.zeros(rows, cols);
    for (var j = 0; j < cols; j++) {
      final column = lu.solve([for (var i = 0; i < rows; i++) i == j ? 1 : 0]);
      for (var i = 0; i < rows; i++) {
        inv.set(i, j, column[i]);
      }
    }
    return inv;
  }

  @override
  String toString() => toRows()
      .map((r) => r.map((x) => x.toStringAsFixed(4).padLeft(10)).join())
      .join('\n');
}

class _LU {
  final List<List<double>> lu;
  final List<int> perm;
  final int sign;

  _LU(this.lu, this.perm, this.sign);

  List<double> solve(List<num> b) {
    final n = lu.length;
    // Forward substitution: L·y = P·b (L has an implicit unit diagonal).
    final y = List<double>.filled(n, 0);
    for (var i = 0; i < n; i++) {
      var sum = b[perm[i]].toDouble();
      for (var j = 0; j < i; j++) {
        sum -= lu[i][j] * y[j];
      }
      y[i] = sum;
    }
    // Back substitution: U·x = y.
    final x = List<double>.filled(n, 0);
    for (var i = n - 1; i >= 0; i--) {
      var sum = y[i];
      for (var j = i + 1; j < n; j++) {
        sum -= lu[i][j] * x[j];
      }
      x[i] = sum / lu[i][i];
    }
    return x;
  }
}

/// Dominant eigenvalue and eigenvector of a square matrix by power
/// iteration: repeatedly apply A and renormalise. Converges when the
/// largest-magnitude eigenvalue is unique. This is how PageRank is computed.
({double value, List<double> vector, int iterations}) powerIteration(
  Matrix a, {
  double tolerance = 1e-12,
  int maxIterations = 10000,
}) {
  var v = normalize(List<double>.filled(a.rows, 1));
  var lambda = 0.0;
  for (var i = 1; i <= maxIterations; i++) {
    final w = a.apply(v);
    final next = dot(v, w); // Rayleigh quotient (v is unit length)
    final wNorm = norm(w);
    if (wNorm == 0) return (value: 0, vector: v, iterations: i);
    v = scaleVector(w, 1 / wNorm);
    if ((next - lambda).abs() < tolerance * math.max(1, next.abs())) {
      return (value: next, vector: v, iterations: i);
    }
    lambda = next;
  }
  return (value: lambda, vector: v, iterations: maxIterations);
}

/// PageRank of a directed graph given as adjacency lists
/// (links[i] = pages that page i links to). Returns scores summing to 1.
List<double> pageRank(
  List<List<int>> links, {
  double damping = 0.85,
  double tolerance = 1e-12,
  int maxIterations = 1000,
}) {
  final n = links.length;
  var rank = List<double>.filled(n, 1 / n);
  for (var iteration = 0; iteration < maxIterations; iteration++) {
    final next = List<double>.filled(n, (1 - damping) / n);
    for (var page = 0; page < n; page++) {
      final out = links[page];
      if (out.isEmpty) {
        // Dangling page: spread its rank evenly.
        for (var j = 0; j < n; j++) {
          next[j] += damping * rank[page] / n;
        }
      } else {
        for (final target in out) {
          next[target] += damping * rank[page] / out.length;
        }
      }
    }
    final change = [for (var i = 0; i < n; i++) (next[i] - rank[i]).abs()]
        .fold(0.0, (s, x) => s + x);
    rank = next;
    if (change < tolerance) break;
  }
  return rank;
}
