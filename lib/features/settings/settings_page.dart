import 'package:artha_cashflow/features/settings/about_page.dart';
import 'package:artha_cashflow/features/settings/accounts_page.dart';
import 'package:artha_cashflow/features/settings/sms_sync_page.dart';
import 'package:artha_cashflow/features/settings/sms_template_page.dart';
import 'package:flutter/material.dart';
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

    final surface = isDark ? scheme.surface : AppColors.neutral;
    final card = isDark ? scheme.surfaceContainerHigh : Colors.white;
    final ink = scheme.onSurface;
    final muted = scheme.onSurfaceVariant;
    final primary = scheme.primary;

    final themeMode = ref.watch(themeModeProvider);
    final currency = ref.watch(selectedCurrencyProvider);

    final bottomInset = MediaQuery.of(context).padding.bottom;
    final navBarSpace = bottomInset + 58 + 20 + 24;

    return Scaffold(
      backgroundColor: surface,
      appBar: const AppAppBar(title: 'Settings'),
      body: SafeArea(
        top: false,
        bottom: false,
        child: ListView(
          padding: EdgeInsets.fromLTRB(20, 16, 20, navBarSpace),
          children: [
            const SizedBox(height: 12),
            _SettingsSection(
              title: 'Accounts & Categories',
              card: card,
              primary: primary,
              isDark: isDark,
              children: [
                _SettingsTile(
                  icon: Icons.account_balance_rounded,
                  title: 'Accounts',
                  subtitle: 'Manage bank accounts',
                  ink: ink,
                  muted: muted,
                  primary: primary,
                  isDark: isDark,
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const AccountsPage(),
                      ),
                    );
                  },
                ),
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
                _SettingsTile(
                  icon: Icons.notifications_active_outlined,
                  title: 'Wallet Notifications',
                  subtitle: 'Record payments from wallet apps',
                  ink: ink,
                  muted: muted,
                  primary: primary,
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
            const SizedBox(height: 24),
            _SettingsSection(
              title: 'Automatic Import',
              card: card,
              primary: primary,
              isDark: isDark,
              children: [
                _SettingsTile(
                  icon: Icons.sync_alt_rounded,
                  title: 'Bank SMS Sync',
                  subtitle: 'Import bank transactions from messages',
                  ink: ink,
                  muted: muted,
                  primary: primary,
                  isDark: isDark,
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const SmsSyncPage(),
                      ),
                    );
                  },
                ),
                _SettingsTile(
                  icon: Icons.rule_outlined,
                  title: 'Custom SMS Template',
                  subtitle: 'Teach Artha your bank\'s message format',
                  ink: ink,
                  muted: muted,
                  primary: primary,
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
                  ink: ink,
                  muted: muted,
                  primary: primary,
                  isDark: isDark,
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const PermissionPage(),
                      ),
                    );
                  },
                ),
              ],
            ),
            const SizedBox(height: 24),
            _SettingsSection(
              title: 'Appearance',
              card: card,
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
                    error: (_, _) => 'System default',
                  ),
                  ink: ink,
                  muted: muted,
                  primary: primary,
                  isDark: isDark,
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const ThemePage(),
                      ),
                    );
                  },
                ),
                _SettingsTile(
                  icon: Icons.text_fields_rounded,
                  title: 'Font',
                  subtitle: ref.watch(fontProvider).when(
                    data: (font) => font.label,
                    loading: () => 'System default',
                    error: (_, _) => 'System default',
                  ),
                  ink: ink,
                  muted: muted,
                  primary: primary,
                  isDark: isDark,
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const FontPage(),
                      ),
                    );
                  },
                ),
                _SettingsTile(
                  icon: Icons.event_note_rounded,
                  title: 'Calendar',
                  subtitle: ref.watch(calendarSystemProvider).when(
                    data: (system) => system.label,
                    loading: () => CalendarSystem.english.label,
                    error: (_, _) => CalendarSystem.english.label,
                  ),
                  ink: ink,
                  muted: muted,
                  primary: primary,
                  isDark: isDark,
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const CalendarPage(),
                      ),
                    );
                  },
                ),
                _SettingsTile(
                  icon: Icons.attach_money_rounded,
                  title: 'Currency',
                  subtitle: '${currency.code} · ${currency.name}',
                  ink: ink,
                  muted: muted,
                  primary: primary,
                  isDark: isDark,
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const CurrencyPage(),
                      ),
                    );
                  },
                ),
              ],
            ),
            const SizedBox(height: 24),
            _SettingsSection(
              title: 'Privacy & Security',
              card: card,
              primary: primary,
              isDark: isDark,
              children: [
                _SettingsTile(
                  icon: Icons.fingerprint_rounded,
                  title: 'App Lock',
                  subtitle: 'Protect Artha with device authentication',
                  ink: ink,
                  muted: muted,
                  primary: primary,
                  isDark: isDark,
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const AppLockPage(),
                      ),
                    );
                  },
                ),
              ],
            ),
            const SizedBox(height: 24),
            _SettingsSection(
              title: 'Data',
              card: card,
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
              title: 'About',
              card: card,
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
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const AboutPage(),
                      ),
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

class _SettingsSection extends StatelessWidget {
  final String title;
  final List<Widget> children;
  final Color card;
  final Color primary;
  final bool isDark;

  const _SettingsSection({
    required this.title,
    required this.children,
    required this.card,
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
                  const Divider(height: 1, indent: 74),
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