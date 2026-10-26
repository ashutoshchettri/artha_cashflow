import 'dart:async';

import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../providers/database_provider.dart';
import '../providers/font_provider.dart';
import '../providers/theme_provider.dart';
import '../providers/transaction_controller.dart';
import '../core/theme/app_theme.dart';
import '../features/notifications/notification_access.dart';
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
  /// Coalesces a burst of wallet notifications into one import.
  static const _importDebounce = Duration(milliseconds: 800);

  Timer? _importDebounceTimer;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addObserver(this);

    SmsSyncService.sharedDatabase = () => ref.read(databaseProvider);
    SmsSyncService.onTransactionImported = () {
      if (!mounted) return;

      ref.read(transactionControllerProvider).refreshTransactionProviders();
    };

    // The Android listener pings us when it queues a notification while the
    // app is open, so nothing needs to poll. Anything queued in the
    // background is drained on launch and on every resume.
    NotificationAccess.setQueuedListener(_onWalletNotificationQueued);
    _ingestWalletNotifications(refreshWhenIdle: true);
  }

  void _onWalletNotificationQueued() {
    _importDebounceTimer?.cancel();
    _importDebounceTimer = Timer(_importDebounce, _ingestWalletNotifications);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _ingestWalletNotifications(refreshWhenIdle: true);
    } else if (state == AppLifecycleState.paused) {
      _importDebounceTimer?.cancel();
    }
  }

  /// Records any wallet notifications the Android listener queued while the
  /// app was closed or in the background, then refreshes the UI.
  ///
  /// [refreshWhenIdle] also refreshes when nothing was imported; used on
  /// launch/resume where a background SMS import may have landed.
  Future<void> _ingestWalletNotifications({
    bool refreshWhenIdle = false,
  }) async {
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
    if (imported > 0 || (refreshWhenIdle && await _automaticSmsSyncEnabled())) {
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
    _importDebounceTimer?.cancel();
    NotificationAccess.setQueuedListener(null);
    WidgetsBinding.instance.removeObserver(this);
    SmsSyncService.onTransactionImported = null;
    SmsSyncService.sharedDatabase = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = ref.watch(themeModeProvider);
    final accentColor =
        ref.watch(accentColorProvider).value ?? AppColors.primary;
    final backgroundPalette =
        ref.watch(backgroundPaletteProvider).value ?? BackgroundPalette.system;
    final font = ref.watch(fontProvider).value ?? AppFont.systemDefault;
    final materialYouEnabled =
        ref.watch(materialYouEnabledProvider).value ?? false;
    final materialYou = materialYouEnabled
        ? ref.watch(materialYouColorsProvider).value
        : null;

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Artha',
      theme: AppTheme.lightTheme(
        seed: accentColor,
        font: font,
        dynamicScheme: materialYou?.light,
      ),
      darkTheme: AppTheme.darkTheme(
        seed: accentColor,
        backgroundPalette: backgroundPalette,
        font: font,
        dynamicScheme: materialYou?.dark,
      ),
      themeMode: themeMode.when(
        data: (mode) => mode,
        loading: () => ThemeMode.system,
        error: (_, _) => ThemeMode.system,
      ),
      // Expose the same Material theme (accent, dark palette, wallpaper colours
      // and font) as expressive M3E tokens so every M3E component follows the
      // user's appearance settings.
      builder: (context, child) => M3ETheme(
        data: M3EThemeData.fromMaterial(Theme.of(context)),
        child: child ?? const SizedBox.shrink(),
      ),
      // When App Lock is enabled, AppLockGate prompts for authentication
      // immediately without showing the splash screen. When App Lock is
      // disabled, it renders SplashGate on launch.
      home: const AppLockGate(child: HomeShell()),
    );
  }
}
