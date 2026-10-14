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

/// Read-only summary of a transaction, with an edit action that opens the
/// correction form.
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
    final color = isTransfer
        ? scheme.onSurfaceVariant
        : (isExpense ? scheme.error : scheme.primary);
    final sign = isTransfer ? '\u2194' : (isExpense ? '-' : '+');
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

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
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
          const SizedBox(height: 18),

          Row(
            children: [
              _TypeChip(type: transaction.type),
              const Spacer(),
              Text(
                transaction.isConfirmed ? 'Confirmed' : 'Pending',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          Text(
            '$sign $amount',
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          const SizedBox(height: 20),

          Divider(color: scheme.outlineVariant.withValues(alpha: 0.5)),

          _DetailRow(
            icon: Icons.category_outlined,
            label: 'Category',
            value: category?.name ?? 'Uncategorized',
          ),
          _DetailRow(
            icon: Icons.account_balance_wallet_outlined,
            label: 'Account',
            value: source?.name ?? 'Manual entry',
          ),
          _DetailRow(
            icon: Icons.storefront_outlined,
            label: 'Merchant / Payee',
            value: (merchant != null && merchant.isNotEmpty)
                ? merchant
                : 'Not set',
          ),
          _DetailRow(
            icon: Icons.notes_outlined,
            label: 'Note',
            value: (note != null && note.isNotEmpty) ? note : 'No note',
          ),
          _DetailRow(
            icon: Icons.calendar_today_outlined,
            label: 'Date',
            value: DateFormat('EEEE, MMMM d, yyyy')
                .format(transaction.transactionDate),
            secondaryValue: showBs
                ? formatBsDate(transaction.transactionDate)
                : null,
          ),

          const SizedBox(height: 8),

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
        ],
      ),
    );
  }

  Category? _categoryFor(List<Category> categories) {
    for (final category in categories) {
      if (category.id == transaction.categoryId) return category;
    }
    return null;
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
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 19, color: scheme.onSurfaceVariant),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 2),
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
