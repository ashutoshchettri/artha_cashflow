import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../features/settings/widgets/expressive_bits.dart';
import 'splash_screen.dart';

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
    final scheme = Theme.of(context).colorScheme;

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
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 32, 24, 32),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight - 64,
                ),
                child: _LockView(
                  isAuthenticating: _isAuthenticating,
                  errorMessage: _errorMessage,
                  pulseAnimation: _pulseAnimation,
                  onUnlock: _authenticate,
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _LockView extends StatelessWidget {
  final bool isAuthenticating;
  final String? errorMessage;
  final Animation<double> pulseAnimation;
  final VoidCallback onUnlock;

  const _LockView({
    required this.isAuthenticating,
    required this.errorMessage,
    required this.pulseAnimation,
    required this.onUnlock,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final m3e = M3ETheme.of(context);

    return Column(
      children: [
        const Spacer(),
        AnimatedBuilder(
          animation: pulseAnimation,
          builder: (context, child) {
            return Transform.scale(
              scale: isAuthenticating ? pulseAnimation.value : 1.0,
              child: child,
            );
          },
          child: Container(
            width: 128,
            height: 128,
            decoration: ShapeDecoration(
              color: scheme.primaryContainer,
              shape: kScallop,
            ),
            alignment: Alignment.center,
            child: Icon(
              Icons.fingerprint_rounded,
              size: 60,
              color: scheme.onPrimaryContainer,
            ),
          ),
        ),
        const SizedBox(height: 32),
        Text(
          'Welcome back',
          textAlign: TextAlign.center,
          style: m3e.typography.emphasized.headlineMedium.copyWith(
            color: scheme.onSurface,
            letterSpacing: -0.6,
          ),
        ),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Text(
            'Unlock Artha to continue to your finances.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
              height: 1.5,
            ),
          ),
        ),
        const SizedBox(height: 32),
        if (errorMessage != null) ...[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 12,
            ),
            decoration: BoxDecoration(
              color: scheme.errorContainer.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.error_outline_rounded,
                  size: 18,
                  color: scheme.error,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    errorMessage!,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onErrorContainer,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],
        SizedBox(
          width: double.infinity,
          height: 56,
          child: FilledButton(
            onPressed: isAuthenticating ? null : onUnlock,
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
            ),
            child: isAuthenticating
                ? const SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
                : const Text(
              'Unlock',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
        const Spacer(flex: 2),
      ],
    );
  }
}