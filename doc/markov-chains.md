# Markov chains

Source: [lib/markov.dart](../lib/markov.dart) ·
Tour: [bin/discrete_example.dart](../bin/discrete_example.dart) ·
Related: [linear algebra (PageRank)](linear-algebra.md),
[statistics](statistics.md)

A Markov chain is a **state machine with probabilities on its
transitions**, where the next state depends only on the current one (it is
"memoryless"). That assumption is often good enough to model user
journeys, retries, server health, caches, text generation and PageRank.

```dart
final server = MarkovChain(['healthy', 'degraded', 'down'], [
  [0.98, 0.015, 0.005], // from healthy
  [0.30, 0.65,  0.05 ], // from degraded
  [0.60, 0.00,  0.40 ], // from down
]);
// or MarkovChain<String>.fromMap({'healthy': {'healthy': 0.98, ...}, ...})
```

Each row is a probability distribution, so it must sum to 1. The
constructor validates this, which catches the most common modelling
mistake.

## Questions you can answer

| Question | Method | Maths |
|---|---|---|
| Where will I be after n steps? | `distributionAfter(start, n)` | row vector × $P^n$ |
| What fraction of time is spent in each state, long-term? | `stationaryDistribution()` | solve $\pi P = \pi$, $\sum\pi = 1$ |
| How many steps until I reach X? | `expectedStepsTo(target)` | solve $(I - Q)h = \mathbf 1$ |
| What does a typical run look like? | `simulate(start, n, random:)` | sample each transition |

### Long-run behaviour: `stationaryDistribution`

The stationary distribution $\pi$ satisfies $\pi = \pi P$: once you're in
it, a step doesn't change it. The module solves the linear system directly
(one equation replaced by $\sum\pi = 1$) with the LU solver from
[linear_algebra.dart](../lib/linear_algebra.dart).

For the server above, that is about **94.8% healthy, 4.1% degraded and
1.1% down**, an availability estimate derived purely from per-step
transition rates.

It throws `StateError` when the answer isn't unique, which happens when the
chain splits into separate groups of states that never reach each other.

### Time to reach a state: `expectedStepsTo`

Let $h_i$ be the expected number of steps from state $i$ to the target.
Then $h_{\text{target}} = 0$ and, for every other state,

$$h_i = 1 + \sum_{j \ne \text{target}} P_{ij}\,h_j$$

That's a linear system, $(I - Q)h = \mathbf 1$, where $Q$ is $P$ without the
target's row and column.

| Scenario | Answer |
|---|---|
| Retry until success, p = 0.8 per attempt | $1/0.8 = 1.25$ attempts |
| Retry with p = 0.25 | 4 attempts |
| Steps until a user converts or churns | hitting time of the absorbing states |
| Expected time to recover from "down" | hitting time of "healthy" |

It throws if the target is unreachable from some state, because the
expected time would be infinite.

### Absorbing chains: funnels

States that loop to themselves with probability 1 (`signup`, `left`) are
**absorbing**. `distributionAfter(start, large n)` then gives the eventual
probability of ending in each one. In the example funnel, 15.7% of landing
visitors eventually sign up, and you can see how changing one transition
(say, better docs → pricing) moves that number.

## Where Markov chains run

| Domain | States | Use |
|---|---|---|
| Web search | pages | PageRank is the stationary distribution of a random surfer |
| Product analytics | pages and funnel steps | conversion and drop-off modelling |
| Reliability | healthy, degraded, down | availability and MTTR estimates |
| Networking | link up/down (Gilbert–Elliott model) | bursty packet-loss simulation |
| Text and music generation | previous token(s) | classic n-gram generators |
| Testing | UI screens | model-based random test generation |
| MCMC sampling | parameter values | Bayesian inference |

**The memoryless caveat:** if behaviour depends on history ("users who
visited pricing twice convert more"), encode that history into the state
(`pricing_1`, `pricing_2`). State-space size is the price of accuracy.
