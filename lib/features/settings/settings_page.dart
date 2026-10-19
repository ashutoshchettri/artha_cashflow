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

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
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
          padding: EdgeInsets.fromLTRB(20, 12, 20, navBarSpace),
          children: [
            _SettingsHeader(
              themeLabel: themeLabel,
              themeIcon: themeIcon,
              currencyCode: currency.code,
              calendarLabel: calendarLabel,
            ),

            const SizedBox(height: 28),

            _SettingsSection(
              title: 'Accounts & Categories',
              icon: Icons.account_balance_rounded,
              accent: primary,
              children: [
                _SettingsTile(
                  icon: Icons.account_balance_rounded,
                  title: 'Accounts',
                  subtitle: 'Manage bank accounts',
                  accent: primary,
                  isDark: isDark,
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const AccountsPage()),
                    );
                  },
                ),
                _SettingsTile(
                  icon: Icons.category_outlined,
                  title: 'Categories',
                  subtitle: 'Manage expense and income categories',
                  accent: primary,
                  isDark: isDark,
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const CategoryPage()),
                    );
                  },
                ),
                _SettingsTile(
                  icon: Icons.notifications_active_outlined,
                  title: 'Wallet Notifications',
                  subtitle: 'Record payments from wallet apps',
                  accent: primary,
                  isDark: isDark,
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const WalletNotificationsPage(),
                      ),
                    );
                  },
                ),
              ],
            ),

            const SizedBox(height: 28),

            _SettingsSection(
              title: 'Automatic Import',
              icon: Icons.auto_awesome_rounded,
              accent: scheme.tertiary,
              children: [
                _SettingsTile(
                  icon: Icons.sync_alt_rounded,
                  title: 'Bank SMS Sync',
                  subtitle: 'Import bank transactions from messages',
                  accent: scheme.tertiary,
                  isDark: isDark,
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const SmsSyncPage()),
                    );
                  },
                ),
                _SettingsTile(
                  icon: Icons.rule_outlined,
                  title: 'Custom SMS Template',
                  subtitle: 'Teach Artha your bank\'s message format',
                  accent: scheme.tertiary,
                  isDark: isDark,
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const SmsTemplatePage(),
                      ),
                    );
                  },
                ),
                _SettingsTile(
                  icon: Icons.shield_outlined,
                  title: 'Permissions',
                  subtitle: 'Manage SMS, notification and storage access',
                  accent: scheme.tertiary,
                  isDark: isDark,
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const PermissionPage()),
                    );
                  },
                ),
              ],
            ),

            const SizedBox(height: 28),

            _SettingsSection(
              title: 'Appearance',
              icon: Icons.palette_outlined,
              accent: scheme.secondary,
              children: [
                _SettingsTile(
                  icon: themeIcon,
                  title: 'Theme',
                  subtitle: 'Light, dark or follow the system',
                  value: themeLabel,
                  accent: scheme.secondary,
                  isDark: isDark,
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const ThemePage()),
                    );
                  },
                ),
                _SettingsTile(
                  icon: Icons.text_fields_rounded,
                  title: 'Font',
                  subtitle: 'Typeface used across Artha',
                  value: fontLabel,
                  accent: scheme.secondary,
                  isDark: isDark,
                  onTap: () {
                    Navigator.of(
                      context,
                    ).push(MaterialPageRoute(builder: (_) => const FontPage()));
                  },
                ),
                _SettingsTile(
                  icon: Icons.event_note_rounded,
                  title: 'Calendar',
                  subtitle: 'Date system for transactions',
                  value: calendarLabel,
                  accent: scheme.secondary,
                  isDark: isDark,
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const CalendarPage()),
                    );
                  },
                ),
                _SettingsTile(
                  icon: Icons.attach_money_rounded,
                  title: 'Currency',
                  subtitle: 'Currency used for amounts',
                  value: currency.code,
                  accent: scheme.secondary,
                  isDark: isDark,
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const CurrencyPage()),
                    );
                  },
                ),
              ],
            ),

            const SizedBox(height: 28),

            _SettingsSection(
              title: 'Privacy & Security',
              icon: Icons.lock_outline_rounded,
              accent: primary,
              children: [
                _SettingsTile(
                  icon: Icons.fingerprint_rounded,
                  title: 'App Lock',
                  subtitle: 'Protect Artha with device authentication',
                  accent: primary,
                  isDark: isDark,
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const AppLockPage()),
                    );
                  },
                ),
              ],
            ),

            const SizedBox(height: 28),

            _SettingsSection(
              title: 'Data',
              icon: Icons.folder_copy_outlined,
              accent: scheme.tertiary,
              children: [
                _SettingsTile(
                  icon: Icons.file_upload_outlined,
                  title: 'Export backup',
                  subtitle: 'Save or share a copy of your Artha data',
                  accent: scheme.tertiary,
                  isDark: isDark,
                  onTap: () => BackupActions.exportBackup(context, ref),
                ),
                _SettingsTile(
                  icon: Icons.restore_rounded,
                  title: 'Import backup',
                  subtitle: 'Restore your data from a JSON file',
                  accent: scheme.tertiary,
                  isDark: isDark,
                  onTap: () => BackupActions.importBackup(context, ref),
                ),
              ],
            ),

            const SizedBox(height: 28),

            _SettingsSection(
              title: 'About',
              icon: Icons.info_outline_rounded,
              accent: scheme.onSurfaceVariant,
              children: [
                _SettingsTile(
                  icon: Icons.info_outline_rounded,
                  title: 'About Artha',
                  subtitle: 'Version and app information',
                  accent: scheme.onSurfaceVariant,
                  isDark: isDark,
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const AboutPage()),
                    );
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SettingsHeader extends StatelessWidget {
  final String themeLabel;
  final IconData themeIcon;
  final String currencyCode;
  final String calendarLabel;

  const _SettingsHeader({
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
    final onContainer = scheme.onPrimaryContainer;

    return M3ECard(
      variant: M3ECardVariant.filled,
      color: scheme.primaryContainer,
      expanded: true,
      borderRadius: const BorderRadius.all(Radius.circular(28)),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: [
                    BoxShadow(
                      color: scheme.primary.withValues(alpha: 0.24),
                      blurRadius: 18,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: Image.asset(
                    'assets/images/app_icon.png',
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Artha',
                      style: m3e.typography.emphasized.headlineSmall.copyWith(
                        color: onContainer,
                        letterSpacing: -0.4,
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
            ],
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _HeaderPill(
                icon: themeIcon,
                label: themeLabel,
                color: onContainer,
              ),
              _HeaderPill(
                icon: Icons.attach_money_rounded,
                label: currencyCode,
                color: onContainer,
              ),
              _HeaderPill(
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

class _HeaderPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _HeaderPill({
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final labelStyle = M3ETheme.of(context).typography.emphasized.labelSmall;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.14)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 5),
          Text(label, style: labelStyle.copyWith(color: color)),
        ],
      ),
    );
  }
}

class _SettingsSection extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color accent;
  final List<Widget> children;

  const _SettingsSection({
    required this.title,
    required this.icon,
    required this.accent,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final m3e = M3ETheme.of(context);

    return M3ECard(
      variant: M3ECardVariant.filled,
      expanded: true,
      borderRadius: const BorderRadius.all(Radius.circular(24)),
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          // The section title is part of the group card, so each card reads
          // as one self-contained group rather than a label plus a list.
          Container(
            width: double.infinity,
            color: accent.withValues(alpha: isDark ? 0.10 : 0.06),
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 12),
            child: Row(
              children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: isDark ? 0.18 : 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, size: 17, color: accent),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: m3e.typography.emphasized.titleSmall.copyWith(
                      color: scheme.onSurface,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Divider(
            height: 1,
            color: scheme.outlineVariant.withValues(alpha: 0.45),
          ),
          for (int i = 0; i < children.length; i++) ...[
            children[i],
            if (i != children.length - 1)
              Divider(
                height: 1,
                indent: 72,
                endIndent: 16,
                color: scheme.outlineVariant.withValues(alpha: 0.45),
              ),
          ],
        ],
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String? value;
  final Color accent;
  final bool isDark;
  final VoidCallback onTap;

  const _SettingsTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.accent,
    required this.isDark,
    required this.onTap,
    this.value,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return M3EListItem(
      headline: title,
      supportingText: subtitle,
      leading: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: accent.withValues(alpha: isDark ? 0.20 : 0.10),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Icon(icon, color: accent, size: 21),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (value != null) ...[
            Container(
              constraints: const BoxConstraints(maxWidth: 132),
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                value!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
            const SizedBox(width: 4),
          ],
          Icon(
            Icons.chevron_right_rounded,
            color: scheme.onSurfaceVariant,
            size: 20,
          ),
        ],
      ),
      onTap: onTap,
    );
  }
}
