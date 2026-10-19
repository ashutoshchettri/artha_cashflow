import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_app_bar.dart';
import '../../providers/theme_provider.dart';

class ThemePage extends ConsumerWidget {
  const ThemePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    final surface = scheme.surface;
    final card = scheme.surfaceContainerLow;
    final ink = scheme.onSurface;
    final muted = scheme.onSurfaceVariant;
    final primary = scheme.primary;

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

    return Scaffold(
      backgroundColor: surface,
      appBar: const AppAppBar(title: 'Theme'),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            _SectionLabel(title: 'Material You', color: primary),
            _Card(
              card: card,
              child: Column(
                children: [
                  _ThemeOptionTile(
                    icon: Icons.wallpaper_rounded,
                    title: 'Wallpaper colours',
                    subtitle: materialYouEnabled
                        ? 'On · colours are taken from your wallpaper'
                        : materialYouSupported
                        ? 'Match Artha to your wallpaper'
                        : 'Not available on this device',
                    selected: materialYouEnabled,
                    ink: ink,
                    muted: muted,
                    primary: primary,
                    isDark: isDark,
                    trailing: Switch.adaptive(
                      value: materialYouEnabled,
                      onChanged: materialYouSupported || materialYouEnabled
                          ? setMaterialYou
                          : null,
                    ),
                    onTap: materialYouSupported || materialYouEnabled
                        ? () => setMaterialYou(!materialYouEnabled)
                        : null,
                  ),
                  if (materialYouEnabled) ...[
                    const _TileDivider(),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 14, 18, 16),
                      child: Text(
                        'Wallpaper colours replace the accent colour and the '
                        'dark background palette while Material You is on.',
                        style: TextStyle(
                          fontSize: 12,
                          height: 1.4,
                          color: muted,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(height: 24),
            _SectionLabel(title: 'Appearance', color: primary),
            _Card(
              card: card,
              child: Column(
                children: [
                  _ThemeOptionTile(
                    icon: Icons.brightness_auto_rounded,
                    title: 'System default',
                    subtitle: 'Follow your device settings',
                    subtitle2: 'Light, dark and background palette are still applied on top',
                    selected: selectedTheme == ThemeMode.system,
                    ink: ink,
                    muted: muted,
                    primary: primary,
                    isDark: isDark,
                    onTap: () => selectThemeMode(ThemeMode.system),
                  ),
                  const _TileDivider(),
                  _ThemeOptionTile(
                    icon: Icons.light_mode_outlined,
                    title: 'Light',
                    subtitle: 'Always use the light theme',
                    selected: selectedTheme == ThemeMode.light,
                    ink: ink,
                    muted: muted,
                    primary: primary,
                    isDark: isDark,
                    onTap: () => selectThemeMode(ThemeMode.light),
                  ),
                  const _TileDivider(),
                  _ThemeOptionTile(
                    icon: Icons.dark_mode_outlined,
                    title: 'Dark',
                    subtitle: 'Always use the dark theme',
                    selected: selectedTheme == ThemeMode.dark,
                    ink: ink,
                    muted: muted,
                    primary: primary,
                    isDark: isDark,
                    onTap: () => selectThemeMode(ThemeMode.dark),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),
            _SectionLabel(title: 'Background palette', color: primary),
            IgnorePointer(
              ignoring: materialYouEnabled,
              child: Opacity(
                opacity: materialYouEnabled ? 0.5 : 1,
                child: _Card(
                  card: card,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(18, 18, 18, 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Pick the dark surface background used by cards, '
                          'dialogs and the scaffold. Palettes are only applied '
                          'in dark mode; light mode keeps the default light '
                          'background.',
                          style: TextStyle(
                            fontSize: 12,
                            height: 1.4,
                            color: muted,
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
            ),

            const SizedBox(height: 24),
            _SectionLabel(title: 'Accent colour', color: primary),
            IgnorePointer(
              ignoring: materialYouEnabled,
              child: Opacity(
                opacity: materialYouEnabled ? 0.5 : 1,
                child: _Card(
                  card: card,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(18, 18, 18, 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Pick a colour for buttons, highlights and charts. '
                          'The whole app updates instantly.',
                          style: TextStyle(
                            fontSize: 12,
                            height: 1.4,
                            color: muted,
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
                        const SizedBox(height: 18),
                        const Divider(height: 1),
                        const SizedBox(height: 6),
                        Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap: openCustomPicker,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              child: Row(
                                children: [
                                  Container(
                                    width: 30,
                                    height: 30,
                                    decoration: BoxDecoration(
                                      color: accentColor,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: Colors.black.withValues(
                                          alpha: 0.08,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Custom colour',
                                          style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w600,
                                            color: ink,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          isPreset
                                              ? 'Choose your own colour'
                                              : 'Using #${_toHex(accentColor)}',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: muted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Icon(
                                    Icons.tune_rounded,
                                    color: primary,
                                    size: 20,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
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

  const _Card({required this.child, required this.card});

  @override
  Widget build(BuildContext context) {
    return M3ECard(
      variant: M3ECardVariant.filled,
      color: card,
      expanded: true,
      borderRadius: AppShapes.extraLargeRadius,
      padding: EdgeInsets.zero,
      child: child,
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

class _ThemeOptionTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String? subtitle2;
  final bool selected;
  final Color ink;
  final Color muted;
  final Color primary;
  final bool isDark;
  final VoidCallback? onTap;
  final Widget? trailing;

  const _ThemeOptionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.subtitle2,
    required this.selected,
    required this.ink,
    required this.muted,
    required this.primary,
    required this.isDark,
    this.onTap,
    this.trailing,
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
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: primary.withValues(alpha: isDark ? 0.20 : 0.10),
                  borderRadius: AppShapes.smallRadius,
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
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: ink,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: TextStyle(fontSize: 12, color: muted),
                    ),
                    if (subtitle2 != null) ...[
                      const SizedBox(height: 1),
                      Text(
                        subtitle2!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          color: muted.withValues(alpha: 0.7),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              trailing ??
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

class _TileDivider extends StatelessWidget {
  const _TileDivider();

  @override
  Widget build(BuildContext context) {
    return const Divider(height: 1, thickness: 1, indent: 74);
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
          ? Icon(
              Icons.check_rounded,
              size: 14,
              color: Theme.of(context).colorScheme.onPrimary,
            )
          : null,
    );
  }
}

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
                width: 84,
                height: 84,
                decoration: BoxDecoration(
                  color: _color,
                  shape: BoxShape.circle,
                  border: Border.all(color: scheme.outlineVariant),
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
