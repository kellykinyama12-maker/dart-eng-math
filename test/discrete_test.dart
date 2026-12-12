import 'dart:math' as math;

import 'package:dart_eng_math/dart_eng_math.dart';
import 'package:test/test.dart';

void main() {
  group('graphs', () {
    final Graph<String> deps = {
      'app': ['http', 'json'],
      'http': ['async'],
      'json': [],
      'async': [],
    };

    test('BFS, DFS and shortest path', () {
      final Graph<int> g = {
        1: [2, 3],
        2: [4],
        3: [4],
        4: [5],
      };
      expect(bfs(g, 1), [1, 2, 3, 4, 5]);
      expect(dfs(g, 1), [1, 2, 4, 5, 3]);
      expect(shortestPath(g, 1, 5), [1, 2, 4, 5]);
      expect(shortestPath(g, 1, 1), [1]);
      expect(shortestPath(g, 5, 1), isNull);
    });

    test('topological sort respects every edge and detects cycles', () {
      final order = topologicalSort(deps);
      for (final MapEntry(key: from, value: targets) in deps.entries) {
        for (final to in targets) {
          expect(order.indexOf(from), lessThan(order.indexOf(to)));
        }
      }
      expect(hasCycle(deps), isFalse);
      expect(
        hasCycle({
          'a': ['b'],
          'b': ['a'],
        }),
        isTrue,
      );
      expect(
        () => topologicalSort({
          'a': ['a'],
        }),
        throwsStateError,
      );
    });

    test('Dijkstra finds the cheapest, not the shortest, route', () {
      final WeightedGraph<String> net = {
        'A': {'B': 10, 'C': 1},
        'C': {'D': 1},
        'D': {'B': 1},
      };
      final route = cheapestPath(net, 'A', 'B')!;
      expect(route.path, ['A', 'C', 'D', 'B']);
      expect(route.cost, 3);
      expect(cheapestPath(net, 'B', 'A'), isNull);
      expect(
        () => dijkstra({
          'a': {'b': -1},
        }, 'a'),
        throwsArgumentError,
      );
    });

    test('union-find, components and minimum spanning tree', () {
      final uf = UnionFind<int>()
        ..union(1, 2)
        ..union(3, 4);
      expect(uf.connected(1, 2), isTrue);
      expect(uf.connected(2, 3), isFalse);
      expect(uf.union(1, 2), isFalse);

      final components = connectedComponents({
        'a': ['b'],
        'c': ['d'],
        'e': [],
      });
      expect(components.map((c) => c.length).toList()..sort(), [1, 2, 2]);

      final mst = minimumSpanningTree({
        'a': {'b': 1, 'c': 4},
        'b': {'c': 2, 'd': 6},
        'c': {'d': 3},
      });
      expect(mst.fold<num>(0, (s, e) => s + e.$3), 6);
      expect(mst, hasLength(3));
    });
  });

  group('logic', () {
    test('simplifies to minimal sum of products', () {
      expect(
        simplifyBoolean([
          'a',
          'b',
          'c',
        ], (v) => (v['a']! && v['b']!) || (v['a']! && !v['b']!) || v['c']!),
        'a || c',
      );
      // XOR has no simplification.
      expect(
        simplifyBoolean(['a', 'b'], (v) => v['a']! != v['b']!),
        '(a && !b) || (!a && b)',
      );
      expect(simplifyBoolean(['a', 'b'], (v) => v['a']! || !v['a']!), 'true');
      expect(simplifyBoolean(['a'], (v) => false), 'false');
      expect(
        simplifyBoolean(
          ['a', 'b'],
          (v) => v['a']! && !v['b']!,
          style: BooleanStyle.math,
        ),
        'a·¬b',
      );
    });

    test('simplified expression is equivalent to the original', () {
      bool original(Map<String, bool> v) =>
          (v['w']! && v['x']! && !v['y']!) ||
          (v['w']! && v['x']! && v['y']!) ||
          (!v['w']! && v['z']!) ||
          (v['x']! && v['z']!);
      final vars = ['w', 'x', 'y', 'z'];
      final simplified = simplifyBoolean(vars, original);
      expect(simplified, '(w && x) || (!w && z)');
      expect(
        areEquivalent(
          vars,
          original,
          (v) => (v['w']! && v['x']!) || (!v['w']! && v['z']!),
        ),
        isTrue,
      );
    });

    test('De Morgan, counterexamples, satisfiability', () {
      final vars = ['a', 'b'];
      expect(
        areEquivalent(
          vars,
          (v) => !(v['a']! && v['b']!),
          (v) => !v['a']! || !v['b']!,
        ),
        isTrue,
      );
      expect(
        findCounterexample(
          vars,
          (v) => !(v['a']! && v['b']!),
          (v) => !v['a']! && !v['b']!,
        ),
        {'a': false, 'b': true},
      );
      expect(isTautology(vars, (v) => v['a']! || !v['a']!), isTrue);
      expect(satisfy(vars, (v) => v['a']! && !v['a']!), isNull);
      expect(minterms(vars, (v) => v['a']!), [2, 3]);
      expect(
        formatTruthTable(vars, (v) => v['a']! && v['b']!).split('\n'),
        hasLength(6),
      );
    });
  });

  group('markov', () {
    final weather = MarkovChain(
      ['sunny', 'rainy'],
      [
        [0.9, 0.1],
        [0.5, 0.5],
      ],
    );

    test('stationary distribution and n-step distribution', () {
      final pi = weather.stationaryDistribution();
      expect(pi['sunny'], closeTo(5 / 6, 1e-12));
      expect(pi['rainy'], closeTo(1 / 6, 1e-12));
      expect(
        weather.distributionAfter('rainy', 1)['sunny'],
        closeTo(0.5, 1e-12),
      );
      expect(
        weather.distributionAfter('rainy', 200)['sunny'],
        closeTo(5 / 6, 1e-12),
      );
    });

    test('expected hitting times: retries until success', () {
      // Each attempt succeeds with probability 0.25 -> 4 attempts expected.
      final retry = MarkovChain.fromMap({
        'trying': {'trying': 0.75, 'done': 0.25},
        'done': {'done': 1},
      });
      expect(retry.expectedStepsTo('done')['trying'], closeTo(4, 1e-12));
      expect(() => retry.expectedStepsTo('trying'), throwsStateError);
    });

    test('validation and simulation', () {
      expect(
        () => MarkovChain(
          ['a'],
          [
            [0.5],
          ],
        ),
        throwsArgumentError,
      );
      final path = weather.simulate('sunny', 20, random: math.Random(1));
      expect(path, hasLength(21));
      expect(path.first, 'sunny');
    });
  });

  group('codes', () {
    test('CRC-32 check value', () {
      expect(crc32String('123456789'), 0xCBF43926);
      expect(crc32([]), 0);
    });

    test('Luhn', () {
      expect(luhnIsValid('79927398713'), isTrue);
      expect(luhnIsValid('79927398710'), isFalse);
      expect(luhnIsValid('7992-7398 713'), isTrue);
      expect(luhnIsValid('7992739871x'), isFalse);
      expect(luhnCheckDigit('7992739871'), 3);
    });

    test('Hamming(7,4) corrects every single-bit error', () {
      for (var nibble = 0; nibble < 16; nibble++) {
        final code = hamming74Encode(nibble);
        expect(hamming74Decode(code), (data: nibble, correctedPosition: null));
        for (var bit = 0; bit < 7; bit++) {
          final decoded = hamming74Decode(code ^ (1 << bit));
          expect(decoded.data, nibble);
          expect(decoded.correctedPosition, bit + 1);
        }
      }
    });

    test('parity and distances', () {
      expect(parityBit(0x7), 1);
      expect(parityBit(0x3), 0);
      expect(hammingDistance(0x0F, 0xF0), 8);
      expect(stringHammingDistance('karolin', 'kathrin'), 3);
      expect(popCount(255), 8);
    });
  });

  group('interpolation', () {
    test('lerp, inverseLerp, remap, table lookup', () {
      expect(lerp(10, 20, 0.25), 12.5);
      expect(inverseLerp(10, 20, 12.5), 0.25);
      expect(remap(50, 0, 100, 0, 1), 0.5);
      expect(interpolateTable([0, 10, 20], [0, 100, 0], 5), 50);
      expect(interpolateTable([0, 10, 20], [0, 100, 0], 25), 0);
    });

    test('Bézier: de Casteljau matches the Bernstein form', () {
      const pts = [0, 3, -1, 2];
      for (final t in [0.0, 0.3, 0.5, 1.0]) {
        final bernsteinSum = [
          for (var k = 0; k < 4; k++) pts[k] * bernstein(3, k, t),
        ].fold(0.0, (s, x) => s + x);
        expect(bezier(pts, t), closeTo(bernsteinSum, 1e-12));
      }
      expect(bezier2D([(0, 0), (1, 2), (2, 0)], 0.5), (1.0, 1.0));
    });

    test('CSS cubic-bezier easing', () {
      const ease = (x1: 0.25, y1: 0.1, x2: 0.25, y2: 1.0);
      double easeAt(num x) => cubicBezierEasing(
        x,
        x1: ease.x1,
        y1: ease.y1,
        x2: ease.x2,
        y2: ease.y2,
      );
      expect(easeAt(0.5), closeTo(0.8024033877399112, 1e-9));
      expect(easeAt(0), 0);
      expect(easeAt(1), 1);
      // linear = cubic-bezier(0, 0, 1, 1)
      expect(
        cubicBezierEasing(0.37, x1: 0, y1: 0, x2: 1, y2: 1),
        closeTo(0.37, 1e-9),
      );
      expect(
        () => cubicBezierEasing(0.5, x1: 1.5, y1: 0, x2: 0.5, y2: 1),
        throwsArgumentError,
      );
    });

    test('Lagrange and natural cubic spline pass through the data', () {
      const xs = [0, 1, 2, 4], ys = [1, 3, 2, 5];
      final spline = naturalCubicSpline(xs, ys);
      for (var i = 0; i < xs.length; i++) {
        expect(lagrange(xs, ys, xs[i]), closeTo(ys[i], 1e-12));
        expect(spline(xs[i]), closeTo(ys[i], 1e-12));
      }
      // A spline through points on a line is that line.
      final line = naturalCubicSpline([0, 1, 2, 3], [1, 3, 5, 7]);
      expect(line(1.5), closeTo(4, 1e-12));
      expect(lagrange([0, 1, 2], [0, 1, 4], 3), closeTo(9, 1e-12)); // x²
    });
  });
}
