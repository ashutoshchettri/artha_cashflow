import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../core/theme/app_theme.dart';
import '../notifications/notification_access.dart';

/// Display state for a permission row.
enum _PermState { granted, denied, blocked, limited }

/// A single permission or system access the user can review here.
class _PermissionEntry {
  final IconData icon;
  final String title;
  final String description;

  /// Runtime permission handled by permission_handler, or null when the entry
  /// is backed by a separate Android system access (notification listener).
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
    // The user may have changed access from the system settings screen.
    if (state == AppLifecycleState.resumed) {
      _load();
    }
  }

  Future<void> _load() async {
    if (mounted) setState(() => _loading = true);

    final statuses = <Permission, PermissionStatus>{};
    bool? notificationAccess;

    if (defaultTargetPlatform == TargetPlatform.android) {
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

    // Notification access can only be changed from system settings, and a
    // granted or permanently blocked runtime permission cannot be re-requested.
    if (current != null && (current.isGranted || current.isPermanentlyDenied)) {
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
        _snack(context, '${entry.title} permission was not granted.',
            isError: true);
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
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    final surface = isDark ? scheme.surface : AppColors.neutral;
    final card = isDark ? scheme.surfaceContainerHigh : Colors.white;
    final border = isDark
        ? scheme.outlineVariant.withValues(alpha: 0.4)
        : const Color(0xFFE2E8F0);
    final ink = scheme.onSurface;
    final muted = scheme.onSurfaceVariant;
    final primary = scheme.primary;

    return Scaffold(
      backgroundColor: surface,
      appBar: AppBar(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        iconTheme: IconThemeData(color: ink),
        title: const Text('Permissions'),
        centerTitle: true,
      ),
      body: SafeArea(
        top: false,
        child: RefreshIndicator(
          color: primary,
          onRefresh: _load,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            children: [
              _HeroCard(
                card: card,
                border: border,
                primary: primary,
                ink: ink,
                muted: muted,
                isDark: isDark,
              ),
              const SizedBox(height: 20),
              Container(
                decoration: BoxDecoration(
                  color: card,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: border.withValues(alpha: isDark ? 0.8 : 0.65),
                  ),
                  boxShadow: isDark
                      ? null
                      : [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.03),
                      blurRadius: 14,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    for (int i = 0; i < _entries.length; i++) ...[
                      _PermissionTile(
                        entry: _entries[i],
                        state: _stateFor(_entries[i]),
                        busy: _busy.contains(_entries[i]),
                        ink: ink,
                        muted: muted,
                        primary: primary,
                        isDark: isDark,
                        onTap: () => _handleTap(_entries[i]),
                      ),
                      if (i != _entries.length - 1)
                        Divider(
                          height: 1,
                          thickness: 1,
                          indent: 74,
                          color: border,
                        ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.info_outline_rounded,
                      size: 16,
                      color: muted,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Artha only asks for access it needs. It reads wallet '
                            'notifications to record transactions and never '
                            'sends notifications of its own. You can review or '
                            'revoke any access at any time from your device '
                            'settings.',
                        style: TextStyle(
                          fontSize: 12,
                          height: 1.5,
                          color: muted,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              OutlinedButton.icon(
                onPressed: _openSystemSettings,
                icon: const Icon(Icons.settings_outlined, size: 18),
                label: const Text('Open system settings'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: primary,
                  side: BorderSide(
                    color: border.withValues(alpha: isDark ? 0.8 : 1),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
            ],
          ),
        ),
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
          backgroundColor:
          isError ? scheme.errorContainer : scheme.primaryContainer,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      );
  }
}

class _HeroCard extends StatelessWidget {
  final Color card;
  final Color border;
  final Color primary;
  final Color ink;
  final Color muted;
  final bool isDark;

  const _HeroCard({
    required this.card,
    required this.border,
    required this.primary,
    required this.ink,
    required this.muted,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: border.withValues(alpha: isDark ? 0.8 : 0.65),
        ),
        boxShadow: isDark
            ? null
            : [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: primary.withValues(alpha: isDark ? 0.18 : 0.10),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Icon(
              Icons.shield_outlined,
              size: 38,
              color: primary,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Control what Artha can access',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.3,
              color: ink,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            'Review the access Artha uses to sync your bank messages, read '
                'wallet notifications, and back up your data.',
            style: TextStyle(
              fontSize: 13,
              height: 1.5,
              color: muted,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _PermissionTile extends StatelessWidget {
  final _PermissionEntry entry;
  final _PermState? state;
  final bool busy;
  final Color ink;
  final Color muted;
  final Color primary;
  final bool isDark;
  final VoidCallback onTap;

  const _PermissionTile({
    required this.entry,
    required this.state,
    required this.busy,
    required this.ink,
    required this.muted,
    required this.primary,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final available = entry.isAvailableOnPlatform;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: available ? onTap : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: 18,
            vertical: 14,
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: primary.withValues(
                    alpha: isDark ? 0.20 : 0.10,
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  entry.icon,
                  color: primary,
                  size: 21,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      entry.title,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: ink,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      available
                          ? entry.description
                          : 'Not available on this device',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: muted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (!available)
                Icon(
                  Icons.remove_circle_outline_rounded,
                  color: muted.withValues(alpha: 0.6),
                  size: 20,
                )
              else if (busy || state == null)
                SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: primary,
                  ),
                )
              else
                _StatusPill(
                  state: state!,
                  primary: primary,
                  isDark: isDark,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  final _PermState state;
  final Color primary;
  final bool isDark;

  const _StatusPill({
    required this.state,
    required this.primary,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final error = Theme.of(context).colorScheme.error;

    final (label, color) = switch (state) {
      _PermState.granted => ('Allowed', primary),
      _PermState.denied => ('Not allowed', const Color(0xFFF59E0B)),
      _PermState.limited => ('Limited', const Color(0xFFF59E0B)),
      _PermState.blocked => ('Blocked', error),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.20 : 0.12),
        borderRadius: BorderRadius.circular(100),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}
