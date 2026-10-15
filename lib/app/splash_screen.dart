import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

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
      duration: const Duration(milliseconds: 700),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, animation) {
        final isSplash = child.key == const ValueKey('splash');

        if (isSplash) {
          return FadeTransition(
            opacity: animation,
            child: ScaleTransition(
              scale: Tween<double>(begin: 1.06, end: 1).animate(animation),
              child: child,
            ),
          );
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
          : KeyedSubtree(
        key: const ValueKey('app'),
        child: widget.child,
      ),
    );
  }
}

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
    with TickerProviderStateMixin {
  static const _word = 'Artha';

  late final AnimationController _intro;

  late final AnimationController _ring;

  late final AnimationController _drift;

  bool _configured = false;

  @override
  void initState() {
    super.initState();

    _intro = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );

    final ringMs = math.max(900, widget.duration.inMilliseconds - 300);
    _ring = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: ringMs),
    );

    _drift = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_configured) return;
    _configured = true;

    if (MediaQuery.disableAnimationsOf(context)) {
      _intro.value = 1;
      _ring.value = 1;
    } else {
      _intro.forward();
      _ring.forward();
      _drift.repeat();
    }
  }

  @override
  void dispose() {
    _intro.dispose();
    _ring.dispose();
    _drift.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: scheme.surface,
      body: Stack(
        fit: StackFit.expand,
        children: [
          RepaintBoundary(
            child: AnimatedBuilder(
              animation: _drift,
              builder: (context, _) => CustomPaint(
                painter: _AuroraPainter(
                  t: _drift.value,
                  primary: scheme.primary,
                  secondary: scheme.tertiary,
                  isDark: isDark,
                ),
              ),
            ),
          ),

          Align(
            alignment: const Alignment(0, 0.82),
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: _intro,
                builder: (context, child) {
                  final t = const Interval(0.2, 1, curve: Curves.easeOut)
                      .transform(_intro.value);
                  return Opacity(opacity: t, child: child);
                },
                child: Text(
                  'अर्थ',
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 220,
                    height: 1,
                    fontWeight: FontWeight.w800,
                    color: scheme.onSurface.withValues(
                      alpha: isDark ? 0.045 : 0.05,
                    ),
                  ),
                ),
              ),
            ),
          ),

          SafeArea(
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _LogoMark(intro: _intro, ring: _ring),
                  const SizedBox(height: 44),
                  _Wordmark(intro: _intro, word: _word),
                  const SizedBox(height: 14),
                  AnimatedBuilder(
                    animation: _intro,
                    builder: (context, child) {
                      final t = const Interval(
                        0.62,
                        1,
                        curve: Curves.easeOutCubic,
                      ).transform(_intro.value);
                      return Opacity(
                        opacity: t,
                        child: Transform.translate(
                          offset: Offset(0, (1 - t) * 10),
                          child: child,
                        ),
                      );
                    },
                    child: Text(
                      'Your money. Your clarity.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: scheme.onSurfaceVariant,
                        letterSpacing: 0.3,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LogoMark extends StatelessWidget {
  const _LogoMark({required this.intro, required this.ring});

  final Animation<double> intro;
  final Animation<double> ring;

  static const double _box = 164;
  static const double _icon = 112;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return AnimatedBuilder(
      animation: Listenable.merge([intro, ring]),
      builder: (context, _) {
        final fade = const Interval(0, 0.45, curve: Curves.easeOut)
            .transform(intro.value);
        final scale = Tween<double>(begin: 0.78, end: 1)
            .transform(const Interval(0, 0.6, curve: Curves.easeOutBack)
            .transform(intro.value));

        return Opacity(
          opacity: fade,
          child: Transform.scale(
            scale: scale,
            child: SizedBox(
              width: _box,
              height: _box,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  CustomPaint(
                    size: const Size(_box, _box),
                    painter: _TracePainter(
                      progress: Curves.easeInOutCubic.transform(ring.value),
                      color: scheme.primary,
                      track: scheme.primary.withValues(alpha: 0.12),
                    ),
                  ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(30),
                      boxShadow: [
                        BoxShadow(
                          color: scheme.primary.withValues(alpha: 0.30),
                          blurRadius: 36,
                          spreadRadius: 0,
                          offset: const Offset(0, 16),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(30),
                      child: Image.asset(
                        'assets/images/app_icon.png',
                        width: _icon,
                        height: _icon,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _TracePainter extends CustomPainter {
  _TracePainter({
    required this.progress,
    required this.color,
    required this.track,
  });

  final double progress;
  final Color color;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 3.0;
    final rect = (Offset.zero & size).deflate(stroke * 2);
    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(46));

    final path = Path()
      ..moveTo(rect.center.dx, rect.top)
      ..lineTo(rect.right - 46, rect.top)
      ..arcToPoint(
        Offset(rect.right, rect.top + 46),
        radius: const Radius.circular(46),
      )
      ..lineTo(rect.right, rect.bottom - 46)
      ..arcToPoint(
        Offset(rect.right - 46, rect.bottom),
        radius: const Radius.circular(46),
      )
      ..lineTo(rect.left + 46, rect.bottom)
      ..arcToPoint(
        Offset(rect.left, rect.bottom - 46),
        radius: const Radius.circular(46),
      )
      ..lineTo(rect.left, rect.top + 46)
      ..arcToPoint(
        Offset(rect.left + 46, rect.top),
        radius: const Radius.circular(46),
      )
      ..close();

    canvas.drawRRect(
      rrect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..color = track,
    );

    if (progress <= 0) return;

    final metric = path.computeMetrics().first;
    final length = metric.length * progress;
    final traced = metric.extractPath(0, length);

    canvas.drawPath(
      traced,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round
        ..color = color,
    );

    final headOpacity = (1 - ((progress - 0.93) / 0.07)).clamp(0.0, 1.0);
    final tangent = metric.getTangentForOffset(length);
    if (tangent != null && headOpacity > 0) {
      canvas.drawCircle(
        tangent.position,
        9,
        Paint()
          ..color = color.withValues(alpha: 0.55 * headOpacity)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
      );
      canvas.drawCircle(
        tangent.position,
        4,
        Paint()..color = color.withValues(alpha: headOpacity),
      );
    }
  }

  @override
  bool shouldRepaint(_TracePainter old) =>
      old.progress != progress || old.color != color || old.track != track;
}

class _Wordmark extends StatelessWidget {
  const _Wordmark({required this.intro, required this.word});

  final Animation<double> intro;
  final String word;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final style = theme.textTheme.displayMedium?.copyWith(
      fontSize: 58,
      fontWeight: FontWeight.w800,
      letterSpacing: -2,
      height: 1.05,
      color: scheme.onSurface,
    );

    return AnimatedBuilder(
      animation: intro,
      builder: (context, _) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(word.length, (i) {
            final start = 0.28 + i * 0.07;
            final t = Interval(start, start + 0.38, curve: Curves.easeOutCubic)
                .transform(intro.value);

            return Opacity(
              opacity: t,
              child: Transform.translate(
                offset: Offset(0, (1 - t) * 22),
                child: Text(word[i], style: style),
              ),
            );
          }),
        );
      },
    );
  }
}

class _AuroraPainter extends CustomPainter {
  _AuroraPainter({
    required this.t,
    required this.primary,
    required this.secondary,
    required this.isDark,
  });

  final double t;
  final Color primary;
  final Color secondary;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final angle = t * 2 * math.pi;
    final shortest = size.shortestSide;

    void blob(Offset center, double radius, Color color, double alpha) {
      final rect = Rect.fromCircle(center: center, radius: radius);
      canvas.drawRect(
        Offset.zero & size,
        Paint()
          ..shader = RadialGradient(
            colors: [
              color.withValues(alpha: alpha),
              color.withValues(alpha: 0),
            ],
          ).createShader(rect),
      );
    }

    blob(
      Offset(
        size.width * (0.25 + 0.06 * math.cos(angle)),
        size.height * (0.20 + 0.04 * math.sin(angle)),
      ),
      shortest * 0.95,
      primary,
      isDark ? 0.26 : 0.16,
    );

    blob(
      Offset(
        size.width * (0.85 + 0.05 * math.sin(angle)),
        size.height * (0.78 + 0.05 * math.cos(angle)),
      ),
      shortest * 1.05,
      secondary,
      isDark ? 0.20 : 0.12,
    );
  }

  @override
  bool shouldRepaint(_AuroraPainter old) =>
      old.t != t ||
          old.primary != primary ||
          old.secondary != secondary ||
          old.isDark != isDark;
}