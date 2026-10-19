import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/widgets/app_app_bar.dart';
import 'category_page.dart';
import 'widgets/expressive_bits.dart';

class AboutPage extends StatefulWidget {
  const AboutPage({super.key});

  @override
  State<AboutPage> createState() => _AboutPageState();
}

class _AboutPageState extends State<AboutPage> {
  static const String _developerName = 'Ashutosh Chettri';
  static const String _githubUrl = 'https://github.com/ashutoshchettri/';
  static const String _websiteUrl = 'https://aashutoshkc.com.np/';

  String? _version;
  String? _buildNumber;
  bool _loadingVersion = true;

  @override
  void initState() {
    super.initState();
    _loadAppVersion();
  }

  Future<void> _loadAppVersion() async {
    try {
      final packageInfo = await PackageInfo.fromPlatform();

      if (!mounted) return;

      setState(() {
        _version = packageInfo.version;
        _buildNumber = packageInfo.buildNumber;
        _loadingVersion = false;
      });
    } catch (e) {
      debugPrint('Could not load app version: $e');

      if (!mounted) return;

      setState(() {
        _version = 'Unknown';
        _buildNumber = null;
        _loadingVersion = false;
      });
    }
  }

  Future<void> _openUrl(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null || !uri.hasScheme || !uri.hasAuthority) return;

    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );

      if (!launched) {
        if (!mounted) return;
        _snack(
          context,
          'Could not open the link. Please try again.',
          isError: true,
        );
      }
    } catch (e) {
      debugPrint('Could not open URL: $e');
      if (!mounted) return;
      _snack(
        context,
        'Could not open the link. Please try again.',
        isError: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: scheme.surface,
      appBar: const AppAppBar(title: 'About'),
      body: SafeArea(
        top: false,
        bottom: false,
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            20,
            8,
            20,
            bottomNavClearance(context),
          ),
          children: [
            const _Headline(),
            const SizedBox(height: 20),

            _AppHero(
              version: _version,
              buildNumber: _buildNumber,
              loading: _loadingVersion,
            ),
            const SizedBox(height: 28),

            const _SectionHeader(title: 'About'),
            const SizedBox(height: 10),
            const _AboutCard(),

            const SizedBox(height: 28),
            const _SectionHeader(title: 'Your privacy'),
            const SizedBox(height: 10),
            const _PrivacyCard(),

            const SizedBox(height: 28),
            const _SectionHeader(title: 'Developer'),
            const SizedBox(height: 10),
            _DeveloperCard(
              name: _developerName,
              onGithub: () => _openUrl(_githubUrl),
              onWebsite: () => _openUrl(_websiteUrl),
            ),
          ],
        ),
      ),
    );
  }

  void _snack(BuildContext context, String message, {bool isError = false}) {
    final scheme = Theme.of(context).colorScheme;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(
                isError
                    ? Icons.error_outline_rounded
                    : Icons.check_circle_outline_rounded,
                color: isError
                    ? scheme.onErrorContainer
                    : scheme.onPrimaryContainer,
                size: 20,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  message,
                  style: TextStyle(
                    color: isError
                        ? scheme.onErrorContainer
                        : scheme.onPrimaryContainer,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          behavior: SnackBarBehavior.floating,
          backgroundColor: isError
              ? scheme.errorContainer
              : scheme.primaryContainer,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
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
            'Made with care.',
            style: theme.textTheme.displaySmall?.copyWith(
              color: scheme.primary,
              fontWeight: FontWeight.w600,
              letterSpacing: -1,
              height: 1.1,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'A quiet, offline-first way to see your money.',
            style: theme.textTheme.bodyLarge?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────
// App hero (identity + version)
// ─────────────────────────────────────────────────────────────────────────

class _AppHero extends StatelessWidget {
  final String? version;
  final String? buildNumber;
  final bool loading;

  const _AppHero({
    required this.version,
    required this.buildNumber,
    required this.loading,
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
                      'Artha',
                      style: m3e.typography.emphasized.headlineSmall.copyWith(
                        color: onContainer,
                        fontSize: 34,
                        letterSpacing: -0.8,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Your money. Your clarity.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: onContainer.withValues(alpha: 0.82),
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
                  shape: kScallop,
                ),
                alignment: Alignment.center,
                child: ClipPath(
                  clipper: ShapeBorderClipper(shape: kScallop),
                  child: SizedBox(
                    width: 68,
                    height: 68,
                    child: Image.asset(
                      'assets/images/app_icon.png',
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Icon(
                        Icons.account_balance_wallet_rounded,
                        size: 40,
                        color: onContainer,
                      ),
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
              if (loading)
                HeroPill(
                  icon: Icons.hourglass_empty_rounded,
                  label: 'Loading version\u2026',
                  color: onContainer,
                )
              else
                HeroPill(
                  icon: Icons.tag_rounded,
                  label: version == null ? 'Version unknown' : 'v$version',
                  color: onContainer,
                ),
              if (!loading && buildNumber != null && buildNumber!.isNotEmpty)
                HeroPill(
                  icon: Icons.build_rounded,
                  label: 'build $buildNumber',
                  color: onContainer,
                ),
              HeroPill(
                icon: Icons.offline_bolt_rounded,
                label: 'Works offline',
                color: onContainer,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────
// Section header
// ─────────────────────────────────────────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  final String title;

  const _SectionHeader({required this.title});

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

// ─────────────────────────────────────────────────────────────────────────
// About card
// ─────────────────────────────────────────────────────────────────────────

class _AboutCard extends StatelessWidget {
  const _AboutCard();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ScallopBadge(
                icon: Icons.auto_stories_outlined,
                accent: scheme.primary,
                size: 44,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Take control of your finances.',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            'Artha helps you understand where your money goes by bringing '
                'your income and expenses together. Track transactions, '
                'organise spending, and see your financial picture more clearly.',
            style: theme.textTheme.bodyMedium?.copyWith(
              height: 1.55,
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────
// Privacy card
// ─────────────────────────────────────────────────────────────────────────

class _PrivacyCard extends StatelessWidget {
  const _PrivacyCard();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ScallopBadge(
                icon: Icons.shield_outlined,
                accent: scheme.tertiary,
                size: 44,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Your finances stay yours.',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            'Artha is designed to work offline, with your financial records '
                'stored locally on your device.',
            style: theme.textTheme.bodyMedium?.copyWith(
              height: 1.55,
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              HeroPill(
                icon: Icons.offline_bolt_rounded,
                label: 'Offline-first',
                color: scheme.tertiary,
              ),
              HeroPill(
                icon: Icons.storage_rounded,
                label: 'Stored locally',
                color: scheme.tertiary,
              ),
              HeroPill(
                icon: Icons.cloud_off_rounded,
                label: 'No cloud required',
                color: scheme.tertiary,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────
// Developer card
// ─────────────────────────────────────────────────────────────────────────

class _DeveloperCard extends StatelessWidget {
  final String name;
  final VoidCallback onGithub;
  final VoidCallback onWebsite;

  const _DeveloperCard({
    required this.name,
    required this.onGithub,
    required this.onWebsite,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Row(
            children: [
              ScallopBadge(
                icon: Icons.person_outline_rounded,
                accent: scheme.primary,
                size: 46,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: scheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Creator of Artha',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _DeveloperLink(
          icon: Icons.code_rounded,
          label: 'GitHub',
          subtitle: 'View projects and source code',
          borderRadius: _groupRadius(0, 2),
          onTap: onGithub,
        ),
        const SizedBox(height: 3),
        _DeveloperLink(
          icon: Icons.language_rounded,
          label: 'Website',
          subtitle: 'Visit developer website',
          borderRadius: _groupRadius(1, 2),
          onTap: onWebsite,
        ),
      ],
    );
  }
}

class _DeveloperLink extends StatelessWidget {
  final IconData icon;
  final String label;
  final String subtitle;
  final BorderRadius borderRadius;
  final VoidCallback onTap;

  const _DeveloperLink({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.borderRadius,
    required this.onTap,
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
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              ScallopBadge(
                icon: icon,
                accent: scheme.primary,
                size: 46,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: scheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                Icons.open_in_new_rounded,
                size: 18,
                color: scheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────
// Grouped radius
// ─────────────────────────────────────────────────────────────────────────

BorderRadius _groupRadius(int index, int count) {
  const outer = Radius.circular(28);
  const inner = Radius.circular(8);
  final isFirst = index == 0;
  final isLast = index == count - 1;

  return BorderRadius.only(
    topLeft: isFirst ? outer : inner,
    topRight: isFirst ? outer : inner,
    bottomLeft: isLast ? outer : inner,
    bottomRight: isLast ? outer : inner,
  );
}