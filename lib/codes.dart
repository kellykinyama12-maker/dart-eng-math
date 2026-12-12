import 'dart:convert';

/// Number of 1 bits in a non-negative int.
int popCount(int x) {
  if (x < 0) throw ArgumentError.value(x, 'x', 'must be non-negative');
  var count = 0;
  while (x != 0) {
    x &= x - 1; // clears the lowest set bit
    count++;
  }
  return count;
}

/// Even parity bit: 1 if [value] has an odd number of 1 bits, so that value
/// plus parity always has an even count. Detects any single-bit error.
int parityBit(int value) => popCount(value) & 1;

/// Number of differing bits between two ints.
int hammingDistance(int a, int b) => popCount(a ^ b);

/// Number of differing positions between two equal-length strings.
int stringHammingDistance(String a, String b) {
  if (a.length != b.length) {
    throw ArgumentError('Strings must have the same length');
  }
  var d = 0;
  for (var i = 0; i < a.length; i++) {
    if (a.codeUnitAt(i) != b.codeUnitAt(i)) d++;
  }
  return d;
}

List<int>? _crcTable;

List<int> _buildCrcTable() => List.generate(256, (n) {
  var c = n;
  for (var k = 0; k < 8; k++) {
    c = c & 1 == 1 ? 0xEDB88320 ^ (c >> 1) : c >> 1;
  }
  return c;
});

/// CRC-32 (IEEE 802.3; the checksum used by zip, gzip, PNG and Ethernet).
int crc32(List<int> bytes) {
  final table = _crcTable ??= _buildCrcTable();
  var crc = 0xFFFFFFFF;
  for (final b in bytes) {
    crc = table[(crc ^ b) & 0xFF] ^ (crc >> 8);
  }
  return crc ^ 0xFFFFFFFF;
}

/// CRC-32 of a string's UTF-8 bytes.
int crc32String(String text) => crc32(utf8.encode(text));

List<int>? _digits(String s) {
  final cleaned = s.replaceAll(RegExp(r'[\s-]'), '');
  if (cleaned.isEmpty || !RegExp(r'^\d+$').hasMatch(cleaned)) return null;
  return [for (final c in cleaned.codeUnits) c - 0x30];
}

int _luhnSum(List<int> digits, {required bool doubleLast}) {
  var sum = 0;
  for (var i = 0; i < digits.length; i++) {
    final fromRight = digits.length - 1 - i;
    var d = digits[i];
    if (fromRight.isEven == doubleLast) {
      d *= 2;
      if (d > 9) d -= 9;
    }
    sum += d;
  }
  return sum;
}

/// Luhn (mod 10) check used by card numbers and IMEIs. Spaces and hyphens
/// are ignored; any other non-digit makes the number invalid.
bool luhnIsValid(String number) {
  final digits = _digits(number);
  if (digits == null || digits.length < 2) return false;
  return _luhnSum(digits, doubleLast: false) % 10 == 0;
}

/// Check digit to append to [partial] so the result passes [luhnIsValid].
int luhnCheckDigit(String partial) {
  final digits = _digits(partial);
  if (digits == null) throw ArgumentError('Digits only: "$partial"');
  return (10 - _luhnSum(digits, doubleLast: true) % 10) % 10;
}

/// Hamming(7,4) encode: 4 data bits -> 7-bit codeword that can correct any
/// single-bit error. Bit k−1 of the result holds codeword position k
/// (positions 1, 2, 4 are parity; 3, 5, 6, 7 hold data bits d3..d0).
int hamming74Encode(int nibble) {
  if (nibble < 0 || nibble > 15) {
    throw ArgumentError.value(nibble, 'nibble', 'must be 0..15');
  }
  final d = [for (var i = 3; i >= 0; i--) (nibble >> i) & 1];
  final p1 = d[0] ^ d[1] ^ d[3]; // covers positions 3, 5, 7
  final p2 = d[0] ^ d[2] ^ d[3]; // covers positions 3, 6, 7
  final p4 = d[1] ^ d[2] ^ d[3]; // covers positions 5, 6, 7
  final positions = [p1, p2, d[0], p4, d[1], d[2], d[3]];
  var code = 0;
  for (var k = 0; k < 7; k++) {
    code |= positions[k] << k;
  }
  return code;
}

/// Hamming(7,4) decode. The syndrome is the position of a single flipped
/// bit (0 = no error); it is corrected before extracting the data.
({int data, int? correctedPosition}) hamming74Decode(int codeword) {
  if (codeword < 0 || codeword > 127) {
    throw ArgumentError.value(codeword, 'codeword', 'must be 0..127');
  }
  int bit(int position) => (codeword >> (position - 1)) & 1;
  var syndrome = 0;
  for (final p in [1, 2, 4]) {
    var parity = 0;
    for (var pos = 1; pos <= 7; pos++) {
      if (pos & p != 0) parity ^= bit(pos);
    }
    if (parity == 1) syndrome += p;
  }
  if (syndrome != 0) codeword ^= 1 << (syndrome - 1);
  final data = (bit(3) << 3) | (bit(5) << 2) | (bit(6) << 1) | bit(7);
  return (data: data, correctedPosition: syndrome == 0 ? null : syndrome);
}
