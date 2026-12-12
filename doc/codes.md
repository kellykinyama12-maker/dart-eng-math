# Error-detecting and error-correcting codes

Source: [lib/codes.dart](../lib/codes.dart) ·
Tour: [bin/discrete_example.dart](../bin/discrete_example.dart) ·
Related: [number-theory.md](number-theory.md)

Bits get corrupted: by cosmic rays in RAM, noise on Wi-Fi, scratched discs
and mistyped card numbers. Codes add a little **redundancy** so corruption
can be **detected** (and then retried) or even **corrected** in place.

| Function | Detects | Corrects | Overhead | Used in |
|---|---|---|---|---|
| `parityBit` | any odd number of flipped bits | — | 1 bit | serial links, RAID 5 (XOR parity) |
| `luhnIsValid`, `luhnCheckDigit` | any single-digit typo, most adjacent swaps | — | 1 digit | card numbers, IMEI, many national IDs |
| `crc32`, `crc32String` | all burst errors ≤ 32 bits, almost everything else | — | 32 bits | zip, gzip, PNG, Ethernet, SATA |
| `hamming74Encode` / `hamming74Decode` | 2-bit errors | **any 1-bit error** | 3 bits per 4 | ECC memory (extended Hamming), early telecoms |
| `hammingDistance`, `stringHammingDistance` | — | — | — | measuring how different two codewords or strings are |

## Parity

`parityBit(x)` is 1 if `x` has an odd number of 1 bits. Store it next to the
data, and any single flipped bit makes the count odd. It can't tell *which*
bit flipped, and two flips cancel out.

`popCount(x)` uses `x &= x - 1`, which clears the lowest set bit, so the
loop runs once per 1 bit. CPUs have a dedicated instruction for this.

RAID 5 extends the idea across disks. The parity disk is the XOR of the
others, so any one lost disk is the XOR of the survivors.

## Luhn: catching human typos

Double every second digit from the right (subtracting 9 if the result is
over 9) and sum everything. Valid numbers sum to a multiple of 10.

```dart
luhnIsValid('4111 1111 1111 1111'); // true (a standard test card number)
luhnCheckDigit('7992739871');       // 3, so 79927398713 is valid
```

It is designed for **human** errors: every single wrong digit is caught, and
so is nearly every swap of neighbouring digits. Use it for client-side
validation before calling a payment API. It is **not** a security check,
because anyone can compute a valid check digit.

## CRC-32: integrity of files and packets

A CRC treats the data as a huge polynomial over bits and takes the remainder
after dividing by a fixed generator polynomial (`0xEDB88320` in reflected
form). That remainder is the checksum.

```dart
crc32String('123456789') == 0xCBF43926 // the standard check value
```

- **Implementation:** a 256-entry lookup table processes one byte per step.
  Hardware does it at line rate.
- **Guarantees:** detects every burst error up to 32 bits long, and random
  corruption with probability $1 - 2^{-32}$.
- **Not cryptographic:** an attacker can forge data with any CRC they
  want. For tamper detection use SHA-256 or an HMAC.

## Hamming(7,4): fixing errors without retransmitting

Put 4 data bits at positions 3, 5, 6 and 7, and 3 parity bits at positions
1, 2 and 4, which are the powers of two. Each parity bit covers the
positions whose binary index includes it:

| Parity position | Covers positions | Binary rule |
|---|---|---|
| 1 | 1, 3, 5, 7 | bit 0 set |
| 2 | 2, 3, 6, 7 | bit 1 set |
| 4 | 4, 5, 6, 7 | bit 2 set |

On receipt, recompute each check. The failing checks add up to the
**position of the flipped bit** (the *syndrome*), so the decoder flips it
back:

```dart
final sent = hamming74Encode(0xB);     // 1100110
final received = sent ^ (1 << 4);      // position 5 flipped in transit
hamming74Decode(received);             // (data: 11, correctedPosition: 5)
```

The module's tests flip every bit of every codeword (16 × 7 cases) and
check that all are corrected.

**Hamming distance** explains why it works: any two valid codewords differ
in at least 3 bits. A single flip leaves the received word closer to the
original than to any other valid codeword. In general, a minimum distance
$d$ detects $d - 1$ errors and corrects $\lfloor (d-1)/2 \rfloor$.

## Choosing a code

| Need | Choose |
|---|---|
| Catch typos in user-entered IDs | Luhn (or a mod-97 check, as IBANs use) |
| Detect corruption in files, messages, caches | CRC-32 (fast), or SHA-256 if tampering matters |
| Fix errors where retransmission is impossible (memory, storage, deep space) | Hamming or SECDED; Reed–Solomon for bursts (QR codes, CDs) |
| Recover lost packets without a round trip | erasure codes (see k-of-n in [binomial-applications.md](binomial-applications.md)) |
