
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:installed_apps/installed_apps.dart';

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

  bool _shouldShowTransaction(Transaction transaction) {
    if (transaction.source == 'manual') return true;

    return transaction.financialSourceId != null;
  }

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
                final items = overview.transactions
                    .where(_shouldShowTransaction)
                    .toList();

                if (items.isEmpty) {
                  return const TransactionEmptyState();
                }

                return Column(
                  children: [
                    for (int i = 0; i < items.length; i++)
                      TransactionWithAccountIcon(
                        key: ValueKey(items[i].id),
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

class TransactionWithAccountIcon extends ConsumerWidget {
  final Transaction transaction;
  final bool showDivider;

  const TransactionWithAccountIcon({
    super.key,
    required this.transaction,
    required this.showDivider,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;

    return FutureBuilder<FinancialSource?>(
      future: transaction.financialSourceId == null
          ? Future.value(null)
          : ref
          .read(financialSourceDaoProvider)
          .getSourceById(transaction.financialSourceId!),
      builder: (context, snapshot) {
        final source = snapshot.data;
        final logoPath = source?.logoPath;

        return Column(
          children: [
            TransactionTile(
              transaction: transaction,
              appIcon: logoPath != null &&
                  logoPath.startsWith('app://')
                  ? _AccountAppIcon(packageName: logoPath.substring(6))
                  : null,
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

class _AccountAppIcon extends StatelessWidget {
  final String packageName;

  const _AccountAppIcon({
    required this.packageName,
  });

  static Future<List<dynamic>>? _installedAppsFuture;

  static Future<List<dynamic>> _getInstalledApps() {
    return _installedAppsFuture ??= InstalledApps.getInstalledApps(
      excludeSystemApps: true,
      excludeNonLaunchableApps: true,
      withIcon: true,
      detectPlatformType: false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<dynamic>>(
      future: _getInstalledApps(),
      builder: (context, snapshot) {
        if (snapshot.hasData) {
          for (final app in snapshot.data!) {
            if (app.packageName == packageName) {
              final icon = app.icon;

              if (icon is Uint8List && icon.isNotEmpty) {
                return ClipRRect(
                  borderRadius: BorderRadius.circular(13),
                  child: Image.memory(
                    icon,
                    width: 46,
                    height: 46,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) =>
                    const _FallbackTransactionIcon(),
                  ),
                );
              }

              break;
            }
          }
        }

        return const _FallbackTransactionIcon();
      },
    );
  }
}

class TransactionTile extends StatelessWidget {
  final Transaction transaction;
  final Widget? appIcon;

  const TransactionTile({
    super.key,
    required this.transaction,
    this.appIcon,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    final isExpense = transaction.type == 'expense';
    final color = isExpense ? colorScheme.error : colorScheme.primary;

    final amount = transaction.amountMinor / 100;
    final timeLabel =
    DateFormat('h:mm a').format(transaction.transactionDate);

    final merchant = transaction.merchant?.trim();
    final merchantName =
    merchant != null && merchant.isNotEmpty ? merchant : 'Unnamed';

    final secondaryParts = <String>[
      if (transaction.categoryId != null) 'Transaction',
      timeLabel,
    ];

    return InkWell(
      onTap: () {},
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            SizedBox(
              width: 46,
              height: 46,
              child: appIcon ??
                  const _FallbackTransactionIcon(),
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
                    secondaryParts.last == timeLabel
                        ? timeLabel
                        : secondaryParts.join(' • '),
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

class _FallbackTransactionIcon extends StatelessWidget {
  const _FallbackTransactionIcon();

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      width: 46,
      height: 46,
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(13),
      ),
      alignment: Alignment.center,
      child: Icon(
        Icons.receipt_long_outlined,
        color: colorScheme.onSurfaceVariant,
        size: 22,
      ),
    );
  }
}
