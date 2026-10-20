import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'splash_screen.dart';

/// Scalloped "cookie" outline, optionally rotated (degrees).
StarBorder _scallop([double rotation = 0]) => StarBorder(
  points: 8,
  innerRadiusRatio: 0.88,
  pointRounding: 0.5,
  valleyRounding: 0.5,
  rotation: rotation,
);

class AppLockGate extends StatefulWidget {
  const AppLockGate({super.key, required this.child});

  final Widget child;

  @override
  State<AppLockGate> createState() => _AppLockGateState();
}

class _AppLockGateState extends State<AppLockGate>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  static const String _settingKey = 'app_lock_enabled';

  final LocalAuthentication _auth = LocalAuthentication();

  late final AnimationController _pulseController;
  late final Animation<double> _pulseAnimation;

  bool _isUnlocked = false;
  bool _isAuthenticating = false;
  bool _isInitialized = false;
  bool _lockEnabled = false;
  bool _splashDone = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    );

    _pulseAnimation = Tween<double>(begin: 0.94, end: 1.06).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    _initialize();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pulseController.dispose();
    super.dispose();
  }

  Future<bool> _isLockEnabled() async {
    final prefs = await SharedPreferences.getInstance().timeout(
      const Duration(seconds: 5),
    );
    return prefs.getBool(_settingKey) ?? false;
  }

  void _scheduleAuthenticate() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _authenticate();
    });
  }

  void _onSplashFinished() {
    _splashDone = true;
    if (_isInitialized && _lockEnabled && !_isUnlocked) {
      _scheduleAuthenticate();
    }
  }

  Future<void> _initialize() async {
    try {
      final enabled = await _isLockEnabled();

      if (!mounted) return;

      setState(() {
        _isInitialized = true;
        _lockEnabled = enabled;
        _isUnlocked = !enabled;
      });

      if (enabled && _splashDone) _scheduleAuthenticate();
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _isInitialized = true;
        _isUnlocked = true;
      });
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      _lockIfEnabled();
    } else if (state == AppLifecycleState.resumed) {
      _resumeApp();
    }
  }

  Future<void> _lockIfEnabled() async {
    try {
      final enabled = await _isLockEnabled();

      if (!mounted) return;
      _lockEnabled = enabled;
      if (!enabled) return;

      _pulseController.stop();
      _pulseController.reset();

      setState(() {
        _isUnlocked = false;
        _errorMessage = null;
      });
    } catch (_) {}
  }

  Future<void> _resumeApp() async {
    if (!mounted || !_isInitialized) return;

    try {
      final enabled = await _isLockEnabled();

      if (!mounted) return;
      _lockEnabled = enabled;

      if (!enabled) {
        setState(() {
          _isUnlocked = true;
          _errorMessage = null;
        });
        return;
      }

      if (!_isUnlocked && !_isAuthenticating && _splashDone) {
        _scheduleAuthenticate();
      }
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _errorMessage = 'Could not read the App Lock setting.';
      });
    }
  }

  Future<void> _authenticate() async {
    if (_isAuthenticating || !mounted) return;

    setState(() {
      _isAuthenticating = true;
      _errorMessage = null;
    });

    _pulseController.repeat(reverse: true);

    try {
      final authenticated = await _auth.authenticate(
        localizedReason: 'Authenticate to access your Artha finances',
        biometricOnly: false,
        persistAcrossBackgrounding: true,
      );

      if (!mounted) return;

      _pulseController.stop();
      _pulseController.reset();

      setState(() {
        _isUnlocked = authenticated;
        _isAuthenticating = false;
        _errorMessage = authenticated
            ? null
            : 'Authentication was cancelled. '
            'Authenticate to open Artha.';
      });
    } on PlatformException catch (error) {
      if (!mounted) return;

      _pulseController.stop();
      _pulseController.reset();

      setState(() {
        _isAuthenticating = false;
        _errorMessage = _messageForError(error);
      });
    } catch (_) {
      if (!mounted) return;

      _pulseController.stop();
      _pulseController.reset();

      setState(() {
        _isAuthenticating = false;
        _errorMessage = 'Authentication failed. Please try again.';
      });
    }
  }

  String _messageForError(PlatformException error) {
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
    return SplashGate(
      onFinished: _onSplashFinished,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 350),
        child: _buildContent(context),
      ),
    );
  }

  Widget _buildContent(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    if (!_isInitialized) {
      return Scaffold(
        key: const ValueKey('loading'),
        backgroundColor: scheme.surface,
        body: const SizedBox.expand(),
      );
    }

    if (_isUnlocked) {
      return KeyedSubtree(key: const ValueKey('app'), child: widget.child);
    }

    return Scaffold(
      key: const ValueKey('lock'),
      backgroundColor: scheme.surface,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 28),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 380),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _LockBadge(
                          controller: _pulseController,
                          scale: _pulseAnimation,
                          active: _isAuthenticating,
                        ),
                        const SizedBox(height: 32),
                        Text(
                          'Welcome back',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.displaySmall?.copyWith(
                            color: scheme.primary,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -1,
                            height: 1.1,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Unlock Artha to continue to your finances.',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyLarge?.copyWith(
                            color: scheme.onSurfaceVariant,
                            height: 1.45,
                          ),
                        ),
                        const SizedBox(height: 32),
                        SizedBox(
                          width: double.infinity,
                          height: 56,
                          child: FilledButton.icon(
                            onPressed: _isAuthenticating ? null : _authenticate,
                            icon: _isAuthenticating
                                ? SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: scheme.onSurface.withValues(
                                  alpha: 0.4,
                                ),
                              ),
                            )
                                : const Icon(Icons.lock_open_rounded),
                            label: Text(
                              _isAuthenticating ? 'Authenticating…' : 'Unlock',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            style: FilledButton.styleFrom(
                              shape: const StadiumBorder(),
                            ),
                          ),
                        ),
                        AnimatedSize(
                          duration: const Duration(milliseconds: 220),
                          curve: Curves.easeOutCubic,
                          alignment: Alignment.topCenter,
                          child: _errorMessage == null
                              ? const SizedBox(width: double.infinity)
                              : Padding(
                            padding: const EdgeInsets.only(top: 16),
                            child: _ErrorPanel(message: _errorMessage!),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 20),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.lock_outline_rounded,
                      size: 15,
                      color: scheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Protected by App Lock',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Scalloped fingerprint badge. While authenticating it pulses and the
/// scallops rotate gently.
class _LockBadge extends StatelessWidget {
  const _LockBadge({
    required this.controller,
    required this.scale,
    required this.active,
  });

  final AnimationController controller;
  final Animation<double> scale;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final t = active ? controller.value : 0.0;

        return SizedBox(
          width: 190,
          height: 190,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Transform.scale(
                scale: active ? scale.value : 1.0,
                child: Container(
                  width: 190,
                  height: 190,
                  decoration: ShapeDecoration(
                    color: scheme.primary.withValues(alpha: 0.14),
                    shape: _scallop(22.5 - t * 24),
                  ),
                ),
              ),
              Transform.scale(
                scale: active ? 1 + (scale.value - 1) * 0.5 : 1.0,
                child: Container(
                  width: 144,
                  height: 144,
                  decoration: ShapeDecoration(
                    color: scheme.primary,
                    shape: _scallop(t * 30),
                    shadows: [
                      BoxShadow(
                        color: scheme.primary.withValues(alpha: 0.32),
                        blurRadius: 28,
                        offset: const Offset(0, 12),
                      ),
                    ],
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    Icons.fingerprint_rounded,
                    size: 68,
                    color: scheme.onPrimary,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ErrorPanel extends StatelessWidget {
  const _ErrorPanel({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: scheme.errorContainer,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.error_outline_rounded,
            size: 20,
            color: scheme.onErrorContainer,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onErrorContainer,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}