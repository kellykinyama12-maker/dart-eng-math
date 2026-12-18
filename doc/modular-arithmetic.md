# Modular arithmetic and RSA from scratch

Runnable companion: [bin/modular_intuition.dart](../bin/modular_intuition.dart)
(every number on this page is printed by it) ·
Related: [number-theory.md](number-theory.md) (library API),
[codes.md](codes.md) (Luhn, CRC and other checksums),
[cs-examples.md](cs-examples.md#17-hash-collisions-birthday-problem)
(hash collisions)

No maths is assumed beyond `+`, `-`, `*` and `%`. By the end, these lines
should read like code:

$$c = m^e \bmod n \qquad m = c^d \bmod n \qquad d = e^{-1} \bmod \varphi(n)$$

```sh
dart run bin/modular_intuition.dart
```

## The one-line version

Modular arithmetic is **clock arithmetic**: count up to $n$, then wrap back
to 0. Only the remainder matters, so you can throw away the big part after
every $+$, $-$ and $\times$ and still get the right answer.

**RSA** is one clever use of that. Raising a number to a power $e$
scrambles it "around the clock". A second power $d$, which can only be
computed by someone who knows the secret primes, winds it exactly back.

| Clock | Code | Maths name | Symbol |
|---|---|---|---|
| 14:00 shows as 2 | `14 % 12 == 2` | remainder, "14 mod 12" | $14 \bmod 12 = 2$ |
| 2:00 and 14:00 look the same | `2 % 12 == 14 % 12` | congruent | $2 \equiv 14 \pmod{12}$ |
| a clock face with $n$ positions | `List(n)` indexed with `% n` | integers mod $n$ | $\mathbb{Z}_n$ |

## Symbol cheat sheet

| Symbol | Plain meaning | In code |
|---|---|---|
| $a \bmod n$ | the remainder when $a$ is divided by $n$, always in $0..n-1$ | `a % n` |
| $a \equiv b \pmod n$ | "$a$ is congruent to $b$ mod $n$": same remainder. Three bars, **not** equals | `a % n == b % n` |
| $a \mid b$ | "$a$ divides $b$": $b$ is an exact multiple of $a$ | `b % a == 0` |
| $a \nmid b$ | "$a$ does not divide $b$" | `b % a != 0` |
| $\gcd(a, b)$ | greatest common divisor: the biggest number dividing both | `gcd(a, b)` |
| $p$, $q$ | conventionally, prime numbers | `p`, `q` |
| coprime | $\gcd(a, b) = 1$: no shared prime factor | `gcd(a, b) == 1` |
| $a^{-1} \bmod n$ | modular inverse: the number that undoes $\times a$ | `modInverse(a, n)` |
| $a^e \bmod n$ | $a$ multiplied by itself $e$ times, reduced mod $n$ | `modPow(a, e, n)` |
| $\varphi(n)$ | phi of $n$, Euler's "totient": how many of $1..n$ are coprime to $n$ | `eulerPhi(n)` |
| $n$, $e$ | RSA public key: modulus and public exponent | `key.n`, `key.e` |
| $d$ | RSA private exponent | `key.d` |
| $m$, $c$ | RSA message and ciphertext (both numbers below $n$) | `m`, `c` |
| $O(\log e)$ | work grows with the number of *digits* of $e$, not its size | a loop over the bits of `e` |

## 1. Clock arithmetic: `a % n`

A clock has 12 positions. 14:00 shows as 2 because $14 = 1\cdot12 + 2$. For
any whole number $a$ and any $n > 0$ there is exactly one way to write

$$a = q\cdot n + r \qquad\text{with } 0 \le r < n$$

$q$ is the **quotient** (`a ~/ n` in Dart) and $r$ is the **remainder**
(`a % n`). "$a \bmod n$" is just a name for $r$.

```text
9:00 on a 12-hour clock -> 9   (9 = 0·12 + 9)
12:00 on a 12-hour clock -> 0   (12 = 1·12 + 0)
14:00 on a 12-hour clock -> 2   (14 = 1·12 + 2)
23:00 on a 12-hour clock -> 11   (23 = 1·12 + 11)
38:00 on a 12-hour clock -> 2   (38 = 3·12 + 2)
17 % 5 = 2   17 ~/ 5 = 3   (17 = 3·5 + 2)
counting 0..11 % 4: [0, 1, 2, 3, 0, 1, 2, 3, 0, 1, 2, 3]   (wraps, never reaches 4)
```

Note that the clock reads 0, not 12, at the top. Mod $n$ always lands in
$0..n-1$, which is exactly the range of valid indices of a list of length
$n$. That's why `%` is everywhere in ring buffers and hash tables.

## 2. The negative-number gotcha

Mathematicians insist that $0 \le r < n$, even for negative $a$. Languages
disagree:

| Language | `-7 % 3` | Rule |
|---|---|---|
| Dart `%`, Python `%` | `2` | result has the sign of $n$ (the maths definition) |
| Dart `.remainder()`, C, C++, Java, C#, JavaScript, Go, Rust | `-1` | result has the sign of $a$ |

```text
Dart  -7 % 3           = 2    (always 0..n−1)
Dart  (-7).remainder(3) = -1   (same as C/Java/JS -7 % 3)
Dart  -7 ~/ 3 = -2 (rounds towards 0): -7 = 3·(-2) + (-1)
mathematician:        -7 = 3·(-3) + 2
ring buffer of 8, step back from index 0:
  Dart (i - 1) % size            = 7
  C/Java-style remainder          = -1   (crash!)
  portable fix ((i-1) % n + n) % n = 7
```

Both answers satisfy $a = qn + r$; they just round $q$ differently. In Dart,
`%` is the safe one for indices. When porting code to or from C-family
languages, use the portable fix `((x % n) + n) % n`.

## 3. $a \equiv b \pmod n$: "same remainder"

The three-bar symbol $\equiv$ is read "is congruent to". It does **not**
mean equal: $38 \ne 14$, but on a 12-hour clock they show the same time.

$$a \equiv b \pmod n \quad\Longleftrightarrow\quad a \bmod n = b \bmod n \quad\Longleftrightarrow\quad n \mid (a - b)$$

The $\pmod n$ on the right applies to the whole statement, like a `using`
clause: "compare these two on a clock of size $n$".

```text
38 % 12 = 2, 14 % 12 = 2   (38 − 14) % 12 = 0   -> 38 ≡ 14 (mod 12)? true
2 % 12 = 2, 14 % 12 = 2   (2 − 14) % 12 = 0   -> 2 ≡ 14 (mod 12)? true
-1 % 12 = 11, 11 % 12 = 11   (-1 − 11) % 12 = 0   -> -1 ≡ 11 (mod 12)? true
7 % 5 = 2, 4 % 5 = 4   (7 − 4) % 5 = 3   -> 7 ≡ 4 (mod 5)? false
```

$-1 \equiv 11 \pmod{12}$ says "one hour before midnight is 11 o'clock".

## 4. Reduce early: $+$, $-$, $\times$ survive `%` at every step

Here is the property that makes modular arithmetic useful:

$$(a + b) \bmod n = \big((a \bmod n) + (b \bmod n)\big) \bmod n$$

and the same for $-$ and $\times$. **Why:** write $a = q_1 n + r_1$ and
$b = q_2 n + r_2$. Then $a + b = (q_1 + q_2)n + (r_1 + r_2)$ and
$a\cdot b = (\text{stuff})\cdot n + r_1 r_2$. The multiples of $n$ vanish
when you take the remainder, so only $r_1$ and $r_2$ matter.

So you may take `%` after **every** step. That keeps numbers small, which
matters because a 64-bit `int` silently wraps round past $2^{63}$:

```text
(a + b) % n = 110   ((a%n) + (b%n)) % n = 110
(a − b) % n = 468   ((a%n) − (b%n)) % n = 468
(a × b) % n = 269   ((a%n) × (b%n)) % n = 269
3^100 mod 1000000007:
  multiply then % (int overflows) = 354814512   wrong
  % after every step             = 886041711
  exact with BigInt              = 886041711
  library modPow(3, 100, p)      = 886041711
day of week: today is Mon; 1000 % 7 = 6, so in 1000 days it is Sun   (DateTime agrees: Sun)
```

```dart
var reduced = 1;
for (var k = 0; k < 100; k++) {
  reduced = reduced * 3 % p; // never bigger than p², never overflows
}
```

Division is the exception: $\frac{6}{2} = 3$, but you can't divide
remainders. Section 7 shows what replaces it.

## 5. Divides and gcd: Euclid's algorithm as a loop

$a \mid b$ ("$a$ divides $b$") means $b$ is an exact multiple of $a$, i.e.
`b % a == 0`. The vertical bar is a statement (true or false), not a
number. Don't confuse it with $a / b$.

$\gcd(a, b)$, the **greatest common divisor**, is the biggest number that
divides both. Euclid found a fast way about 2,300 years ago:

$$\gcd(a, b) = \gcd(b,\ a \bmod b) \qquad\text{and}\qquad \gcd(a, 0) = a$$

**Why it works:** $a \bmod b = a - q\cdot b$. Anything that divides both
$a$ and $b$ also divides $a - qb$. Going the other way, anything that
divides $b$ and $a - qb$ also divides $a$. So the pair $(a, b)$ and the
pair $(b, a \bmod b)$ have exactly the same common divisors, and therefore
the same greatest one. The numbers shrink every step, so the loop ends.

```dart
while (b != 0) {
  (a, b) = (b, a % b);
}
return a; // this is the library's gcd()
```

```text
3 | 12? true   5 | 12? false
gcd(1071, 462): 1071 = 2·462 + 147
gcd(462, 147): 462 = 3·147 + 21
gcd(147, 21): 147 = 7·21 + 0
gcd = 21   library gcd(1071, 462) = 21
lcm(6, 10) = 30   (jobs every 6 and 10 min coincide)
```

It takes $O(\log \min(a, b))$ steps: a handful even for 64-bit numbers.

## 6. Primes and coprime

A **prime** has exactly two divisors: 1 and itself. Every whole number
above 1 splits into primes in exactly one way (360 = 2·2·2·3·3·5), so
primes are the "atoms" of multiplication.

Two numbers are **coprime** when $\gcd(a, b) = 1$: they share no prime
factor. Neither needs to be prime itself; 8 and 15 are coprime.

```text
primes up to 50: [2, 3, 5, 7, 11, 13, 17, 19, 23, 29, 31, 37, 41, 43, 47]
360  = 2·2·2·3·3·5
3233 = 53·61
gcd(8, 15) = 1 -> coprime? true
gcd(8, 12) = 4 -> coprime? false
gcd(17, 3120) = 1 -> coprime? true
```

Keep an eye on 3233, 17 and 3120: they're the RSA key in section 10.

## 7. The modular inverse $a^{-1} \bmod n$: the number that undoes $\times a$

There's no "$\div$" on a clock. Instead, ask: which number undoes
$\times a$? That's the **modular inverse** $a^{-1}$:

$$a \cdot a^{-1} \equiv 1 \pmod n$$

The $^{-1}$ is borrowed from ordinary numbers, where $2^{-1} = \frac12$
undoes $\times2$. Here it's a whole number. For $a = 3$, $n = 7$, try every
candidate:

```text
3·k mod 7 for k = 0..6: [0, 3, 6, 2, 5, 1, 4]   -> 3·5 ≡ 1, so 3⁻¹ ≡ 5 (mod 7)
undo: 4·3 mod 7 = 5, then ×5: 4   (back to 4)
4·k mod 6 for k = 0..5: [0, 4, 2, 0, 4, 2]   -> never 1: gcd(4, 6) = 2, no inverse
```

**An inverse exists if and only if $\gcd(a, n) = 1$.** If $a$ and $n$ share
a factor (like 4 and 6 share 2), every multiple $4k$ stays a multiple of 2
on a clock of size 6, so it can never land on 1.

Trying every $k$ costs $O(n)$. The fast way is **extended Euclid**: run
Euclid's loop, but track how each remainder is built from the two starting
numbers, $r = a\cdot s + n\cdot t$. When $r$ reaches 1, you have
$a\cdot s + n\cdot t = 1$. Taking both sides mod $n$ kills the $n\cdot t$
term, leaving $a\cdot s \equiv 1$. So $s$ is the inverse.

```text
extended Euclid for 17 and 3120 (each row: r = 17·s + 3120·t):
  r = 3120  s =    0  t =  1
  r =   17  s =    1  t =  0
  r =    9  s = -183  t =  1   (q = 183)
  r =    8  s =  184  t = -1   (q = 1)
  r =    1  s = -367  t =  2   (q = 1)
17·(-367) + 3120·(2) = 1
17⁻¹ mod 3120 = -367 mod 3120 = 2753   library modInverse(17, 3120) = 2753
check: 17·2753 mod 3120 = 1   extendedGcd(17, 3120) = (gcd: 1, x: -367, y: 2)
```

Each new row is "older row minus $q$ copies of the newer row", exactly as
in Euclid. The library's `extendedGcd(a, b)` returns the final row and
`modInverse(a, n)` wraps $s$ into $0..n-1$ (Dart's `%` makes $-367$ into
2753 directly).

## 8. Fast modular exponentiation: square-and-multiply

RSA needs $m^e \bmod n$ with $e$ in the thousands (toy) or $d$ with
hundreds of digits (real). Multiplying $e$ times is hopeless. The trick is
to write the exponent in binary. $13 = 1101_2 = 8 + 4 + 1$, so

$$7^{13} = 7^8 \cdot 7^4 \cdot 7^1$$

Square the base once per bit ($7, 7^2, 7^4, 7^8, \dots$), and multiply it
into the result when the bit is 1. Reduce mod $n$ after every step
(section 4):

```text
7^13 mod 11, exponent in binary = 1101
  bit 1: base^1 ≡  7  multiply in -> result = 7
  bit 0: base^2 ≡  5  skip
  bit 1: base^4 ≡  3  multiply in -> result = 10
  bit 1: base^8 ≡  9  multiply in -> result = 2
result = 2   slow loop = 2   modPow = 2
exponent 65537: 17 squarings + 2 multiplies (vs 65536 for the slow loop)
exponent 1000000: 20 squarings + 7 multiplies (vs 999999 for the slow loop)
exponent 1000000000000: 40 squarings + 13 multiplies (vs 999999999999 for the slow loop)
modPow(2, 1000000000000, 1000000007) = 959366170
```

The work is one loop iteration per bit of $e$: $O(\log e)$. It's the same
idea as binary exponentiation for matrices and fast Fibonacci; the loop
itself is in [number-theory.md](number-theory.md#square-and-multiply).

## 9. Fermat's little theorem and Euler's $\varphi$

Watch what happens to powers of each number on a clock of size 7 (a prime):

```text
powers a^k mod 7 (k = 1..6):
  a = 1: [1, 1, 1, 1, 1, 1]
  a = 2: [2, 4, 1, 2, 4, 1]
  a = 3: [3, 2, 6, 4, 5, 1]
  a = 4: [4, 2, 1, 4, 2, 1]
  a = 5: [5, 4, 6, 2, 3, 1]
  a = 6: [6, 1, 6, 1, 6, 1]
mod 15 (not prime), a^14: [1, 4, 9, 1, 10, 6, 4, 4, 6, 10, 1, 9, 4, 1]
```

The last column is all 1s. That's **Fermat's little theorem**: if $p$ is
prime and $p \nmid a$, then

$$a^{p-1} \equiv 1 \pmod p$$

**Intuition:** multiplying by $a$ just shuffles the $p - 1$ non-zero clock
positions (it's undoable, by section 7). Multiply all of them together
before and after the shuffle: the product is the same, but the "after"
version has $p - 1$ extra factors of $a$. So $a^{p-1}$ must be 1. Powers
therefore cycle, and the cycle length always divides $p - 1$.

For a non-prime clock like 15 the pattern breaks. **Euler** fixed that by
counting only the numbers coprime to $n$. That count is
$\varphi(n)$ (Greek "phi", called Euler's **totient**):

```text
coprime to 12: [1, 5, 7, 11] -> φ(12) = 4   eulerPhi(12) = 4
a^4 mod 12 for those: [1, 1, 1, 1]
φ(7) = 6   φ(3233) = φ(61·53) = 60·52 = 3120
```

**Euler's theorem:** if $\gcd(a, n) = 1$ then

$$a^{\varphi(n)} \equiv 1 \pmod n$$

For a prime, every number $1..p-1$ is coprime, so $\varphi(p) = p - 1$ and
Fermat is a special case. For two primes multiplied together,
$\varphi(pq) = (p - 1)(q - 1)$. **Computing $\varphi(n)$ is easy if you
know the primes and believed to be hard if you don't.** That's the
trapdoor RSA is built on.

## 10. RSA step by step with tiny primes

| Step | Formula | Toy value | Public? |
|---|---|---|---|
| 1. pick two primes | $p, q$ | 61, 53 | secret |
| 2. modulus | $n = pq$ | 3233 | **public** |
| 3. totient | $\varphi = (p-1)(q-1)$ | 3120 | secret |
| 4. public exponent | $e$ with $\gcd(e, \varphi) = 1$ | 17 (real keys use 65537) | **public** |
| 5. private exponent | $d = e^{-1} \bmod \varphi$ | 2753 | secret |
| encrypt | $c = m^e \bmod n$ | anyone can | |
| decrypt | $m = c^d \bmod n$ | only the holder of $d$ | |

```text
n = p·q = 3233   φ = (p−1)(q−1) = 3120   e = 17   gcd(e, φ) = 1
d = e⁻¹ mod φ = 2753   check e·d mod φ = 1
e·d = 46801 = 1 + 15·3120
message m = 65 -> cipher c = m^e mod n = 2790 -> c^d mod n = 65
why: m^φ mod n = 1, so m^(ed) = m·(m^φ)^k ≡ m
library rsaKeyPair(61, 53, e: 17) = (d: 2753, e: 17, n: 3233)
rsaEncrypt(65) = 2790   rsaDecrypt(2790) = 65
every m in 0..3232 round-trips: true
```

```dart
final key = rsaKeyPair(61, 53, e: 17);  // (d: 2753, e: 17, n: 3233)
final c = rsaEncrypt(65, key.e, key.n); // 2790 = 65^17 mod 3233
rsaDecrypt(c, key.d, key.n);            // 65   = 2790^2753 mod 3233
```

### Why decryption gives back $m$

Decrypting computes $(m^e)^d = m^{ed}$. We chose $d$ so that
$e\cdot d \equiv 1 \pmod{\varphi}$, which means $e\cdot d = 1 + k\varphi$
for some whole number $k$ (here $46801 = 1 + 15\cdot3120$). So

$$m^{ed} = m^{1 + k\varphi} = m\cdot\big(m^{\varphi}\big)^k \equiv m\cdot 1^k = m \pmod n$$

The middle step is Euler's theorem from section 9: $m^\varphi \equiv 1$.
That's the whole proof. (Strictly, Euler needs $\gcd(m, n) = 1$; a short
extra argument using Fermat mod $p$ and mod $q$ separately covers the rare
$m$ that share a factor with $n$. The script checks every $m$ from 0 to
3232 and they all round-trip.)

### Why it's secure (when done properly)

Everyone knows $n$ and $e$. To get $d$ you need $\varphi(n)$, and the only
known practical way to get $\varphi(n)$ is to **factor** $n$ into $p$ and
$q$. Multiplying two primes is instant; splitting the product back apart
is, as far as anyone knows, impossibly slow for 2048-bit numbers.

## 11. Why toy RSA is not secure

```text
attacker factors n: 3233 = 53·61 -> d = 2753   decrypts 2790 to 65
"HELLO" letter by letter: [3000, 28, 2726, 2726, 1307]   (both Ls encrypt the same)
trial division needs up to √n tries: √3233 ≈ 57; a 2048-bit n has √n ≈ 10^308
```

1. **Size.** 3233 factors in microseconds. Real keys use $n$ of 2048 bits
   or more (about 617 decimal digits).
2. **No padding.** Textbook RSA is deterministic: the same message always
   gives the same ciphertext, so an eavesdropper sees that both Ls match
   and can guess the text. Real RSA adds random padding (OAEP for
   encryption, PSS for signatures) before exponentiating.
3. **Side channels.** Real implementations must take the same time for
   every key bit, or the timing leaks $d$.

> **Never roll your own crypto.** Use your platform's crypto APIs or a
> vetted package. See the warning in
> [number-theory.md](number-theory.md#rsa-in-five-lines-for-learning-only).

## 12. Finding big primes: Fermat liars and Miller–Rabin

RSA needs random primes with hundreds of digits. Trial division is far too
slow, but Fermat's theorem gives a fast **test**: if
$a^{n-1} \bmod n \ne 1$, then $n$ is **certainly not prime**. If it is 1,
$n$ is *probably* prime.

```text
n = 7           2^(n−1) mod n = 1     factors = 7           isPrime = true
n = 11          2^(n−1) mod n = 1     factors = 11          isPrime = true
n = 15          2^(n−1) mod n = 4     factors = 3·5         isPrime = false
n = 21          2^(n−1) mod n = 4     factors = 3·7         isPrime = false
n = 341         2^(n−1) mod n = 1     factors = 11·31       isPrime = false
n = 561         2^(n−1) mod n = 1     factors = 3·11·17     isPrime = false
n = 1000000007  2^(n−1) mod n = 1     factors = 1000000007  isPrime = true
561 with every coprime a: a^560 mod 561 all 1? true
```

341 and 561 are **Fermat liars**: composite, yet they pass. 561 is a
*Carmichael number*: it fools the test for every coprime base.

**Miller–Rabin** adds one more check. On a prime clock, the only numbers
whose square is 1 are 1 and $n - 1$ (that is, $\pm1$). Write
$n - 1 = d\cdot2^s$, compute $a^d$, and square it $s$ times. If you ever
see a "fake" square root of 1, $n$ is composite:

```text
Miller–Rabin on 561: 560 = 35·2^4, square repeatedly from 2^35:
  [263, 166, 67, 1, 1]   67² ≡ 1 but 67 is not ±1 -> composite
isPrime(2^61 − 1) = true   isPrime(2^61 + 1) = false
```

Each random base catches a composite with probability at least ¾, so 40
random bases leave a chance of error below $4^{-40}$, i.e. $10^{-24}$.
That's a **probabilistic test**: fast, and wrong with a probability
smaller than a hardware fault. The library's `isPrime` uses a fixed set of
bases proven to be exact for every 64-bit `int`.

## 13. Why developers care

```text
keys [0, 4, 8, 12, 16, 20, 24, 28, 32, 36]
  % 8 buckets -> [0, 4, 0, 4, 0, 4, 0, 4, 0, 4]   (only 2 used)
  % 7 buckets -> [0, 4, 1, 5, 2, 6, 3, 0, 4, 1]   (all 7 used)
Luhn: luhnIsValid("79927398713") = true   "79927398710" = false   luhnCheckDigit("7992739871") = 3
Luhn: luhnIsValid("4111 1111 1111 1111") = true
fnv1a("hello") = 1335831723  (a real hash: × and ^, mod 2^32)
adding a 5th server to 4, 10000 keys:
  hash % N    moves 80.1% of keys
  hash ring   moves 12.0% of keys
LCG x = (5x + 3) mod 16: [3, 2, 13, 4, 7, 6, 1, 8, 11, 10, 5, 12, 15, 14, 9, 0, 3]   (all 16, then repeats)
LCG x = (4x + 2) mod 16: [2, 10, 10, 10, 10, 10, 10, 10]   (stuck: bad constants)
```

| Where | The modular arithmetic |
|---|---|
| Hash tables | `bucket = hash % buckets`. Keys that share a factor with the bucket count pile into a few buckets; a prime count (coprime to everything) spreads them |
| String hashes (FNV, Java's `hashCode`, Rabin–Karp) | multiply and add with a wrap-around mod $2^{32}$, $2^{64}$ or a prime like $2^{61} - 1$; reduce early so nothing overflows |
| Ring buffers, round-robin, pagination | `next = (i + 1) % size`; watch the negative gotcha when stepping back |
| Dates and times | day of week $= (\text{today} + k) \bmod 7$; minutes past the hour $= t \bmod 60$ |
| Checksums: Luhn, ISBN, IBAN | digits are chosen so a weighted sum $\equiv 0 \pmod{10}$ (Luhn), $\pmod{11}$ (ISBN-10) or $\pmod{97}$ (IBAN); see [codes.md](codes.md#luhn-catching-human-typos) |
| Consistent hashing (Cassandra, DynamoDB, CDNs) | `hash % N` remaps about $1 - \frac1N$ of keys when $N$ changes; a hash ring (positions mod $2^{32}$) moves only the keys the new server takes over |
| Random number generators | an LCG is $x_{k+1} = (a x_k + c) \bmod m$; with good constants it visits all $m$ values before repeating, with bad ones it gets stuck. Fine for simulations, **never** for secrets |
| Cryptography | RSA, Diffie–Hellman, elliptic curves and TLS all rely on `modPow`, `modInverse` and big primes |
| Competitive programming | "print the answer mod $10^9 + 7$" is section 4: reduce after every step |

## Exercises

Every numeric answer is printed in section 14 of the script.

1. A log ring buffer has 12 slots and its write head sits at index 9.
   Where is the head after 30 more writes? A reader then wants the entry
   5 slots behind index 2. Which index is that in Dart, and what would a
   C- or Java-style remainder give?

   <details><summary>Answer</summary>

   Forward: $(9 + 30) \bmod 12 = 39 \bmod 12 = 3$ (three full laps plus
   3). Backward: $2 - 5 = -3$, and Dart's `%` lands it back on the
   clock at $-3 + 12 = 9$. The sign-of-the-dividend remainder keeps the
   $-3$, which is an out-of-range index (section 2).

   ```text
   Ex 1: (9 + 30) % 12 = 3   (2 - 5) % 12 = 9   (2 - 5).remainder(12) = -3
   ```

   </details>

2. A release goes out on Wednesday 16 December 2026 and its certificate
   expires 250 days later. Which weekday is that?

   <details><summary>Answer</summary>

   Whole weeks don't move the weekday, so only $250 \bmod 7 = 5$ counts.
   Five days after Wednesday is Monday; `DateTime.add` confirms it.

   ```text
   Ex 2: Wed + 250 days: 250 % 7 = 5 -> Mon   (DateTime agrees: Mon)
   ```

   </details>

3. A level editor fills an 840 × 612 cm floor with identical square
   tiles, no cutting. What is the largest tile side, and how many tiles
   is that? Separately, two sprite animations loop every 18 and 30
   frames; after how many frames are both back at frame 0 together?

   <details><summary>Answer</summary>

   The tile side must divide both lengths, and the largest such number
   is $\gcd(840, 612)$. Euclid: $840 \to 612 \to 228 \to 156 \to 72 \to
   12 \to 0$, so 12 cm, giving $70 \times 51$ tiles. The loops realign at
   the first common multiple: $\operatorname{lcm}(18, 30) =
   18 \cdot 30 / \gcd(18, 30) = 540 / 6 = 90$.

   ```text
   Ex 3: gcd(840, 612) = 12 cm tiles, 70·51 = 3570 tiles   lcm(18, 30) = 90 frames
   ```

   </details>

4. A polynomial string hash does `h = h * 131 + codeUnit` over the 22
   characters of `"consistent-hashing-key"` and wants the result mod
   $p = 1\,000\,000\,007$. Compare reducing at every step with reducing
   only at the end on a 64-bit `int`.

   <details><summary>Answer</summary>

   Section 4 says $+$ and $\times$ survive `%` at each step, so
   `h = (h * 131 + codeUnit) % p` keeps `h` below $p$, and the next
   product stays below $131p \approx 1.3 \times 10^{11}$, far from
   $2^{63}$. The true unreduced value needs 155 bits, so the plain
   `int` wraps many times and the final `% p` is meaningless. BigInt
   agrees with the step-by-step version.

   ```text
   Ex 4: "consistent-hashing-key" (22 chars): reduce every step = 565032397   exact BigInt % p = 565032397   no reduction then % p = 207433599   (exact h has 155 bits)
   ```

   </details>

5. A form issues account numbers by appending a Luhn check digit to the
   7-digit body `8675309`. Which digit is appended?

   <details><summary>Answer</summary>

   Walking from the right of the body, double every other digit starting
   with the last one, subtracting 9 from anything above 9:
   $9 \to 9$, $0$, $3 \to 6$, $5$, $7 \to 5$, $6$, $8 \to 7$. The sum is
   38, and the check digit tops it up to a multiple of 10:
   $(10 - 38 \bmod 10) \bmod 10 = 2$.

   ```text
   Ex 5: luhnCheckDigit("8675309") = 2   luhnIsValid("86753092") = true
   ```

   </details>

6. To make short invite codes look random, a service maps letter index
   $x \in 0..25$ to $7x \bmod 26$. A code shows letter index 11. What was
   the original? Why would the multiplier 13 be a bad choice?

   <details><summary>Answer</summary>

   Undo $\times 7$ with $7^{-1} \bmod 26$. Since $7 \cdot 15 = 105 =
   4 \cdot 26 + 1$, the inverse is 15, and $11 \cdot 15 = 165 \equiv 9$.
   Check: $9 \cdot 7 = 63 \equiv 11$. With 13, $\gcd(13, 26) = 13 \ne 1$,
   so there is no inverse: every even $x$ maps to 0 and every odd one to
   13, and the codes cannot be decoded.

   ```text
   Ex 6: 7⁻¹ mod 26 = 15   7·15 mod 26 = 1   unscramble 11 -> 11·15 mod 26 = 9   check 9·7 mod 26 = 11   gcd(13, 26) = 13
   ```

   </details>

7. How many squarings and multiplies does square-and-multiply spend on
   the exponent 200? Then find $3^{200} \bmod 13$ by hand with Fermat,
   and the last two digits of $7^{402}$ with Euler's $\varphi$.

   <details><summary>Answer</summary>

   $200 = 11001000_2$: 8 bits, three of them 1, so 8 squarings and 3
   multiplies (section 8's count) instead of 199 multiplications.
   13 is prime and doesn't divide 3, so $3^{12} \equiv 1$; only
   $200 \bmod 12 = 8$ matters, and $3^8 = 6561 = 504 \cdot 13 + 9$.
   "Last two digits" is mod 100; $\gcd(7, 100) = 1$ and
   $\varphi(100) = 40$, so $7^{402} = (7^{40})^{10} \cdot 7^2 \equiv 49$.

   ```text
   Ex 7: 200 = 11001000₂: 8 squarings + 3 multiplies   200 % 12 = 8   3^200 mod 13 = 9   3^8 mod 13 = 9   φ(100) = 40   7^402 mod 100 = 49
   ```

   </details>

8. Build a toy RSA key from $p = 11$, $q = 17$, $e = 7$. Encrypt
   $m = 42$ and decrypt the result.

   <details><summary>Answer</summary>

   $n = 187$, $\varphi = 10 \cdot 16 = 160$, and $\gcd(7, 160) = 1$.
   $d = 7^{-1} \bmod 160 = 23$ because $7 \cdot 23 = 161 = 160 + 1$.
   Encrypt with square-and-multiply: $42^2 \equiv 81$, $42^4 \equiv 81^2
   \equiv 16$, so $42^7 = 42^4 \cdot 42^2 \cdot 42 \equiv 16 \cdot 81
   \cdot 42 \equiv 15$. Raising 15 to $d = 23$ gives back 42, exactly as
   section 10 promises.

   ```text
   Ex 8: rsaKeyPair(11, 17, e: 7) = (d: 23, e: 7, n: 187)   φ = 160   c = 42^7 mod 187 = 15   c^d mod 187 = 42
   ```

   </details>

## Recap

1. $a \bmod n$ is the remainder, always in $0..n-1$: clock arithmetic.
   Dart's `%` follows the maths; C, Java and JS (and Dart's `.remainder()`)
   can return negatives.
2. $a \equiv b \pmod n$ means "same remainder", i.e. $n \mid (a - b)$.
   Three bars, not equals.
3. $+$, $-$, $\times$ give the same remainder if you reduce at every step.
   That prevents overflow. Division is replaced by the inverse.
4. $\gcd(a, b) = \gcd(b, a \bmod b)$: Euclid's loop, $O(\log)$ steps.
   Coprime means $\gcd = 1$.
5. $a^{-1} \bmod n$ undoes $\times a$. It exists exactly when
   $\gcd(a, n) = 1$; extended Euclid finds it.
6. Square-and-multiply computes $a^e \bmod n$ in $O(\log e)$ steps by
   walking the bits of $e$.
7. Fermat: $a^{p-1} \equiv 1 \pmod p$. Euler: $a^{\varphi(n)} \equiv 1$,
   where $\varphi(n)$ counts the numbers coprime to $n$, and
   $\varphi(pq) = (p-1)(q-1)$.
8. RSA: $n = pq$, $d = e^{-1} \bmod \varphi$, $c = m^e$, $m = c^d$. It
   works because $ed = 1 + k\varphi$ and Euler turns $m^{k\varphi}$ into 1.
   It's secure because finding $\varphi$ needs the factors of $n$.
9. Toy RSA is breakable: tiny $n$, no padding. Real RSA uses 2048-bit keys,
   random padding and a vetted library.
10. Miller–Rabin is Fermat's test plus a square-root-of-1 check: fast,
    probabilistic, and exact for 64-bit ints with the right bases.
