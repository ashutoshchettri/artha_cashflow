import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'splash_screen.dart';

class AppLockGate extends StatefulWidget {
  const AppLockGate({
    super.key,
    required this.child,
  });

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
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    );

    _pulseAnimation = Tween<double>(begin: 0.92, end: 1.06).animate(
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
    final prefs = await SharedPreferences.getInstance()
        .timeout(const Duration(seconds: 5));
    return prefs.getBool(_settingKey) ?? false;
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

      if (enabled) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _authenticate();
        });
      }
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

      if (!_isUnlocked && !_isAuthenticating) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _authenticate();
        });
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
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    if (!_isInitialized) {
      return Scaffold(
        backgroundColor: scheme.surface,
        body: const SizedBox.expand(),
      );
    }

    if (_isUnlocked) {
      if (_lockEnabled) {
        return widget.child;
      }
      return SplashGate(child: widget.child);
    }

    final surface = isDark ? scheme.surface : const Color(0xFFF8FAFC);

    return Scaffold(
      backgroundColor: surface,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(28, 48, 28, 0),
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 380),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedBuilder(
                    animation: _pulseAnimation,
                    builder: (context, child) {
                      return Transform.scale(
                        scale: _isAuthenticating
                            ? _pulseAnimation.value
                            : 1.0,
                        child: child,
                      );
                    },
                    child: Container(
                      width: 96,
                      height: 96,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            scheme.primary,
                            Color.lerp(scheme.primary, Colors.black, 0.25)!,
                          ],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: scheme.primary.withValues(alpha: 0.32),
                            blurRadius: 24,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: Icon(
                        Icons.fingerprint_rounded,
                        size: 48,
                        color: scheme.onPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),
                  Text(
                    'Welcome back',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.4,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Unlock Artha to continue to your finances.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 28),
                  SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: FilledButton.icon(
                      onPressed:
                      _isAuthenticating ? null : _authenticate,
                      icon: _isAuthenticating
                          ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                          : const Icon(Icons.lock_open_rounded),
                      label: Text(
                        _isAuthenticating
                            ? 'Authenticating...'
                            : 'Unlock',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      style: FilledButton.styleFrom(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                    ),
                  ),
                  if (_errorMessage != null) ...[
                    const SizedBox(height: 16),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.error_outline_rounded,
                          size: 18,
                          color: scheme.error,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _errorMessage!,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.error,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}