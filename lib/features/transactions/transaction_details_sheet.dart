import 'package:flutter/material.dart';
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
import 'edit_transaction_sheet.dart';

/// Opens the details sheet for [transaction].
Future<void> showTransactionDetails(
  BuildContext context,
  Transaction transaction,
) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Theme.of(context).colorScheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => TransactionDetailsSheet(transaction: transaction),
  );
}

/// Read-only summary of a transaction, with the actions that fix or remove it.
///
/// Layout, top to bottom: a hero with the category, type and amount; a single
/// card grouping the secondary details; a quiet line describing where the
/// record came from; and the edit / delete actions.
class TransactionDetailsSheet extends ConsumerWidget {
  final Transaction transaction;

  const TransactionDetailsSheet({
    super.key,
    required this.transaction,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final isTransfer = transaction.type == 'transfer';
    final isExpense = transaction.type == 'expense';
    final accent = isTransfer
        ? scheme.onSurfaceVariant
        : (isExpense ? scheme.error : scheme.primary);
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
    final rawMessage = transaction.rawMessage?.trim();
    final showBs = ref.watch(showBsDatesProvider);

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: scheme.onSurfaceVariant.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Hero: category, type and amount.
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _CategoryAvatar(
                  category: category,
                  fallbackIcon: fallbackIcon,
                  accent: accent,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        category?.name ?? 'Uncategorized',
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          _TypeChip(type: transaction.type),
                          if (!transaction.isConfirmed) ...[
                            const SizedBox(width: 8),
                            const _PendingBadge(),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              '$sign $amount',
              style: TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.5,
                color: accent,
              ),
            ),
            const SizedBox(height: 20),
            // Secondary details, grouped in one card.
            Container(
              decoration: BoxDecoration(
                color: scheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: scheme.outlineVariant.withValues(alpha: 0.4),
                ),
              ),
              child: Column(
                children: [
                  _DetailRow(
                    icon: Icons.account_balance_wallet_outlined,
                    label: 'Account',
                    value: source?.name ?? 'Manual entry',
                  ),
                  const _CardDivider(),
                  _DetailRow(
                    icon: Icons.storefront_outlined,
                    label: 'Merchant / Payee',
                    value: (merchant != null && merchant.isNotEmpty)
                        ? merchant
                        : 'Not set',
                  ),
                  if (note != null && note.isNotEmpty) ...[
                    const _CardDivider(),
                    _DetailRow(
                      icon: Icons.notes_outlined,
                      label: 'Note',
                      value: note,
                    ),
                  ],
                  const _CardDivider(),
                  _DetailRow(
                    icon: Icons.calendar_today_outlined,
                    label: 'Date',
                    value: DateFormat('EEEE, MMMM d, yyyy')
                        .format(transaction.transactionDate),
                    secondaryValue:
                        showBs ? formatBsDate(transaction.transactionDate) : null,
                  ),
                ],
              ),
            ),

            // The original message, when the record was parsed from an SMS.
            if (rawMessage != null && rawMessage.isNotEmpty) ...[
              const SizedBox(height: 12),
              _RawMessageBox(message: rawMessage),
            ],

            const SizedBox(height: 14),
            Text(
              'Recorded ${DateFormat('MMM d, yyyy').format(transaction.createdAt)}'
              ' \u00b7 ${_sourceLabel(transaction.source)}',
              style: TextStyle(
                fontSize: 12,
                color: scheme.onSurfaceVariant,
              ),
            ),

            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: FilledButton.icon(
                onPressed: () async {
                  final saved = await showEditTransactionSheet(
                    context,
                    transaction,
                  );

                  // The list refreshes behind the sheet; close it so the user
                  // sees the corrected row.
                  if (saved == true && context.mounted) {
                    Navigator.of(context).pop();
                  }
                },
                icon: const Icon(Icons.edit_outlined),
                label: const Text(
                  'Edit',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
                style: FilledButton.styleFrom(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
            ),
            SizedBox(
              width: double.infinity,
              child: TextButton.icon(
                onPressed: () => _confirmDelete(context, ref),
                icon: const Icon(Icons.delete_outline, size: 19),
                label: Text(
                  'Delete',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: scheme.error,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Removes the transaction after an explicit confirmation, then closes the
  /// sheet. The controller invalidates the list providers behind it.
  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete transaction?'),
        content: const Text(
          'This removes the transaction permanently. This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogContext).colorScheme.error,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    await ref
        .read(transactionControllerProvider)
        .deleteTransaction(transaction.id);

    if (context.mounted) {
      Navigator.of(context).pop();
    }
  }

  Category? _categoryFor(List<Category> categories) {
    for (final category in categories) {
      if (category.id == transaction.categoryId) return category;
    }
    return null;
  }

  /// Human-readable provenance of the record, shown in the meta line.
  static String _sourceLabel(String source) => switch (source) {
        'manual' => 'Manual entry',
        'sms' => 'Detected from SMS',
        _ => 'Imported automatically',
      };
}

/// The category's emoji in a tinted tile, falling back to the transaction
/// type's icon when the transaction is uncategorized.
class _CategoryAvatar extends StatelessWidget {
  final Category? category;
  final IconData fallbackIcon;
  final Color accent;

  const _CategoryAvatar({
    required this.category,
    required this.fallbackIcon,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final emoji = category?.icon?.trim();

    return Container(
      width: 52,
      height: 52,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: scheme.primary.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(16),
      ),
      child: (emoji != null && emoji.isNotEmpty)
          ? Text(emoji, style: const TextStyle(fontSize: 26))
          : Icon(fallbackIcon, size: 24, color: accent),
    );
  }
}

/// Status pill for transactions that still need confirmation.
class _PendingBadge extends StatelessWidget {
  const _PendingBadge();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: scheme.tertiaryContainer.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: scheme.tertiary,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 5),
          Text(
            'Pending',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: scheme.onTertiaryContainer,
            ),
          ),
        ],
      ),
    );
  }
}

class _TypeChip extends StatelessWidget {
  final String type;

  const _TypeChip({required this.type});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    final isTransfer = type == 'transfer';
    final isExpense = type == 'expense';

    final color = isTransfer
        ? scheme.onSurfaceVariant
        : (isExpense ? scheme.error : scheme.primary);

    final (label, icon) = isTransfer
        ? ('Transfer', Icons.swap_horiz)
        : isExpense
            ? ('Expense', Icons.arrow_upward_rounded)
            : ('Income', Icons.arrow_downward_rounded);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

/// Hairline separator inside the details card, indented to line up with the
/// row text rather than the icon.
class _CardDivider extends StatelessWidget {
  const _CardDivider();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Divider(
      height: 1,
      indent: 46,
      endIndent: 16,
      color: scheme.outlineVariant.withValues(alpha: 0.35),
    );
  }
}

/// The original SMS text a transaction was parsed from.
class _RawMessageBox extends StatelessWidget {
  final String message;

  const _RawMessageBox({required this.message});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: 0.4),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.sms_outlined,
                size: 15,
                color: scheme.onSurfaceVariant,
              ),
              const SizedBox(width: 6),
              Text(
                'Detected from SMS',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.2,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            message,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              height: 1.4,
              color: scheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final String? secondaryValue;

  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
    this.secondaryValue,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: scheme.onSurfaceVariant),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.2,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: scheme.onSurface,
                  ),
                ),
                if (secondaryValue != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    secondaryValue!,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: scheme.primary,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}