// Linear algebra from scratch, for programmers.
//
// Run with: dart run bin/linear_algebra_intuition.dart
// Longer write-up: doc/linear-algebra-from-scratch.md
//
// THE ONE-LINE VERSION
// A vector is a List<double>. A matrix is a 2D array that turns one vector
// into another, and every operation is a dot product (multiply pairs, add
// them up) inside a loop.
//
// SECTIONS
//   1. Vectors are lists: adding and scaling.
//   2. The dot product: multiply pairs, add them up.
//   3. Length, angle and cosine similarity.
//   4. Matrices are 2D arrays: A_ij = row i, column j.
//   5. Matrix × vector, two ways: a dot product per row, a mix of columns.
//   6. A matrix is a function that moves points: scale, rotate, shear.
//   7. Matrix × matrix = doing one transformation after another.
//   8. Identity and transpose.
//   9. Ax = b: a system of equations, solved by elimination.
//  10. The inverse, and why you solve instead.
//  11. The determinant: how much area gets scaled. Cramer's rule.
//  12. Eigenvectors: directions that only stretch. Power iteration,
//      Markov steady state and PageRank.
//  13. Exercise answers.
import 'dart:math' as math;

import 'package:dart_eng_math/dart_eng_math.dart';

void section(String title) => print('\n=== $title ===');

String fixed(num x, [int digits = 4]) {
  // Avoid printing "-0.0000" for tiny rounding leftovers.
  final limit = 0.5 * math.pow(10, -digits);
  return (x.abs() < limit ? 0.0 : x).toStringAsFixed(digits);
}

String vec(List<num> v, [int digits = 2]) =>
    '[${v.map((x) => fixed(x, digits)).join(', ')}]';

void printMatrix(String name, Matrix m, [int digits = 2]) {
  final rows = m.toRows();
  for (var i = 0; i < rows.length; i++) {
    final label = i == 0 ? '$name =' : '';
    final cells = rows[i].map((x) => fixed(x, digits).padLeft(digits + 4));
    print('${label.padLeft(name.length + 2)} [${cells.join()} ]');
  }
}

void main() {
  // ---------------------------------------------------------------------
  // 1. VECTORS ARE LISTS
  //
  // A vector is an ordered list of numbers, written v (bold) or v⃗ (arrow).
  // Its entries are its components v₁, v₂, … (maths counts from 1; Dart
  // counts from 0, so v₁ is v[0]). Adding two vectors adds matching
  // components; scaling multiplies every component by the same number.
  // ---------------------------------------------------------------------
  section('1. Vectors are lists: add and scale');
  final a = [3.0, 1.0];
  final b = [1.0, 2.0];
  print('a = $a   b = $b');
  print('a + b = ${addVectors(a, b)}   (add matching components)');
  print('2a    = ${scaleVector(a, 2)}   (double every component)');
  print('a − b = ${subtractVectors(a, b)}   (the arrow from b to a)');

  // ---------------------------------------------------------------------
  // 2. THE DOT PRODUCT
  //
  //   a · b = Σ aᵢ bᵢ = a₁b₁ + a₂b₂ + … + aₙbₙ
  // Multiply matching components, then add them up. A shopping basket is
  // the classic example: quantities · prices = the bill.
  // ---------------------------------------------------------------------
  section('2. The dot product: multiply pairs, add them up');
  final quantities = [2.0, 1.0, 3.0]; // coffees, muffins, juices
  final prices = [3.0, 2.0, 4.0];
  var bill = 0.0;
  for (var i = 0; i < quantities.length; i++) {
    bill += quantities[i] * prices[i];
  }
  print('quantities = $quantities   prices = $prices');
  print(
    'loop: 2×3 + 1×2 + 3×4 = $bill   library dot() = '
    '${dot(quantities, prices)}',
  );

  // ---------------------------------------------------------------------
  // 3. LENGTH, ANGLE AND COSINE SIMILARITY
  //
  // Length (norm) ‖v‖ comes from Pythagoras: √(v₁² + v₂² + …) = √(v · v).
  // The dot product also measures alignment:
  //   a · b = ‖a‖ ‖b‖ cos θ        (θ = angle between the arrows)
  // so cos θ = a · b / (‖a‖ ‖b‖): 1 = same direction, 0 = at right angles,
  // −1 = opposite. That ratio is cosine similarity, the score behind
  // embedding search.
  // ---------------------------------------------------------------------
  section('3. Length, angle and cosine similarity');
  final v = [3.0, 4.0];
  print('v = $v   ‖v‖ = √(3² + 4²) = √${dot(v, v)} = ${norm(v)}');
  final east = [1.0, 0.0];
  for (final other in [
    [1.0, 1.0],
    [0.0, 2.0],
    [-1.0, 0.0],
  ]) {
    final cosTheta = cosineSimilarity(east, other);
    final degrees = math.acos(cosTheta) * 180 / math.pi;
    print(
      'a = $east  b = ${other.toString().padRight(11)} a·b = '
      '${dot(east, other).toString().padLeft(4)}  cos θ = '
      '${fixed(cosTheta).padLeft(7)}  θ = ${fixed(degrees, 0)}°',
    );
  }
  final embeddings = {
    'kitten': [0.85, 0.75, 0.20],
    'puppy': [0.70, 0.30, 0.25],
    'car': [0.10, 0.20, 0.95],
  };
  final query = [0.90, 0.80, 0.10]; // "cat"
  print('query "cat" = $query');
  for (final entry in embeddings.entries) {
    print(
      '  cosine similarity with ${entry.key.padRight(6)} = '
      '${fixed(cosineSimilarity(query, entry.value))}',
    );
  }

  // ---------------------------------------------------------------------
  // 4. MATRICES ARE 2D ARRAYS
  //
  // A matrix is a grid of numbers with m rows and n columns: an "m×n"
  // matrix. A_ij is the entry in row i, column j (row first, always).
  // Maths counts from 1; Matrix.at counts from 0.
  // ---------------------------------------------------------------------
  section('4. Matrices are 2D arrays');
  final sales = Matrix.fromRows([
    [1, 2, 3],
    [4, 5, 6],
  ]);
  printMatrix('A', sales, 0);
  print('size: ${sales.rows}×${sales.cols} (rows × columns)');
  print('A₁₂ (row 1, column 2) = sales.at(0, 1) = ${sales.at(0, 1)}');
  print('A₂₃ (row 2, column 3) = sales.at(1, 2) = ${sales.at(1, 2)}');

  // ---------------------------------------------------------------------
  // 5. MATRIX × VECTOR, TWO WAYS
  //
  // Row view:    (Ax)ᵢ = row i · x               (one dot product per row)
  // Column view: Ax = x₁·(column 1) + x₂·(column 2) + …   (a mix of columns)
  // Same arithmetic, grouped differently.
  // ---------------------------------------------------------------------
  section('5. Matrix × vector: rows view and columns view');
  final m = Matrix.fromRows([
    [2, 1],
    [1, 3],
  ]);
  final x = [3.0, 2.0];
  printMatrix('A', m, 0);
  print('x = $x');
  final rowsView = [for (final row in m.toRows()) dot(row, x)];
  print('rows view:    [row1·x, row2·x] = [2×3 + 1×2, 1×3 + 3×2] = $rowsView');
  final cols = m.transpose().toRows();
  final columnsView = addVectors(
    scaleVector(cols[0], x[0]),
    scaleVector(cols[1], x[1]),
  );
  print('columns view: 3×${cols[0]} + 2×${cols[1]} = $columnsView');
  print('library: A.apply(x) = ${m.apply(x)}');

  // ---------------------------------------------------------------------
  // 6. A MATRIX IS A FUNCTION THAT MOVES POINTS
  //
  // Feed in a point, get a point out. The columns of a 2×2 matrix are
  // where the two unit arrows (1, 0) and (0, 1) end up; everything else
  // follows from the columns view.
  // ---------------------------------------------------------------------
  section('6. Matrices move points: scale, rotate, shear');
  final p = [2.0, 1.0];
  final transforms = {
    'scale x by 2, y by 3': Matrix.fromRows([
      [2, 0],
      [0, 3],
    ]),
    'rotate 90° anticlockwise': Matrix.rotation2D(math.pi / 2),
    'shear (x += y)': Matrix.fromRows([
      [1, 1],
      [0, 1],
    ]),
  };
  print('point p = $p');
  for (final entry in transforms.entries) {
    final t = entry.value;
    print(
      '${entry.key.padRight(25)} (1,0) → ${vec(t.apply([1, 0]))}  '
      '(0,1) → ${vec(t.apply([0, 1]))}  p → ${vec(t.apply(p))}',
    );
  }

  // ---------------------------------------------------------------------
  // 7. MATRIX × MATRIX = ONE TRANSFORMATION AFTER ANOTHER
  //
  // (AB)ᵢⱼ = row i of A · column j of B. As functions, (AB)x = A(Bx):
  // apply B first, then A. Rotating then stretching is not the same as
  // stretching then rotating, so AB ≠ BA in general.
  // ---------------------------------------------------------------------
  section('7. Matrix × matrix: composing transformations');
  final rotate = Matrix.fromRows([
    [0, -1],
    [1, 0],
  ]);
  final stretch = Matrix.fromRows([
    [2, 0],
    [0, 1],
  ]);
  Matrix multiply(Matrix a, Matrix b) {
    final c = Matrix.zeros(a.rows, b.cols);
    for (var i = 0; i < a.rows; i++) {
      for (var j = 0; j < b.cols; j++) {
        var sum = 0.0;
        for (var k = 0; k < a.cols; k++) {
          sum += a.at(i, k) * b.at(k, j);
        }
        c.set(i, j, sum);
      }
    }
    return c;
  }

  final q = [1.0, 1.0];
  final sr = multiply(stretch, rotate);
  final rs = multiply(rotate, stretch);
  printMatrix('S·R', sr, 0);
  printMatrix('R·S', rs, 0);
  print(
    'triple loop matches library S * R: '
    '${sr.toRows().toString() == (stretch * rotate).toRows().toString()}',
  );
  print('q = $q');
  print(
    'rotate, then stretch: S(Rq) = ${stretch.apply(rotate.apply(q))}'
    '   (S·R)q = ${sr.apply(q)}',
  );
  print(
    'stretch, then rotate: R(Sq) = ${rotate.apply(stretch.apply(q))}'
    '   (R·S)q = ${rs.apply(q)}',
  );

  // ---------------------------------------------------------------------
  // 8. IDENTITY AND TRANSPOSE
  //
  // I: 1s on the diagonal, 0s elsewhere. The "do nothing" transformation:
  // Ix = x and AI = IA = A, like multiplying by 1.
  // Aᵀ: flip rows and columns, (Aᵀ)ᵢⱼ = Aⱼᵢ. An m×n matrix becomes n×m.
  // ---------------------------------------------------------------------
  section('8. Identity and transpose');
  final identity = Matrix.identity(2);
  printMatrix('I', identity, 0);
  print('I·p = ${identity.apply(p)}   (p unchanged)');
  printMatrix('A', sales, 0);
  printMatrix('Aᵀ', sales.transpose(), 0);

  // ---------------------------------------------------------------------
  // 9. Ax = b: A SYSTEM OF EQUATIONS
  //
  // Two orders at a café:   2 coffees + 1 muffin  = 8
  //                         1 coffee  + 3 muffins = 9
  // Unknown prices x = (c, m). In matrix form: A x = b. Solve by
  // elimination: subtract a multiple of row 1 from row 2 to remove c,
  // solve for m, then substitute back for c.
  // ---------------------------------------------------------------------
  section('9. Ax = b: solving a system of equations');
  final rows = [
    [2.0, 1.0, 8.0],
    [1.0, 3.0, 9.0],
  ];
  print('row 1: ${rows[0][0]}c + ${rows[0][1]}m = ${rows[0][2]}');
  print('row 2: ${rows[1][0]}c + ${rows[1][1]}m = ${rows[1][2]}');
  final factor = rows[1][0] / rows[0][0];
  for (var j = 0; j < 3; j++) {
    rows[1][j] -= factor * rows[0][j];
  }
  print(
    'row 2 − $factor × row 1: ${rows[1][0]}c + ${rows[1][1]}m = '
    '${rows[1][2]}',
  );
  final muffin = rows[1][2] / rows[1][1];
  final coffee = (rows[0][2] - rows[0][1] * muffin) / rows[0][0];
  print(
    'so m = ${rows[1][2]} / ${rows[1][1]} = $muffin, then '
    'c = (8 − 1×$muffin) / 2 = $coffee',
  );
  print('library: A.solve([8, 9]) = ${m.solve([8, 9])}');
  final orders = Matrix.fromRows([
    [2, 1, 1],
    [1, 2, 0],
    [0, 1, 3],
  ]);
  final totals = [12.0, 7.0, 14.0];
  final itemPrices = orders.solve(totals);
  print('three items, three orders, totals $totals:');
  print('  prices (coffee, muffin, juice) = ${vec(itemPrices)}');
  print('  check A·x = ${vec(orders.apply(itemPrices))}');

  // ---------------------------------------------------------------------
  // 10. THE INVERSE, AND WHY YOU SOLVE INSTEAD
  //
  // A⁻¹ undoes A: A⁻¹A = I, so x = A⁻¹b. Handy on paper, but computing
  // A⁻¹ costs about 3× the work of one solve and adds rounding error.
  // The Hilbert matrix Hᵢⱼ = 1/(i + j − 1) is a famous hard case.
  // ---------------------------------------------------------------------
  section('10. The inverse A⁻¹, and why you solve instead');
  final inv = m.inverse();
  printMatrix('A⁻¹', inv, 1);
  printMatrix('A⁻¹A', inv * m, 1);
  print('A⁻¹ · [8, 9] = ${vec(inv.apply([8, 9]))}   (same prices)');
  const n = 10;
  final hilbert = Matrix.fromRows([
    for (var i = 1; i <= n; i++) [for (var j = 1; j <= n; j++) 1 / (i + j - 1)],
  ]);
  final ones = List<double>.filled(n, 1);
  final hb = hilbert.apply(ones);
  double residual(List<double> guess) =>
      norm(subtractVectors(hilbert.apply(guess), hb));
  final viaSolve = hilbert.solve(hb);
  final viaInverse = hilbert.inverse().apply(hb);
  print('10×10 Hilbert matrix, b chosen so the true x is all 1s:');
  double error(List<double> guess) => norm(subtractVectors(guess, ones));
  print(
    '  solve:         ‖Ax − b‖ = '
    '${residual(viaSolve).toStringAsExponential(1)}   '
    'error in x = ${error(viaSolve).toStringAsExponential(1)}',
  );
  print(
    '  inverse × b:   ‖Ax − b‖ = '
    '${residual(viaInverse).toStringAsExponential(1)}   '
    'error in x = ${error(viaInverse).toStringAsExponential(1)}',
  );

  // ---------------------------------------------------------------------
  // 11. THE DETERMINANT: AREA SCALING
  //
  // Transform the unit square (area 1). The area of the shape you get is
  // |det A|. For a 2×2 matrix [[a, b], [c, d]], det = ad − bc.
  // Negative det = the shape got mirrored. det = 0 = space squashed onto a
  // line: information is lost, so there is no inverse and Ax = b has no
  // unique solution.
  // ---------------------------------------------------------------------
  section('11. The determinant: how much area is scaled');
  double areaOfImage(Matrix t) {
    // Shoelace formula on the transformed corners of the unit square.
    final corners = [
      for (final c in [
        [0, 0],
        [1, 0],
        [1, 1],
        [0, 1],
      ])
        t.apply(c),
    ];
    var twice = 0.0;
    for (var i = 0; i < 4; i++) {
      final p1 = corners[i], p2 = corners[(i + 1) % 4];
      twice += p1[0] * p2[1] - p2[0] * p1[1];
    }
    return twice.abs() / 2;
  }

  final detExamples = {
    ...transforms,
    'mirror (swap x and y)': Matrix.fromRows([
      [0, 1],
      [1, 0],
    ]),
    'squash [[1, 2], [2, 4]]': Matrix.fromRows([
      [1, 2],
      [2, 4],
    ]),
  };
  for (final entry in detExamples.entries) {
    print(
      '${entry.key.padRight(25)} det = '
      '${fixed(entry.value.determinant(), 2).padLeft(5)}   '
      'area of unit square after = ${fixed(areaOfImage(entry.value), 2)}',
    );
  }
  final flat = detExamples['squash [[1, 2], [2, 4]]']!;
  print(
    'squash sends (1,0) → ${vec(flat.apply([1, 0]), 0)} and '
    '(0,1) → ${vec(flat.apply([0, 1]), 0)}: both on the line y = 2x',
  );
  try {
    flat.solve([1, 1]);
  } on StateError catch (e) {
    print('solve([1, 1]) → StateError: ${e.message}');
  }

  // CRAMER'S RULE: Ax = b FROM AREAS
  //
  // b = c·(column 1) + m·(column 2). Swap column 1 for b: the parallelogram
  // spanned by b and column 2 has c times the area of the original one
  // (the m·column-2 part is a shear along column 2, which keeps area). So
  // c = det(A with column 1 replaced by b) / det(A). Same for m.
  final detA = m.determinant();
  final detC = Matrix.fromRows([
    [8, 1],
    [9, 3],
  ]).determinant();
  final detM = Matrix.fromRows([
    [2, 8],
    [1, 9],
  ]).determinant();
  print(
    'Cramer, café orders: det A = ${fixed(detA, 2)}   '
    'det [b | col 2] = ${fixed(detC, 2)}   det [col 1 | b] = ${fixed(detM, 2)}',
  );
  print(
    '  c = ${fixed(detC, 2)} / ${fixed(detA, 2)} = ${fixed(detC / detA, 2)}'
    '   m = ${fixed(detM, 2)} / ${fixed(detA, 2)} = ${fixed(detM / detA, 2)}',
  );
  final viaCramer = cramer(orders.toRows(), totals);
  print('  cramer(three orders) = ${vec(viaCramer)}   (same as solve)');
  print('  rough cost in multiplications:');
  print('     n   Cramer by cofactors   elimination');
  for (final size in [2, 3, 5, 10]) {
    var factorial = 1;
    for (var k = 2; k <= size; k++) {
      factorial *= k;
    }
    print(
      '  ${size.toString().padLeft(4)}   '
      '${((size + 1) * factorial).toString().padLeft(19)}   '
      '${(size * size * size / 3).round().toString().padLeft(11)}',
    );
  }

  // ---------------------------------------------------------------------
  // 12. EIGENVECTORS: DIRECTIONS THAT ONLY STRETCH
  //
  //   A v = λ v
  // Most arrows change direction when A acts on them. An eigenvector v
  // keeps its direction and is only stretched by the eigenvalue λ
  // (lambda). Power iteration finds the biggest one: apply A, rescale,
  // repeat. Every other direction fades away.
  // ---------------------------------------------------------------------
  section('12. Eigenvectors: Av = λv and power iteration');
  final e = Matrix.fromRows([
    [2, 1],
    [1, 2],
  ]);
  printMatrix('A', e, 0);
  for (final arrow in [
    [1.0, 0.0],
    [1.0, 1.0],
    [1.0, -1.0],
  ]) {
    print('A·${vec(arrow, 0).padRight(7)} = ${vec(e.apply(arrow), 0)}');
  }
  var guess = [1.0, 0.0];
  for (var step = 1; step <= 6; step++) {
    final w = e.apply(guess);
    final lambda = dot(guess, w) / dot(guess, guess);
    guess = normalize(w);
    print('step $step: v = ${vec(guess, 4)}   λ estimate = ${fixed(lambda)}');
  }
  final eig = powerIteration(e);
  print(
    'library powerIteration: λ = ${fixed(eig.value)}  v = '
    '${vec(eig.vector, 4)}  after ${eig.iterations} iterations',
  );

  // Markov chain: tomorrow's weather depends only on today's.
  final weather = MarkovChain(
    ['sunny', 'rainy'],
    [
      [0.9, 0.1],
      [0.5, 0.5],
    ],
  );
  print('weather chain: sunny → sunny 0.9, rainy → sunny 0.5');
  var dist = <double>[0, 1]; // start: rainy for sure
  for (var day = 0; day <= 20; day++) {
    if ([0, 1, 2, 5, 10, 20].contains(day)) {
      print(
        '  day ${day.toString().padLeft(2)}: P(sunny, rainy) = '
        '${vec(dist, 4)}',
      );
    }
    dist = weather.step(dist);
  }
  final steady = weather.stationaryDistribution();
  print(
    '  stationaryDistribution() = '
    '${steady.map((k, p) => MapEntry(k, fixed(p)))}',
  );
  final pT = Matrix.fromRows(weather.transitions).transpose();
  final pi = steady.values.toList();
  print('  Pᵀ·π = ${vec(pT.apply(pi), 4)} = π: an eigenvector with λ = 1');

  // PageRank: the steady state of a random surfer on a link graph.
  final links = [
    [1, 2], // page 0 links to pages 1 and 2
    [2],
    [0],
    [2],
  ];
  final ranks = pageRank(links);
  const damping = 0.85;
  final google = Matrix.zeros(4, 4);
  for (var i = 0; i < 4; i++) {
    for (var j = 0; j < 4; j++) {
      final follow = links[j].contains(i) ? 1 / links[j].length : 0.0;
      google.set(i, j, damping * follow + (1 - damping) / 4);
    }
  }
  final top = powerIteration(google).vector;
  final total = top.fold(0.0, (s, x) => s + x);
  print('PageRank, links $links:');
  print('  pageRank(links)               = ${vec(ranks, 4)}');
  print(
    '  powerIteration(Google matrix) = '
    '${vec(scaleVector(top, 1 / total), 4)}   (rescaled to sum to 1)',
  );

  // ---------------------------------------------------------------------
  // 13. EXERCISE ANSWERS
  //
  // Every number quoted in the "Exercises" section of the write-up.
  // ---------------------------------------------------------------------
  section('13. Exercise answers');

  // Ex 1: embedding search. Cosine similarity ignores length.
  final exQuery = [1.0, 2.0, 2.0];
  final exDocs = {
    'A': [2.0, 1.0, 2.0],
    'B': [0.0, 3.0, 4.0],
    'C': [4.0, 8.0, 8.0],
  };
  for (final entry in exDocs.entries) {
    print(
      'Ex 1: doc ${entry.key} ${entry.value}  dot = '
      '${fixed(dot(exQuery, entry.value), 1)}  cosine = '
      '${fixed(cosineSimilarity(exQuery, entry.value))}',
    );
  }

  // Ex 2: UI transform. Scale x by 3, rotate 90°, in both orders.
  final exScale = Matrix.fromRows([
    [3, 0],
    [0, 1],
  ]);
  final exRotate = Matrix.fromRows([
    [0, -1],
    [1, 0],
  ]);
  final corner = [2.0, 1.0];
  printMatrix('Ex 2: R·S', exRotate * exScale, 0);
  print(
    'Ex 2: scale then rotate (R·S)p = ${vec((exRotate * exScale).apply(corner), 0)}'
    '   rotate then scale (S·R)p = ${vec((exScale * exRotate).apply(corner), 0)}',
  );

  // Ex 3: three cloud bills, three unknown hourly prices.
  final usage = Matrix.fromRows([
    [2, 1, 0],
    [1, 2, 1],
    [0, 1, 2],
  ]);
  final bills = [0.5, 1.5, 1.9];
  final hourly = usage.solve(bills);
  print(
    'Ex 3: det = ${fixed(usage.determinant(), 2)}   '
    'prices (small, medium, large) = ${vec(hourly)}   '
    'check = ${vec(usage.apply(hourly))}',
  );

  // Ex 4: which texture transforms can be undone?
  final warp = Matrix.fromRows([
    [3, 1],
    [2, 4],
  ]);
  final squashExample = Matrix.fromRows([
    [2, 4],
    [1, 2],
  ]);
  print(
    'Ex 4: det [[3, 1], [2, 4]] = ${fixed(warp.determinant(), 2)}   '
    '50 px² becomes ${fixed(50 * warp.determinant().abs(), 1)} px²',
  );
  print(
    'Ex 4: det [[2, 4], [1, 2]] = ${fixed(squashExample.determinant(), 2)}'
    '   (no inverse)',
  );

  // Ex 5: Cramer's rule on a 2×2 ticket-pricing system.
  //   3 adults + 2 children = 16,  1 adult + 4 children = 12
  final tickets = [
    [3, 2],
    [1, 4],
  ];
  final ticketTotals = [16, 12];
  final dA = Matrix.fromRows(tickets).determinant();
  final dAdult = Matrix.fromRows([
    [16, 2],
    [12, 4],
  ]).determinant();
  final dChild = Matrix.fromRows([
    [3, 16],
    [1, 12],
  ]).determinant();
  print(
    'Ex 5: det A = ${fixed(dA, 2)}   det [b | col 2] = ${fixed(dAdult, 2)}'
    '   det [col 1 | b] = ${fixed(dChild, 2)}',
  );
  print(
    'Ex 5: adult = ${fixed(dAdult / dA, 2)}   child = '
    '${fixed(dChild / dA, 2)}   cramer() = '
    '${vec(cramer(tickets, ticketTotals))}',
  );

  // Ex 6: free/paid subscription chain.
  final plans = MarkovChain(
    ['free', 'paid'],
    [
      [0.8, 0.2],
      [0.1, 0.9],
    ],
  );
  final plansSteady = plans.stationaryDistribution();
  print(
    'Ex 6: steady state = '
    '${plansSteady.map((k, p) => MapEntry(k, fixed(p)))}',
  );

  // Ex 7: PageRank of a four-page docs site.
  final siteLinks = [
    [1, 2, 3], // home links to everything
    [0],
    [0],
    [0, 2],
  ];
  final siteRanks = pageRank(siteLinks);
  print('Ex 7: pageRank($siteLinks) = ${vec(siteRanks, 4)}');
  print('Ex 7: sum = ${fixed(siteRanks.fold(0.0, (s, x) => s + x))}');
}
