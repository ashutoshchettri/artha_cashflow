import 'package:flutter/services.dart';

import 'wallet_catalog.dart';

/// Bridges to the Android layer for notification access.
///
/// Artha only *reads* notifications (to record expenses and income from wallet
/// apps); it never posts notifications of its own. Notification access is a
/// special system grant, so it is checked and opened through the platform
/// channel rather than permission_handler.
class NotificationAccess {
  NotificationAccess._();

  static const MethodChannel _channel = MethodChannel('artha/notifications');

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
}
