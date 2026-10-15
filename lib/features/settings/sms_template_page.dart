 import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/currency/currency.dart';
import '../../core/database/app_database.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_app_bar.dart';
import '../../providers/currency_provider.dart';
import '../../providers/dao_providers.dart';
import '../../providers/transaction_controller.dart';
import '../sms_sync/custom_sms_template.dart';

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

  Future<void> _persist() async {
    await ref
        .read(appSettingsDaoProvider)
        .setValue(smsTemplatesSettingKey, encodeSmsTemplates(_templates));
  }

  Future<void> _openEditor({SmsCustomTemplate? existing}) async {
    final updated = await showModalBottomSheet<SmsCustomTemplate>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: _sheetColor(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => _TemplateEditorSheet(
        sources: _sources,
        existing: existing,
      ),
    );

    if (updated == null || !mounted) return;

    setState(() {
      _templates = [
        for (final template in _templates)
          if (template.id != updated.id) template,
        updated,
      ];
    });

    try {
      await _persist();
      ref.read(transactionControllerProvider).refreshTransactionProviders();
    } catch (e) {
      if (!mounted) return;
      _snack(context, 'Could not save template: $e', isError: true);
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

    setState(() {
      _templates = [
        for (final t in _templates)
          if (t.id != template.id) t,
      ];
    });

    try {
      await _persist();
      if (!mounted) return;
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final surface = isDark ? scheme.surface : AppColors.neutral;
    final cardColor = scheme.surfaceContainerHigh;

    return Scaffold(
      backgroundColor: surface,
      appBar: const AppAppBar(title: 'Custom SMS Template'),
      floatingActionButton: _loading || _sources.isEmpty
          ? null
          : FloatingActionButton.extended(
              onPressed: () => _openEditor(),
              backgroundColor: scheme.primary,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add_rounded),
              label: const Text(
                'Add template',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
      body: _buildBody(context, cardColor, isDark),
    );
  }

  Widget _buildBody(BuildContext context, Color cardColor, bool isDark) {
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
              Icon(Icons.error_outline_rounded,
                  size: 44, color: scheme.error),
              const SizedBox(height: 12),
              Text(
                'Could not load templates',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurface,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 16),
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

    final bottomInset = MediaQuery.of(context).padding.bottom;

    return ListView(
      padding: EdgeInsets.fromLTRB(20, 16, 20, 100 + bottomInset),
      children: [
        _buildIntroCard(context, cardColor, isDark),
        const SizedBox(height: 20),
        if (_sources.isEmpty) ...[
          _buildNoAccountsCard(context, cardColor, isDark),
        ] else ...[
          Text(
            'Your templates',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Checked in order; the first matching template is used.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 12),
          if (_templates.isEmpty)
            _buildEmptyTemplatesCard(context, cardColor, isDark)
          else
            ..._templates.map(
              (template) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _buildTemplateCard(
                  context,
                  template: template,
                  cardColor: cardColor,
                  isDark: isDark,
                ),
              ),
            ),
        ],
      ],
    );
  }

  Widget _buildIntroCard(BuildContext context, Color cardColor, bool isDark) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.account_balance_outlined, size: 30, color: scheme.primary),
          const SizedBox(height: 14),
          Text(
            'Teach Artha your bank\'s format',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Some banks send messages the built-in parser does not understand. '
                'Paste one real example message and Artha figures out where the '
                'amount, date and remarks are, and whether it is an expense or '
                'an income. New messages in the same format are imported '
                'straight into the account you choose here.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNoAccountsCard(
      BuildContext context,
      Color cardColor,
      bool isDark,
      ) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.info_outline_rounded,
                  size: 20, color: scheme.error),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'No accounts yet',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'A template imports messages into an account. Create an account '
                'on the Accounts page first, then come back.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyTemplatesCard(
      BuildContext context,
      Color cardColor,
      bool isDark,
      ) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 30, horizontal: 20),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: scheme.primary.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.rule_outlined,
              color: scheme.primary,
              size: 24,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'No custom templates yet',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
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

  Widget _buildTemplateCard(
      BuildContext context, {
      required SmsCustomTemplate template,
      required Color cardColor,
      required bool isDark,
      }) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final currency = ref.watch(selectedCurrencyProvider);

    final analysis = SmsTemplateEngine.analyze(
      template.exampleSms,
      currency: currency,
    );
    final accountName = _accountName(template.financialSourceId);
    final firstLine = template.exampleSms.split('\n').first.trim();

    return Material(
      color: cardColor,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => _openEditor(existing: template),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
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
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: scheme.primary.withValues(
                        alpha: isDark ? 0.20 : 0.10,
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.sms_outlined,
                      color: scheme.primary,
                      size: 21,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      firstLine.length > 90
                          ? '${firstLine.substring(0, 90)}…'
                          : firstLine,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13.5,
                        height: 1.35,
                        color: scheme.onSurface,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    onPressed: () => _deleteTemplate(template),
                    tooltip: 'Delete template',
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
                  _DetectedChip(
                    icon: analysis.type == 'income'
                        ? Icons.south_west_rounded
                        : Icons.north_east_rounded,
                    label: analysis.isValid
                        ? (analysis.type == 'income' ? 'Income' : 'Expense')
                        : 'Needs attention',
                    color: analysis.isValid
                        ? (analysis.type == 'income'
                        ? scheme.tertiary
                        : scheme.error)
                        : scheme.error,
                  ),
                  if (analysis.isValid && analysis.amountMinor != null)
                    _DetectedChip(
                      icon: Icons.currency_rupee_rounded,
                      label: formatMoney(analysis.amountMinor!, currency),
                      color: scheme.primary,
                    ),
                  _DetectedChip(
                    icon: Icons.account_balance_wallet_outlined,
                    label: accountName ?? 'Account was deleted',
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

  Color _sheetColor(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return isDark ? scheme.surfaceContainerHigh : Colors.white;
  }

  void _snack(BuildContext context, String message, {bool isError = false}) {
    final scheme = Theme.of(context).colorScheme;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            message,
            style: TextStyle(
              color: isError ? scheme.onErrorContainer : scheme.onPrimaryContainer,
              fontWeight: FontWeight.w500,
            ),
          ),
          behavior: SnackBarBehavior.floating,
          backgroundColor:
              isError ? scheme.errorContainer : scheme.primaryContainer,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      );
  }
}

class _DetectedChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _DetectedChip({
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(100),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _TemplateEditorSheet extends ConsumerStatefulWidget {
  final List<FinancialSource> sources;
  final SmsCustomTemplate? existing;

  const _TemplateEditorSheet({
    required this.sources,
    required this.existing,
  });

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
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: scheme.outlineVariant.withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                widget.existing == null ? 'Add template' : 'Edit template',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                  color: scheme.onSurface,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Paste one real message from your bank',
                style: TextStyle(
                  fontSize: 13,
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: _exampleController,
                onChanged: (_) => setState(() {}),
                minLines: 3,
                maxLines: 6,
                decoration: InputDecoration(
                  hintText: 'e.g. Rs. 1500.00 debited from A/C 1234 on '
                      '14/10/2026 10:30:22. Remarks: KFC Payment',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              _buildAnalysisPanel(theme, scheme, currency, analysis),
              const SizedBox(height: 20),
              Text(
                'Import to account',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Matching messages are added to this account.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<int>(
                initialValue: _selectedSourceId,
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.account_balance_outlined),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                hint: const Text('Choose an account'),
                items: [
                  for (final source in widget.sources)
                    DropdownMenuItem<int>(
                      value: source.id,
                      child: Text('${source.name} · ${source.type}'),
                    ),
                ],
                onChanged: (value) =>
                    setState(() => _selectedSourceId = value),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: canSave ? _save : null,
                  style: FilledButton.styleFrom(
                    backgroundColor: scheme.primary,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    widget.existing == null ? 'Save template' : 'Update template',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                      color: canSave ? Colors.white : null,
                    ),
                  ),
                ),
              ),
              SizedBox(height: MediaQuery.of(context).padding.bottom + 8),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAnalysisPanel(
      ThemeData theme,
      ColorScheme scheme,
      Currency currency,
      SmsTemplateAnalysis analysis,
      ) {
    if (_exampleController.text.trim().isEmpty) {
      return const SizedBox.shrink();
    }

    if (!analysis.isValid) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: scheme.errorContainer.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.error_outline_rounded, size: 18, color: scheme.error),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                analysis.error!,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.4,
                  color: scheme.onErrorContainer,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: scheme.tertiaryContainer.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.check_circle_rounded,
                  size: 18, color: scheme.tertiary),
              const SizedBox(width: 8),
              Text(
                'Detected from your example',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurface,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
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
    String two(int number) => number.toString().padLeft(2, '0');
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
            child: Text(
              label,
              style: TextStyle(fontSize: 12.5, color: muted),
            ),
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
