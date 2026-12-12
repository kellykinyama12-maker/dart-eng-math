# Graphs

Source: [lib/graphs.dart](../lib/graphs.dart) ·
Tour: [bin/discrete_example.dart](../bin/discrete_example.dart) ·
Further reading: *Mathematics for Computer Science* (graph theory chapters),
in [references/](../references/README.md)

A graph is **things (nodes) and relationships (edges)**. Dependency trees,
networks, social follows, state machines, call graphs, road maps and
workflow DAGs are all graphs, so a handful of algorithms covers a huge range
of everyday problems.

## Representation

```dart
final Graph<String> deps = {            // typedef Graph<T> = Map<T, List<T>>
  'app': ['http', 'json'],
  'http': ['async'],
};
final WeightedGraph<String> latency = { // Map<T, Map<T, num>>
  'eu': {'us': 80, 'asia': 150},
};
```

Adjacency lists use $O(V + E)$ memory, which suits the sparse graphs common
in software. Nodes that appear only as targets (`'json'`, `'async'`) are
still part of the graph. Node types are generic: strings, ints, enums or
your own classes with `==` and `hashCode`.

## Traversal

| Function | Order | Data structure | Use |
|---|---|---|---|
| `bfs(g, start)` | by hop distance | queue | "friends of friends", crawlers, level-order |
| `dfs(g, start)` | deep first | stack (iterative) | reachability, maze solving, garbage-collection marking |
| `shortestPath(g, a, b)` | fewest hops | BFS + parent map | degrees of separation, minimum network hops |

Both are $O(V + E)$. `dfs` uses an explicit stack rather than recursion, so
a 100,000-node chain does not overflow the call stack. That is a real
failure mode of recursive DFS in production.

## Ordering dependencies: `topologicalSort`, `hasCycle`

A **topological order** puts every node before the nodes it points to.
Kahn's algorithm:

1. Count incoming edges for each node.
2. Repeatedly output a node with zero incoming edges and "remove" its edges.
3. If nodes remain, they form a cycle, so it throws `StateError`.

| Where it runs | Nodes | Edges |
|---|---|---|
| Build systems (Bazel, Gradle, `make`) | targets | depends-on |
| Package managers (`pub`, npm) | packages | requires |
| Database migrations, Terraform, Kubernetes operators | resources | must-exist-before |
| Spreadsheets | cells | formula references |
| Workflow engines (Airflow DAGs, CI pipelines) | tasks | upstream |

`hasCycle` detects circular imports and deadlock-prone lock orderings. If
edges point *at* dependencies, reverse the result to get "build leaves
first", as the example does.

## Weighted shortest paths: `dijkstra`, `cheapestPath`

Dijkstra repeatedly settles the closest unsettled node, using a **binary
heap** priority queue, in $O((V + E)\log V)$.

```dart
cheapestPath(latency, 'eu-west', 'ap-south'); // (path: [...], cost: 130)
```

- **Fewest hops ≠ cheapest.** BFS minimises edges, Dijkstra minimises total
  weight (latency, cost, distance).
- **Weights must be non-negative.** With negative edges (e.g. rebates),
  Dijkstra's greedy choice is wrong; it throws. Use Bellman–Ford instead.
- Uses: routing (OSPF and IS-IS routing protocols are Dijkstra), maps and
  navigation, game pathfinding (A* is Dijkstra plus a heuristic), and
  cheapest data-transfer paths between regions.

## Connectivity: `UnionFind`, `connectedComponents`

**Union–find** (disjoint sets) answers "are these in the same group?" in
nearly $O(1)$, with two tricks:

- **Path compression:** after finding a root, point every node on the path
  straight at it.
- **Union by size:** attach the smaller tree under the larger one.

Uses: clustering duplicate records, network partitions ("which servers can
still reach each other?"), image segmentation, and Kruskal's algorithm
below.

## Minimum spanning tree: `minimumSpanningTree`

Connect every node with the least total edge weight. Kruskal's algorithm
sorts edges by weight and adds each one unless it would form a cycle
(checked with union–find): $O(E\log E)$.

Uses: cheapest cabling or network backbone, clustering (remove the most
expensive MST edges to get k clusters), and approximation algorithms for
routing problems.

## Complexity cheat sheet

| Algorithm | Time | Space |
|---|---|---|
| BFS, DFS, shortest hops, topological sort | $O(V + E)$ | $O(V)$ |
| Dijkstra (binary heap) | $O((V + E)\log V)$ | $O(V)$ |
| Union–find, per operation | $O(\alpha(n)) \approx O(1)$ | $O(n)$ |
| Kruskal MST | $O(E\log E)$ | $O(V + E)$ |

PageRank on a link graph is in [linear-algebra.md](linear-algebra.md), and
random walks on graphs are [Markov chains](markov-chains.md).
