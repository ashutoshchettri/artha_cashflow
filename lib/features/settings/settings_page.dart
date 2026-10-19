import 'package:artha_cashflow/features/settings/about_page.dart';
import 'package:artha_cashflow/features/settings/accounts_page.dart';
import 'package:artha_cashflow/features/settings/sms_sync_page.dart';
import 'package:artha_cashflow/features/settings/sms_template_page.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/calendar/calendar_system.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_app_bar.dart';
import '../../providers/calendar_provider.dart';
import '../../providers/currency_provider.dart';
import '../../providers/font_provider.dart';
import '../../providers/theme_provider.dart';
import 'app_lock_page.dart';
import 'backup_actions.dart';
import 'calendar_page.dart';
import 'category_page.dart';
import 'currency_page.dart';
import 'font_page.dart';
import 'permission_page.dart';
import 'theme_page.dart';
import 'wallet_notifications_page.dart';

const _scallop = StarBorder(
  points: 8,
  innerRadiusRatio: 0.88,
  pointRounding: 0.5,
  valleyRounding: 0.5,
);

void _open(BuildContext context, Widget page) {
  Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
}

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final primary = scheme.primary;

    final themeMode = ref
        .watch(themeModeProvider)
        .when(
      data: (mode) => mode,
      loading: () => ThemeMode.system,
      error: (_, _) => ThemeMode.system,
    );
    final themeLabel = switch (themeMode) {
      ThemeMode.light => 'Light',
      ThemeMode.dark => 'Dark',
      ThemeMode.system => 'System default',
    };
    final themeIcon = switch (themeMode) {
      ThemeMode.light => Icons.light_mode_rounded,
      ThemeMode.dark => Icons.dark_mode_rounded,
      ThemeMode.system => Icons.brightness_auto_rounded,
    };

    final currency = ref.watch(selectedCurrencyProvider);
    final fontLabel = ref
        .watch(fontProvider)
        .when(
      data: (font) => font.label,
      loading: () => 'System default',
      error: (_, _) => 'System default',
    );
    final calendarLabel = ref
        .watch(calendarSystemProvider)
        .when(
      data: (system) => system.label,
      loading: () => CalendarSystem.english.label,
      error: (_, _) => CalendarSystem.english.label,
    );

    final bottomInset = MediaQuery.of(context).padding.bottom;
    final navBarSpace = bottomInset + 80 + 20 + 24;

    return Scaffold(
      backgroundColor: scheme.surface,
      appBar: const AppAppBar(title: 'Settings'),
      body: SafeArea(
        top: false,
        bottom: false,
        child: ListView(
          padding: EdgeInsets.fromLTRB(20, 8, 20, navBarSpace),
          children: [
            const _Headline(),
            const SizedBox(height: 20),

            _HeroCard(
              themeLabel: themeLabel,
              themeIcon: themeIcon,
              currencyCode: currency.code,
              calendarLabel: calendarLabel,
            ),

            const SizedBox(height: 28),

            // ── Appearance: quick-access grid ───────────────────────────
            const _SectionLabel(title: 'Appearance'),
            const SizedBox(height: 10),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: _AppearanceCard(
                      icon: themeIcon,
                      label: 'Theme',
                      value: themeLabel,
                      accent: scheme.primary,
                      onTap: () => _open(context, const ThemePage()),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _AppearanceCard(
                      icon: Icons.text_fields_rounded,
                      label: 'Font',
                      value: fontLabel,
                      accent: scheme.secondary,
                      onTap: () => _open(context, const FontPage()),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: _AppearanceCard(
                      icon: Icons.event_note_rounded,
                      label: 'Calendar',
                      value: calendarLabel,
                      accent: scheme.tertiary,
                      onTap: () => _open(context, const CalendarPage()),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _AppearanceCard(
                      icon: Icons.attach_money_rounded,
                      label: 'Currency',
                      value: currency.code,
                      accent: scheme.primary,
                      onTap: () => _open(context, const CurrencyPage()),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 28),

            _SettingsGroup(
              title: 'Accounts & Categories',
              accent: primary,
              tiles: [
                _TileData(
                  icon: Icons.account_balance_rounded,
                  title: 'Accounts',
                  subtitle: 'Manage bank accounts',
                  onTap: () => _open(context, const AccountsPage()),
                ),
                _TileData(
                  icon: Icons.category_outlined,
                  title: 'Categories',
                  subtitle: 'Manage expense and income categories',
                  onTap: () => _open(context, const CategoryPage()),
                ),
                _TileData(
                  icon: Icons.notifications_active_outlined,
                  title: 'Wallet Notifications',
                  subtitle: 'Record payments from wallet apps',
                  onTap: () => _open(context, const WalletNotificationsPage()),
                ),
              ],
            ),

            const SizedBox(height: 24),

            _SettingsGroup(
              title: 'Automatic Import',
              accent: scheme.tertiary,
              tiles: [
                _TileData(
                  icon: Icons.sync_alt_rounded,
                  title: 'Bank SMS Sync',
                  subtitle: 'Import bank transactions from messages',
                  onTap: () => _open(context, const SmsSyncPage()),
                ),
                _TileData(
                  icon: Icons.rule_outlined,
                  title: 'Custom SMS Template',
                  subtitle: 'Teach Artha your bank\'s message format',
                  onTap: () => _open(context, const SmsTemplatePage()),
                ),
                _TileData(
                  icon: Icons.shield_outlined,
                  title: 'Permissions',
                  subtitle: 'Manage SMS, notification and storage access',
                  onTap: () => _open(context, const PermissionPage()),
                ),
              ],
            ),

            const SizedBox(height: 24),

            _SettingsGroup(
              title: 'Privacy & Data',
              accent: scheme.secondary,
              tiles: [
                _TileData(
                  icon: Icons.fingerprint_rounded,
                  title: 'App Lock',
                  subtitle: 'Protect Artha with device authentication',
                  onTap: () => _open(context, const AppLockPage()),
                ),
                _TileData(
                  icon: Icons.file_upload_outlined,
                  title: 'Export backup',
                  subtitle: 'Save or share a copy of your Artha data',
                  onTap: () => BackupActions.exportBackup(context, ref),
                ),
                _TileData(
                  icon: Icons.restore_rounded,
                  title: 'Import backup',
                  subtitle: 'Restore your data from a JSON file',
                  onTap: () => BackupActions.importBackup(context, ref),
                ),
              ],
            ),

            const SizedBox(height: 24),

            _SettingsGroup(
              title: 'About',
              accent: scheme.onSurfaceVariant,
              tiles: [
                _TileData(
                  icon: Icons.info_outline_rounded,
                  title: 'About Artha',
                  subtitle: 'Version and app information',
                  onTap: () => _open(context, const AboutPage()),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────
// Header
// ─────────────────────────────────────────────────────────────────────────

class _Headline extends StatelessWidget {
  const _Headline();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Make it yours.',
            style: theme.textTheme.displaySmall?.copyWith(
              color: scheme.primary,
              fontWeight: FontWeight.w600,
              letterSpacing: -1,
              height: 1.1,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Tune Artha to the way you handle money.',
            style: theme.textTheme.bodyLarge?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroCard extends StatelessWidget {
  final String themeLabel;
  final IconData themeIcon;
  final String currencyCode;
  final String calendarLabel;

  const _HeroCard({
    required this.themeLabel,
    required this.themeIcon,
    required this.currencyCode,
    required this.calendarLabel,
  });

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
                      'Your setup',
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: onContainer.withValues(alpha: 0.8),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Artha',
                      style: m3e.typography.emphasized.headlineSmall.copyWith(
                        color: onContainer,
                        fontSize: 32,
                        letterSpacing: -0.6,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Your money, your way.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: onContainer.withValues(alpha: 0.78),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Container(
                width: 88,
                height: 88,
                decoration: ShapeDecoration(
                  color: scheme.tertiary.withValues(alpha: 0.22),
                  shape: _scallop,
                ),
                alignment: Alignment.center,
                child: ClipPath(
                  clipper: ShapeBorderClipper(shape: _scallop),
                  child: SizedBox(
                    width: 68,
                    height: 68,
                    child: Image.asset(
                      'assets/images/app_icon.png',
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _HeroPill(icon: themeIcon, label: themeLabel, color: onContainer),
              _HeroPill(
                icon: Icons.attach_money_rounded,
                label: currencyCode,
                color: onContainer,
              ),
              _HeroPill(
                icon: Icons.event_note_rounded,
                label: calendarLabel,
                color: onContainer,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeroPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _HeroPill({
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final labelStyle = M3ETheme.of(context).typography.emphasized.labelSmall;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: color),
          const SizedBox(width: 6),
          Text(label, style: labelStyle.copyWith(color: color)),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────
// Appearance grid
// ─────────────────────────────────────────────────────────────────────────

class _AppearanceCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color accent;
  final VoidCallback onTap;

  const _AppearanceCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Material(
      color: scheme.surfaceContainerHigh,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _ScallopBadge(icon: icon, accent: accent, size: 52),
              const SizedBox(height: 16),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurface,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────
// Grouped list
// ─────────────────────────────────────────────────────────────────────────

class _SectionLabel extends StatelessWidget {
  final String title;
  final Color? color;

  const _SectionLabel({required this.title, this.color});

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
          color: color ?? scheme.primary,
        ),
      ),
    );
  }
}

class _TileData {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _TileData({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });
}

class _SettingsGroup extends StatelessWidget {
  final String title;
  final Color accent;
  final List<_TileData> tiles;

  const _SettingsGroup({
    required this.title,
    required this.accent,
    required this.tiles,
  });

  @override
  Widget build(BuildContext context) {
    const outer = Radius.circular(28);
    const inner = Radius.circular(8);

    BorderRadius radiusFor(int i) {
      final isFirst = i == 0;
      final isLast = i == tiles.length - 1;
      return BorderRadius.only(
        topLeft: isFirst ? outer : inner,
        topRight: isFirst ? outer : inner,
        bottomLeft: isLast ? outer : inner,
        bottomRight: isLast ? outer : inner,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionLabel(title: title, color: accent),
        const SizedBox(height: 10),
        for (int i = 0; i < tiles.length; i++) ...[
          _SettingsTile(
            data: tiles[i],
            accent: accent,
            borderRadius: radiusFor(i),
          ),
          if (i != tiles.length - 1) const SizedBox(height: 3),
        ],
      ],
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final _TileData data;
  final Color accent;
  final BorderRadius borderRadius;

  const _SettingsTile({
    required this.data,
    required this.accent,
    required this.borderRadius,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Material(
      color: scheme.surfaceContainerHigh,
      shape: RoundedRectangleBorder(borderRadius: borderRadius),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: data.onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              _ScallopBadge(icon: data.icon, accent: accent, size: 46),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      data.title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: scheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      data.subtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                Icons.arrow_forward_rounded,
                size: 20,
                color: scheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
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