# Complex numbers

Source: `Complex` in [lib/functions.dart](../lib/functions.dart) ·
Cookbook: [rotation](cs-examples.md#5-rotating-sprites-and-vectors),
[FFT](cs-examples.md#7-signal-processing-fft-twiddle-factors),
[ray tracing](cs-examples.md#4-game-dev--ray-tracing-raysphere-collision)

## The type

A complex number is an immutable value type with two `double` fields:

```dart
class Complex {
  final num real;       // a
  final num imaginary;  // b
}
// written mathematically as  z = a + bi,  where  i * i == -1
```

Think of it as a 2D vector `(a, b)` that also knows how to **multiply**. That
one extra operation is what makes it useful.

## Why the solvers return it

`math.sqrt(-1)` returns `NaN`, which silently poisons every calculation after
it. Mathematically, $x^2 + 1 = 0$ does have two answers, $\pm i$. Once complex
numbers are allowed, every degree-$n$ polynomial has **exactly $n$ roots**
(the Fundamental Theorem of Algebra).

API design consequences:

- Solvers have a **total** return type with no `NaN` and no nullable results.
  `quadratic` always returns 2 roots and `polynomial` of degree $n$ always
  returns $n$.
- **Complex roots carry meaning.** In ray tracing they mean *the ray missed*.
  In a feedback or control loop they mean *the system oscillates*. Check
  `root.isReal` to branch.

## Operations

| Op | Formula | Dart | Cost |
|---|---|---|---|
| `+`, `-` | component-wise | `z1 + z2` | 2 adds |
| `*` | $(a+bi)(c+di) = (ac-bd) + (ad+bc)i$ | `z1 * z2` | 4 muls, 2 adds |
| `/` | multiply top and bottom by the conjugate $c - di$ | `z1 / z2` | throws on divide by zero |
| `modulus` | $\sqrt{a^2+b^2}$, the vector length | `z.modulus` | |
| `argument` | angle from the +x axis | `z.argument` = `atan2(b, a)` | |
| `polar` | build from length and angle | `Complex.polar(r, theta)` | |

Multiplication is just FOIL with the rule `i*i == -1`:
$(3 + 4i)(1 - 2i) = 3 - 6i + 4i - 8i^2 = 11 - 2i$.

## The key insight: multiplication = rotate + scale

In polar form $z = r\,e^{i\theta}$ (length $r$, angle $\theta$; why
$e^{i\theta}$ means "angle $\theta$" is derived in
[euler-formula.md](euler-formula.md)), multiplication **multiplies lengths
and adds angles**:

$$r_1e^{i\theta_1}\cdot r_2e^{i\theta_2} = r_1r_2\,e^{i(\theta_1+\theta_2)}$$

So multiplying by `Complex.polar(1, θ)` is a **rotation by θ**:

```dart
final p = Complex(3, 4);                 // a 2D point
final rotated = p * Complex.polar(1, math.pi / 2); // (-4, 3)
```

This replaces a 2×2 rotation matrix with a single multiply. Chaining
rotations is multiplication, and undoing one is division. Quaternions are the
3D extension of the same idea and are what Unity, Unreal and Three.js use for
orientation.

Repeated multiplication gives powers (De Moivre's theorem):

$$z^n = r^n e^{in\theta}$$

Taking $n$-th roots runs this in reverse. That is how the
[binomial solver](equations.md#binomial-equations) finds all $n$ roots at
once, evenly spaced around a circle. Those evenly spaced points are the
twiddle factors of the FFT.

## Floating-point hygiene: `cleaned()`

Never compare floats with `==`. `math.cos(math.pi / 2)` is `6.1e-17`, not `0`,
so a root that "should" be real can come back as `3.0 + 1.2e-16i`, and
`isReal` would return `false`.

`cleaned()` snaps any component smaller than a **relative** tolerance
(`1e-10 * max(1, |z|)`) to exactly `0`. The solvers call it before returning,
so `isReal` behaves as expected. It is the same idea as an epsilon comparison
in a unit test (`closeTo` in `package:test`).

## Where you'll meet complex numbers in software

| Domain | Use |
|---|---|
| Graphics / games | 2D rotation, ray–shape intersection tests |
| Audio, image, video | FFT for spectrum analysis, filters, JPEG/MP3 compression |
| Algorithms | FFT-based polynomial and big-integer multiplication in $O(n\log n)$ |
| Fractals | Mandelbrot set: iterate `z = z*z + c` and check whether `z.modulus > 2` |
| Quantum computing | qubit amplitudes are complex numbers |
| Control / ML systems | complex eigenvalues mean oscillation in feedback loops and optimisers |
