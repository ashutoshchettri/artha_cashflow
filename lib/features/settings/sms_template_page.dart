import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/currency/currency.dart';
import '../../core/database/app_database.dart';
import '../../core/widgets/app_app_bar.dart';
import '../../providers/currency_provider.dart';
import '../../providers/dao_providers.dart';
import '../../providers/transaction_controller.dart';
import '../sms_sync/custom_sms_template.dart';
import 'category_page.dart';
import 'widgets/expressive_bits.dart';

class SmsTemplatePage extends ConsumerStatefulWidget {
  const SmsTemplatePage({super.key});

  @override
  ConsumerState<SmsTemplatePage> createState() => _SmsTemplatePageState();
}

class _SmsTemplatePageState extends ConsumerState<SmsTemplatePage> {
  bool _loading = true;
  String? _error;

  List<SmsCustomTemplate> _templates = [];
  List<FinancialSource> _sources = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }

    try {
      final settingsDao = ref.read(appSettingsDaoProvider);
      final sourceDao = ref.read(financialSourceDaoProvider);

      final raw = await settingsDao.getValue(smsTemplatesSettingKey);
      final sources = await sourceDao.getActiveSources();

      if (!mounted) return;

      setState(() {
        _templates = decodeSmsTemplates(raw);
        _sources = sources;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _persist(List<SmsCustomTemplate> next) async {
    await ref
        .read(appSettingsDaoProvider)
        .setValue(smsTemplatesSettingKey, encodeSmsTemplates(next));
    ref.read(transactionControllerProvider).refreshTransactionProviders();
  }

  Future<void> _openEditor({SmsCustomTemplate? existing}) async {
    final updated = await showModalBottomSheet<SmsCustomTemplate>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: _sheetColor(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      showDragHandle: false,
      builder: (_) =>
          _TemplateEditorSheet(sources: _sources, existing: existing),
    );

    if (updated == null || !mounted) return;

    final next = [
      for (final template in _templates)
        if (template.id != updated.id) template,
      updated,
    ];

    try {
      await _persist(next);
      if (!mounted) return;
      setState(() => _templates = next);
      _snack(context, existing == null ? 'Template saved.' : 'Template updated.');
    } catch (e) {
      if (!mounted) return;
      _snack(context, 'Could not save template: $e', isError: true);
      await _load();
    }
  }

  Future<void> _deleteTemplate(SmsCustomTemplate template) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final scheme = Theme.of(dialogContext).colorScheme;
        return AlertDialog(
          icon: Icon(
            Icons.delete_outline_rounded,
            size: 30,
            color: scheme.error,
          ),
          title: const Text(
            'Delete template?',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          content: const Text(
            'Messages in this format will no longer be imported to the '
                'chosen account.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: FilledButton.styleFrom(backgroundColor: scheme.error),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    final next = [
      for (final t in _templates)
        if (t.id != template.id) t,
    ];

    try {
      await _persist(next);
      if (!mounted) return;
      setState(() => _templates = next);
      _snack(context, 'Template deleted.');
    } catch (e) {
      if (!mounted) return;
      _snack(context, 'Could not delete template: $e', isError: true);
    }
  }

  String? _accountName(int sourceId) {
    for (final source in _sources) {
      if (source.id == sourceId) return source.name;
    }
    return null;
  }

  Color _sheetColor(BuildContext context) {
    return Theme.of(context).colorScheme.surfaceContainerLow;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: scheme.surface,
      appBar: const AppAppBar(title: 'Custom SMS Template'),
      floatingActionButton: _loading || _sources.isEmpty
          ? null
          : ScallopFab(
        onPressed: () => _openEditor(),
        label: 'Add template',
      ),
      body: SafeArea(
        top: false,
        bottom: false,
        child: _buildBody(context),
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    if (_loading) {
      return Center(child: CircularProgressIndicator(color: scheme.primary));
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ScallopBadge(
                icon: Icons.error_outline_rounded,
                accent: scheme.error,
                size: 84,
              ),
              const SizedBox(height: 18),
              Text(
                'Could not load templates',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 18),
              FilledButton.icon(
                onPressed: _load,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Try again'),
              ),
            ],
          ),
        ),
      );
    }

    final linkedAccounts =
        _sources.where((s) => _templates.any((t) => t.financialSourceId == s.id))
            .length;

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          20,
          8,
          20,
          bottomNavClearance(context),
        ),
        children: [
          const _Headline(),
          const SizedBox(height: 20),

          _TemplatesHero(
            templateCount: _templates.length,
            linkedAccounts: linkedAccounts,
            totalAccounts: _sources.length,
          ),
          const SizedBox(height: 28),

          const _SectionHeader(
            title: 'How it works',
          ),
          const SizedBox(height: 10),
          const _HowItWorks(),
          const SizedBox(height: 28),

          if (_sources.isEmpty) ...[
            _SectionHeader(
              title: 'Your templates',
              count: 0,
            ),
            const SizedBox(height: 10),
            const _NoAccountsCard(),
          ] else ...[
            _SectionHeader(
              title: 'Your templates',
              count: _templates.length,
            ),
            const SizedBox(height: 10),
            if (_templates.isEmpty)
              const _EmptyTemplatesCard()
            else
              for (int i = 0; i < _templates.length; i++) ...[
                _TemplateCard(
                  template: _templates[i],
                  index: i,
                  accountName: _accountName(_templates[i].financialSourceId),
                  borderRadius: _groupRadius(i, _templates.length),
                  onEdit: () => _openEditor(existing: _templates[i]),
                  onDelete: () => _deleteTemplate(_templates[i]),
                ),
                if (i != _templates.length - 1) const SizedBox(height: 3),
              ],
          ],
        ],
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
// Shared helpers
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
            'Teach Artha your bank\u2019s language.',
            style: theme.textTheme.displaySmall?.copyWith(
              color: scheme.primary,
              fontWeight: FontWeight.w600,
              letterSpacing: -1,
              height: 1.1,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Paste one real message; Artha learns the rest.',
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
// Hero
// ─────────────────────────────────────────────────────────────────────────

class _TemplatesHero extends StatelessWidget {
  final int templateCount;
  final int linkedAccounts;
  final int totalAccounts;

  const _TemplatesHero({
    required this.templateCount,
    required this.linkedAccounts,
    required this.totalAccounts,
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
                      'Your templates',
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: onContainer.withValues(alpha: 0.8),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$templateCount',
                      style: m3e.typography.emphasized.headlineSmall.copyWith(
                        color: onContainer,
                        fontSize: 36,
                        letterSpacing: -0.6,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      templateCount == 1
                          ? 'custom template'
                          : 'custom templates',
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
                  shape: kScallop,
                ),
                alignment: Alignment.center,
                child: Icon(
                  Icons.rule_rounded,
                  size: 40,
                  color: onContainer,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              HeroPill(
                icon: Icons.account_balance_wallet_outlined,
                label: '$linkedAccounts of $totalAccounts accounts linked',
                color: onContainer,
              ),
              HeroPill(
                icon: Icons.playlist_play_rounded,
                label: 'First match wins',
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
  final int? count;

  const _SectionHeader({required this.title, this.count});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final m3e = M3ETheme.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        children: [
          Flexible(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: m3e.typography.emphasized.titleSmall.copyWith(
                color: scheme.primary,
              ),
            ),
          ),
          if (count != null) ...[
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
              decoration: BoxDecoration(
                color: scheme.primaryContainer,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                '$count',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: scheme.onPrimaryContainer,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────
// How it works
// ─────────────────────────────────────────────────────────────────────────

class _HowItWorks extends StatelessWidget {
  const _HowItWorks();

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
                icon: Icons.sms_outlined,
                accent: scheme.primary,
                size: 44,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Teach Artha your bank\u2019s format',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _Bullet(
            icon: Icons.content_paste_rounded,
            title: 'Paste one real message',
            text:
            'Artha reads the amount, date and remarks from your example.',
          ),
          const SizedBox(height: 12),
          _Bullet(
            icon: Icons.compare_arrows_rounded,
            title: 'It detects the type',
            text:
            'Debit wording becomes an expense, credit wording becomes income.',
          ),
          const SizedBox(height: 12),
          _Bullet(
            icon: Icons.playlist_play_rounded,
            title: 'Ordered, first match wins',
            text:
            'Templates are checked in order; the first matching one is used.',
          ),
        ],
      ),
    );
  }
}

class _Bullet extends StatelessWidget {
  final IconData icon;
  final String title;
  final String text;

  const _Bullet({
    required this.icon,
    required this.title,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: scheme.primary),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                text,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                  height: 1.45,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────
// Template card
// ─────────────────────────────────────────────────────────────────────────

class _TemplateCard extends ConsumerWidget {
  final SmsCustomTemplate template;
  final int index;
  final String? accountName;
  final BorderRadius borderRadius;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _TemplateCard({
    required this.template,
    required this.index,
    required this.accountName,
    required this.borderRadius,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final currency = ref.watch(selectedCurrencyProvider);

    final analysis = SmsTemplateEngine.analyze(
      template.exampleSms,
      currency: currency,
    );
    final firstLine = template.exampleSms.split('\n').first.trim();

    return Material(
      color: scheme.surfaceContainerHigh,
      shape: RoundedRectangleBorder(borderRadius: borderRadius),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onEdit,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ScallopBadge(
                    icon: Icons.sms_outlined,
                    accent: scheme.primary,
                    size: 42,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Template ${index + 1}',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.4,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          firstLine,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            height: 1.35,
                            color: scheme.onSurface,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: onDelete,
                    tooltip: 'Delete template',
                    visualDensity: VisualDensity.compact,
                    icon: Icon(
                      Icons.delete_outline_rounded,
                      size: 20,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  HeroPill(
                    icon: analysis.type == 'income'
                        ? Icons.south_west_rounded
                        : Icons.north_east_rounded,
                    label: !analysis.isValid
                        ? 'Needs attention'
                        : analysis.type == 'income'
                        ? 'Income'
                        : 'Expense',
                    color: !analysis.isValid
                        ? scheme.error
                        : analysis.type == 'income'
                        ? scheme.tertiary
                        : scheme.primary,
                  ),
                  if (analysis.isValid && analysis.amountMinor != null)
                    HeroPill(
                      icon: Icons.payments_outlined,
                      label: formatMoney(analysis.amountMinor!, currency),
                      color: scheme.primary,
                    ),
                  HeroPill(
                    icon: accountName != null
                        ? Icons.account_balance_wallet_outlined
                        : Icons.warning_amber_rounded,
                    label: accountName ?? 'Account deleted',
                    color: accountName != null
                        ? scheme.primary
                        : scheme.error,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────
// Empty / no-accounts states
// ─────────────────────────────────────────────────────────────────────────

class _EmptyTemplatesCard extends StatelessWidget {
  const _EmptyTemplatesCard();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final m3e = M3ETheme.of(context);

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 24),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        children: [
          Container(
            width: 92,
            height: 92,
            decoration: ShapeDecoration(
              color: scheme.primary.withValues(alpha: 0.16),
              shape: kScallop,
            ),
            alignment: Alignment.center,
            child: Icon(
              Icons.rule_rounded,
              color: scheme.primary,
              size: 38,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'No custom templates yet',
            style: m3e.typography.emphasized.titleMedium.copyWith(
              color: scheme.onSurface,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Add an example message from a bank the automatic parser '
                'does not recognize.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}

class _NoAccountsCard extends StatelessWidget {
  const _NoAccountsCard();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: scheme.errorContainer.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(28),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ScallopBadge(
            icon: Icons.account_balance_outlined,
            accent: scheme.error,
            size: 44,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'No accounts yet',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: scheme.onErrorContainer,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'A template imports messages into an account. Create an '
                      'account on the Accounts page first, then come back.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onErrorContainer.withValues(alpha: 0.9),
                    height: 1.45,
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

// ─────────────────────────────────────────────────────────────────────────
// Editor sheet
// ─────────────────────────────────────────────────────────────────────────

class _TemplateEditorSheet extends ConsumerStatefulWidget {
  final List<FinancialSource> sources;
  final SmsCustomTemplate? existing;

  const _TemplateEditorSheet({required this.sources, required this.existing});

  @override
  ConsumerState<_TemplateEditorSheet> createState() =>
      _TemplateEditorSheetState();
}

class _TemplateEditorSheetState extends ConsumerState<_TemplateEditorSheet> {
  late final TextEditingController _exampleController;
  int? _selectedSourceId;

  @override
  void initState() {
    super.initState();
    _exampleController = TextEditingController(
      text: widget.existing?.exampleSms ?? '',
    );
    _selectedSourceId = widget.existing?.financialSourceId ??
        (widget.sources.length == 1 ? widget.sources.first.id : null);
  }

  @override
  void dispose() {
    _exampleController.dispose();
    super.dispose();
  }

  void _save() {
    final example = _exampleController.text.trim();
    final currency = ref.read(selectedCurrencyProvider);
    final analysis = SmsTemplateEngine.analyze(example, currency: currency);

    if (!analysis.isValid || _selectedSourceId == null) return;

    Navigator.of(context).pop(
      SmsCustomTemplate(
        id: widget.existing?.id ??
            'tpl_${DateTime.now().microsecondsSinceEpoch}',
        exampleSms: example,
        financialSourceId: _selectedSourceId!,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final currency = ref.watch(selectedCurrencyProvider);

    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final maxHeight = MediaQuery.of(context).size.height * 0.9;

    final example = _exampleController.text;
    final analysis = SmsTemplateEngine.analyze(example, currency: currency);
    final canSave = analysis.isValid && _selectedSourceId != null;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SheetHandle(),
              const SizedBox(height: 18),
              _EditorHeader(isEditing: widget.existing != null),
              const SizedBox(height: 22),
              const _FieldLabel(label: 'Example message'),
              const SizedBox(height: 8),
              TextField(
                controller: _exampleController,
                onChanged: (_) => setState(() {}),
                minLines: 3,
                maxLines: 6,
                style: theme.textTheme.bodyMedium?.copyWith(height: 1.45),
                decoration: InputDecoration(
                  hintText:
                  'e.g. Rs. 1500.00 debited from A/C 1234 on '
                      '14/10/2026 10:30:22. Remarks: KFC Payment',
                  hintStyle: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant.withValues(alpha: 0.7),
                    height: 1.45,
                  ),
                  filled: true,
                  fillColor: scheme.surfaceContainerHigh,
                  contentPadding: const EdgeInsets.all(16),
                  border: _pillBorder(),
                  enabledBorder: _pillBorder(),
                  focusedBorder: _pillBorder(
                    BorderSide(color: scheme.primary, width: 2),
                  ),
                ),
              ),
              if (example.trim().isNotEmpty) ...[
                const SizedBox(height: 16),
                _AnalysisPanel(
                  analysis: analysis,
                  currency: currency,
                ),
              ],
              const SizedBox(height: 22),
              const _FieldLabel(label: 'Import to account'),
              const SizedBox(height: 8),
              _AccountPicker(
                sources: widget.sources,
                selectedId: _selectedSourceId,
                onChanged: (id) => setState(() => _selectedSourceId = id),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: canSave ? _save : null,
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: Text(
                    widget.existing == null
                        ? 'Save template'
                        : 'Update template',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                ),
              ),
              if (!canSave && example.trim().isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  _selectedSourceId == null
                      ? 'Choose an account to continue.'
                      : 'Fix the message above to continue.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
              SizedBox(height: MediaQuery.of(context).padding.bottom + 8),
            ],
          ),
        ),
      ),
    );
  }

  OutlineInputBorder _pillBorder([BorderSide side = BorderSide.none]) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(20),
      borderSide: side,
    );
  }
}

class _EditorHeader extends StatelessWidget {
  final bool isEditing;

  const _EditorHeader({required this.isEditing});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final m3e = M3ETheme.of(context);

    return Row(
      children: [
        ScallopBadge(
          icon: isEditing ? Icons.edit_rounded : Icons.add_rounded,
          accent: scheme.primary,
          size: 44,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isEditing ? 'Edit template' : 'Add template',
                style: m3e.typography.emphasized.titleLarge.copyWith(
                  color: scheme.onSurface,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Paste one real message from your bank',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _AnalysisPanel extends StatelessWidget {
  final SmsTemplateAnalysis analysis;
  final Currency currency;

  const _AnalysisPanel({required this.analysis, required this.currency});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    if (!analysis.isValid) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: scheme.errorContainer.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.error_outline_rounded, size: 18, color: scheme.error),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                analysis.error!,
                style: theme.textTheme.bodySmall?.copyWith(
                  height: 1.45,
                  color: scheme.onErrorContainer,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: scheme.tertiaryContainer.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ScallopBadge(
                icon: Icons.check_rounded,
                accent: scheme.tertiary,
                size: 36,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Detected from your example',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _AnalysisRow(
            label: 'Type',
            value: analysis.type == 'income' ? 'Income' : 'Expense',
          ),
          _AnalysisRow(
            label: 'Amount',
            value: formatMoney(analysis.amountMinor!, currency),
          ),
          _AnalysisRow(
            label: 'Date and time',
            value: analysis.transactionDate != null
                ? _formatDate(analysis.transactionDate!)
                : 'Not found — message time used',
          ),
          _AnalysisRow(
            label: 'Remarks',
            value: analysis.remarks ?? 'Not found — imported without remarks',
            isLast: true,
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(date.day)}/${two(date.month)}/${date.year} '
        '${two(date.hour)}:${two(date.minute)}';
  }
}

class _AnalysisRow extends StatelessWidget {
  final String label;
  final String value;
  final bool isLast;

  const _AnalysisRow({
    required this.label,
    required this.value,
    this.isLast = false,
  });

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;

    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 92,
            child: Text(label, style: TextStyle(fontSize: 12.5, color: muted)),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  final String label;

  const _FieldLabel({required this.label});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final m3e = M3ETheme.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Text(
        label,
        style: m3e.typography.emphasized.titleSmall.copyWith(
          color: scheme.primary,
        ),
      ),
    );
  }
}

class _AccountPicker extends StatelessWidget {
  final List<FinancialSource> sources;
  final int? selectedId;
  final ValueChanged<int?> onChanged;

  const _AccountPicker({
    required this.sources,
    required this.selectedId,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return DropdownButtonFormField<int>(
      initialValue: selectedId,
      isExpanded: true,
      decoration: InputDecoration(
        prefixIcon: const Icon(Icons.account_balance_outlined),
        filled: true,
        fillColor: scheme.surfaceContainerHigh,
        contentPadding: const EdgeInsets.symmetric(vertical: 16),
        hintText: 'Choose an account',
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: BorderSide(color: scheme.primary, width: 2),
        ),
      ),
      items: [
        for (final source in sources)
          DropdownMenuItem<int>(
            value: source.id,
            child: Text(
              source.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodyMedium,
            ),
          ),
      ],
      onChanged: onChanged,
    );
  }
}