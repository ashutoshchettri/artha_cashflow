import 'package:flutter/foundation.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/widgets/app_app_bar.dart';
import '../../providers/database_provider.dart';
import '../../providers/transaction_controller.dart';
import '../notifications/notification_access.dart';
import '../notifications/wallet_catalog.dart';
import '../notifications/wallet_notification_service.dart';
import 'category_page.dart';
import 'widgets/expressive_bits.dart';

class WalletNotificationsPage extends ConsumerStatefulWidget {
  const WalletNotificationsPage({super.key});

  @override
  ConsumerState<WalletNotificationsPage> createState() =>
      _WalletNotificationsPageState();
}

class _WalletNotificationsPageState
    extends ConsumerState<WalletNotificationsPage>
    with WidgetsBindingObserver {
  bool _loading = true;
  bool _syncing = false;
  bool _accessGranted = false;
  List<WalletDescriptor> _supported = const [];
  Set<String> _enabled = {};
  WalletListenerStatus? _listener;
  String? _status;
  List<String> _unrecognized = const [];

  bool get _isAndroid =>
      defaultTargetPlatform == TargetPlatform.android;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshAccess();
    }
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() => _loading = true);

    if (!_isAndroid) {
      setState(() {
        _supported = const [];
        _enabled = {};
        _accessGranted = false;
        _loading = false;
      });
      return;
    }

    final granted = await NotificationAccess.isGranted();
    final supported = await NotificationAccess.supportedWallets();
    final enabled = await NotificationAccess.enabledWalletPackages();
    final listener = await NotificationAccess.listenerStatus();

    if (!mounted) return;

    setState(() {
      _accessGranted = granted;
      _supported = supported;
      _enabled = enabled.toSet();
      _listener = listener;
      _loading = false;
    });

    if (_isAndroid) {
      await _syncNow();
    }
  }

  Future<void> _refreshAccess() async {
    if (!_isAndroid) return;

    final granted = await NotificationAccess.isGranted();
    if (!mounted || granted == _accessGranted) return;

    setState(() => _accessGranted = granted);
  }

  Future<void> _toggleWallet(String packageName, bool enabled) async {
    final next = {..._enabled};
    if (enabled) {
      next.add(packageName);
    } else {
      next.remove(packageName);
    }
    setState(() => _enabled = next);
    await NotificationAccess.setEnabledWalletPackages(next.toList());
  }

  Future<void> _syncNow() async {
    if (_syncing) return;

    setState(() {
      _syncing = true;
      _status = null;
    });

    try {
      final result = await WalletNotificationService.instance.syncPending(
        database: ref.read(databaseProvider),
      );

      ref.read(transactionControllerProvider).refreshTransactionProviders();

      final listener = await NotificationAccess.listenerStatus();

      if (!mounted) return;

      setState(() {
        _listener = listener;
        _unrecognized = result.unrecognized;
        _status =
        'Sync complete: ${result.imported} imported, '
            '${result.skipped} skipped, ${result.transfers} transfers.';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _status = 'Sync failed. Please try again.';
        _unrecognized = const [];
      });
    } finally {
      if (mounted) {
        setState(() => _syncing = false);
      }
    }
  }

  Future<void> _openAccessSettings() async {
    await NotificationAccess.openSettings();
    await _refreshAccess();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: scheme.surface,
      appBar: const AppAppBar(title: 'Wallet notifications'),
      body: SafeArea(
        top: false,
        bottom: false,
        child: !_isAndroid
            ? _PlatformUnavailable()
            : ListView(
          padding: EdgeInsets.fromLTRB(
            20,
            8,
            20,
            bottomNavClearance(context),
          ),
          children: [
            const _Headline(),
            const SizedBox(height: 20),

            _StatusHero(
              accessGranted: _accessGranted,
              listener: _listener,
              enabledCount: _enabled.length,
              supportedCount: _supported.length,
              onGrant: _openAccessSettings,
            ),

            if (!_accessGranted) ...[
              const SizedBox(height: 24),
              const _AccessExplainer(),
            ] else ...[
              const SizedBox(height: 24),
              _SyncSurface(
                syncing: _syncing,
                status: _status,
                unrecognized: _unrecognized,
                onSync: _syncNow,
              ),
              const SizedBox(height: 28),
              _SectionHeader(
                title: 'Supported wallets',
                count: _supported.length,
              ),
              const SizedBox(height: 10),
              _WalletList(
                loading: _loading,
                wallets: _supported,
                enabled: _enabled,
                onToggle: _toggleWallet,
              ),
            ],

            const SizedBox(height: 24),
            const _TransferNote(),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────
// Header
// ─────────────────────────────────────────────────────────────────────────

class _Headline extends StatelessWidget {
  const _Headline();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Stay in the loop.',
            style: theme.textTheme.displaySmall?.copyWith(
              color: scheme.primary,
              fontWeight: FontWeight.w600,
              letterSpacing: -1,
              height: 1.1,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Let Artha read the wallet notifications you choose.',
            style: theme.textTheme.bodyLarge?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────
// Status hero
// ─────────────────────────────────────────────────────────────────────────

class _StatusHero extends StatelessWidget {
  final bool accessGranted;
  final WalletListenerStatus? listener;
  final int enabledCount;
  final int supportedCount;
  final Future<void> Function() onGrant;

  const _StatusHero({
    required this.accessGranted,
    required this.listener,
    required this.enabledCount,
    required this.supportedCount,
    required this.onGrant,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final m3e = M3ETheme.of(context);
    final onContainer = scheme.onTertiaryContainer;

    final headline = accessGranted ? 'Connected' : 'Access needed';
    final sub = accessGranted
        ? (enabledCount == 0
        ? 'Pick the wallets Artha should listen to below.'
        : '$enabledCount of $supportedCount wallets enabled.')
        : 'Allow notification access so Artha can read wallet alerts.';

    return M3ECard(
      variant: M3ECardVariant.filled,
      color: scheme.tertiaryContainer,
      expanded: true,
      borderRadius: const BorderRadius.all(Radius.circular(36)),
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Wallet notifications',
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: onContainer.withValues(alpha: 0.8),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      headline,
                      style: m3e.typography.emphasized.headlineSmall.copyWith(
                        color: onContainer,
                        fontSize: 30,
                        letterSpacing: -0.6,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      sub,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: onContainer.withValues(alpha: 0.82),
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Container(
                width: 88,
                height: 88,
                decoration: ShapeDecoration(
                  color: scheme.tertiary.withValues(alpha: 0.22),
                  shape: kScallop,
                ),
                alignment: Alignment.center,
                child: Icon(
                  accessGranted
                      ? Icons.notifications_active_rounded
                      : Icons.notifications_off_rounded,
                  size: 40,
                  color: onContainer,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          if (!accessGranted)
            FilledButton.icon(
              onPressed: onGrant,
              icon: const Icon(Icons.lock_open_rounded),
              label: const Text('Allow notification access'),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                HeroPill(
                  icon: listener?.connected == true
                      ? Icons.sensors_rounded
                      : Icons.sensors_off_rounded,
                  label: listener?.connected == true
                      ? 'Live reading active'
                      : 'Listener offline',
                  color: onContainer,
                ),
                if (listener?.lastQueuedAt != null)
                  HeroPill(
                    icon: Icons.schedule_rounded,
                    label: 'Last seen ${_timeAgo(listener!.lastQueuedAt!)}',
                    color: onContainer,
                  ),
                if (listener != null && listener!.queuedTotal > 0)
                  HeroPill(
                    icon: Icons.inbox_rounded,
                    label: '${listener!.queuedTotal} read total',
                    color: onContainer,
                  ),
              ],
            ),
        ],
      ),
    );
  }

  static String _timeAgo(DateTime time) {
    final diff = DateTime.now().difference(time);
    if (diff.inSeconds < 60) return 'just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }
}

// ─────────────────────────────────────────────────────────────────────────
// Access explainer (shown only when access is missing)
// ─────────────────────────────────────────────────────────────────────────

class _AccessExplainer extends StatelessWidget {
  const _AccessExplainer();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ScallopBadge(
                icon: Icons.shield_outlined,
                accent: scheme.primary,
                size: 44,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'What Artha reads',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _Bullet(
            icon: Icons.check_circle_outline_rounded,
            text: 'Only notifications from wallets you enable.',
          ),
          const SizedBox(height: 10),
          _Bullet(
            icon: Icons.block_rounded,
            text: 'Never posts notifications of its own.',
          ),
          const SizedBox(height: 10),
          _Bullet(
            icon: Icons.lock_outline_rounded,
            text: 'Never leaves your device.',
          ),
        ],
      ),
    );
  }
}

class _Bullet extends StatelessWidget {
  final IconData icon;
  final String text;

  const _Bullet({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: scheme.primary),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
              height: 1.45,
            ),
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────
// Sync surface (action + result in one place)
// ─────────────────────────────────────────────────────────────────────────

class _SyncSurface extends StatelessWidget {
  final bool syncing;
  final String? status;
  final List<String> unrecognized;
  final Future<void> Function() onSync;

  const _SyncSurface({
    required this.syncing,
    required this.status,
    required this.unrecognized,
    required this.onSync,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: scheme.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(28),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  ScallopBadge(
                    icon: syncing ? Icons.sync_rounded : Icons.sync_outlined,
                    accent: scheme.primary,
                    size: 44,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          syncing ? 'Reading notifications…' : 'Sync now',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          syncing
                              ? 'Checking wallet notifications for new transactions.'
                              : 'Import any wallet transactions waiting in the queue.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: syncing ? null : onSync,
                  icon: syncing
                      ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                      : const Icon(Icons.sync_rounded),
                  label: Text(syncing ? 'Reading…' : 'Sync now'),
                ),
              ),
              if (status != null) ...[
                const SizedBox(height: 14),
                Container(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHighest
                        .withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        status!.startsWith('Sync failed')
                            ? Icons.error_outline_rounded
                            : Icons.check_circle_outline_rounded,
                        size: 18,
                        color: status!.startsWith('Sync failed')
                            ? scheme.error
                            : scheme.primary,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          status!,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        if (unrecognized.isNotEmpty) ...[
          const SizedBox(height: 14),
          _AttentionCard(message: unrecognized.first),
        ],
      ],
    );
  }
}

class _AttentionCard extends StatelessWidget {
  final String message;

  const _AttentionCard({required this.message});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: scheme.errorContainer.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(28),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ScallopBadge(
            icon: Icons.help_outline_rounded,
            accent: scheme.error,
            size: 44,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Not recognized',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: scheme.onErrorContainer,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '"$message"',
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onErrorContainer.withValues(alpha: 0.9),
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Check the SMS template to teach Artha this format.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onErrorContainer.withValues(alpha: 0.75),
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────
// Wallet list
// ─────────────────────────────────────────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  final String title;
  final int count;

  const _SectionHeader({required this.title, required this.count});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final m3e = M3ETheme.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        children: [
          Flexible(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: m3e.typography.emphasized.titleSmall
                  .copyWith(color: scheme.primary),
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
            decoration: BoxDecoration(
              color: scheme.primaryContainer,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              '$count',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: scheme.onPrimaryContainer,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WalletList extends StatelessWidget {
  final bool loading;
  final List<WalletDescriptor> wallets;
  final Set<String> enabled;
  final Future<void> Function(String packageName, bool enabled) onToggle;

  const _WalletList({
    required this.loading,
    required this.wallets,
    required this.enabled,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    if (loading) {
      return Container(
        padding: const EdgeInsets.symmetric(vertical: 40),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(28),
        ),
        child: const SizedBox(
          width: 22,
          height: 22,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      );
    }

    if (wallets.isEmpty) {
      return Container(
        padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(28),
        ),
        child: Column(
          children: [
            ScallopBadge(
              icon: Icons.search_off_rounded,
              accent: scheme.onSurfaceVariant,
              size: 52,
            ),
            const SizedBox(height: 12),
            Text(
              'No supported wallets found',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Install a supported wallet to start reading its notifications.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
                height: 1.4,
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      children: [
        for (int i = 0; i < wallets.length; i++) ...[
          _WalletRow(
            wallet: wallets[i],
            enabled: enabled.contains(wallets[i].packageName),
            onChanged: (v) => onToggle(wallets[i].packageName, v),
          ),
          if (i != wallets.length - 1) const SizedBox(height: 3),
        ],
      ],
    );
  }
}

class _WalletRow extends StatelessWidget {
  final WalletDescriptor wallet;
  final bool enabled;
  final ValueChanged<bool> onChanged;

  const _WalletRow({
    required this.wallet,
    required this.enabled,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Material(
      color: scheme.surfaceContainerHigh,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => onChanged(!enabled),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              ScallopBadge(
                icon: Icons.account_balance_wallet_rounded,
                accent: enabled ? scheme.primary : scheme.onSurfaceVariant,
                size: 44,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      wallet.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      wallet.packageName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Switch.adaptive(
                value: enabled,
                onChanged: onChanged,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────
// Transfer note
// ─────────────────────────────────────────────────────────────────────────

class _TransferNote extends StatelessWidget {
  const _TransferNote();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ScallopBadge(
            icon: Icons.swap_horiz_rounded,
            accent: scheme.tertiary,
            size: 44,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Transfers are kept out of totals',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Money moved between your own bank and wallet is detected '
                      'as a transfer. Both legs are kept out of income and '
                      'expense totals so a top-up is not counted twice.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────
// Non-Android
// ─────────────────────────────────────────────────────────────────────────

class _PlatformUnavailable extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        8,
        20,
        bottomNavClearance(context),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _Headline(),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(28),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ScallopBadge(
                  icon: Icons.android_rounded,
                  accent: scheme.onSurfaceVariant,
                  size: 52,
                ),
                const SizedBox(height: 14),
                Text(
                  'Android only',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Wallet notification reading is available on Android. '
                      'Bank SMS sync still works on supported platforms.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}