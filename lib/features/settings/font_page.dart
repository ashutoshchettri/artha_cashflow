import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_app_bar.dart';
import '../../providers/font_provider.dart';

/// Scalloped "cookie" shape used for badges (Material 3 Expressive look).
const _scallop = StarBorder(
  points: 8,
  innerRadiusRatio: 0.88,
  pointRounding: 0.5,
  valleyRounding: 0.5,
);

class FontPage extends ConsumerWidget {
  const FontPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final muted = scheme.onSurfaceVariant;

    final selectedFont = ref
        .watch(fontProvider)
        .when(
      data: (font) => font,
      loading: () => AppFont.systemDefault,
      error: (_, _) => AppFont.systemDefault,
    );

    Future<void> selectFont(AppFont font) async {
      if (font == selectedFont) return;
      await ref.read(fontProvider.notifier).setFont(font);
    }

    final fonts = AppFont.values;

    Widget cardFor(AppFont font) => _FontCard(
      font: font,
      selected: font == selectedFont,
      onTap: () => selectFont(font),
    );

    return Scaffold(
      backgroundColor: scheme.surface,
      appBar: const AppAppBar(title: 'Font'),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            // ── Headline ────────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Find your type.',
                    style: theme.textTheme.displaySmall?.copyWith(
                      color: scheme.primary,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -1,
                      height: 1.1,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'A fresh look, in every letter.',
                    style: theme.textTheme.bodyLarge?.copyWith(color: muted),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // ── Current font hero ───────────────────────────────────────
            _CurrentFontCard(font: selectedFont),

            const SizedBox(height: 28),

            // ── Grid of fonts ───────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Text(
                '${fonts.length} fonts',
                style: theme.textTheme.titleSmall?.copyWith(color: muted),
              ),
            ),
            const SizedBox(height: 12),
            for (int i = 0; i < fonts.length; i += 2) ...[
              if (i != 0) const SizedBox(height: 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: cardFor(fonts[i])),
                  const SizedBox(width: 10),
                  Expanded(
                    child: i + 1 < fonts.length
                        ? cardFor(fonts[i + 1])
                        : const SizedBox.shrink(),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────
// Font previews
// ─────────────────────────────────────────────────────────────────────────

/// Font-family name used to preview each font.
///
/// These must match the `family:` names declared under `fonts:` in your
/// pubspec.yaml. If a name doesn't match, Flutter silently falls back to the
/// default font, so the preview just looks the same as System.
String? _previewFamily(AppFont font) {
  return switch (font) {
    AppFont.systemDefault => null,
    AppFont.Marope => 'Marope',
    AppFont.FFCocon => 'FFCocon',
    AppFont.GoogleSans => 'GoogleSans',
    AppFont.GoogleSansRounded => 'GoogleSansRounded',
    AppFont.Montserrat => 'Montserrat',
    AppFont.PlusJakartaSans => 'PlusJakartaSans',
    AppFont.Poppins => 'Poppins',
    AppFont.SpaceGrotesk => 'SpaceGrotesk',
    AppFont.WorkSans => 'WorkSans',
  };
}

TextStyle _previewStyle(AppFont font, {required double size, Color? color}) {
  return TextStyle(
    fontFamily: _previewFamily(font),
    fontSize: size,
    fontWeight: FontWeight.w500,
    height: 1.1,
    color: color,
  );
}

class _CurrentFontCard extends StatelessWidget {
  final AppFont font;

  const _CurrentFontCard({required this.font});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final m3e = M3ETheme.of(context);
    final onContainer = scheme.onTertiaryContainer;

    return M3ECard(
      variant: M3ECardVariant.filled,
      color: scheme.tertiaryContainer,
      expanded: true,
      borderRadius: const BorderRadius.all(Radius.circular(36)),
      padding: const EdgeInsets.all(24),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Current font',
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: onContainer.withValues(alpha: 0.8),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  font.label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: m3e.typography.emphasized.headlineSmall.copyWith(
                    color: onContainer,
                    fontSize: 28,
                    letterSpacing: -0.4,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            width: 104,
            height: 104,
            decoration: ShapeDecoration(
              color: scheme.tertiary.withValues(alpha: 0.22),
              shape: _scallop,
            ),
            alignment: Alignment.center,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              child: Text(
                'Aa',
                key: ValueKey(font),
                style: _previewStyle(font, size: 46, color: onContainer),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FontCard extends StatelessWidget {
  final AppFont font;
  final bool selected;
  final VoidCallback onTap;

  const _FontCard({
    required this.font,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final radius = BorderRadius.circular(32);

    final tileColor = selected
        ? scheme.primaryContainer
        : scheme.surfaceContainerHighest;
    final glyphColor = selected
        ? scheme.onPrimaryContainer
        : scheme.onSurfaceVariant;

    final status = selected
        ? 'Active'
        : font == AppFont.systemDefault
        ? 'System font'
        : 'Bundled';

    return Semantics(
      button: true,
      selected: selected,
      label: font.label,
      child: Material(
        color: scheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(borderRadius: radius),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  height: 108,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: tileColor,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    'Aa',
                    style: _previewStyle(font, size: 46, color: glyphColor),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 12, 8, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        font.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: scheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        status,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: selected
                              ? scheme.primary
                              : scheme.onSurfaceVariant,
                          fontWeight: selected
                              ? FontWeight.w700
                              : FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}