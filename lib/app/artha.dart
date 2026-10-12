import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../providers/database_provider.dart';
import '../providers/theme_provider.dart';
import '../providers/transaction_controller.dart';
import '../core/theme/app_theme.dart';
import '../features/notifications/wallet_notification_service.dart';
import '../features/sms_sync/sms_sync_service.dart';
import 'app_lock_gate.dart';
import 'home_shell.dart';

class ArthaApp extends ConsumerStatefulWidget {
  const ArthaApp({super.key});

  @override
  ConsumerState<ArthaApp> createState() => _ArthaAppState();
}

class _ArthaAppState extends ConsumerState<ArthaApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addObserver(this);

    SmsSyncService.onTransactionImported = () {
      if (!mounted) return;

      ref.read(transactionControllerProvider)
          .refreshTransactionProviders();
    };

    _ingestWalletNotifications();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _ingestWalletNotifications();
    }
  }

  /// Records any wallet notifications the Android listener queued while the
  /// app was closed or in the background, then refreshes the UI.
  Future<void> _ingestWalletNotifications() async {
    var imported = 0;

    try {
      // Reuse the app's database connection rather than opening and closing a
      // fresh one on every resume.
      final result = await WalletNotificationService.instance.syncPending(
        database: ref.read(databaseProvider),
      );
      imported = result.imported;
    } catch (_) {
      // Ignore; the transactions will be retried on the next resume.
    }

    if (!mounted) return;

    // Re-running every transaction query is wasteful when nothing changed. The
    // only other background writer is the SMS handler, and it only runs while
    // automatic sync is enabled.
    if (imported > 0 || await _automaticSmsSyncEnabled()) {
      if (!mounted) return;

      ref.read(transactionControllerProvider).refreshTransactionProviders();
    }
  }

  /// Whether automatic SMS sync is on. While it is, incoming messages may have
  /// been imported in a background isolate that cannot refresh the UI itself.
  Future<bool> _automaticSmsSyncEnabled() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(smsAutoSyncKey) ?? false;
    } catch (_) {
      // If the setting cannot be read, refresh rather than risk stale data.
      return true;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    SmsSyncService.onTransactionImported = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = ref.watch(themeModeProvider);

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Artha',
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeMode.when(
        data: (mode) => mode,
        loading: () => ThemeMode.system,
        error: (_, _) => ThemeMode.system,
      ),
      home: const AppLockGate(
        child: HomeShell(),
      ),
    );
  }
}