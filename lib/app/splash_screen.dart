import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

class SplashGate extends StatefulWidget {
  const SplashGate({
    super.key,
    required this.child,
    this.duration = const Duration(milliseconds: 2200),
    this.onFinished,
  });

  final Widget child;
  final Duration duration;
  final VoidCallback? onFinished;

  @override
  State<SplashGate> createState() => _SplashGateState();
}

class _SplashGateState extends State<SplashGate> {
  Timer? _timer;
  bool _showSplash = true;

  @override
  void initState() {
    super.initState();
    _timer = Timer(widget.duration, () {
      if (!mounted) return;
      setState(() => _showSplash = false);
      widget.onFinished?.call();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 600),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, animation) {
        final isSplash = child.key == const ValueKey('splash');

        if (isSplash) {
          return FadeTransition(opacity: animation, child: child);
        }

        return SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.04),
            end: Offset.zero,
          ).animate(animation),
          child: FadeTransition(opacity: animation, child: child),
        );
      },
      child: _showSplash
          ? SplashScreen(
        key: const ValueKey('splash'),
        duration: widget.duration,
      )
          : KeyedSubtree(key: const ValueKey('app'), child: widget.child),
    );
  }
}

/// Scalloped "cookie" outline, optionally rotated (degrees).
StarBorder _scallop([double rotation = 0]) => StarBorder(
  points: 8,
  innerRadiusRatio: 0.88,
  pointRounding: 0.5,
  valleyRounding: 0.5,
  rotation: rotation,
);

class SplashScreen extends StatefulWidget {
  const SplashScreen({
    super.key,
    this.duration = const Duration(milliseconds: 2200),
  });

  final Duration duration;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  // Sizes of the three rings (outer to inner), the logo badge and the icon.
  static const List<double> _ringSizes = [260, 214, 174];
  static const double _badgeSize = 148;
  static const double _iconSize = 106;

  late final AnimationController _main;
  bool _configured = false;

  @override
  void initState() {
    super.initState();

    final ms = math.max(1400, widget.duration.inMilliseconds - 200);
    _main = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: ms),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_configured) return;
    _configured = true;

    if (MediaQuery.disableAnimationsOf(context)) {
      _main.value = 1;
    } else {
      _main.forward();
    }
  }

  @override
  void dispose() {
    _main.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Scaffold(
      backgroundColor: scheme.surface,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final size = constraints.biggest;
          final center = Offset(size.width * 0.5, size.height * 0.38);

          return AnimatedBuilder(
            animation: _main,
            builder: (context, _) {
              final v = _main.value;

              final bloom = const Interval(
                0,
                0.45,
                curve: Curves.easeOutBack,
              ).transform(v);
              final text = const Interval(
                0.55,
                1,
                curve: Curves.easeOutCubic,
              ).transform(v);

              return Stack(
                fit: StackFit.expand,
                children: [
                  // ── Rotating scalloped rings ──────────────────────────
                  for (int i = 0; i < _ringSizes.length; i++)
                    _positioned(
                      center: center,
                      size: _ringSizes[i],
                      child: _Ring(
                        t: Interval(
                          0.08 + i * 0.1,
                          0.62 + i * 0.1,
                          curve: Curves.easeOutCubic,
                        ).transform(v),
                        size: _ringSizes[i],
                        rotation: (i.isEven ? 1 : -1) * v * 45 + i * 22.5,
                        color: scheme.primary.withValues(alpha: 0.16 - i * 0.04),
                      ),
                    ),

                  // ── Logo badge ────────────────────────────────────────
                  _positioned(
                    center: center,
                    size: _badgeSize,
                    child: Opacity(
                      opacity: bloom.clamp(0.0, 1.0),
                      child: Transform.scale(
                        scale: bloom,
                        child: Transform.rotate(
                          angle: (1 - bloom.clamp(0.0, 1.0)) * -0.6,
                          child: Container(
                            width: _badgeSize,
                            height: _badgeSize,
                            decoration: ShapeDecoration(
                              color: scheme.primary,
                              shape: _scallop(v * 20),
                              shadows: [
                                BoxShadow(
                                  color: scheme.primary.withValues(alpha: 0.35),
                                  blurRadius: 36,
                                  offset: const Offset(0, 16),
                                ),
                              ],
                            ),
                            alignment: Alignment.center,
                            child: ClipPath(
                              clipper: ShapeBorderClipper(shape: _scallop()),
                              child: Image.asset(
                                'assets/images/app_icon.png',
                                width: _iconSize,
                                height: _iconSize,
                                fit: BoxFit.cover,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),

                  // ── Wordmark ──────────────────────────────────────────
                  Positioned(
                    left: 28,
                    right: 28,
                    bottom: bottomInset + size.height * 0.08,
                    child: Opacity(
                      opacity: text,
                      child: Transform.translate(
                        offset: Offset(0, (1 - text) * 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Artha',
                              style: theme.textTheme.displayLarge?.copyWith(
                                fontSize: 68,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 10 - 12.5 * text,
                                height: 1,
                                color: scheme.primary,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Your money. Your clarity.',
                              style: theme.textTheme.bodyLarge?.copyWith(
                                color: scheme.onSurfaceVariant,
                                letterSpacing: 0.2,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }

  Widget _positioned({
    required Offset center,
    required double size,
    required Widget child,
  }) {
    return Positioned(
      left: center.dx - size / 2,
      top: center.dy - size / 2,
      width: size,
      height: size,
      child: child,
    );
  }
}

class _Ring extends StatelessWidget {
  const _Ring({
    required this.t,
    required this.size,
    required this.rotation,
    required this.color,
  });

  final double t;
  final double size;
  final double rotation;
  final Color color;

  @override
  Widget build(BuildContext context) {
    if (t <= 0) return const SizedBox.shrink();

    return Opacity(
      opacity: t.clamp(0.0, 1.0),
      child: Transform.scale(
        scale: 0.6 + 0.4 * t,
        child: DecoratedBox(
          decoration: ShapeDecoration(color: color, shape: _scallop(rotation)),
        ),
      ),
    );
  }
}