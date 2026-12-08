import 'dart:math';

/// Generates a random (version 4) UUID string, e.g.
/// `f47ac10b-58cc-4372-a567-0e02b2c3d479`.
///
/// Uses [Random.secure] by default so ids are unpredictable; a seeded [random]
/// can be injected for deterministic tests. Pure Dart — no package dependency.
String uuidV4({Random? random}) {
  final rnd = random ?? Random.secure();
  final bytes = List<int>.generate(16, (_) => rnd.nextInt(256));
  bytes[6] = (bytes[6] & 0x0f) | 0x40; // version 4
  bytes[8] = (bytes[8] & 0x3f) | 0x80; // variant 1
  final hex = [
    for (final b in bytes) b.toRadixString(16).padLeft(2, '0'),
  ].join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
      '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
}
