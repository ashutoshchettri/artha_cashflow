import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/database/app_database.dart';
import '../../../providers/dao_providers.dart';
import '../../../providers/home_provider.dart';
import 'transaction_empty_state.dart';

class SectionTitle extends StatelessWidget {
  final String title;

  const SectionTitle({
    super.key,
    required this.title,
  });

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
    );
  }
}

class RecentTransactionsSection extends ConsumerWidget {
  final AsyncValue<HomeOverview> transactions;

  const RecentTransactionsSection({
    super.key,
    required this.transactions,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const SectionTitle(title: 'Recent transactions'),
            TextButton(
              onPressed: () {},
              child: const Text('View all'),
            ),
          ],
        ),

        const SizedBox(height: 10),

        SizedBox(
          width: double.infinity,
          child: Material(
            color: colorScheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(20),
            clipBehavior: Clip.antiAlias,
            child: transactions.when(
              skipLoadingOnReload: false,
              skipLoadingOnRefresh: false,
              loading: () => const TransactionsLoading(),
              error: (_, __) => const TransactionsError(),
              data: (overview) {
                if (overview.transactions.isEmpty) {
                  return const TransactionEmptyState();
                }

                final items = overview.transactions.take(5).toList();

                return Column(
                  children: [
                    for (int i = 0; i < items.length; i++)
                      TransactionWithCategory(
                        transaction: items[i],
                        showDivider: i != items.length - 1,
                      ),
                  ],
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

class TransactionWithCategory extends ConsumerWidget {
  final Transaction transaction;
  final bool showDivider;

  const TransactionWithCategory({
    super.key,
    required this.transaction,
    required this.showDivider,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;

    return FutureBuilder<Category?>(
      future: transaction.categoryId == null
          ? Future.value(null)
          : ref
              .read(categoryDaoProvider)
              .getCategoryById(transaction.categoryId!),
      builder: (context, snapshot) {
        return Column(
          children: [
            TransactionTile(
              transaction: transaction,
              categoryName: snapshot.data?.name,
            ),
            if (showDivider)
              Divider(
                height: 1,
                indent: 72,
                endIndent: 16,
                color: colorScheme.outline.withOpacity(0.12),
              ),
          ],
        );
      },
    );
  }
}

class TransactionTile extends StatelessWidget {
  final Transaction transaction;
  final String? categoryName;

  const TransactionTile({
    super.key,
    required this.transaction,
    this.categoryName,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    final isExpense = transaction.type == 'expense';
    final color = isExpense ? colorScheme.error : colorScheme.primary;
    final icon = isExpense
        ? Icons.shopping_bag_outlined
        : Icons.account_balance_wallet_outlined;
    final amount = transaction.amountMinor / 100;
    final timeLabel =
        DateFormat('h:mm a').format(transaction.transactionDate);

    final merchant = transaction.merchant?.trim();
    final hasMerchant = merchant != null && merchant.isNotEmpty;
    final merchantName = hasMerchant ? merchant! : 'Unnamed';

    final category = categoryName?.trim();
    final hasCategory = category != null && category.isNotEmpty;

    final secondaryParts = <String>[];
    if (hasCategory) secondaryParts.add(category!);
    secondaryParts.add(timeLabel);

    return InkWell(
      onTap: () {},
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: color.withOpacity(0.10),
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(icon, color: color, size: 21),
            ),

            const SizedBox(width: 13),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    merchantName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                    ),
                  ),

                  const SizedBox(height: 5),

                  Text(
                    secondaryParts.join(' • '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),

                  if (transaction.note != null &&
                      transaction.note!.trim().isNotEmpty) ...[
                    const SizedBox(height: 5),
                    Text(
                      transaction.note!.trim(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontStyle: FontStyle.italic,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(width: 10),

            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '${isExpense ? '-' : '+'} '
                  '${NumberFormat.currency(
                    symbol: 'NPR ',
                    decimalDigits: 2,
                  ).format(amount)}',
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.w700,
                    fontSize: 13.5,
                  ),
                ),

                const SizedBox(height: 5),

                if (transaction.isConfirmed)
                  Icon(
                    Icons.check_circle_outline_rounded,
                    size: 14,
                    color: colorScheme.onSurfaceVariant,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
