import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/widgets/app_app_bar.dart';
import '../../providers/transaction_controller.dart';
import '../notifications/notification_access.dart';
import '../notifications/wallet_catalog.dart';
import '../notifications/wallet_notification_service.dart';

class WalletNotificationsPage extends ConsumerStatefulWidget {
  const WalletNotificationsPage({super.key});

  @override
  ConsumerState<WalletNotificationsPage> createState() =>
      _WalletNotificationsPageState();
}

class _WalletNotificationsPageState
    extends ConsumerState<WalletNotificationsPage> {
  bool _loading = true;
  bool _syncing = false;
  bool _accessGranted = false;
  List<WalletDescriptor> _supported = const [];
  Set<String> _enabled = {};
  String? _status;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() => _loading = true);

    if (defaultTargetPlatform != TargetPlatform.android || !Platform.isAndroid) {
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

    if (!mounted) return;

    setState(() {
      _accessGranted = granted;
      _supported = supported;
      _enabled = enabled.toSet();
      _loading = false;
    });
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
      final result = await WalletNotificationService.instance.syncPending();

      ref.read(transactionControllerProvider).refreshTransactionProviders();

      if (!mounted) return;

      setState(() {
        _status = 'Sync complete: ${result.imported} imported, '
            '${result.skipped} skipped, ${result.transfers} transfers.';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _status = 'Sync failed. Please try again.');
    } finally {
      if (mounted) {
        setState(() => _syncing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final cardColor = scheme.surfaceContainerHigh;
    final borderColor = scheme.outlineVariant.withValues(alpha: 0.45);

    return Scaffold(
      appBar: const AppAppBar(title: 'Wallet notifications'),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _card(
            cardColor: cardColor,
            borderColor: borderColor,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.notifications_active_outlined,
                  size: 30,
                  color: scheme.primary,
                ),
                const SizedBox(height: 14),
                Text(
                  'Read wallet notifications',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Artha reads notifications from the wallets you enable and '
                  'records the payments and credits it can recognize. It never '
                  'posts notifications of its own.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 18),
                _AccessRow(
                  granted: _accessGranted,
                  onGrant: () async {
                    await NotificationAccess.openSettings();
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          if (Platform.isAndroid)
            _card(
              cardColor: cardColor,
              borderColor: borderColor,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Supported wallets',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Only notifications from enabled wallets are read. '
                    'Unrelated notifications are ignored.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (_loading)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 16),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (_supported.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Text('No supported wallets found.'),
                    )
                  else
                    for (final wallet in _supported)
                      SwitchListTile.adaptive(
                        value: _enabled.contains(wallet.packageName),
                        onChanged: (value) =>
                            _toggleWallet(wallet.packageName, value),
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          wallet.name,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          wallet.packageName,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                ],
              ),
            ),
          const SizedBox(height: 20),
          _card(
            cardColor: cardColor,
            borderColor: borderColor,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _syncing || !Platform.isAndroid ? null : _syncNow,
                    icon: _syncing
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.sync_rounded),
                    label: Text(
                      _syncing ? 'Reading notifications...' : 'Sync now',
                    ),
                  ),
                ),
                if (!Platform.isAndroid) ...[
                  const SizedBox(height: 10),
                  Text(
                    'Wallet notifications are available on Android only.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.error,
                    ),
                  ),
                ],
                if (_status != null) ...[
                  const SizedBox(height: 14),
                  Text(
                    _status!,
                    style: TextStyle(color: scheme.onSurfaceVariant),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Money moved between your own bank and wallet is detected as a '
            'transfer. Both legs are kept out of your income and expense '
            'totals so a top-up is not counted twice.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _card({
    required Color cardColor,
    required Color borderColor,
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderColor),
      ),
      child: child,
    );
  }
}

class _AccessRow extends StatelessWidget {
  final bool granted;
  final Future<void> Function() onGrant;

  const _AccessRow({
    required this.granted,
    required this.onGrant,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    if (!Platform.isAndroid) {
      return Text(
        'Notification access is available on Android only.',
        style: TextStyle(color: scheme.onSurfaceVariant),
      );
    }

    return Row(
      children: [
        Icon(
          granted ? Icons.check_circle_outline_rounded : Icons.error_outline_rounded,
          color: granted ? scheme.primary : scheme.error,
          size: 20,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            granted
                ? 'Notification access is allowed.'
                : 'Notification access is not allowed.',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
        if (!granted)
          TextButton(
            onPressed: onGrant,
            child: const Text('Allow'),
          ),
      ],
    );
  }
}
