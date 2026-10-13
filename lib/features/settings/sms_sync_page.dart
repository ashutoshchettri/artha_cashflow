import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../providers/transaction_controller.dart';
import '../../core/widgets/app_app_bar.dart';
import '../sms_sync/sms_sync_service.dart';

class SmsSyncPage extends ConsumerStatefulWidget {
  const SmsSyncPage({super.key});

  @override
  ConsumerState<SmsSyncPage> createState() => _SmsSyncPageState();
}

class _SmsSyncPageState extends ConsumerState<SmsSyncPage> {
  bool _automaticSync = false;
  bool _loading = true;
  bool _syncing = false;
  String? _lastSync;
  String? _status;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();

    if (!mounted) return;

    setState(() {
      _automaticSync = prefs.getBool(smsAutoSyncKey) ?? false;
      _lastSync = prefs.getString(smsLastSyncKey);
      _loading = false;
    });
  }

  Future<void> _toggleAutomaticSync(bool enabled) async {
    setState(() {
      _loading = true;
      _status = null;
    });

    try {
      final success = await SmsSyncService.instance
          .setAutomaticSyncEnabled(enabled);

      if (!mounted) return;

      if (!success) {
        setState(() {
          _automaticSync = false;
          _loading = false;
          _status =
          'SMS permission is required to enable automatic sync.';
        });
        return;
      }

      setState(() {
        _automaticSync = enabled;
        _loading = false;
        _status = enabled
            ? 'Automatic sync enabled.'
            : 'Automatic sync disabled.';
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _loading = false;
        _status = 'Could not update automatic sync settings.';
      });
    }
  }

  Future<void> _syncNow() async {
    if (_syncing) return;

    setState(() {
      _syncing = true;
      _status = null;
    });

    try {
      final result = await SmsSyncService.instance.syncInbox();

      ref.read(transactionControllerProvider)
          .refreshTransactionProviders();

      final prefs = await SharedPreferences.getInstance();

      if (!mounted) return;

      setState(() {
        _lastSync = prefs.getString(smsLastSyncKey);
        _status =
        'Sync complete: ${result.imported} imported, '
            '${result.skipped} skipped.';
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _status = error is StateError
            ? error.message
            : 'Sync failed. Please check SMS permission and try again.';
      });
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
    final isDark = theme.brightness == Brightness.dark;

    final cardColor = scheme.surfaceContainerHigh;
    final borderColor = scheme.outlineVariant.withValues(alpha: 0.45);

    return Scaffold(
      appBar: const AppAppBar(title: 'Bank SMS Sync'),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: cardColor,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: borderColor),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.sms_outlined,
                  size: 30,
                  color: scheme.primary,
                ),
                const SizedBox(height: 14),
                Text(
                  'Sync bank transactions',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Artha scans SMS messages stored on this device. '
                      'Supported withdrawals and deposits are imported as '
                      'transactions. They appear in your transactions and '
                      'totals once their sender is linked to an account.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _syncing || !Platform.isAndroid
                        ? null
                        : _syncNow,
                    icon: _syncing
                        ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                      ),
                    )
                        : const Icon(Icons.sync_rounded),
                    label: Text(
                      _syncing ? 'Syncing messages...' : 'Sync messages now',
                    ),
                  ),
                ),
                if (!Platform.isAndroid) ...[
                  const SizedBox(height: 10),
                  Text(
                    'SMS syncing is available on Android only.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.error,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 20),
          Container(
            decoration: BoxDecoration(
              color: cardColor,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: borderColor),
            ),
            child: Material(
              // The card's DecoratedBox would paint over the tile's ink
              // splash, so give the tile its own Material.
              type: MaterialType.transparency,
              child: SwitchListTile.adaptive(
                value: _automaticSync,
                onChanged: _loading || !Platform.isAndroid
                    ? null
                    : _toggleAutomaticSync,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 8,
                ),
                title: const Text(
                  'Automatic sync',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: const Padding(
                  padding: EdgeInsets.only(top: 5),
                  child: Text(
                    'Import supported incoming bank messages automatically. '
                        'Off by default.',
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: cardColor,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: borderColor),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Sync information',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 14),
                _InfoRow(
                  label: 'Automatic sync',
                  value: _automaticSync ? 'Enabled' : 'Disabled',
                ),
                const SizedBox(height: 10),
                _InfoRow(
                  label: 'Last synced',
                  value: _formatLastSync(_lastSync),
                ),
              ],
            ),
          ),
          if (_status != null) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: scheme.primaryContainer.withValues(
                  alpha: isDark ? 0.45 : 0.65,
                ),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                _status!,
                style: TextStyle(
                  color: scheme.onPrimaryContainer,
                  height: 1.4,
                ),
              ),
            ),
          ],
          const SizedBox(height: 20),
          Text(
            'Only messages with a recognizable transaction amount and '
                'clear debit or credit wording are imported. Repeated messages '
                'are skipped. Imported transactions stay hidden from your '
                'transactions and totals until their sender is linked to '
                'an account on the Accounts page.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  String _formatLastSync(String? value) {
    if (value == null) return 'Never';

    final date = DateTime.tryParse(value);
    if (date == null) return 'Unknown';

    final local = date.toLocal();

    String twoDigits(int number) => number.toString().padLeft(2, '0');

    return '${local.year}-${twoDigits(local.month)}-'
        '${twoDigits(local.day)} at '
        '${twoDigits(local.hour)}:${twoDigits(local.minute)}';
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;

    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(color: muted),
          ),
        ),
        const SizedBox(width: 12),
        Text(
          value,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}