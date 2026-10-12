import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/theme_provider.dart';
import 'backup_actions.dart';
import 'category_page.dart';
import 'app_lock_page.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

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

    final themeMode = ref.watch(themeModeProvider);

    final bottomInset = MediaQuery.of(context).padding.bottom;
    final navBarSpace = bottomInset + 58 + 20 + 24;

    return Scaffold(
      backgroundColor: surface,
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: EdgeInsets.fromLTRB(20, 16, 20, navBarSpace),
          children: [
            _header(ink: ink, muted: muted),
            const SizedBox(height: 28),
            _SettingsSection(
              title: 'Manage',
              card: card,
              border: border,
              primary: primary,
              isDark: isDark,
              children: [
                _SettingsTile(
                  icon: Icons.category_outlined,
                  title: 'Categories',
                  subtitle: 'Manage expense and income categories',
                  ink: ink,
                  muted: muted,
                  primary: primary,
                  isDark: isDark,
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const CategoryPage(),
                      ),
                    );
                  },
                ),
              ],
            ),
            const SizedBox(height: 24),
            _SettingsSection(
              title: 'Preferences',
              card: card,
              border: border,
              primary: primary,
              isDark: isDark,
              children: [
                _SettingsTile(
                  icon: Icons.palette_outlined,
                  title: 'Theme',
                  subtitle: themeMode.when(
                    data: (mode) => switch (mode) {
                      ThemeMode.light => 'Light',
                      ThemeMode.dark => 'Dark',
                      ThemeMode.system => 'System default',
                    },
                    loading: () => 'Loading...',
                    error: (_, __) => 'System default',
                  ),
                  ink: ink,
                  muted: muted,
                  primary: primary,
                  isDark: isDark,
                  onTap: () => _showThemeDialog(context),
                ),
                _SettingsTile(
                  icon: Icons.fingerprint_rounded,
                  title: 'App Lock',
                  subtitle: 'Protect Artha with device authentication',
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const AppLockPage(),
                      ),
                    );
                  },
                  ink: ink,
                  muted: muted,
                  primary: primary,
                  isDark: isDark,
                ),
              ],
            ),
            const SizedBox(height: 24),
            _SettingsSection(
              title: 'Data & Backup',
              card: card,
              border: border,
              primary: primary,
              isDark: isDark,
              children: [
                _SettingsTile(
                  icon: Icons.file_upload_outlined,
                  title: 'Export backup',
                  subtitle: 'Save or share a copy of your Artha data',
                  ink: ink,
                  muted: muted,
                  primary: primary,
                  isDark: isDark,
                  onTap: () => BackupActions.exportBackup(context, ref),
                ),
                _SettingsTile(
                  icon: Icons.restore_rounded,
                  title: 'Import backup',
                  subtitle: 'Restore your data from a JSON file',
                  ink: ink,
                  muted: muted,
                  primary: primary,
                  isDark: isDark,
                  onTap: () => BackupActions.importBackup(context, ref),
                ),
              ],
            ),
            const SizedBox(height: 24),
            _SettingsSection(
              title: 'App',
              card: card,
              border: border,
              primary: primary,
              isDark: isDark,
              children: [
                _SettingsTile(
                  icon: Icons.info_outline_rounded,
                  title: 'About Artha',
                  subtitle: 'Version and app information',
                  ink: ink,
                  muted: muted,
                  primary: primary,
                  isDark: isDark,
                  onTap: () {},
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _header({
    required Color ink,
    required Color muted,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Settings',
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
            color: ink,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          'Customize your Artha experience',
          style: TextStyle(
            fontSize: 13,
            color: muted,
          ),
        ),
      ],
    );
  }

  void _showThemeDialog(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (_) => const _ThemeDialog(),
    );
  }
}

class _ThemeDialog extends ConsumerWidget {
  const _ThemeDialog();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeState = ref.watch(themeModeProvider);

    final selectedTheme = themeState.when(
      data: (mode) => mode,
      loading: () => ThemeMode.system,
      error: (_, __) => ThemeMode.system,
    );

    Future<void> select(ThemeMode mode) async {
      await ref.read(themeModeProvider.notifier).setThemeMode(mode);

      if (context.mounted) {
        Navigator.of(context).pop();
      }
    }

    return AlertDialog(
      title: const Text(
        'Theme',
        style: TextStyle(fontWeight: FontWeight.w700),
      ),
      contentPadding: const EdgeInsets.fromLTRB(8, 8, 8, 12),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _ThemeOption(
            icon: Icons.brightness_auto_rounded,
            title: 'System',
            subtitle: 'Follow your device settings',
            value: ThemeMode.system,
            groupValue: selectedTheme,
            onChanged: select,
          ),
          _ThemeOption(
            icon: Icons.light_mode_outlined,
            title: 'Light',
            subtitle: 'Always use light theme',
            value: ThemeMode.light,
            groupValue: selectedTheme,
            onChanged: select,
          ),
          _ThemeOption(
            icon: Icons.dark_mode_outlined,
            title: 'Dark',
            subtitle: 'Always use dark theme',
            value: ThemeMode.dark,
            groupValue: selectedTheme,
            onChanged: select,
          ),
        ],
      ),
    );
  }
}

class _ThemeOption extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final ThemeMode value;
  final ThemeMode groupValue;
  final ValueChanged<ThemeMode> onChanged;

  const _ThemeOption({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.groupValue,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isSelected = value == groupValue;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Material(
      color: isSelected
          ? scheme.primary.withValues(alpha: isDark ? 0.18 : 0.08)
          : Colors.transparent,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: () => onChanged(value),
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 10,
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: scheme.primary.withValues(
                    alpha: isDark ? 0.20 : 0.12,
                  ),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(
                  icon,
                  color: scheme.primary,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Radio<ThemeMode>(
                value: value,
                groupValue: groupValue,
                activeColor: scheme.primary,
                onChanged: (newValue) {
                  if (newValue != null) onChanged(newValue);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SettingsSection extends StatelessWidget {
  final String title;
  final List<Widget> children;
  final Color card;
  final Color border;
  final Color primary;
  final bool isDark;

  const _SettingsSection({
    required this.title,
    required this.children,
    required this.card,
    required this.border,
    required this.primary,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 10),
          child: Text(
            title,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: primary,
            ),
          ),
        ),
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
              for (int i = 0; i < children.length; i++) ...[
                children[i],
                if (i != children.length - 1)
                  Divider(
                    height: 1,
                    thickness: 1,
                    indent: 74,
                    color: border,
                  ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color ink;
  final Color muted;
  final Color primary;
  final bool isDark;
  final VoidCallback onTap;

  const _SettingsTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.ink,
    required this.muted,
    required this.primary,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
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
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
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
                Icons.chevron_right_rounded,
                color: muted,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}