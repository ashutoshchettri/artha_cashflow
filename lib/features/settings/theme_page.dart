import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_app_bar.dart';
import '../../providers/theme_provider.dart';

/// Scalloped "cookie" shape used for badges (Material 3 Expressive look).
const _scallop = StarBorder(
  points: 8,
  innerRadiusRatio: 0.88,
  pointRounding: 0.5,
  valleyRounding: 0.5,
);

class ThemePage extends ConsumerWidget {
  const ThemePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final muted = scheme.onSurfaceVariant;

    final selectedTheme = ref
        .watch(themeModeProvider)
        .when(
      data: (mode) => mode,
      loading: () => ThemeMode.system,
      error: (_, _) => ThemeMode.system,
    );

    final selectedPalette = ref
        .watch(backgroundPaletteProvider)
        .when(
      data: (p) => p,
      loading: () => BackgroundPalette.system,
      error: (_, _) => BackgroundPalette.system,
    );

    final accentColor =
        ref.watch(accentColorProvider).value ?? AppColors.primary;
    final isPreset = AppColors.accentPresets.contains(accentColor);

    final materialYouEnabled =
        ref.watch(materialYouEnabledProvider).value ?? false;
    final materialYouColors = ref.watch(materialYouColorsProvider);
    final materialYouSupported = materialYouColors.value != null;

    Future<void> selectThemeMode(ThemeMode mode) async {
      if (mode == selectedTheme) return;
      await ref.read(themeModeProvider.notifier).setThemeMode(mode);
    }

    Future<void> selectPalette(BackgroundPalette palette) async {
      if (palette == selectedPalette) return;
      await ref
          .read(backgroundPaletteProvider.notifier)
          .setBackgroundPalette(palette);
    }

    Future<void> selectAccent(Color color) =>
        ref.read(accentColorProvider.notifier).setAccentColor(color);

    Future<void> setMaterialYou(bool enabled) async {
      if (enabled && !materialYouSupported) return;

      await ref.read(materialYouEnabledProvider.notifier).setEnabled(enabled);
    }

    Future<void> openCustomPicker() async {
      final picked = await showDialog<Color>(
        context: context,
        builder: (_) => _CustomColorDialog(initial: accentColor),
      );

      if (picked != null) {
        await selectAccent(picked);
      }
    }

    final modeLabel = switch (selectedTheme) {
      ThemeMode.light => 'Light',
      ThemeMode.dark => 'Dark',
      ThemeMode.system => 'System',
    };

    final canToggleMaterialYou = materialYouSupported || materialYouEnabled;

    return Scaffold(
      backgroundColor: scheme.surface,
      appBar: const AppAppBar(title: 'Theme'),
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
                    'Pick your look.',
                    style: theme.textTheme.displaySmall?.copyWith(
                      color: scheme.primary,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -1,
                      height: 1.1,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Light, dark and every colour in between.',
                    style: theme.textTheme.bodyLarge?.copyWith(color: muted),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // ── Live preview hero ───────────────────────────────────────
            _PreviewCard(
              modeLabel: modeLabel,
              accentLabel: materialYouEnabled
                  ? 'Wallpaper colours'
                  : '#${_toHex(accentColor)} accent',
              paletteLabel: selectedPalette.label,
            ),

            const SizedBox(height: 28),

            // ── Material You ────────────────────────────────────────────
            const _SectionLabel(title: 'Material You'),
            const SizedBox(height: 10),
            _Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  InkWell(
                    onTap: canToggleMaterialYou
                        ? () => setMaterialYou(!materialYouEnabled)
                        : null,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                      child: Row(
                        children: [
                          _ScallopBadge(
                            icon: Icons.wallpaper_rounded,
                            accent: scheme.primary,
                            size: 46,
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Wallpaper colours',
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  materialYouEnabled
                                      ? 'On · colours are taken from your wallpaper'
                                      : materialYouSupported
                                      ? 'Match Artha to your wallpaper'
                                      : 'Not available on this device',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Switch.adaptive(
                            value: materialYouEnabled,
                            onChanged: canToggleMaterialYou
                                ? setMaterialYou
                                : null,
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (materialYouEnabled)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 0, 18, 16),
                      child: Text(
                        'Wallpaper colours replace the accent colour and the '
                            'dark background palette while Material You is on.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: muted,
                          height: 1.4,
                        ),
                      ),
                    ),
                ],
              ),
            ),

            const SizedBox(height: 28),

            // ── Appearance ──────────────────────────────────────────────
            const _SectionLabel(title: 'Appearance'),
            const SizedBox(height: 10),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: _ModeCard(
                      icon: Icons.brightness_auto_rounded,
                      label: 'System',
                      selected: selectedTheme == ThemeMode.system,
                      onTap: () => selectThemeMode(ThemeMode.system),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _ModeCard(
                      icon: Icons.light_mode_outlined,
                      label: 'Light',
                      selected: selectedTheme == ThemeMode.light,
                      onTap: () => selectThemeMode(ThemeMode.light),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _ModeCard(
                      icon: Icons.dark_mode_outlined,
                      label: 'Dark',
                      selected: selectedTheme == ThemeMode.dark,
                      onTap: () => selectThemeMode(ThemeMode.dark),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Text(
                'System follows your device settings. The background palette '
                    'still applies on top in dark mode.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: muted,
                  height: 1.4,
                ),
              ),
            ),

            const SizedBox(height: 28),

            // ── Background palette ──────────────────────────────────────
            const _SectionLabel(title: 'Background palette'),
            const SizedBox(height: 10),
            _Dimmable(
              dimmed: materialYouEnabled,
              child: _Panel(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Pick the dark surface background used by cards, '
                            'dialogs and the scaffold. Palettes are only applied '
                            'in dark mode; light mode keeps the default light '
                            'background.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: muted,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Wrap(
                        spacing: 14,
                        runSpacing: 14,
                        children: [
                          for (final palette in BackgroundPalette.values)
                            _PaletteSwatch(
                              key: ValueKey('palette-${palette.name}'),
                              palette: palette,
                              selected: selectedPalette == palette,
                              isDark: isDark,
                              onTap: () => selectPalette(palette),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),

            const SizedBox(height: 28),

            // ── Accent colour ───────────────────────────────────────────
            const _SectionLabel(title: 'Accent colour'),
            const SizedBox(height: 10),
            _Dimmable(
              dimmed: materialYouEnabled,
              child: _Panel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Pick a colour for buttons, highlights and charts. '
                                'The whole app updates instantly.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: muted,
                              height: 1.4,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Wrap(
                            spacing: 14,
                            runSpacing: 14,
                            children: [
                              for (final color in AppColors.accentPresets)
                                _ColorSwatch(
                                  key: ValueKey('accent-${color.toARGB32()}'),
                                  color: color,
                                  selected: accentColor == color,
                                  onTap: () => selectAccent(color),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Divider(
                      height: 1,
                      color: scheme.outlineVariant.withValues(alpha: 0.5),
                    ),
                    InkWell(
                      onTap: openCustomPicker,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 46,
                              height: 46,
                              decoration: ShapeDecoration(
                                color: accentColor,
                                shape: _scallop,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Custom colour',
                                    style: theme.textTheme.titleMedium
                                        ?.copyWith(fontWeight: FontWeight.w600),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    isPreset
                                        ? 'Choose your own colour'
                                        : 'Using #${_toHex(accentColor)}',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: muted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Icon(
                              Icons.tune_rounded,
                              color: scheme.primary,
                              size: 22,
                            ),
                          ],
                        ),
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

// ─────────────────────────────────────────────────────────────────────────
// Building blocks
// ─────────────────────────────────────────────────────────────────────────

class _SectionLabel extends StatelessWidget {
  final String title;

  const _SectionLabel({required this.title});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final m3e = M3ETheme.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Text(
        title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: m3e.typography.emphasized.titleSmall.copyWith(
          color: scheme.primary,
        ),
      ),
    );
  }
}

/// Rounded surface container used for each group.
class _Panel extends StatelessWidget {
  final Widget child;

  const _Panel({required this.child});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Theme.of(context).colorScheme.surfaceContainerHigh,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      clipBehavior: Clip.antiAlias,
      child: child,
    );
  }
}

/// Fades and disables its child (used when Material You overrides colours).
class _Dimmable extends StatelessWidget {
  final bool dimmed;
  final Widget child;

  const _Dimmable({required this.dimmed, required this.child});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      ignoring: dimmed,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 200),
        opacity: dimmed ? 0.45 : 1,
        child: child,
      ),
    );
  }
}

class _ScallopBadge extends StatelessWidget {
  final IconData icon;
  final Color accent;
  final double size;

  const _ScallopBadge({
    required this.icon,
    required this.accent,
    required this.size,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      width: size,
      height: size,
      decoration: ShapeDecoration(
        color: accent.withValues(alpha: isDark ? 0.24 : 0.14),
        shape: _scallop,
      ),
      alignment: Alignment.center,
      child: Icon(icon, size: size * 0.46, color: accent),
    );
  }
}

/// Live preview of the current theme, mirroring the "Current font" card idea.
class _PreviewCard extends StatelessWidget {
  final String modeLabel;
  final String accentLabel;
  final String paletteLabel;

  const _PreviewCard({
    required this.modeLabel,
    required this.accentLabel,
    required this.paletteLabel,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final m3e = M3ETheme.of(context);
    final onContainer = scheme.onPrimaryContainer;

    return M3ECard(
      variant: M3ECardVariant.filled,
      color: scheme.primaryContainer,
      expanded: true,
      borderRadius: const BorderRadius.all(Radius.circular(36)),
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Current theme',
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: onContainer.withValues(alpha: 0.8),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      modeLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: m3e.typography.emphasized.headlineSmall.copyWith(
                        color: onContainer,
                        fontSize: 32,
                        letterSpacing: -0.6,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      accentLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: onContainer.withValues(alpha: 0.78),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Container(
                width: 92,
                height: 92,
                decoration: ShapeDecoration(
                  color: scheme.primary,
                  shape: _scallop,
                ),
                alignment: Alignment.center,
                child: Text(
                  'Aa',
                  style: theme.textTheme.headlineMedium?.copyWith(
                    color: scheme.onPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: onContainer.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.layers_outlined, size: 15, color: onContainer),
                const SizedBox(width: 6),
                Text(
                  paletteLabel,
                  style: m3e.typography.emphasized.labelSmall.copyWith(
                    color: onContainer,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// One of the three Light / Dark / System choices.
class _ModeCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _ModeCard({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final radius = BorderRadius.circular(28);

    final bg = selected ? scheme.primaryContainer : scheme.surfaceContainerHigh;
    final fg = selected ? scheme.onPrimaryContainer : scheme.onSurface;

    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(color: bg, borderRadius: radius),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onTap,
            borderRadius: radius,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 8),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    width: 48,
                    height: 48,
                    decoration: ShapeDecoration(
                      color: selected
                          ? scheme.primary
                          : scheme.primary.withValues(
                        alpha: isDark ? 0.24 : 0.14,
                      ),
                      shape: _scallop,
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      selected ? Icons.check_rounded : icon,
                      size: 22,
                      color: selected ? scheme.onPrimary : scheme.primary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: fg,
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

/// A circular colour chip with a check mark when selected.
class _ColorSwatch extends StatelessWidget {
  final Color color;
  final bool selected;
  final VoidCallback? onTap;

  const _ColorSwatch({
    super.key,
    required this.color,
    required this.selected,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final checkColor = color.computeLuminance() > 0.5
        ? Colors.black
        : Colors.white;
    const size = 40.0;

    return Semantics(
      button: onTap != null,
      selected: selected,
      label: 'Accent colour',
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          width: size + (selected ? 8 : 0),
          height: size + (selected ? 8 : 0),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: selected ? scheme.onSurface : Colors.transparent,
              width: 2,
            ),
          ),
          child: Center(
            child: Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.black.withValues(alpha: 0.08)),
              ),
              child: selected
                  ? Icon(
                Icons.check_rounded,
                size: size * 0.5,
                color: checkColor,
              )
                  : null,
            ),
          ),
        ),
      ),
    );
  }
}

/// A preview chip for a dark background palette. The middle square shows the
/// brightest of the five surface tiers, so the user can compare card surfaces
/// directly.
class _PaletteSwatch extends StatelessWidget {
  final BackgroundPalette palette;
  final bool selected;
  final bool isDark;
  final VoidCallback onTap;

  const _PaletteSwatch({
    super.key,
    required this.palette,
    required this.selected,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final labelColor = palette.darkSurfaces[0].computeLuminance() > 0.2
        ? AppColors.inkLight
        : AppColors.inkDark;

    final checkColor = labelColor.computeLuminance() > 0.5
        ? Colors.black
        : Colors.white;
    const size = 40.0;

    return Semantics(
      button: true,
      selected: selected,
      label: palette.label,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          width: size + (selected ? 8 : 0),
          height: size + (selected ? 8 : 0),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: selected ? scheme.onSurface : Colors.transparent,
              width: 2,
            ),
          ),
          child: Center(
            child: SizedBox(
              width: size,
              height: size,
              child: Stack(
                children: [
                  // Two surface tiers so the chip is never fully flat.
                  Container(
                    width: size,
                    height: size,
                    decoration: BoxDecoration(
                      color: isDark
                          ? palette.darkSurfaces[4]
                          : palette.lightSurface(),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isDark
                            ? palette.outline().withValues(alpha: 0.6)
                            : Colors.transparent,
                        width: 1,
                      ),
                    ),
                  ),
                  Center(
                    child: Container(
                      width: size * 0.55,
                      height: size * 0.55,
                      decoration: BoxDecoration(
                        color: isDark
                            ? palette.darkSurfaces[2]
                            : palette.lightSurface(),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isDark
                              ? palette.outline().withValues(alpha: 0.6)
                              : scheme.outline.withValues(alpha: 0.4),
                          width: 1,
                        ),
                      ),
                    ),
                  ),
                  if (selected)
                    Positioned(
                      top: size * 0.5 - size * 0.14,
                      left: size * 0.5 - size * 0.14,
                      child: Icon(
                        Icons.check_rounded,
                        size: size * 0.28,
                        color: checkColor,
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

// ─────────────────────────────────────────────────────────────────────────
// Custom colour dialog (unchanged behaviour)
// ─────────────────────────────────────────────────────────────────────────

/// A simple HSV picker with a hex field, so the user can dial in any colour.
class _CustomColorDialog extends StatefulWidget {
  final Color initial;

  const _CustomColorDialog({required this.initial});

  @override
  State<_CustomColorDialog> createState() => _CustomColorDialogState();
}

class _CustomColorDialogState extends State<_CustomColorDialog> {
  late HSVColor _hsv;
  late final TextEditingController _hexController;
  String? _hexError;

  @override
  void initState() {
    super.initState();
    _hsv = HSVColor.fromColor(widget.initial);
    _hexController = TextEditingController(text: _toHex(_hsv.toColor()));
  }

  @override
  void dispose() {
    _hexController.dispose();
    super.dispose();
  }

  Color get _color => _hsv.toColor();

  void _updateHsv(HSVColor value) {
    setState(() {
      _hsv = value;
      _hexError = null;
      _hexController.text = _toHex(value.toColor());
    });
  }

  void _applyHex(String input) {
    final parsed = _parseHex(input);

    if (parsed == null) {
      setState(() => _hexError = 'Use a hex value like 1A73E8.');
      return;
    }

    _updateHsv(HSVColor.fromColor(parsed));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return AlertDialog(
      title: const Text('Custom colour'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 92,
                height: 92,
                decoration: ShapeDecoration(
                  color: _color,
                  shape: _scallop.copyWith(
                    side: BorderSide(color: scheme.outlineVariant),
                  ),
                ),
                alignment: Alignment.center,
                child: Text(
                  '#${_toHex(_color)}',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: _color.computeLuminance() > 0.5
                        ? Colors.black
                        : Colors.white,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
            _Slider(
              label: 'Hue',
              value: _hsv.hue,
              max: 360,
              color: _color,
              onChanged: (v) => _updateHsv(_hsv.withHue(v)),
            ),
            _Slider(
              label: 'Saturation',
              value: _hsv.saturation,
              max: 1,
              color: _color,
              onChanged: (v) => _updateHsv(_hsv.withSaturation(v)),
            ),
            _Slider(
              label: 'Brightness',
              value: _hsv.value,
              max: 1,
              color: _color,
              onChanged: (v) => _updateHsv(_hsv.withValue(v)),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _hexController,
              textCapitalization: TextCapitalization.characters,
              decoration: InputDecoration(
                labelText: 'Hex',
                prefixText: '# ',
                border: const OutlineInputBorder(),
                errorText: _hexError,
              ),
              onSubmitted: _applyHex,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_color),
          child: const Text('Apply'),
        ),
      ],
    );
  }
}

class _Slider extends StatelessWidget {
  final String label;
  final double value;
  final double max;
  final Color color;
  final ValueChanged<double> onChanged;

  const _Slider({
    required this.label,
    required this.value,
    required this.max,
    required this.color,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 82,
          child: Text(label, style: const TextStyle(fontSize: 12)),
        ),
        Expanded(
          child: Slider(
            value: value.clamp(0, max).toDouble(),
            max: max,
            activeColor: color,
            onChanged: onChanged,
          ),
        ),
        SizedBox(
          width: 40,
          child: Text(
            max > 1 ? value.round().toString() : value.toStringAsFixed(2),
            textAlign: TextAlign.end,
            style: const TextStyle(fontSize: 12),
          ),
        ),
      ],
    );
  }
}

String _toHex(Color color) {
  final argb = color.toARGB32();
  return argb.toRadixString(16).padLeft(8, '0').substring(2).toUpperCase();
}

Color? _parseHex(String input) {
  var value = input.trim().replaceFirst('#', '').replaceAll(' ', '');

  if (value.isEmpty) return null;

  if (value.length == 3) {
    value = value.split('').map((c) => '$c$c').join();
  }

  if (value.length == 6) {
    value = 'FF$value';
  }

  if (value.length != 8) return null;

  final parsed = int.tryParse(value, radix: 16);

  return parsed == null ? null : Color(parsed);
}