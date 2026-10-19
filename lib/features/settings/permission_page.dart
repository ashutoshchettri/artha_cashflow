import 'package:flutter/foundation.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../core/widgets/app_app_bar.dart';
import '../notifications/notification_access.dart';
import 'category_page.dart';
import 'widgets/expressive_bits.dart';

enum _PermState { granted, denied, blocked, limited }

class _PermissionEntry {
  final IconData icon;
  final String title;
  final String description;
  final Permission? permission;
  final bool isNotificationAccess;

  const _PermissionEntry({
    required this.icon,
    required this.title,
    required this.description,
    this.permission,
    this.isNotificationAccess = false,
  });

  bool get isAvailableOnPlatform =>
      defaultTargetPlatform == TargetPlatform.android;
}

class PermissionPage extends StatefulWidget {
  const PermissionPage({super.key});

  @override
  State<PermissionPage> createState() => _PermissionPageState();
}

class _PermissionPageState extends State<PermissionPage>
    with WidgetsBindingObserver {
  static final List<_PermissionEntry> _entries = [
    _PermissionEntry(
      permission: Permission.sms,
      icon: Icons.sms_outlined,
      title: 'SMS messages',
      description: 'Read and receive bank SMS',
    ),
    _PermissionEntry(
      icon: Icons.notifications_active_outlined,
      title: 'Notification access',
      description: 'Read wallet notifications to record transactions',
      isNotificationAccess: true,
    ),
    _PermissionEntry(
      permission: Permission.manageExternalStorage,
      icon: Icons.folder_outlined,
      title: 'Files and storage',
      description: 'Save and restore backups',
    ),
  ];

  final Map<Permission, PermissionStatus> _statuses = {};
  final Set<_PermissionEntry> _busy = {};

  bool? _notificationAccessGranted;
  bool _loading = true;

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
      _load();
    }
  }

  Future<void> _load() async {
    if (mounted) setState(() => _loading = true);

    final statuses = <Permission, PermissionStatus>{};
    bool? notificationAccess;

    if (_isAndroid) {
      for (final entry in _entries) {
        final permission = entry.permission;
        if (permission == null) continue;
        try {
          statuses[permission] = await permission.status;
        } catch (_) {
          statuses[permission] = PermissionStatus.denied;
        }
      }
      notificationAccess = await NotificationAccess.isGranted();
    }

    if (!mounted) return;

    setState(() {
      _statuses
        ..clear()
        ..addAll(statuses);
      _notificationAccessGranted = notificationAccess;
      _loading = false;
    });
  }

  Future<void> _handleTap(_PermissionEntry entry) async {
    if (!entry.isAvailableOnPlatform || _busy.contains(entry)) return;

    if (entry.isNotificationAccess) {
      await _openNotificationAccess(entry);
      return;
    }

    final permission = entry.permission!;
    final current = _statuses[permission];

    if (current != null &&
        (current.isGranted || current.isPermanentlyDenied)) {
      await _openSystemSettings();
      return;
    }

    setState(() => _busy.add(entry));

    try {
      final result = await permission.request();
      if (!mounted) return;

      setState(() => _statuses[permission] = result);

      if (result.isGranted) {
        _snack(context, '${entry.title} permission allowed.');
      } else if (result.isPermanentlyDenied) {
        _snack(
          context,
          '${entry.title} is blocked. Enable it in system settings.',
          isError: true,
        );
      } else {
        _snack(
          context,
          '${entry.title} permission was not granted.',
          isError: true,
        );
      }
    } catch (_) {
      if (!mounted) return;
      _snack(
        context,
        'Could not update ${entry.title.toLowerCase()} permission.',
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() => _busy.remove(entry));
      }
    }
  }

  Future<void> _openNotificationAccess(_PermissionEntry entry) async {
    setState(() => _busy.add(entry));

    try {
      final opened = await NotificationAccess.openSettings();
      if (!opened && mounted) {
        _snack(
          context,
          'Could not open Notification access settings.',
          isError: true,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _busy.remove(entry));
      }
    }
  }

  Future<void> _openSystemSettings() async {
    final opened = await openAppSettings();
    if (!opened && mounted) {
      _snack(
        context,
        'Could not open system settings on this device.',
        isError: true,
      );
    }
  }

  _PermState? _stateFor(_PermissionEntry entry) {
    if (!entry.isAvailableOnPlatform || _loading) return null;

    if (entry.isNotificationAccess) {
      final granted = _notificationAccessGranted;
      if (granted == null) return null;
      return granted ? _PermState.granted : _PermState.denied;
    }

    return switch (_statuses[entry.permission]) {
      PermissionStatus.granted => _PermState.granted,
      PermissionStatus.limited ||
      PermissionStatus.provisional =>
      _PermState.limited,
      PermissionStatus.permanentlyDenied ||
      PermissionStatus.restricted =>
      _PermState.blocked,
      PermissionStatus.denied => _PermState.denied,
      _ => null,
    };
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: scheme.surface,
      appBar: const AppAppBar(title: 'Permissions'),
      body: SafeArea(
        top: false,
        bottom: false,
        child: !_isAndroid
            ? const _PlatformUnavailable()
            : _buildAndroid(context),
      ),
    );
  }

  Widget _buildAndroid(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final grantedCount = _entries
        .where((e) => _stateFor(e) == _PermState.granted)
        .length;
    final attentionCount = _entries
        .where((e) {
      final state = _stateFor(e);
      return state == _PermState.denied ||
          state == _PermState.blocked ||
          state == _PermState.limited;
    })
        .length;

    return RefreshIndicator(
      color: scheme.primary,
      onRefresh: _load,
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

          _PermissionsHero(
            grantedCount: grantedCount,
            totalCount: _entries.length,
            attentionCount: attentionCount,
            loading: _loading,
          ),
          const SizedBox(height: 28),

          _SectionHeader(
            title: 'Access',
            count: _entries.length,
          ),
          const SizedBox(height: 10),

          for (int i = 0; i < _entries.length; i++) ...[
            _PermissionTile(
              entry: _entries[i],
              state: _stateFor(_entries[i]),
              busy: _busy.contains(_entries[i]),
              borderRadius: _groupRadius(i, _entries.length),
              onTap: () => _handleTap(_entries[i]),
            ),
            if (i != _entries.length - 1) const SizedBox(height: 3),
          ],

          const SizedBox(height: 28),
          _SectionHeader(title: 'How Artha uses access'),
          const SizedBox(height: 10),
          const _HowItWorks(),

          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _openSystemSettings,
              icon: const Icon(Icons.settings_outlined, size: 18),
              label: const Text('Open system settings'),
              style: OutlinedButton.styleFrom(
                foregroundColor: scheme.primary,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _snack(BuildContext context, String message, {bool isError = false}) {
    final scheme = Theme.of(context).colorScheme;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(
                isError
                    ? Icons.error_outline_rounded
                    : Icons.check_circle_outline_rounded,
                color: isError
                    ? scheme.onErrorContainer
                    : scheme.onPrimaryContainer,
                size: 20,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  message,
                  style: TextStyle(
                    color: isError
                        ? scheme.onErrorContainer
                        : scheme.onPrimaryContainer,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          behavior: SnackBarBehavior.floating,
          backgroundColor: isError
              ? scheme.errorContainer
              : scheme.primaryContainer,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
        ),
      );
  }
}

// ─────────────────────────────────────────────────────────────────────────
// Grouped radius (same helper as Categories / Accounts / Templates)
// ─────────────────────────────────────────────────────────────────────────

BorderRadius _groupRadius(int index, int count) {
  const outer = Radius.circular(28);
  const inner = Radius.circular(8);
  final isFirst = index == 0;
  final isLast = index == count - 1;

  return BorderRadius.only(
    topLeft: isFirst ? outer : inner,
    topRight: isFirst ? outer : inner,
    bottomLeft: isLast ? outer : inner,
    bottomRight: isLast ? outer : inner,
  );
}

// ─────────────────────────────────────────────────────────────────────────
// Headline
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
            'You\u2019re in control.',
            style: theme.textTheme.displaySmall?.copyWith(
              color: scheme.primary,
              fontWeight: FontWeight.w600,
              letterSpacing: -1,
              height: 1.1,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Review what Artha can access, and change it any time.',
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
// Hero
// ─────────────────────────────────────────────────────────────────────────

class _PermissionsHero extends StatelessWidget {
  final int grantedCount;
  final int totalCount;
  final int attentionCount;
  final bool loading;

  const _PermissionsHero({
    required this.grantedCount,
    required this.totalCount,
    required this.attentionCount,
    required this.loading,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final m3e = M3ETheme.of(context);
    final onContainer = scheme.onTertiaryContainer;

    final headline = loading
        ? '\u2026'
        : attentionCount > 0
        ? 'Needs a look'
        : 'All set';
    final sub = loading
        ? 'Checking current access\u2026'
        : attentionCount > 0
        ? '$attentionCount of $totalCount need attention.'
        : 'All $totalCount permissions are granted.';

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
                      'Permissions',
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
                  attentionCount > 0
                      ? Icons.shield_outlined
                      : Icons.verified_user_rounded,
                  size: 40,
                  color: onContainer,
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
                icon: Icons.check_circle_outline_rounded,
                label: '$grantedCount of $totalCount allowed',
                color: onContainer,
              ),
              if (attentionCount > 0)
                HeroPill(
                  icon: Icons.error_outline_rounded,
                  label: '$attentionCount need attention',
                  color: onContainer,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────
// Section header
// ─────────────────────────────────────────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  final String title;
  final int? count;

  const _SectionHeader({required this.title, this.count});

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
              style: m3e.typography.emphasized.titleSmall.copyWith(
                color: scheme.primary,
              ),
            ),
          ),
          if (count != null) ...[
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
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────
// Permission tile
// ─────────────────────────────────────────────────────────────────────────

class _PermissionTile extends StatelessWidget {
  final _PermissionEntry entry;
  final _PermState? state;
  final bool busy;
  final BorderRadius borderRadius;
  final VoidCallback onTap;

  const _PermissionTile({
    required this.entry,
    required this.state,
    required this.busy,
    required this.borderRadius,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final available = entry.isAvailableOnPlatform;

    final accent = switch (state) {
      _PermState.granted => scheme.primary,
      _PermState.blocked => scheme.error,
      _PermState.denied || _PermState.limited => scheme.tertiary,
      null => scheme.onSurfaceVariant,
    };

    final opensSettings =
        available &&
            (state == _PermState.granted || state == _PermState.blocked);

    return Material(
      color: scheme.surfaceContainerHigh,
      shape: RoundedRectangleBorder(borderRadius: borderRadius),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: available ? onTap : null,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
          child: Row(
            children: [
              ScallopBadge(
                icon: entry.icon,
                accent: accent,
                size: 46,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      entry.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: scheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      available
                          ? entry.description
                          : 'Not available on this device',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (!available)
                Icon(
                  Icons.remove_circle_outline_rounded,
                  color: scheme.onSurfaceVariant.withValues(alpha: 0.6),
                  size: 20,
                )
              else if (busy || state == null)
                SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: scheme.primary,
                  ),
                )
              else
                _StatusPill(state: state!),
              if (opensSettings) ...[
                const SizedBox(width: 4),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: scheme.onSurfaceVariant,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  final _PermState state;

  const _StatusPill({required this.state});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    final (label, color, icon) = switch (state) {
      _PermState.granted => (
      'Allowed',
      scheme.primary,
      Icons.check_circle_outline_rounded,
      ),
      _PermState.denied => (
      'Not allowed',
      scheme.tertiary,
      Icons.remove_circle_outline_rounded,
      ),
      _PermState.limited => (
      'Limited',
      scheme.tertiary,
      Icons.contrast_rounded,
      ),
      _PermState.blocked => (
      'Blocked',
      scheme.error,
      Icons.block_rounded,
      ),
    };

    return HeroPill(
      icon: icon,
      label: label,
      color: color,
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
                icon: Icons.shield_outlined,
                accent: scheme.tertiary,
                size: 44,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Only what Artha needs',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const _Bullet(
            icon: Icons.check_circle_outline_rounded,
            title: 'Minimal access',
            text:
            'Artha only asks for what it uses to sync your messages, read wallet notifications, and back up data.',
          ),
          const SizedBox(height: 12),
          const _Bullet(
            icon: Icons.notifications_off_outlined,
            title: 'Read-only for notifications',
            text:
            'Wallet notifications are read to record transactions. Artha never posts notifications of its own.',
          ),
          const SizedBox(height: 12),
          const _Bullet(
            icon: Icons.settings_backup_restore_rounded,
            title: 'Change any time',
            text:
            'Revoke any access from this page or from system settings whenever you like.',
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
                'Runtime permissions for SMS and wallet notifications are '
                    'available on Android. Other platforms do not require these '
                    'accesses for Artha to work.',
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