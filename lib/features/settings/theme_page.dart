import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../providers/theme_provider.dart';

class ThemePage extends ConsumerWidget {
  const ThemePage({super.key});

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

    final selectedTheme = ref.watch(themeModeProvider).when(
      data: (mode) => mode,
      loading: () => ThemeMode.system,
      error: (_, __) => ThemeMode.system,
    );

    Future<void> select(ThemeMode mode) async {
      if (mode == selectedTheme) return;
      await ref.read(themeModeProvider.notifier).setThemeMode(mode);
    }

    return Scaffold(
      backgroundColor: surface,
      appBar: AppBar(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        iconTheme: IconThemeData(color: ink),
        title: const Text('Theme'),
        centerTitle: true,
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            Container(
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
              child: Column(
                children: [
                  _ThemeOptionTile(
                    icon: Icons.brightness_auto_rounded,
                    title: 'System default',
                    subtitle: 'Follow your device settings',
                    selected: selectedTheme == ThemeMode.system,
                    ink: ink,
                    muted: muted,
                    primary: primary,
                    isDark: isDark,
                    onTap: () => select(ThemeMode.system),
                  ),
                  Divider(
                    height: 1,
                    thickness: 1,
                    indent: 74,
                    color: border,
                  ),
                  _ThemeOptionTile(
                    icon: Icons.light_mode_outlined,
                    title: 'Light',
                    subtitle: 'Always use the light theme',
                    selected: selectedTheme == ThemeMode.light,
                    ink: ink,
                    muted: muted,
                    primary: primary,
                    isDark: isDark,
                    onTap: () => select(ThemeMode.light),
                  ),
                  Divider(
                    height: 1,
                    thickness: 1,
                    indent: 74,
                    color: border,
                  ),
                  _ThemeOptionTile(
                    icon: Icons.dark_mode_outlined,
                    title: 'Dark',
                    subtitle: 'Always use the dark theme',
                    selected: selectedTheme == ThemeMode.dark,
                    ink: ink,
                    muted: muted,
                    primary: primary,
                    isDark: isDark,
                    onTap: () => select(ThemeMode.dark),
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

class _ThemeOptionTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final Color ink;
  final Color muted;
  final Color primary;
  final bool isDark;
  final VoidCallback onTap;

  const _ThemeOptionTile({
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