// Software scenarios for graphs, logic, Markov chains, codes and
// interpolation. Run with: dart run bin/discrete_example.dart
import 'package:dart_eng_math/dart_eng_math.dart';

void section(String title) => print('\n=== $title ===');

void main() {
  section('Graphs: build order for a monorepo');
  final Graph<String> dependsOn = {
    'app': ['api_client', 'ui_kit'],
    'api_client': ['models', 'http_utils'],
    'ui_kit': ['models'],
    'models': [],
    'http_utils': [],
  };
  // Edges point at dependencies, so reverse the order to build leaves first.
  print('Build order: ${topologicalSort(dependsOn).reversed.join(' -> ')}');
  print(
    'Circular import? ${hasCycle({
      'a.dart': ['b.dart'],
      'b.dart': ['c.dart'],
      'c.dart': ['a.dart'],
    })}',
  );

  section('Graphs: cheapest network route (Dijkstra)');
  final WeightedGraph<String> latencyMs = {
    'eu-west': {'us-east': 80, 'eu-central': 10},
    'eu-central': {'us-east': 85, 'ap-south': 120},
    'us-east': {'ap-south': 190},
  };
  final route = cheapestPath(latencyMs, 'eu-west', 'ap-south')!;
  print('eu-west -> ap-south: ${route.path.join(' -> ')} (${route.cost} ms)');

  section('Graphs: cheapest cabling to connect all racks (Kruskal)');
  final cables = minimumSpanningTree<String>({
    'r1': {'r2': 4, 'r3': 9},
    'r2': {'r3': 2, 'r4': 7},
    'r3': {'r4': 3},
  });
  print(
    'Links: ${cables.map((e) => '${e.$1}-${e.$2}(${e.$3}m)').join(', ')}, '
    'total ${cables.fold<num>(0, (s, e) => s + e.$3)}m',
  );

  section('Logic: simplify a permissions check');
  final vars = ['admin', 'owner', 'locked'];
  bool messy(Map<String, bool> v) =>
      (v['admin']! && !v['locked']!) ||
      (v['admin']! && v['locked']!) ||
      (v['owner']! && !v['locked']!) ||
      (v['admin']! && v['owner']!);
  print('Original: 4 clauses');
  print('Simplified: ${simplifyBoolean(vars, messy)}');
  print(formatTruthTable(vars, messy, output: 'allow'));

  section('Logic: did a refactor change behaviour?');
  final bug = findCounterexample(
    ['a', 'b'],
    (v) => !(v['a']! && v['b']!),
    (v) => !v['a']! && !v['b']!,
  );
  print('!(a && b) vs !a && !b differ at: $bug  (De Morgan says use ||)');

  section('Markov chains: user funnel');
  final funnel = MarkovChain<String>.fromMap({
    'landing': {'pricing': 0.4, 'docs': 0.3, 'left': 0.3},
    'docs': {'pricing': 0.3, 'docs': 0.4, 'left': 0.3},
    'pricing': {'signup': 0.25, 'docs': 0.25, 'left': 0.5},
    'signup': {'signup': 1},
    'left': {'left': 1},
  });
  final after = funnel.distributionAfter('landing', 50);
  print(
    'Eventual signup rate from landing: '
    '${(after['signup']! * 100).toStringAsFixed(1)}%',
  );

  section('Markov chains: expected attempts with retries');
  final retry = MarkovChain<String>.fromMap({
    'attempt': {'attempt': 0.2, 'ok': 0.8},
    'ok': {'ok': 1},
  });
  print(
    'Success rate 80% -> expected attempts: '
    '${retry.expectedStepsTo('ok')['attempt']!.toStringAsFixed(2)}',
  );

  section('Markov chains: long-run server state');
  final server = MarkovChain(
    ['healthy', 'degraded', 'down'],
    [
      [0.98, 0.015, 0.005],
      [0.30, 0.65, 0.05],
      [0.60, 0.00, 0.40],
    ],
  );
  server.stationaryDistribution().forEach(
    (state, p) => print(
      '  ${state.padRight(8)} ${(p * 100).toStringAsFixed(2)}% of the time',
    ),
  );

  section('Codes: detecting and correcting corruption');
  const payload = 'hello, world';
  final checksum = crc32String(payload);
  print('CRC-32("$payload") = 0x${checksum.toRadixString(16)}');
  print(
    'One char changed -> 0x${crc32String('hello, World').toRadixString(16)} '
    '(mismatch detected)',
  );
  final code = hamming74Encode(0xB);
  final flipped = code ^ (1 << 4);
  final fixed = hamming74Decode(flipped);
  print(
    'Hamming(7,4): sent ${code.toRadixString(2).padLeft(7, '0')}, '
    'received ${flipped.toRadixString(2).padLeft(7, '0')}, '
    'fixed bit ${fixed.correctedPosition} -> data ${fixed.data} (0xB = 11)',
  );
  print(
    'Card number 4111 1111 1111 1111 valid? '
    '${luhnIsValid('4111 1111 1111 1111')}',
  );

  section('Interpolation: animation and charts');
  for (final x in [0.25, 0.5, 0.75]) {
    final y = cubicBezierEasing(x, x1: 0.42, y1: 0, x2: 0.58, y2: 1);
    print(
      'ease-in-out at ${(x * 100).round()}% time -> '
      '${(y * 100).toStringAsFixed(1)}% progress',
    );
  }
  const hours = [0, 6, 12, 18, 24];
  const rps = [40, 25, 180, 220, 45];
  final smooth = naturalCubicSpline(hours, rps);
  print(
    'Requests/s at 15:00 — linear '
    '${interpolateTable(hours, rps, 15).toStringAsFixed(0)}, '
    'spline ${smooth(15).toStringAsFixed(0)}',
  );
  print(
    'CPU 73% on a 0–255 colour scale: ${remap(73, 0, 100, 0, 255).round()}',
  );
  final (bx, by) = bezier2D([(0, 0), (50, 100), (100, 0)], 0.5);
  print('Quadratic Bézier midpoint: ($bx, $by)');
}
