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
  /// How often the pending wallet-notification queue is drained while the app
  /// is in the foreground. The Android listener queues notifications with no
  /// way to call into Dart, so a notification that arrives while the user is
  /// inside the app would otherwise sit unimported until the next resume.
  ///
  /// Deliberately unhurried: each tick costs a platform-channel round trip and
  /// a queue read, and the import only matters for a notification the user just
  /// received. A minute is imperceptible in practice while being four times
  /// cheaper than the old 15-second poll.
  static const _foregroundSyncInterval = Duration(seconds: 60);

  Timer? _foregroundSyncTimer;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addObserver(this);

    SmsSyncService.onTransactionImported = () {
      if (!mounted) return;

      ref.read(transactionControllerProvider).refreshTransactionProviders();
    };

    _ingestWalletNotifications(refreshWhenIdle: true);
    _startForegroundSync();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // Re-arm from scratch so a revoked notification access stops the
      // polling instead of leaving it ticking until the next pause.
      _stopForegroundSync();
      _startForegroundSync();
      _ingestWalletNotifications(refreshWhenIdle: true);
    } else if (state == AppLifecycleState.paused) {
      _stopForegroundSync();
    }
  }

  /// Polls the native queue while the app is in the foreground — but only
  /// while notification access is actually granted. Without access nothing
  /// is ever queued, so the timer would wake the isolate every interval for
  /// an empty read. Granting access always cycles the app through
  /// paused/resumed, which re-arms it.
  Future<void> _startForegroundSync() async {
    if (_foregroundSyncTimer != null) return;

    if (!await NotificationAccess.isGranted()) return;
    if (!mounted || _foregroundSyncTimer != null) return;

    _foregroundSyncTimer = Timer.periodic(_foregroundSyncInterval, (_) {
      _ingestWalletNotifications();
    });
  }

  void _stopForegroundSync() {
    _foregroundSyncTimer?.cancel();
    _foregroundSyncTimer = null;
  }

  /// Records any wallet notifications the Android listener queued while the
  /// app was closed or in the background, then refreshes the UI.
  ///
  /// [refreshWhenIdle] also refreshes when nothing was imported; used on
  /// launch/resume where a background SMS import may have landed. The
  /// foreground poll passes `false` so an empty 15-second tick does not
  /// rebuild every transaction provider.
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
    _stopForegroundSync();
    WidgetsBinding.instance.removeObserver(this);
    SmsSyncService.onTransactionImported = null;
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
