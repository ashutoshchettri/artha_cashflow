import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:installed_apps/installed_apps.dart';

import '../../../core/calendar/nepali_date.dart';
import '../../../core/currency/currency.dart';
import '../../../core/database/app_database.dart';
import '../../../providers/calendar_provider.dart';
import '../../../providers/currency_provider.dart';
import '../../transactions/transaction_details_sheet.dart';
import '../../../providers/financial_source_provider.dart';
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
        const SectionTitle(title: 'Transactions'),
        const SizedBox(height: 10),
        transactions.when(
          skipLoadingOnReload: false,
          skipLoadingOnRefresh: false,
          loading: () => _card(
            colorScheme,
            const TransactionsLoading(),
          ),
          error: (_, _) => _card(
            colorScheme,
            const TransactionsError(),
          ),
          data: (overview) {
            final items = overview.transactions
                .where(_shouldShowTransaction)
                .toList();

            if (items.isEmpty) {
              return _card(
                colorScheme,
                const TransactionEmptyState(),
              );
            }

            final days = _groupByDay(items);

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (int d = 0; d < days.length; d++) ...[
                  _DateHeader(date: days[d].date),
                  const SizedBox(height: 8),
                  _card(
                    colorScheme,
                    Column(
                      children: [
                        for (int i = 0; i < days[d].transactions.length; i++)
                          TransactionWithAccountIcon(
                            key: ValueKey(days[d].transactions[i].id),
                            transaction: days[d].transactions[i],
                            showDivider:
                                i != days[d].transactions.length - 1,
                          ),
                      ],
                    ),
                  ),
                  if (d != days.length - 1) const SizedBox(height: 20),
                ],
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _card(ColorScheme colorScheme, Widget child) {
    return SizedBox(
      width: double.infinity,
      child: Material(
        color: colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: child,
      ),
    );
  }

  List<_TransactionDay> _groupByDay(List<Transaction> items) {
    final groups = <DateTime, List<Transaction>>{};

    for (final transaction in items) {
      final date = transaction.transactionDate;
      final day = DateTime(date.year, date.month, date.day);
      groups.putIfAbsent(day, () => []).add(transaction);
    }

    final days = groups.keys.toList()..sort((a, b) => b.compareTo(a));

    return [
      for (final day in days)
        _TransactionDay(date: day, transactions: groups[day]!),
    ];
  }
}

class _TransactionDay {
  final DateTime date;
  final List<Transaction> transactions;

  const _TransactionDay({
    required this.date,
    required this.transactions,
  });
}

class _DateHeader extends ConsumerWidget {
  final DateTime date;

  const _DateHeader({
    required this.date,
  });

  String _label() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(date.year, date.month, date.day);
    final difference = today.difference(day).inDays;

    if (difference == 0) return 'Today';
    if (difference == 1) return 'Yesterday';

    if (day.year == today.year) {
      return DateFormat('EEEE, MMM d').format(day);
    }

    return DateFormat('EEEE, MMM d, yyyy').format(day);
  }

  /// The Bikram Sambat date for this group, without the BS year while it is
  /// still the current one — otherwise every header would repeat `2083`.
  String _bsLabel() {
    final bs = bsDateFromAd(date);
    final todayBs = bsDateFromAd(DateTime.now());

    return bs.year == todayBs.year
        ? '${bs.monthName} ${bs.day}'
        : '${bs.monthName} ${bs.day}, ${bs.year}';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final showBs = ref.watch(showBsDatesProvider);

    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Row(
        children: [
          Icon(
            Icons.calendar_today_rounded,
            size: 13,
            color: colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: 6),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (showBs) ...[
                Text(
                  _bsLabel(),
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: colorScheme.primary,
                  ),
                ),
                Text(
                  _label(),
                  style: TextStyle(
                    fontSize: 11,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ] else
                Text(
                  _label(),
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
            ],
          ),
        ],
      ),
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

    final sourceId = transaction.financialSourceId;

    // Resolved through a cached provider. Reading the DAO directly here would
    // re-issue one database query per row on every rebuild.
    final logoPath = sourceId == null
        ? null
        : ref
        .watch(financialSourceByIdProvider(sourceId))
        .asData
        ?.value
        ?.logoPath;

    final currency = ref.watch(selectedCurrencyProvider);

    return Column(
      children: [
        TransactionTile(
          transaction: transaction,
          currency: currency,
          appIcon: logoPath != null &&
              logoPath.startsWith('app://')
              ? _AccountAppIcon(packageName: logoPath.substring(6))
              : null,
          onTap: () => showTransactionDetails(context, transaction),
        ),
        if (showDivider)
          Divider(
            height: 1,
            indent: 72,
            endIndent: 16,
            color: colorScheme.outline.withValues(alpha: 0.12),
          ),
      ],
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
                    errorBuilder: (_, _, _) =>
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
  final Currency currency;
  final Widget? appIcon;
  final VoidCallback? onTap;

  const TransactionTile({
    super.key,
    required this.transaction,
    required this.currency,
    this.appIcon,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    final isExpense = transaction.type == 'expense';
    final isTransfer = transaction.type == 'transfer';
    final color = isTransfer
        ? colorScheme.onSurfaceVariant
        : (isExpense ? colorScheme.error : colorScheme.primary);
    final sign = isTransfer ? '\u2194' : (isExpense ? '-' : '+');

    final amountLabel = formatMoney(transaction.amountMinor.abs(), currency);
    final timeLabel =
    DateFormat('h:mm a').format(transaction.transactionDate);

    final merchant = transaction.merchant?.trim();
    final merchantName =
    merchant != null && merchant.isNotEmpty ? merchant : 'Unnamed';

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            SizedBox(
              width: 46,
              height: 46,
              child: appIcon ??
                  _FallbackTransactionIcon(type: transaction.type),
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
                  Row(
                    children: [
                      _TypeBadge(type: transaction.type),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          timeLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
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
                  '$sign $amountLabel',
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

class _TypeBadge extends StatelessWidget {
  final String type;

  const _TypeBadge({
    required this.type,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    final isTransfer = type == 'transfer';
    final isExpense = type == 'expense';

    final color = isTransfer
        ? colorScheme.onSurfaceVariant
        : (isExpense ? colorScheme.error : colorScheme.primary);

    final (label, icon) = isTransfer
        ? ('Transfer', Icons.swap_horiz)
        : isExpense
            ? ('Expense', Icons.arrow_upward_rounded)
            : ('Income', Icons.arrow_downward_rounded);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 10, color: color),
          const SizedBox(width: 3),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _FallbackTransactionIcon extends StatelessWidget {
  final String? type;

  const _FallbackTransactionIcon({this.type});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    final isTransfer = type == 'transfer';
    final isExpense = type == 'expense';

    final color = type == null || isTransfer
        ? colorScheme.onSurfaceVariant
        : (isExpense ? colorScheme.error : colorScheme.primary);

    final icon = switch (type) {
      null => Icons.receipt_long_outlined,
      'transfer' => Icons.swap_horiz,
      'expense' => Icons.arrow_upward_rounded,
      _ => Icons.arrow_downward_rounded,
    };

    return Container(
      width: 46,
      height: 46,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(13),
      ),
      alignment: Alignment.center,
      child: Icon(icon, color: color, size: 22),
    );
  }
}
