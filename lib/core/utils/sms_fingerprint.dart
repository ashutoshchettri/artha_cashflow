/// Stable FNV-1a fingerprint of an SMS message. It does not rely on Dart's
/// hashCode, so it stays identical across runs and platforms.
///
/// The timestamp is truncated to whole seconds because drift stores
/// [DateTime]s with second precision. Hashing the raw milliseconds would make
/// a reference computed at import time differ from one recomputed after the
/// row is read back.
String smsFingerprint({
  required String sender,
  required String body,
  required DateTime transactionDate,
}) {
  final unixSeconds = transactionDate.millisecondsSinceEpoch ~/ 1000;

  final input = [
    sender.trim().toLowerCase(),
    unixSeconds.toString(),
    body.trim(),
  ].join('|');

  var hash = 0x811c9dc5;

  for (final byte in input.codeUnits) {
    hash ^= byte;
    hash = (hash * 0x01000193) & 0xffffffff;
  }

  return hash.toRadixString(16).padLeft(8, '0');
}

/// The `source_reference` stored on an imported SMS transaction. Used both
/// when importing and when relinking already-imported rows to an account.
String smsSourceReference({
  required String sender,
  required String body,
  required DateTime transactionDate,
}) {
  return 'sms:${smsFingerprint(
    sender: sender,
    body: body,
    transactionDate: transactionDate,
  )}';
}
