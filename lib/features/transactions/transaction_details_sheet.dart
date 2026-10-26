import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/calendar/nepali_date.dart';
import '../../core/currency/currency.dart';
import '../../core/database/app_database.dart';
import '../../providers/calendar_provider.dart';
import '../../providers/category_provider.dart';
import '../../providers/currency_provider.dart';
import '../../providers/financial_source_provider.dart';
import '../../providers/transaction_controller.dart';
import '../settings/widgets/expressive_bits.dart';
import 'edit_transaction_sheet.dart';

Future<void> showTransactionDetails(
    BuildContext context,
    Transaction transaction,
    ) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Theme.of(context).colorScheme.surfaceContainerLow,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(36)),
    ),
    showDragHandle: false,
    builder: (_) => TransactionDetailsSheet(transaction: transaction),
  );
}

/// Large outer corners on the first/last row, small ones in between.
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

class _DetailData {
  final IconData icon;
  final String label;
  final String value;
  final String? secondaryValue;

  const _DetailData({
    required this.icon,
    required this.label,
    required this.value,
    this.secondaryValue,
  });
}

class TransactionDetailsSheet extends ConsumerWidget {
  final Transaction transaction;

  const TransactionDetailsSheet({super.key, required this.transaction});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final m3e = M3ETheme.of(context);

    final isTransfer = transaction.type == 'transfer';
    final isExpense = transaction.type == 'expense';
    final accent = isTransfer
        ? scheme.onSurfaceVariant
        : (isExpense ? scheme.error : scheme.primary);
    final onAccent = isTransfer
        ? scheme.surface
        : (isExpense ? scheme.onError : scheme.onPrimary);
    final sign = isTransfer ? '\u2194' : (isExpense ? '-' : '+');
    final fallbackIcon = isTransfer
        ? Icons.swap_horiz_rounded
        : isExpense
        ? Icons.arrow_upward_rounded
        : Icons.arrow_downward_rounded;

    final currency = ref.watch(selectedCurrencyProvider);
    final amount = formatMoney(transaction.amountMinor.abs(), currency);

    final categories =
        ref.watch(activeCategoriesProvider).asData?.value ?? const <Category>[];
    final category = _categoryFor(categories);

    final sourceId = transaction.financialSourceId;
    final source = sourceId == null
        ? null
        : ref.watch(financialSourceByIdProvider(sourceId)).asData?.value;

    final merchant = transaction.merchant?.trim();
    final note = transaction.note?.trim();
    final showBs = ref.watch(showBsDatesProvider);

    final emoji = category?.icon?.trim();

    final details = <_DetailData>[
      _DetailData(
        icon: Icons.account_balance_wallet_outlined,
        label: 'Account',
        value: source?.name ?? 'Manual entry',
      ),
      _DetailData(
        icon: Icons.storefront_outlined,
        label: 'Merchant / Payee',
        value: (merchant != null && merchant.isNotEmpty) ? merchant : 'Not set',
      ),
      if (note != null && note.isNotEmpty)
        _DetailData(icon: Icons.notes_outlined, label: 'Note', value: note),
      _DetailData(
        icon: Icons.calendar_today_outlined,
        label: 'Date',
        value: DateFormat(
          'EEEE, MMMM d, yyyy',
        ).format(transaction.transactionDate),
        secondaryValue: showBs ? formatBsDate(transaction.transactionDate) : null,
      ),
    ];

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          20,
          12,
          20,
          20 + MediaQuery.paddingOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SheetHandle(),
            const SizedBox(height: 18),

            // ── Header ──────────────────────────────────────────────────
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                (emoji != null && emoji.isNotEmpty)
                    ? ScallopBadge(emoji: emoji, accent: accent, size: 52)
                    : ScallopBadge(icon: fallbackIcon, accent: accent, size: 52),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        category?.name ?? 'Uncategorized',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: m3e.typography.emphasized.titleLarge.copyWith(
                          color: scheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 6),
                      _TypePill(type: transaction.type),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  tooltip: 'Close',
                  icon: const Icon(Icons.close_rounded, size: 22),
                  style: IconButton.styleFrom(
                    backgroundColor: scheme.surfaceContainerHighest,
                    foregroundColor: scheme.onSurface,
                    fixedSize: const Size(44, 44),
                    shape: const CircleBorder(),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 20),

            _AmountHero(
              amountText: '$sign $amount',
              accent: accent,
              onAccent: onAccent,
              typeIcon: fallbackIcon,
              transaction: transaction,
            ),

            const SizedBox(height: 24),

            const _SectionLabel(text: 'Details'),
            const SizedBox(height: 10),

            for (int i = 0; i < details.length; i++) ...[
              _DetailTile(
                data: details[i],
                borderRadius: _groupRadius(i, details.length),
              ),
              if (i != details.length - 1) const SizedBox(height: 3),
            ],

            const SizedBox(height: 24),

            const _SectionLabel(text: 'Actions'),
            const SizedBox(height: 10),

            SizedBox(
              width: double.infinity,
              height: 56,
              child: FilledButton.icon(
                onPressed: () async {
                  final saved = await showEditTransactionSheet(
                    context,
                    transaction,
                  );
                  if (saved == true && context.mounted) {
                    Navigator.of(context).pop();
                  }
                },
                icon: const Icon(Icons.edit_outlined),
                label: const Text(
                  'Edit transaction',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                ),
                style: FilledButton.styleFrom(shape: const StadiumBorder()),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              height: 56,
              child: FilledButton.icon(
                onPressed: () => _confirmDelete(context, ref),
                icon: const Icon(Icons.delete_outline_rounded, size: 20),
                label: const Text(
                  'Delete transaction',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: scheme.errorContainer,
                  foregroundColor: scheme.onErrorContainer,
                  shape: const StadiumBorder(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => const _DeleteConfirmDialog(),
    );

    if (confirmed != true) return;

    try {
      await ref
          .read(transactionControllerProvider)
          .deleteTransaction(transaction.id);

      if (context.mounted) Navigator.of(context).pop();
    } catch (e) {
      if (!context.mounted) return;
      final scheme = Theme.of(context).colorScheme;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(
                Icons.error_outline_rounded,
                color: scheme.onErrorContainer,
                size: 20,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Could not delete transaction: $e',
                  style: TextStyle(
                    color: scheme.onErrorContainer,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          behavior: SnackBarBehavior.floating,
          backgroundColor: scheme.errorContainer,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        ),
      );
    }
  }

  Category? _categoryFor(List<Category> categories) {
    for (final category in categories) {
      if (category.id == transaction.categoryId) return category;
    }
    return null;
  }
}

// ─────────────────────────────────────────────────────────────────────────
// Amount hero
// ─────────────────────────────────────────────────────────────────────────

class _AmountHero extends StatelessWidget {
  final String amountText;
  final Color accent;
  final Color onAccent;
  final IconData typeIcon;
  final Transaction transaction;

  const _AmountHero({
    required this.amountText,
    required this.accent,
    required this.onAccent,
    required this.typeIcon,
    required this.transaction,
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
                      'Amount',
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: onContainer.withValues(alpha: 0.8),
                      ),
                    ),
                    const SizedBox(height: 4),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        amountText,
                        style: m3e.typography.emphasized.headlineMedium
                            .copyWith(
                          color: onContainer,
                          fontSize: 36,
                          letterSpacing: -1,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Container(
                width: 76,
                height: 76,
                decoration: ShapeDecoration(color: accent, shape: kScallop),
                alignment: Alignment.center,
                child: Icon(typeIcon, size: 34, color: onAccent),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              HeroPill(
                icon: transaction.isConfirmed
                    ? Icons.verified_rounded
                    : Icons.pending_outlined,
                label: transaction.isConfirmed ? 'Confirmed' : 'Pending',
                color: onContainer,
              ),
              HeroPill(
                icon: _sourceIcon(transaction.source),
                label: _sourceLabel(transaction.source),
                color: onContainer,
              ),
              HeroPill(
                icon: Icons.schedule_rounded,
                label:
                'Recorded ${DateFormat('MMM d, yyyy').format(transaction.createdAt)}',
                color: onContainer,
              ),
            ],
          ),
        ],
      ),
    );
  }

  static String _sourceLabel(String source) => switch (source) {
    'manual' => 'Manual entry',
    'sms' => 'From SMS',
    'subscription' => 'Subscription',
    _ => 'Imported',
  };

  static IconData _sourceIcon(String source) => switch (source) {
    'manual' => Icons.edit_outlined,
    'sms' => Icons.sms_outlined,
    'subscription' => Icons.autorenew_rounded,
    _ => Icons.sync_rounded,
  };
}

// ─────────────────────────────────────────────────────────────────────────
// Section label
// ─────────────────────────────────────────────────────────────────────────

class _SectionLabel extends StatelessWidget {
  final String text;

  const _SectionLabel({required this.text});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final m3e = M3ETheme.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Text(
        text,
        style: m3e.typography.emphasized.titleSmall.copyWith(
          color: scheme.primary,
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────
// Type pill
// ─────────────────────────────────────────────────────────────────────────

class _TypePill extends StatelessWidget {
  final String type;

  const _TypePill({required this.type});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    final isTransfer = type == 'transfer';
    final isExpense = type == 'expense';

    final color = isTransfer
        ? scheme.onSurfaceVariant
        : (isExpense ? scheme.error : scheme.primary);

    final (label, icon) = isTransfer
        ? ('Transfer', Icons.swap_horiz_rounded)
        : isExpense
        ? ('Expense', Icons.arrow_upward_rounded)
        : ('Income', Icons.arrow_downward_rounded);

    return HeroPill(icon: icon, label: label, color: color);
  }
}

// ─────────────────────────────────────────────────────────────────────────
// Detail tile
// ─────────────────────────────────────────────────────────────────────────

class _DetailTile extends StatelessWidget {
  final _DetailData data;
  final BorderRadius borderRadius;

  const _DetailTile({required this.data, required this.borderRadius});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Material(
      color: scheme.surfaceContainerHigh,
      shape: RoundedRectangleBorder(borderRadius: borderRadius),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            ScallopBadge(icon: data.icon, accent: scheme.primary, size: 44),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    data.label,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    data.value,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: scheme.onSurface,
                    ),
                  ),
                  if (data.secondaryValue != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      data.secondaryValue!,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────
// Delete confirmation dialog
// ─────────────────────────────────────────────────────────────────────────

class _DeleteConfirmDialog extends StatelessWidget {
  const _DeleteConfirmDialog();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final m3e = M3ETheme.of(context);

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(36)),
      backgroundColor: scheme.surfaceContainerHigh,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: ScallopBadge(
                  icon: Icons.delete_outline_rounded,
                  accent: scheme.error,
                  size: 76,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Delete transaction?',
                textAlign: TextAlign.center,
                style: m3e.typography.emphasized.titleLarge.copyWith(
                  color: scheme.onSurface,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'This removes the transaction permanently. This cannot be '
                    'undone.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 52,
                      child: FilledButton.tonal(
                        onPressed: () => Navigator.of(context).pop(false),
                        style: FilledButton.styleFrom(
                          shape: const StadiumBorder(),
                        ),
                        child: const Text(
                          'Cancel',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: SizedBox(
                      height: 52,
                      child: FilledButton(
                        onPressed: () => Navigator.of(context).pop(true),
                        style: FilledButton.styleFrom(
                          backgroundColor: scheme.error,
                          foregroundColor: scheme.onError,
                          shape: const StadiumBorder(),
                        ),
                        child: const Text(
                          'Delete',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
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