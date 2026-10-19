import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/widgets/app_app_bar.dart';
import 'category_page.dart';
import 'widgets/expressive_bits.dart';

class AppLockPage extends StatefulWidget {
  const AppLockPage({super.key});

  @override
  State<AppLockPage> createState() => _AppLockPageState();
}

class _AppLockPageState extends State<AppLockPage> {
  static const String _settingKey = 'app_lock_enabled';
  static bool? _cachedEnabled;

  final LocalAuthentication _auth = LocalAuthentication();

  bool _enabled = false;
  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _enabled = _cachedEnabled ?? false;
    _loading = _cachedEnabled == null;
    _loadSetting();
  }

  Future<void> _loadSetting() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final value = prefs.getBool(_settingKey) ?? false;
      _cachedEnabled = value;

      if (!mounted) return;
      setState(() {
        _enabled = value;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _setEnabled(bool value) async {
    if (_saving || value == _enabled) return;

    final supported =
        await _auth.isDeviceSupported() || await _auth.canCheckBiometrics;
    if (!supported) {
      if (mounted) {
        _snack(
          context,
          'Device authentication is not available on this device.',
          isError: true,
        );
      }
      return;
    }

    setState(() => _saving = true);
    try {
      final authenticated = await _auth.authenticate(
        localizedReason: value
            ? 'Authenticate to enable App Lock'
            : 'Authenticate to disable App Lock',
        biometricOnly: false,
        persistAcrossBackgrounding: true,
      );

      if (!mounted) return;

      if (!authenticated) {
        _snack(
          context,
          'App Lock was not ${value ? 'enabled' : 'disabled'}. '
              'Authentication was cancelled.',
          isError: true,
        );
        setState(() => _saving = false);
        return;
      }
    } catch (error) {
      if (!mounted) return;
      _snack(context, _messageForError(error), isError: true);
      setState(() => _saving = false);
      return;
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = await prefs.setBool(_settingKey, value);
      if (!saved) {
        throw Exception('Could not save the App Lock setting.');
      }

      _cachedEnabled = value;

      if (!mounted) return;

      setState(() => _enabled = value);
      _snack(context, value ? 'App Lock enabled.' : 'App Lock disabled.');
    } catch (_) {
      if (!mounted) return;
      _snack(
        context,
        'Could not update App Lock. Please try again.',
        isError: true,
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  String _messageForError(dynamic error) {
    if (error is! PlatformException) {
      return 'Could not authenticate. Please try again.';
    }
    switch (error.code) {
      case 'no_fragment_activity':
        return 'Authentication setup is incomplete. Restart Artha '
            'after checking the Android configuration.';
      case 'no_biometric_hardware':
        return 'This device does not support biometric authentication.';
      case 'no_biometrics_enrolled':
        return 'No biometrics are enrolled. Check your device settings.';
      case 'locked_out':
      case 'permanently_locked_out':
        return 'Authentication is temporarily locked. Try again later.';
      case 'not_available':
        return 'Device authentication is unavailable. Check your '
            'screen-lock settings.';
      default:
        return error.message ?? 'Could not authenticate. Please try again.';
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: scheme.surface,
      appBar: const AppAppBar(title: 'App Lock'),
      body: SafeArea(
        top: false,
        bottom: false,
        child: RefreshIndicator(
          color: scheme.primary,
          onRefresh: _loadSetting,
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

              _AppLockHero(
                enabled: _enabled,
                loading: _loading,
                saving: _saving,
              ),
              const SizedBox(height: 28),

              const _SectionHeader(title: 'Lock'),
              const SizedBox(height: 10),

              _AppLockCard(
                enabled: _enabled,
                loading: _loading,
                saving: _saving,
                onChanged: _setEnabled,
              ),

              const SizedBox(height: 28),
              const _SectionHeader(title: 'How App Lock works'),
              const SizedBox(height: 10),
              const _HowItWorks(),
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
            'Your data, behind a lock.',
            style: theme.textTheme.displaySmall?.copyWith(
              color: scheme.primary,
              fontWeight: FontWeight.w600,
              letterSpacing: -1,
              height: 1.1,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Require authentication to reopen Artha.',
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

class _AppLockHero extends StatelessWidget {
  final bool enabled;
  final bool loading;
  final bool saving;

  const _AppLockHero({
    required this.enabled,
    required this.loading,
    required this.saving,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final m3e = M3ETheme.of(context);
    final onContainer = scheme.tertiaryContainer;

    final headline = loading
        ? '\u2026'
        : enabled
        ? 'Locked'
        : 'Unlocked';
    final sub = loading
        ? 'Checking current setting\u2026'
        : saving
        ? 'Authenticating\u2026'
        : enabled
        ? 'Artha will ask for device authentication when reopened.'
        : 'Artha opens without asking for authentication.';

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
                      'App Lock',
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: scheme.onTertiaryContainer
                            .withValues(alpha: 0.8),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      headline,
                      style: m3e.typography.emphasized.headlineSmall.copyWith(
                        color: scheme.onTertiaryContainer,
                        fontSize: 30,
                        letterSpacing: -0.6,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      sub,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: scheme.onTertiaryContainer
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
                  color: scheme.tertiary.withValues(alpha: 0.22),
                  shape: kScallop,
                ),
                alignment: Alignment.center,
                child: Icon(
                  enabled
                      ? Icons.lock_rounded
                      : Icons.lock_open_rounded,
                  size: 40,
                  color: scheme.onTertiaryContainer,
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
                icon: enabled
                    ? Icons.verified_user_rounded
                    : Icons.shield_outlined,
                label: enabled ? 'Protection on' : 'Protection off',
                color: scheme.onTertiaryContainer,
              ),
              const HeroPill(
                icon: Icons.fingerprint_rounded,
                label: 'Device authentication',
                color: Colors.transparent,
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

  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final m3e = M3ETheme.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Text(
        title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: m3e.typography.emphasized.titleSmall.copyWith(
          color: scheme.primary,
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────
// The toggle row
// ─────────────────────────────────────────────────────────────────────────

class _AppLockCard extends StatelessWidget {
  final bool enabled;
  final bool loading;
  final bool saving;
  final ValueChanged<bool> onChanged;

  const _AppLockCard({
    required this.enabled,
    required this.loading,
    required this.saving,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final disabled = loading || saving;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Row(
        children: [
          ScallopBadge(
            icon: enabled ? Icons.lock_rounded : Icons.lock_open_rounded,
            accent: enabled ? scheme.primary : scheme.onSurfaceVariant,
            size: 46,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Use App Lock',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: scheme.onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  enabled
                      ? 'Artha asks for authentication when reopened.'
                      : 'Tap the switch to enable App Lock.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (loading || saving)
            SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: scheme.primary,
              ),
            )
          else
            Switch.adaptive(
              value: enabled,
              onChanged: disabled ? null : onChanged,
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
                icon: Icons.fingerprint_rounded,
                accent: scheme.tertiary,
                size: 44,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'How App Lock works',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const _Bullet(
            icon: Icons.lock_rounded,
            title: 'Device authentication',
            text:
            'Uses your fingerprint, face unlock, or device credentials — '
                'whichever your device supports.',
          ),
          const SizedBox(height: 12),
          const _Bullet(
            icon: Icons.timer_rounded,
            title: 'Only after backgrounding',
            text:
            'Artha asks for authentication when reopened after being sent '
                'to the background.',
          ),
          const SizedBox(height: 12),
          const _Bullet(
            icon: Icons.lock_open_rounded,
            title: 'You can turn it off anytime',
            text:
            'Authenticate once to switch App Lock off. Nothing is '
                'hidden if you forget your device passcode.',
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