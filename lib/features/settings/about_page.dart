import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_app_bar.dart';

class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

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
      appBar: const AppAppBar(title: 'About Artha'),
      body: SafeArea(
        top: false,
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
          children: [
            _InfoCard(
              card: card,
              border: border,
              ink: ink,
              muted: muted,
              primary: primary,
              isDark: isDark,
              child: [
                _Header(
                  icon: Icons.account_balance_rounded,
                  title: 'Artha',
                  subtitle: 'Personal finance, on your phone',
                  primary: primary,
                  ink: ink,
                ),
                const SizedBox(height: 14),
                Text(
                  'A simple way to keep track of your money. Artha imports '
                  'bank SMS messages and wallet notifications, categorises your '
                  'income and spending, and gives you a clear view of where your '
                  'money goes.',
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.5,
                    color: muted,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 24),
            _InfoCard(
              card: card,
              border: border,
              ink: ink,
              muted: muted,
              primary: primary,
              isDark: isDark,
              child: [
                _VersionRow(
                  text: 'Version',
                  value: _AppVersion.version,
                  labelColor: primary,
                  valueColor: muted,
                ),
                const Divider(height: 1, indent: 16),
                _VersionRow(
                  text: 'Build',
                  value: _AppVersion.build,
                  labelColor: primary,
                  valueColor: muted,
                ),
                const Divider(height: 1, indent: 16),
                _VersionRow(
                  text: 'Flutter',
                  value: _AppVersion.flutter,
                  labelColor: primary,
                  valueColor: muted,
                ),
              ],
            ),

            const SizedBox(height: 24),
            _InfoCard(
              card: card,
              border: border,
              ink: ink,
              muted: muted,
              primary: primary,
              isDark: isDark,
              child: [
                _VersionRow(
                  text: 'Privacy',
                  value: 'Your data stays on your device',
                  labelColor: primary,
                  valueColor: muted,
                ),
                const Divider(height: 1, indent: 16),
                _VersionRow(
                  text: 'License',
                  value: 'Companion app for personal finance',
                  labelColor: primary,
                  valueColor: muted,
                ),
                const Divider(height: 1, indent: 16),
                _VersionRow(
                  text: 'Built with',
                  value: 'Flutter & Material Design 3',
                  labelColor: primary,
                  valueColor: muted,
                ),
              ],
            ),

            const SizedBox(height: 24),
            Center(
              child: Text(
                'Made with care',
                style: TextStyle(
                  fontSize: 12,
                  color: muted,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Section card used on the About page.
class _InfoCard extends StatelessWidget {
  final List<Widget> child;
  final Color card;
  final Color border;
  final Color ink;
  final Color muted;
  final Color primary;
  final bool isDark;

  const _InfoCard({
    required this.child,
    required this.card,
    required this.border,
    required this.ink,
    required this.muted,
    required this.primary,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: child,
      ),
    );
  }
}

/// Icon, title and subtitle header for an info card.
class _Header extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color primary;
  final Color ink;

  const _Header({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.primary,
    required this.ink,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: primary.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: primary, size: 21),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: ink,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 12,
                  color: primary.withValues(alpha: 0.8),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// One metadata row: bold label plus muted value on the right.
class _VersionRow extends StatelessWidget {
  final String text;
  final String value;
  final Color labelColor;
  final Color valueColor;

  const _VersionRow({
    required this.text,
    required this.value,
    required this.labelColor,
    required this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Text(
            text,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: labelColor,
            ),
          ),
          const Spacer(),
          Text(
            value,
            style: TextStyle(
              fontSize: 13,
              color: valueColor,
            ),
          ),
        ],
      ),
    );
  }
}

/// Stable metadata values, pulled from pubspec.yaml + flutter runtime.
class _AppVersion {
  static final version = _envVersion ?? '1.0.0';
  static final build = _envBuild ?? '1';
  static final flutter = _flutterRuntime ?? 'Flutter runtime';

  static final _envVersion = bool.hasEnvironment('DARGV_FLUTTER_PROJECT_VERSION')
      ? String.fromEnvironment('DARGV_FLUTTER_PROJECT_VERSION')
      : null;

  static final _envBuild = bool.hasEnvironment('DARGV_FLUTTER_PROJECT_FLAVOR')
      ? String.fromEnvironment('DARGV_FLUTTER_PROJECT_FLAVOR')
      : null;

  static String? get _flutterRuntime {
    try {
      final runtime = String.fromEnvironment('FLUTTER_RUNTIME_VERSION');
      if (runtime.isNotEmpty) return 'Flutter $runtime';
    } catch (_) {
      // ignore
    }

    return null;
  }
}
