import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_app_bar.dart';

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
          'App Lock was not ${value ? 'enabled' : 'disabled'}. Authentication was cancelled.',
          isError: true,
        );
        setState(() => _saving = false);
        return;
      }
    } catch (error) {
      if (!mounted) return;
      _snack(
        context,
        _messageForError(error),
        isError: true,
      );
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
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    final surface = isDark ? scheme.surface : AppColors.neutral;
    final card = isDark ? scheme.surfaceContainerHigh : Colors.white;
    final ink = scheme.onSurface;
    final muted = scheme.onSurfaceVariant;
    final primary = scheme.primary;

    return Scaffold(
      backgroundColor: surface,
      appBar: const AppAppBar(title: 'App Lock'),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            _HeroCard(
              card: card,
              primary: primary,
              ink: ink,
              muted: muted,
              isDark: isDark,
            ),
            const SizedBox(height: 20),
            AnimatedOpacity(
              opacity: _loading ? 0 : 1,
              duration: const Duration(milliseconds: 150),
              child: _ToggleCard(
                enabled: _enabled,
                loading: _loading,
                saving: _saving,
                card: card,
                primary: primary,
                ink: ink,
                muted: muted,
                isDark: isDark,
                onChanged: _setEnabled,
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
                      'Uses supported device authentication, such as your '
                          'fingerprint, face authentication, or device credentials.',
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
          ],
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
  final Color primary;
  final Color ink;
  final Color muted;
  final bool isDark;

  const _HeroCard({
    required this.card,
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
              Icons.fingerprint_rounded,
              size: 38,
              color: primary,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Protect your finances',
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
            'Require device authentication to open Artha after the '
                'app has been moved to the background.',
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

class _ToggleCard extends StatelessWidget {
  final bool enabled;
  final bool loading;
  final bool saving;
  final Color card;
  final Color primary;
  final Color ink;
  final Color muted;
  final bool isDark;
  final ValueChanged<bool> onChanged;

  const _ToggleCard({
    required this.enabled,
    required this.loading,
    required this.saving,
    required this.card,
    required this.primary,
    required this.ink,
    required this.muted,
    required this.isDark,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final disabled = loading || saving;

    return Material(
      color: card,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: disabled ? null : () => onChanged(!enabled),
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.fromLTRB(18, 14, 14, 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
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
          child: Row(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOut,
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: enabled
                      ? primary.withValues(alpha: isDark ? 0.20 : 0.10)
                      : (isDark
                      ? Colors.white.withValues(alpha: 0.05)
                      : const Color(0xFFF1F5F9)),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  enabled ? Icons.lock_rounded : Icons.lock_open_rounded,
                  color: enabled ? primary : muted,
                  size: 21,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  'Use App Lock',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: ink,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              _CustomSwitch(
                value: enabled,
                disabled: disabled,
                primary: primary,
                isDark: isDark,
                onChanged: onChanged,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CustomSwitch extends StatelessWidget {
  final bool value;
  final bool disabled;
  final Color primary;
  final bool isDark;
  final ValueChanged<bool> onChanged;

  const _CustomSwitch({
    required this.value,
    required this.disabled,
    required this.primary,
    required this.isDark,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    const width = 56.0;
    const height = 32.0;
    const padding = 3.0;
    const knobSize = height - padding * 2;

    final offTrack = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : const Color(0xFFE2E8F0);

    final onTrackStart = primary;
    final onTrackEnd = Color.lerp(primary, Colors.black, 0.15)!;

    final trackColor =
    value ? null : (disabled ? offTrack.withValues(alpha: 0.6) : offTrack);

    return GestureDetector(
      onTap: disabled ? null : () => onChanged(!value),
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
        width: width,
        height: height,
        padding: const EdgeInsets.all(padding),
        decoration: BoxDecoration(
          color: trackColor,
          gradient: value
              ? LinearGradient(
            colors: [onTrackStart, onTrackEnd],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          )
              : null,
          borderRadius: BorderRadius.circular(height / 2),
          border: Border.all(
            color: value
                ? Colors.white.withValues(alpha: 0.08)
                : (isDark
                ? Colors.white.withValues(alpha: 0.06)
                : Colors.black.withValues(alpha: 0.04)),
            width: 1,
          ),
        ),
        child: AnimatedAlign(
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
          alignment: value ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            width: knobSize,
            height: knobSize,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.18),
                  blurRadius: 4,
                  offset: const Offset(0, 1),
                ),
              ],
            ),
            child: Icon(
              value ? Icons.check_rounded : Icons.close_rounded,
              size: 16,
              color: value
                  ? primary
                  : (isDark
                  ? Colors.white.withValues(alpha: 0.4)
                  : Colors.black.withValues(alpha: 0.3)),
            ),
          ),
        ),
      ),
    );
  }
}