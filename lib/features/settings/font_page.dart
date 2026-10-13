import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_app_bar.dart';
import '../../providers/font_provider.dart';

class FontPage extends ConsumerWidget {
  const FontPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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

    final selectedFont = ref.watch(fontProvider).when(
          data: (font) => font,
          loading: () => AppFont.custom,
          error: (_, _) => AppFont.custom,
        );

    Future<void> selectFont(AppFont font) async {
      if (font == selectedFont) return;
      await ref.read(fontProvider.notifier).setFont(font);
    }

    return Scaffold(
      backgroundColor: surface,
      appBar: const AppAppBar(title: 'Font'),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            _SectionLabel(title: 'Font family', color: primary),
            _Card(
              card: card,
              border: border,
              isDark: isDark,
              child: Column(
                children: [
                  for (final font in AppFont.values)
                    _FontOptionTile(
                      icon: _fontIcon(font),
                      title: font.label,
                      subtitle: font == AppFont.systemDefault
                          ? 'Use the device’s default system font'
                          : 'Bundled font applied across the whole app',
                      selected: selectedFont == font,
                      ink: ink,
                      muted: muted,
                      primary: primary,
                      isDark: isDark,
                      onTap: () => selectFont(font),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String title;
  final Color color;

  const _SectionLabel({required this.title, required this.color});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 10),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  final Widget child;
  final Color card;
  final Color border;
  final bool isDark;

  const _Card({
    required this.child,
    required this.card,
    required this.border,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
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
      clipBehavior: Clip.antiAlias,
      child: child,
    );
  }
}

class _FontOptionTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final Color ink;
  final Color muted;
  final Color primary;
  final bool isDark;
  final VoidCallback onTap;

  const _FontOptionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.ink,
    required this.muted,
    required this.primary,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected
          ? primary.withValues(alpha: isDark ? 0.10 : 0.05)
          : Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: 18,
            vertical: 14,
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: primary.withValues(
                    alpha: isDark ? 0.20 : 0.10,
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  color: primary,
                  size: 21,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: ink,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 12,
                        color: muted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _SelectionIndicator(
                selected: selected,
                primary: primary,
                muted: muted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SelectionIndicator extends StatelessWidget {
  final bool selected;
  final Color primary;
  final Color muted;

  const _SelectionIndicator({
    required this.selected,
    required this.primary,
    required this.muted,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: selected ? primary : Colors.transparent,
        border: Border.all(
          color: selected ? primary : muted.withValues(alpha: 0.5),
          width: 2,
        ),
      ),
      child: selected
          ? const Icon(
              Icons.check_rounded,
              size: 14,
              color: Colors.white,
            )
          : null,
    );
  }
}

IconData _fontIcon(AppFont font) {
  return switch (font) {
        AppFont.systemDefault => Icons.device_hub_rounded,
        AppFont.custom => Icons.text_fields_rounded,
        AppFont.Marope => Icons.style_rounded,
        AppFont.FFCocon => Icons.style_rounded,
        AppFont.GoogleSans => Icons.style_rounded,
        AppFont.GoogleSansRounded => Icons.style_rounded,
        AppFont.Montserrat => Icons.style_rounded,
        AppFont.PlusJakartaSans => Icons.style_rounded,
        AppFont.Poppins => Icons.style_rounded,
        AppFont.SpaceGrotesk => Icons.style_rounded,
        AppFont.WorkSans => Icons.style_rounded,
      };
}
