# Derivatives

Sources: [lib/derivative.dart](../lib/derivative.dart),
[lib/first_principle.dart](../lib/first_principle.dart)

> This page focuses on the definition and on **numerical** derivatives. For
> symbolic differentiation, automatic differentiation (backpropagation),
> limits, Taylor series, integrals and optimisation, see
> **[calculus.md](calculus.md)**.

## What a derivative is, for programmers

$f'(x)$ is **the rate at which the output changes per unit change in the
input**. It is the slope of `f` at `x`. If `f` is a loss function, the
derivative tells you which way is downhill and how steep it is. That is the
entire basis of training neural networks.

```dart
// Gradient descent: repeatedly step downhill.
for (var step = 0; step < 1000; step++) {
  x -= learningRate * fPrime(x);
}
```

Other places it shows up in software:

| Domain | Derivative of… | Tells you |
|---|---|---|
| ML | loss w.r.t. weights | how to update weights (backpropagation) |
| Performance | latency w.r.t. load | where the system starts to saturate |
| Finance / pricing | revenue w.r.t. price | the price that maximises revenue (where $f' = 0$) |
| Physics engines | position w.r.t. time | velocity; derivative of that = acceleration |
| Root finding | `f` itself | Newton's method: `x -= f(x) / fPrime(x)` |

## Symbolic: the power rule (`deltAXExpN`)

If you know the formula, you can differentiate it exactly. For
$f(x) = ax^n$:

$$f'(x) = n\cdot a\cdot x^{n-1}$$

```dart
deltAXExpN(2, f, a: 1, exp: 3); // d/dx x³ at x=2  ->  3·2² = 12
```

This is what **autodiff** frameworks (PyTorch, JAX, TensorFlow) do at scale:
they apply rules like this one, plus the chain rule, to every operation in
your program's computation graph. The result is exact to floating-point
precision.

## Numerical: first principles (`derivative`)

If `f` is a black box (an API call, a simulation, a function you can't see
inside), approximate the slope with two calls:

$$f'(x) \approx \frac{f(x + h) - f(x)}{h}$$

This is the definition $f'(x) = \lim_{h\to0}\frac{f(x+h) - f(x)}{h}$ with a
small, finite `h`. Algebraically, for $f(x) = x^2$:
$\frac{(x+h)^2 - x^2}{h} = 2x + h \to 2x$.

### Choosing `h`: the classic floating-point trade-off

You might expect a smaller `h` to always be better. It isn't, because two
error sources pull in opposite directions:

| Error | Size | As `h` shrinks |
|---|---|---|
| Truncation (maths) | $\approx \tfrac{h}{2}\lvert f''(x)\rvert$ | gets smaller ✓ |
| Rounding (floats) | $\approx \varepsilon\lvert f(x)\rvert / h$ | **gets bigger** ✗ |

Here $\varepsilon \approx 2.2\times10^{-16}$ is **machine epsilon** for a
64-bit `double`, the gap between `1.0` and the next representable double.
Subtracting two nearly equal floats (`f(x+h) - f(x)`) cancels their leading
digits and leaves mostly rounding noise. That is *catastrophic
cancellation*.

The total error is smallest at

```dart
final h = 1.4901161193847656e-8 * max(1, x.abs()); // sqrt(machineEpsilon) * scale
```

which gives about 8 correct digits out of 16.

### Pitfall: a step that is too small returns `NaN`

An earlier version of [first_principle.dart](../lib/first_principle.dart) used
`h = 1e-22`. At `x = 3`, the gap between adjacent doubles is about `4.4e-16`,
so:

```dart
3 + 1e-22 == 3       // true — h is below the float resolution at x
(f(x + h) - f(x)) / ((x + h) - x)   // 0 / 0 = NaN
```

Any `h` below `ε·|x|` collapses this way. `derivative` now uses a central
difference with `h ≈ 6e-6 · max(1, |x|)`. For more control, use
`forwardDifference` / `centralDifference` from
[numerical_calculus.dart](../lib/numerical_calculus.dart), which choose a safe
`h` automatically ([guide](numerical-calculus.md)).

### Better: central difference

```dart
(f(x + h) - f(x - h)) / (2 * h)
```

The truncation error drops from $O(h)$ to $O(h^2)$ for the same two function
calls. The optimum moves to $h \approx \varepsilon^{1/3} \approx 6\times10^{-6}$,
giving about 10–11 correct digits. This is what gradient-checking utilities
in ML frameworks use to verify autodiff results.

### Summary

| Method | Calls to `f` | Accuracy | Use when |
|---|---|---|---|
| Symbolic / autodiff | — | exact (to float precision) | you have the formula or the code |
| Central difference | 2 | ~10 digits | black-box `f`, or checking autodiff |
| Forward difference | 2 (1 if `f(x)` is cached) | ~8 digits | `f` is expensive and `f(x)` is already known |
