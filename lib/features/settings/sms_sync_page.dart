import 'dart:io';

import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../providers/transaction_controller.dart';
import '../../core/widgets/app_app_bar.dart';
import '../sms_sync/sms_sync_service.dart';
import 'category_page.dart';
import 'widgets/expressive_bits.dart';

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
  bool _statusIsError = false;

  bool get _isAndroid => Platform.isAndroid;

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
      _statusIsError = false;
    });

    try {
      final success = await SmsSyncService.instance.setAutomaticSyncEnabled(
        enabled,
      );

      if (!mounted) return;

      if (!success) {
        setState(() {
          _automaticSync = false;
          _loading = false;
          _status = 'SMS permission is required to enable automatic sync.';
          _statusIsError = true;
        });
        return;
      }

      setState(() {
        _automaticSync = enabled;
        _loading = false;
        _status = enabled
            ? 'Automatic sync enabled.'
            : 'Automatic sync disabled.';
        _statusIsError = false;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _loading = false;
        _status = 'Could not update automatic sync settings.';
        _statusIsError = true;
      });
    }
  }

  Future<void> _syncNow() async {
    if (_syncing) return;

    setState(() {
      _syncing = true;
      _status = null;
      _statusIsError = false;
    });

    try {
      final result = await SmsSyncService.instance.syncInbox();

      ref.read(transactionControllerProvider).refreshTransactionProviders();

      final prefs = await SharedPreferences.getInstance();

      if (!mounted) return;

      setState(() {
        _lastSync = prefs.getString(smsLastSyncKey);
        _status =
        'Sync complete: ${result.imported} imported, '
            '${result.skipped} skipped.';
        _statusIsError = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _status = error is StateError
            ? error.message
            : 'Sync failed. Please check SMS permission and try again.';
        _statusIsError = true;
      });
    } finally {
      if (mounted) {
        setState(() => _syncing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: scheme.surface,
      appBar: const AppAppBar(title: 'Bank SMS Sync'),
      body: SafeArea(
        top: false,
        bottom: false,
        child: !_isAndroid
            ? const _PlatformUnavailable()
            : RefreshIndicator(
          onRefresh: _loadSettings,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.fromLTRB(
              20,
              8,
              20,
              bottomNavClearance(context),
            ),
            children: [
              const _Headline(),
              const SizedBox(height: 20),

              _SyncHero(
                automaticSync: _automaticSync,
                lastSync: _lastSync,
                loading: _loading,
              ),
              const SizedBox(height: 24),

              _SyncSurface(
                syncing: _syncing,
                status: _status,
                statusIsError: _statusIsError,
                onSync: _syncNow,
              ),
              const SizedBox(height: 20),

              _AutoSyncCard(
                enabled: _automaticSync,
                loading: _loading,
                onChanged: _toggleAutomaticSync,
              ),
              const SizedBox(height: 24),

              const _HowItWorks(),
            ],
          ),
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
            'Read your bank, quietly.',
            style: theme.textTheme.displaySmall?.copyWith(
              color: scheme.primary,
              fontWeight: FontWeight.w600,
              letterSpacing: -1,
              height: 1.1,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Import bank transactions from SMS, only when you ask.',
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
// Sync hero
// ─────────────────────────────────────────────────────────────────────────

class _SyncHero extends StatelessWidget {
  final bool automaticSync;
  final String? lastSync;
  final bool loading;

  const _SyncHero({
    required this.automaticSync,
    required this.lastSync,
    required this.loading,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final m3e = M3ETheme.of(context);
    final onContainer = scheme.tertiaryContainer == scheme.surface
        ? scheme.primaryContainer
        : scheme.primaryContainer;

    final headline = automaticSync ? 'Sync is on' : 'Sync is off';
    final sub = automaticSync
        ? 'New bank messages are imported automatically.'
        : 'Run a manual sync whenever you want to catch up.';

    return M3ECard(
      variant: M3ECardVariant.filled,
      color: scheme.primaryContainer,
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
                      'Bank SMS sync',
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: scheme.onPrimaryContainer
                            .withValues(alpha: 0.8),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      headline,
                      style: m3e.typography.emphasized.headlineSmall.copyWith(
                        color: scheme.onPrimaryContainer,
                        fontSize: 30,
                        letterSpacing: -0.6,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      sub,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: scheme.onPrimaryContainer
                            .withValues(alpha: 0.82),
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
                  color: scheme.primary.withValues(alpha: 0.22),
                  shape: kScallop,
                ),
                alignment: Alignment.center,
                child: Icon(
                  automaticSync
                      ? Icons.sync_rounded
                      : Icons.sync_disabled_rounded,
                  size: 40,
                  color: scheme.onPrimaryContainer,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              HeroPill(
                icon: loading
                    ? Icons.hourglass_empty_rounded
                    : automaticSync
                    ? Icons.check_circle_outline_rounded
                    : Icons.pause_circle_outline_rounded,
                label: loading
                    ? 'Checking…'
                    : automaticSync
                    ? 'Automatic'
                    : 'Manual only',
                color: scheme.onPrimaryContainer,
              ),
              HeroPill(
                icon: Icons.schedule_rounded,
                label: 'Last synced ${_formatRelative(lastSync)}',
                color: scheme.onPrimaryContainer,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────
// Sync surface (action + result)
// ─────────────────────────────────────────────────────────────────────────

class _SyncSurface extends StatelessWidget {
  final bool syncing;
  final String? status;
  final bool statusIsError;
  final Future<void> Function() onSync;

  const _SyncSurface({
    required this.syncing,
    required this.status,
    required this.statusIsError,
    required this.onSync,
  });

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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ScallopBadge(
                icon: syncing ? Icons.sync_rounded : Icons.inbox_rounded,
                accent: scheme.primary,
                size: 44,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      syncing ? 'Reading messages…' : 'Sync now',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      syncing
                          ? 'Scanning your inbox for new bank transactions.'
                          : 'Scan your inbox for transactions Artha can recognize.',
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
              label: Text(syncing ? 'Reading…' : 'Sync messages now'),
            ),
          ),
          if (status != null) ...[
            const SizedBox(height: 14),
            Container(
              padding:
              const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: statusIsError
                    ? scheme.errorContainer.withValues(alpha: 0.5)
                    : scheme.surfaceContainerHighest
                    .withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    statusIsError
                        ? Icons.error_outline_rounded
                        : Icons.check_circle_outline_rounded,
                    size: 18,
                    color: statusIsError ? scheme.error : scheme.primary,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      status!,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: statusIsError
                            ? scheme.onErrorContainer
                            : scheme.onSurfaceVariant,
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
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────
// Auto-sync card
// ─────────────────────────────────────────────────────────────────────────

class _AutoSyncCard extends StatelessWidget {
  final bool enabled;
  final bool loading;
  final Future<void> Function(bool) onChanged;

  const _AutoSyncCard({
    required this.enabled,
    required this.loading,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Row(
        children: [
          ScallopBadge(
            icon: enabled
                ? Icons.autorenew_rounded
                : Icons.autorenew_outlined,
            accent: enabled ? scheme.primary : scheme.onSurfaceVariant,
            size: 44,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Automatic sync',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  enabled
                      ? 'Import supported incoming bank messages automatically.'
                      : 'Turn on to import new bank messages automatically.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Switch.adaptive(
            value: enabled,
            onChanged: loading ? null : (v) => onChanged(v),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────
// How it works
// ─────────────────────────────────────────────────────────────────────────

class _HowItWorks extends StatelessWidget {
  const _HowItWorks();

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
                icon: Icons.info_outline_rounded,
                accent: scheme.tertiary,
                size: 44,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'How it works',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _Bullet(
            icon: Icons.filter_alt_outlined,
            title: 'Only clear transactions',
            text:
            'Messages need a recognizable amount and clear debit or credit wording.',
          ),
          const SizedBox(height: 12),
          _Bullet(
            icon: Icons.repeat_rounded,
            title: 'Duplicates are skipped',
            text: 'Repeated messages are ignored on every sync.',
          ),
          const SizedBox(height: 12),
          _Bullet(
            icon: Icons.link_rounded,
            title: 'Linked before they count',
            text:
            'Imported transactions stay hidden from totals until their sender is linked to an account.',
          ),
          const SizedBox(height: 12),
          _Bullet(
            icon: Icons.rule_outlined,
            title: 'Add a custom template',
            text:
            'If your bank\u2019s format is not recognized, add a Custom SMS Template in Settings.',
          ),
        ],
      ),
    );
  }
}

class _Bullet extends StatelessWidget {
  final IconData icon;
  final String title;
  final String text;

  const _Bullet({
    required this.icon,
    required this.title,
    required this.text,
  });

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
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                text,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                  height: 1.45,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────
// Non-Android
// ─────────────────────────────────────────────────────────────────────────

class _PlatformUnavailable extends StatelessWidget {
  const _PlatformUnavailable();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return ListView(
      padding: EdgeInsets.fromLTRB(
        20,
        8,
        20,
        bottomNavClearance(context),
      ),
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
                'SMS sync reads messages stored on your Android device. '
                    'On other platforms, add transactions manually or import a '
                    'backup.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                  height: 1.45,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────
// Helpers
// ─────────────────────────────────────────────────────────────────────────

String _formatRelative(String? value) {
  if (value == null) return 'never';

  final date = DateTime.tryParse(value);
  if (date == null) return 'unknown';

  final diff = DateTime.now().difference(date.toLocal());

  if (diff.inSeconds < 60) return 'just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
  if (diff.inHours < 24) return '${diff.inHours}h ago';
  return '${diff.inDays}d ago';
}