# Numerical calculus

Source: [lib/numerical_calculus.dart](../lib/numerical_calculus.dart) ·
Tour: [bin/modules_example.dart](../bin/modules_example.dart) ·
Theory: [derivatives.md](derivatives.md) ·
Further reading: OpenStax *Calculus* Volumes 1 and 3, *Mathematics for
Machine Learning* (vector calculus and optimisation chapters), in
[references/](../references/README.md)

Calculus on a computer means **approximating limits with small, finite
steps**. The hard part is choosing step sizes that balance maths error
against floating-point error.

## Differentiation

| Function | Formula | Error | Default `h` |
|---|---|---|---|
| `forwardDifference(f, x)` | $\frac{f(x+h) - f(x)}{h}$ | $O(h)$ | $\sqrt\varepsilon\cdot\max(1, \lvert x\rvert) \approx 1.5\times10^{-8}$ |
| `centralDifference(f, x)` | $\frac{f(x+h) - f(x-h)}{2h}$ | $O(h^2)$ | $\varepsilon^{1/3}\cdot\max(1, \lvert x\rvert) \approx 6\times10^{-6}$ |
| `secondDerivative(f, x)` | $\frac{f(x+h) - 2f(x) + f(x-h)}{h^2}$ | $O(h^2)$ | $\varepsilon^{1/4}\cdot\max(1, \lvert x\rvert)$ |
| `gradient(f, x)` | central difference per coordinate | $O(h^2)$ | as above |

`machineEpsilon` = $2^{-52}$, the gap between `1.0` and the next double.

These defaults avoid the trap an earlier version of
[first_principle.dart](../lib/first_principle.dart) fell into: with
`h = 1e-22`, `x + h == x` and the result was `NaN`
([details](derivatives.md)). The step also **scales with |x|**,
because the spacing between doubles grows with magnitude.
`forwardDifference` additionally divides by `(x + h) - x`, the step that was
actually representable, instead of `h`.

## Optimisation: `gradientDescent`

Minimise a function by repeatedly stepping downhill:
$x \leftarrow x - \eta\nabla f(x)$.

```dart
final fit = gradientDescent(loss, [0, 0], learningRate: 0.05);
fit.x; fit.value; fit.iterations;
```

| Knob | Effect |
|---|---|
| `learningRate` (η) | too small: slow. Too large: overshoots and diverges |
| `grad` | pass an analytic gradient (like autodiff) to skip the $2n$ numerical evaluations per step |
| `tolerance` | stop when the largest step is smaller than this |

This is the core loop of ML training. The tour fits a line to data by
minimising mean squared error. Real frameworks add mini-batches (SGD),
momentum and Adam, but the update rule is the same.

## Integration

| Function | Rule | Error | Use when |
|---|---|---|---|
| `trapezoidal(f, a, b, n:)` | straight lines between samples | $O(h^2)$ | rough curves, simple and robust |
| `trapezoidalSamples(ys, dx)` | same, on recorded data | $O(h^2)$ | **metrics**: total requests from a req/s graph, bytes from bandwidth, energy from power |
| `simpson(f, a, b, n:)` | parabolas through sample triples | $O(h^4)$ | smooth functions: 1000 panels give about 12 digits |
| `monteCarloIntegrate(f, bounds)` | average of random samples × volume | $O(1/\sqrt N)$ | **high dimensions**, irregular regions |

Monte Carlo's error doesn't depend on the dimension, while grid methods need
$n^d$ points. That's why path tracers (rendering), Bayesian inference and
financial risk models use random sampling. Pass `random: Random(seed)` to
make tests reproducible.

## Differential equations: simulation loops

A differential equation $\frac{dy}{dt} = f(t, y)$ says how state changes.
Simulating it means **stepping time forward**, which is exactly a game loop
or a simulation tick.

```dart
solveOde((t, y) => y, 0, 1, 0.1, 10);                   // RK4 (default)
solveOde((t, y) => y, 0, 1, 0.1, 10, step: eulerStep);  // Euler
```

| Stepper | Cost per step | Global error | Notes |
|---|---|---|---|
| `eulerStep` | 1 evaluation | $O(h)$ | `pos += vel * dt`; drifts and can blow up |
| `rk4Step` | 4 evaluations | $O(h^4)$ | standard for accuracy; 10 steps of $y' = y$ reach $e$ to 5 digits vs. Euler's 1 |
| `semiImplicitEuler` | 1 evaluation | $O(h)$ but **energy-stable** | update `v` first, then `x` with the new `v`. Used by most game physics engines |

### Why semi-implicit Euler for games

For oscillating systems (springs, orbits, ragdolls), explicit Euler adds a
little energy every step, so the spring's amplitude grows until it explodes.
The tour shows a spring reaching amplitude 94 after 100 s. Swapping the
update order (velocity first) makes the method **symplectic**: energy
oscillates slightly but never drifts, so the simulation stays bounded
indefinitely at the same cost.

### Practical tips

- **Fixed timestep:** run physics at a constant `dt` and accumulate frame
  time, so the simulation is deterministic and frame-rate independent.
- **Compute `t` from the step index** (`t0 + i * h`) rather than `t += h`,
  which accumulates rounding error over millions of steps. `solveOde` does
  this.
- **Stiff systems** (very fast and very slow dynamics mixed together) need
  implicit solvers. If RK4 needs a tiny `dt` to stay stable, that's the
  sign.
