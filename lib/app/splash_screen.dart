import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';

import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

const _scallop = StarBorder(
  points: 8,
  innerRadiusRatio: 0.88,
  pointRounding: 0.5,
  valleyRounding: 0.5,
);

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
  static const double _nodeBox = 176;

  late final AnimationController _main;

  _LinePlan? _plan;
  Size? _planSize;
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

  _LinePlan _planFor(Size size) {
    if (_plan == null || _planSize != size) {
      _plan = _LinePlan(size);
      _planSize = size;
    }
    return _plan!;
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
          final plan = _planFor(size);

          return AnimatedBuilder(
            animation: _main,
            builder: (context, _) {
              final v = _main.value;

              final p = const Interval(
                0.04,
                0.78,
                curve: Curves.easeInOutSine,
              ).transform(v);
              final rules = const Interval(
                0,
                0.35,
                curve: Curves.easeOut,
              ).transform(v);
              final bloom = ((p - plan.centerFraction) / 0.10)
                  .clamp(0.0, 1.0);
              final ripple = ((p - plan.centerFraction) / 0.30)
                  .clamp(0.0, 1.0);
              final text = const Interval(
                0.55,
                1,
                curve: Curves.easeOutCubic,
              ).transform(v);

              return Stack(
                fit: StackFit.expand,
                children: [
                  CustomPaint(
                    painter: _ChartPainter(
                      plan: plan,
                      progress: p,
                      rules: rules,
                      color: scheme.primary,
                      ruleColor: scheme.outline,
                    ),
                  ),
                  Positioned(
                    left: plan.center.dx - _nodeBox / 2,
                    top: plan.center.dy - _nodeBox / 2,
                    width: _nodeBox,
                    height: _nodeBox,
                    child: _Node(
                      bloom: bloom,
                      ripple: ripple,
                      color: scheme.primary,
                    ),
                  ),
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
                              style:
                              M3ETheme.of(context)
                                  .typography
                                  .emphasized
                                  .displayLarge
                                  .copyWith(
                                fontSize: 68,
                                letterSpacing: 10 - 12.5 * text,
                                height: 1,
                                color: scheme.onSurface,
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
}

class _LinePlan {
  _LinePlan(this.size) {
    final w = size.width;
    final h = size.height;

    center = Offset(w * 0.5, h * 0.38);
    chartTop = h * 0.16;
    baseline = h * 0.66;

    final points = <Offset>[
      Offset(-w * 0.06, h * 0.60),
      Offset(w * 0.12, h * 0.56),
      Offset(w * 0.26, h * 0.52),
      Offset(w * 0.38, h * 0.43),
      center,
      Offset(w * 0.62, h * 0.33),
      Offset(w * 0.76, h * 0.29),
      Offset(w * 0.90, h * 0.245),
      Offset(w * 1.06, h * 0.14),
    ];

    startX = points.first.dx;
    path = _smooth(points);
    metric = path.computeMetrics().first;
    length = metric.length;

    var lo = 0.0;
    var hi = length;
    for (var i = 0; i < 40; i++) {
      final mid = (lo + hi) / 2;
      final tangent = metric.getTangentForOffset(mid);
      if (tangent != null && tangent.position.dx < center.dx) {
        lo = mid;
      } else {
        hi = mid;
      }
    }
    centerFraction = hi / length;
  }

  final Size size;
  late final Offset center;
  late final double chartTop;
  late final double baseline;
  late final double startX;
  late final Path path;
  late final PathMetric metric;
  late final double length;
  late final double centerFraction;

  static Path _smooth(List<Offset> p) {
    final path = Path()..moveTo(p.first.dx, p.first.dy);

    for (var i = 0; i < p.length - 1; i++) {
      final p0 = i == 0 ? p[i] : p[i - 1];
      final p1 = p[i];
      final p2 = p[i + 1];
      final p3 = i + 2 < p.length ? p[i + 2] : p[i + 1];

      final c1 = p1 + (p2 - p0) / 6;
      final c2 = p2 - (p3 - p1) / 6;

      path.cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, p2.dx, p2.dy);
    }

    return path;
  }
}

class _ChartPainter extends CustomPainter {
  _ChartPainter({
    required this.plan,
    required this.progress,
    required this.rules,
    required this.color,
    required this.ruleColor,
  });

  final _LinePlan plan;
  final double progress;
  final double rules;
  final Color color;
  final Color ruleColor;

  @override
  void paint(Canvas canvas, Size size) {
    const count = 6;
    final span = plan.baseline - plan.chartTop;

    for (var i = 0; i <= count; i++) {
      final y = plan.chartTop + span * i / count;
      final t = Interval(
        i * 0.07,
        i * 0.07 + 0.5,
        curve: Curves.easeOut,
      ).transform(rules);
      final a = (i == count ? 0.9 : 0.45) * t;

      canvas.drawLine(
        Offset(0, y),
        Offset(size.width, y),
        Paint()
          ..strokeWidth = 1
          ..shader = LinearGradient(
            colors: [
              ruleColor.withValues(alpha: 0),
              ruleColor.withValues(alpha: a),
              ruleColor.withValues(alpha: a),
              ruleColor.withValues(alpha: 0),
            ],
            stops: const [0, 0.18, 0.82, 1],
          ).createShader(Rect.fromLTWH(0, 0, size.width, 1)),
      );
    }

    if (progress <= 0) return;

    final length = plan.length * progress;
    final traced = plan.metric.extractPath(0, length);
    final tangent = plan.metric.getTangentForOffset(length);
    if (tangent == null) return;
    final end = tangent.position;

    final fill = Path.from(traced)
      ..lineTo(end.dx, plan.baseline)
      ..lineTo(plan.startX, plan.baseline)
      ..close();

    canvas.drawPath(
      fill,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            color.withValues(alpha: 0.26),
            color.withValues(alpha: 0),
          ],
        ).createShader(
          Rect.fromLTRB(0, plan.chartTop, size.width, plan.baseline),
        ),
    );

    canvas.drawPath(
      traced,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..shader = LinearGradient(
          colors: [color.withValues(alpha: 0.25), color, color],
          stops: const [0, 0.5, 1],
        ).createShader(Rect.fromLTWH(0, 0, size.width, 1)),
    );

    final headOpacity = (1 - ((progress - 0.94) / 0.06)).clamp(0.0, 1.0);
    if (headOpacity > 0) {
      canvas.drawCircle(
        end,
        10,
        Paint()
          ..color = color.withValues(alpha: 0.5 * headOpacity)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9),
      );
      canvas.drawCircle(
        end,
        4.5,
        Paint()..color = color.withValues(alpha: headOpacity),
      );
    }
  }

  @override
  bool shouldRepaint(_ChartPainter old) =>
      old.progress != progress ||
          old.rules != rules ||
          old.color != color ||
          old.ruleColor != ruleColor ||
          old.plan != plan;
}

class _Node extends StatelessWidget {
  const _Node({
    required this.bloom,
    required this.ripple,
    required this.color,
  });

  final double bloom;
  final double ripple;
  final Color color;

  static const double _icon = 120;

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        CustomPaint(
          size: const Size.square(176),
          painter: _ScallopRipplePainter(t: ripple, color: color),
        ),
        Opacity(
          opacity: bloom,
          child: Transform.scale(
            scale: Curves.easeOutBack.transform(bloom),
            child: Container(
              width: _icon,
              height: _icon,
              decoration: ShapeDecoration(
                color: color,
                shape: _scallop,
                shadows: [
                  BoxShadow(
                    color: color.withValues(alpha: 0.32),
                    blurRadius: 36,
                    offset: const Offset(0, 16),
                  ),
                ],
              ),
              alignment: Alignment.center,
              child: ClipPath(
                clipper: ShapeBorderClipper(shape: _scallop),
                child: Image.asset(
                  'assets/images/app_icon.png',
                  width: _icon,
                  height: _icon,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Icon(
                    Icons.account_balance_wallet_rounded,
                    size: 56,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ScallopRipplePainter extends CustomPainter {
  _ScallopRipplePainter({required this.t, required this.color});

  final double t;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0 || t >= 1) return;

    final grow = 28 * Curves.easeOut.transform(t);
    final rect = Rect.fromCenter(
      center: size.center(Offset.zero),
      width: 120 + grow * 2,
      height: 120 + grow * 2,
    );

    final path = _scallop.getOuterPath(rect);
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = color.withValues(alpha: 0.5 * (1 - t)),
    );
  }

  @override
  bool shouldRepaint(_ScallopRipplePainter old) =>
      old.t != t || old.color != color;
}