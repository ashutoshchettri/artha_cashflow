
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
    with WidgetsBindingObserver {
  static const String _settingKey = 'app_lock_enabled';

  final LocalAuthentication _auth = LocalAuthentication();

  bool _isUnlocked = false;
  bool _isAuthenticating = false;
  bool _isInitialized = false;
  bool _lockEnabled = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initialize();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<bool> _isLockEnabled() async {
    // Bound the read so a platform channel that never answers cannot leave the
    // unlock screen spinning forever.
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

      // If app lock is enabled, splash screen is not shown and we authenticate
      // immediately upon app launch.
      if (enabled) {
        await _authenticate();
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

      setState(() {
        _isUnlocked = false;
        _errorMessage = null;
      });
    } catch (_) {
      // Do not change the current lock state if reading settings fails.
    }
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
        await _authenticate();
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

    try {
      final authenticated = await _auth.authenticate(
        localizedReason: 'Authenticate to access your Artha finances',
        biometricOnly: false,
        persistAcrossBackgrounding: true,
      );

      if (!mounted) return;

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

      setState(() {
        _isAuthenticating = false;
        _errorMessage = _messageForError(error);
      });
    } catch (_) {
      if (!mounted) return;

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

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 360),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 88,
                    height: 88,
                    decoration: BoxDecoration(
                      color: scheme.primaryContainer,
                      borderRadius: BorderRadius.circular(28),
                    ),
                    child: Icon(
                      Icons.account_balance_wallet_rounded,
                      size: 42,
                      color: scheme.onPrimaryContainer,
                    ),
                  ),
                  const SizedBox(height: 28),
                  Text(
                    'Artha',
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Your finances, protected.',
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 32),
                  Icon(
                    Icons.fingerprint_rounded,
                    size: 56,
                    color: scheme.primary,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Unlock Artha',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Verify your identity to access your financial data.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  if (_errorMessage != null) ...[
                    const SizedBox(height: 20),
                    Text(
                      _errorMessage!,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: scheme.error,
                      ),
                    ),
                  ],
                  const SizedBox(height: 28),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed:
                      _isAuthenticating ? null : _authenticate,
                      icon: const Icon(Icons.lock_open_rounded),
                      label: Text(
                        _isAuthenticating
                            ? 'Authenticating...'
                            : 'Unlock',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
