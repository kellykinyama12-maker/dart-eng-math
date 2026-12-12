/// Directed graph as adjacency lists: `{'a': ['b', 'c'], 'b': ['c']}`.
/// Nodes that only appear as targets are still part of the graph.
typedef Graph<T> = Map<T, List<T>>;

/// Weighted directed graph: `{'a': {'b': 4, 'c': 1}}`.
typedef WeightedGraph<T> = Map<T, Map<T, num>>;

Set<T> _nodes<T>(Map<T, Iterable<T>> g) => {
  ...g.keys,
  for (final targets in g.values) ...targets,
};

/// Breadth-first order from [start]: nodes in increasing hop distance.
List<T> bfs<T>(Graph<T> graph, T start) {
  final visited = <T>{start};
  final order = <T>[];
  final queue = <T>[start];
  for (var head = 0; head < queue.length; head++) {
    final node = queue[head];
    order.add(node);
    for (final next in graph[node] ?? const []) {
      if (visited.add(next)) queue.add(next);
    }
  }
  return order;
}

/// Depth-first (pre-order) from [start], visiting neighbours in list order.
/// Iterative, so deep graphs don't overflow the call stack.
List<T> dfs<T>(Graph<T> graph, T start) {
  final visited = <T>{};
  final order = <T>[];
  final stack = <T>[start];
  while (stack.isNotEmpty) {
    final node = stack.removeLast();
    if (!visited.add(node)) continue;
    order.add(node);
    final neighbours = graph[node] ?? const [];
    for (var i = neighbours.length - 1; i >= 0; i--) {
      if (!visited.contains(neighbours[i])) stack.add(neighbours[i]);
    }
  }
  return order;
}

/// Fewest-hops path from [from] to [to] (BFS), or null if unreachable.
List<T>? shortestPath<T>(Graph<T> graph, T from, T to) {
  final parent = <T, T>{};
  final visited = <T>{from};
  final queue = <T>[from];
  for (var head = 0; head < queue.length; head++) {
    final node = queue[head];
    if (node == to) {
      final path = <T>[to];
      while (path.last != from) {
        path.add(parent[path.last] as T);
      }
      return path.reversed.toList();
    }
    for (final next in graph[node] ?? const []) {
      if (visited.add(next)) {
        parent[next] = node;
        queue.add(next);
      }
    }
  }
  return null;
}

/// Order such that every edge u → v has u before v (Kahn's algorithm).
/// Use it for build order, task scheduling, migrations, package installs.
/// Throws [StateError] if the graph has a cycle.
List<T> topologicalSort<T>(Graph<T> graph) {
  final nodes = _nodes(graph);
  final inDegree = {for (final n in nodes) n: 0};
  for (final targets in graph.values) {
    for (final t in targets) {
      inDegree[t] = inDegree[t]! + 1;
    }
  }
  final ready = [
    for (final n in nodes)
      if (inDegree[n] == 0) n,
  ];
  final order = <T>[];
  for (var head = 0; head < ready.length; head++) {
    final node = ready[head];
    order.add(node);
    for (final next in graph[node] ?? const []) {
      inDegree[next] = inDegree[next]! - 1;
      if (inDegree[next] == 0) ready.add(next);
    }
  }
  if (order.length != nodes.length) {
    final stuck = [
      for (final n in nodes)
        if (inDegree[n]! > 0) n,
    ];
    throw StateError('Graph has a cycle involving $stuck');
  }
  return order;
}

/// True if the directed graph contains a cycle (e.g. circular imports).
bool hasCycle<T>(Graph<T> graph) {
  try {
    topologicalSort(graph);
    return false;
  } on StateError {
    return true;
  }
}

/// Single-source shortest paths for non-negative weights (Dijkstra with a
/// binary heap, O((V + E) log V)). Unreachable nodes are absent from
/// `distances`.
({Map<T, num> distances, Map<T, T> previous}) dijkstra<T>(
  WeightedGraph<T> graph,
  T source,
) {
  final distances = <T, num>{source: 0};
  final previous = <T, T>{};
  final done = <T>{};
  final heap = _MinHeap<(num, T)>((a, b) => a.$1.compareTo(b.$1))
    ..add((0, source));
  while (heap.isNotEmpty) {
    final (d, node) = heap.removeFirst();
    if (!done.add(node)) continue; // stale entry
    for (final MapEntry(key: next, value: w) in (graph[node] ?? {}).entries) {
      if (w < 0) throw ArgumentError('Dijkstra needs non-negative weights');
      final candidate = d + w;
      if (candidate < (distances[next] ?? double.infinity)) {
        distances[next] = candidate;
        previous[next] = node;
        heap.add((candidate, next));
      }
    }
  }
  return (distances: distances, previous: previous);
}

/// Cheapest path from [from] to [to] and its cost, or null if unreachable.
({List<T> path, num cost})? cheapestPath<T>(
  WeightedGraph<T> graph,
  T from,
  T to,
) {
  final result = dijkstra(graph, from);
  final cost = result.distances[to];
  if (cost == null) return null;
  final path = <T>[to];
  while (path.last != from) {
    path.add(result.previous[path.last] as T);
  }
  return (path: path.reversed.toList(), cost: cost);
}

/// Disjoint-set forest with path compression and union by size:
/// near-O(1) `union` and `find`.
class UnionFind<T> {
  final Map<T, T> _parent = {};
  final Map<T, int> _size = {};

  T find(T x) {
    _parent.putIfAbsent(x, () {
      _size[x] = 1;
      return x;
    });
    var root = x;
    while (_parent[root] != root) {
      root = _parent[root] as T;
    }
    while (_parent[x] != root) {
      final next = _parent[x] as T;
      _parent[x] = root;
      x = next;
    }
    return root;
  }

  /// Merges the sets containing [a] and [b]. Returns false if they were
  /// already in the same set.
  bool union(T a, T b) {
    var ra = find(a), rb = find(b);
    if (ra == rb) return false;
    if (_size[ra]! < _size[rb]!) (ra, rb) = (rb, ra);
    _parent[rb] = ra;
    _size[ra] = _size[ra]! + _size[rb]!;
    return true;
  }

  bool connected(T a, T b) => find(a) == find(b);
}

/// Connected components, treating every edge as undirected.
List<Set<T>> connectedComponents<T>(Graph<T> graph) {
  final uf = UnionFind<T>();
  final nodes = _nodes(graph);
  for (final n in nodes) {
    uf.find(n);
  }
  graph.forEach((u, targets) {
    for (final v in targets) {
      uf.union(u, v);
    }
  });
  final groups = <T, Set<T>>{};
  for (final n in nodes) {
    groups.putIfAbsent(uf.find(n), () => {}).add(n);
  }
  return groups.values.toList();
}

/// Minimum spanning tree/forest of an undirected weighted graph (Kruskal).
/// Each undirected edge may be listed in one or both directions.
List<(T, T, num)> minimumSpanningTree<T>(WeightedGraph<T> graph) {
  final edges = <(T, T, num)>[
    for (final MapEntry(key: u, value: targets) in graph.entries)
      for (final MapEntry(key: v, value: w) in targets.entries) (u, v, w),
  ]..sort((a, b) => a.$3.compareTo(b.$3));
  final uf = UnionFind<T>();
  return [
    for (final e in edges)
      if (uf.union(e.$1, e.$2)) e,
  ];
}

class _MinHeap<E> {
  final int Function(E, E) _compare;
  final List<E> _items = [];

  _MinHeap(this._compare);

  bool get isNotEmpty => _items.isNotEmpty;

  void add(E item) {
    _items.add(item);
    var i = _items.length - 1;
    while (i > 0) {
      final parent = (i - 1) >> 1;
      if (_compare(_items[i], _items[parent]) >= 0) break;
      _swap(i, parent);
      i = parent;
    }
  }

  E removeFirst() {
    final first = _items.first;
    final last = _items.removeLast();
    if (_items.isNotEmpty) {
      _items[0] = last;
      var i = 0;
      while (true) {
        final l = 2 * i + 1, r = l + 1;
        var smallest = i;
        if (l < _items.length && _compare(_items[l], _items[smallest]) < 0) {
          smallest = l;
        }
        if (r < _items.length && _compare(_items[r], _items[smallest]) < 0) {
          smallest = r;
        }
        if (smallest == i) break;
        _swap(i, smallest);
        i = smallest;
      }
    }
    return first;
  }

  void _swap(int a, int b) {
    final t = _items[a];
    _items[a] = _items[b];
    _items[b] = t;
  }
}
