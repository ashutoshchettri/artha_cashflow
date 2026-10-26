import 'package:flutter/services.dart';

import 'wallet_catalog.dart';

/// Live status of the Android notification listener, for diagnostics.
class WalletListenerStatus {
  /// Whether the system has bound Artha's listener in this process.
  final bool connected;

  /// When the listener last queued a wallet notification, if ever.
  final DateTime? lastQueuedAt;

  /// How many wallet notifications the listener has ever queued.
  final int queuedTotal;

  /// How many queued notifications are still waiting to be imported.
  final int pending;

  const WalletListenerStatus({
    required this.connected,
    required this.lastQueuedAt,
    required this.queuedTotal,
    required this.pending,
  });
}

/// Bridges to the Android layer for notification access.
///
/// Artha only *reads* notifications (to record expenses and income from wallet
/// apps); it never posts notifications of its own. Notification access is a
/// special system grant, so it is checked and opened through the platform
/// channel rather than permission_handler.
class NotificationAccess {
  NotificationAccess._();

  static const MethodChannel _channel = MethodChannel('artha/notifications');

  /// Calls [onQueued] whenever the Android listener queues a wallet
  /// notification while the app is open; pass null to stop listening.
  static void setQueuedListener(void Function()? onQueued) {
    _channel.setMethodCallHandler(
      onQueued == null
          ? null
          : (call) async {
        if (call.method == 'walletNotificationQueued') onQueued();
      },
    );
  }

  /// Whether the user has granted Artha access to read notifications.
  static Future<bool> isGranted() async {
    try {
      final granted = await _channel.invokeMethod<bool>(
        'isNotificationAccessGranted',
      );
      return granted ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Opens the system "Notification access" screen so the user can turn
  /// access on or off. Returns whether the screen was opened.
  static Future<bool> openSettings() async {
    try {
      final opened = await _channel.invokeMethod<bool>(
        'openNotificationAccessSettings',
      );
      return opened ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Wallet apps supported by the installed app build.
  static Future<List<WalletDescriptor>> supportedWallets() async {
    try {
      final raw = await _channel.invokeMethod<List<dynamic>>(
        'getSupportedWalletPackages',
      );

      if (raw == null) return WalletCatalog.fallback;

      return [
        for (final entry in raw)
          if (entry is Map)
            WalletDescriptor(
              packageName: (entry['package'] as String?) ?? '',
              name: (entry['name'] as String?) ?? '',
            ),
      ].where((w) => w.packageName.isNotEmpty).toList();
    } catch (_) {
      return WalletCatalog.fallback;
    }
  }

  /// Packages the user currently wants Artha to read notifications from.
  static Future<List<String>> enabledWalletPackages() async {
    try {
      final raw = await _channel.invokeMethod<List<dynamic>>(
        'getEnabledWalletPackages',
      );

      if (raw == null) return [];

      return raw.whereType<String>().toList();
    } catch (_) {
      return [];
    }
  }

  /// Persists the set of wallet packages the user wants Artha to read.
  static Future<bool> setEnabledWalletPackages(
    List<String> packages,
  ) async {
    try {
      final saved = await _channel.invokeMethod<bool>(
        'setEnabledWalletPackages',
        packages,
      );
      return saved ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Returns queued wallet notifications and clears the native queue.
  static Future<List<WalletNotificationPayload>> drainPending() async {
    try {
      final raw = await _channel.invokeMethod<List<dynamic>>(
        'drainPendingWalletNotifications',
      );

      if (raw == null) return const [];

      return [
        for (final entry in raw)
          if (entry is Map) WalletNotificationPayload.fromMap(entry),
      ].where((p) => p.packageName.isNotEmpty).toList();
    } catch (_) {
      return const [];
    }
  }

  /// Reads the listener diagnostics, or `null` when the platform does not
  /// report them (tests, non-Android platforms, older native build).
  static Future<WalletListenerStatus?> listenerStatus() async {
    try {
      final raw = await _channel.invokeMethod<Map<dynamic, dynamic>>(
        'getWalletNotificationStatus',
      );

      if (raw == null) return null;

      final lastQueuedAt = raw['lastQueuedAt'];

      return WalletListenerStatus(
        connected: raw['connected'] == true,
        lastQueuedAt: lastQueuedAt is int && lastQueuedAt > 0
            ? DateTime.fromMillisecondsSinceEpoch(lastQueuedAt)
            : null,
        queuedTotal: (raw['queuedTotal'] as num?)?.toInt() ?? 0,
        pending: (raw['pending'] as num?)?.toInt() ?? 0,
      );
    } catch (_) {
      return null;
    }
  }
}
