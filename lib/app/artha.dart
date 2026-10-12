import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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
    try {
      await WalletNotificationService.instance.syncPending();
    } catch (_) {
      // Ignore; the transactions will be retried on the next resume.
    }

    if (!mounted) return;

    ref.read(transactionControllerProvider).refreshTransactionProviders();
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
        error: (_, __) => ThemeMode.system,
      ),
      home: const AppLockGate(
        child: HomeShell(),
      ),
    );
  }
}