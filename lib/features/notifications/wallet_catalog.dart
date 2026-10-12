/// A wallet app Artha can read notifications from.
class WalletDescriptor {
  final String packageName;
  final String name;

  const WalletDescriptor({
    required this.packageName,
    required this.name,
  });
}

/// A raw wallet notification handed over by the Android layer, before parsing.
class WalletNotificationPayload {
  final String packageName;
  final String? walletName;
  final String? title;
  final String? text;
  final String? bigText;
  final DateTime postedAt;

  const WalletNotificationPayload({
    required this.packageName,
    required this.walletName,
    required this.title,
    required this.text,
    required this.bigText,
    required this.postedAt,
  });

  factory WalletNotificationPayload.fromMap(Map<dynamic, dynamic> map) {
    final postTime = map['postTime'];

    return WalletNotificationPayload(
      packageName: (map['package'] as String?)?.trim() ?? '',
      walletName: (map['wallet'] as String?)?.trim(),
      title: (map['title'] as String?)?.trim(),
      text: (map['text'] as String?)?.trim(),
      bigText: (map['bigText'] as String?)?.trim(),
      postedAt: postTime is int && postTime > 0
          ? DateTime.fromMillisecondsSinceEpoch(postTime)
          : DateTime.now(),
    );
  }
}

/// Mirrors the catalog in [WalletCatalog.kt]. Used as a fallback when the
/// platform channel is unavailable (tests, non-Android platforms).
class WalletCatalog {
  WalletCatalog._();

  static const List<WalletDescriptor> fallback = [
    WalletDescriptor(packageName: 'com.esewa.android', name: 'eSewa'),
    WalletDescriptor(packageName: 'com.khalti', name: 'Khalti'),
    WalletDescriptor(packageName: 'com.imepay', name: 'IME Pay'),
  ];
}
