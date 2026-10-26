import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/calendar/nepali_date.dart';
import '../../../core/currency/currency.dart';
import '../../../core/database/app_database.dart';
import '../../../core/widgets/installed_app_icon.dart';
import '../../../providers/calendar_provider.dart';
import '../../../providers/currency_provider.dart';
import '../../../providers/financial_source_provider.dart';
import '../../../providers/home_provider.dart';
import '../../../providers/category_provider.dart';
import '../../settings/widgets/expressive_bits.dart';
import '../../transactions/transaction_details_sheet.dart';
import 'transaction_empty_state.dart';

/// Large outer corners on the first/last row of a group, small ones between.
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

class RecentTransactionsSection extends ConsumerWidget {
  final AsyncValue<HomeOverview> transactions;

  const RecentTransactionsSection({super.key, required this.transactions});

  bool _shouldShowTransaction(Transaction transaction) {
    if (transaction.source == 'manual') return true;
    if (transaction.source == 'subscription') return true;
    return transaction.financialSourceId != null;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return transactions.when(
      skipLoadingOnReload: false,
      skipLoadingOnRefresh: false,
      loading: () => _card(context, const TransactionsLoading()),
      error: (_, _) => _card(context, const TransactionsError()),
      data: (overview) {
        final items = overview.transactions
            .where(_shouldShowTransaction)
            .toList();

        if (items.isEmpty) {
          return _card(context, const TransactionEmptyState());
        }

        final days = _groupByDay(items);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (int d = 0; d < days.length; d++) ...[
              _DateHeader(date: days[d].date, netMinor: days[d].netMinor),
              const SizedBox(height: 8),
              for (int i = 0; i < days[d].transactions.length; i++) ...[
                TransactionWithAccountIcon(
                  key: ValueKey(days[d].transactions[i].id),
                  transaction: days[d].transactions[i],
                  showDivider: false,
                  borderRadius: _groupRadius(i, days[d].transactions.length),
                ),
                if (i != days[d].transactions.length - 1)
                  const SizedBox(height: 3),
              ],
              if (d != days.length - 1) const SizedBox(height: 22),
            ],
          ],
        );
      },
    );
  }

  Widget _card(BuildContext context, Widget child) {
    return SizedBox(
      width: double.infinity,
      child: Material(
        color: Theme.of(context).colorScheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(36),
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

  const _TransactionDay({required this.date, required this.transactions});

  /// Income minus expense for the day. Transfers don't change net cash flow.
  int get netMinor {
    var net = 0;
    for (final t in transactions) {
      if (t.type == 'expense') {
        net -= t.amountMinor.abs();
      } else if (t.type != 'transfer') {
        net += t.amountMinor.abs();
      }
    }
    return net;
  }
}

class _DateHeader extends ConsumerWidget {
  final DateTime date;
  final int netMinor;

  const _DateHeader({required this.date, required this.netMinor});

  bool get _isToday {
    final now = DateTime.now();
    return now.year == date.year &&
        now.month == date.month &&
        now.day == date.day;
  }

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

  String _bsLabel() {
    final bs = bsDateFromAd(date);
    final todayBs = bsDateFromAd(DateTime.now());
    return bs.year == todayBs.year
        ? '${bs.monthName} ${bs.day}'
        : '${bs.monthName} ${bs.day}, ${bs.year}';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final m3e = M3ETheme.of(context);
    final showBs = ref.watch(showBsDatesProvider);
    final currency = ref.watch(selectedCurrencyProvider);

    final labelColor = _isToday ? scheme.primary : scheme.onSurfaceVariant;

    final positive = netMinor >= 0;
    final pillBg = positive ? scheme.primaryContainer : scheme.errorContainer;
    final pillFg = positive
        ? scheme.onPrimaryContainer
        : scheme.onErrorContainer;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        children: [
          Icon(Icons.calendar_today_rounded, size: 13, color: labelColor),
          const SizedBox(width: 8),
          Expanded(
            child: showBs
                ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _bsLabel(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: m3e.typography.emphasized.titleSmall.copyWith(
                    color: scheme.primary,
                  ),
                ),
                Text(
                  _label(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            )
                : Text(
              _label(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: m3e.typography.emphasized.titleSmall.copyWith(
                color: labelColor,
              ),
            ),
          ),
          if (netMinor != 0) ...[
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: pillBg,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                _formatSigned(netMinor, currency),
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: pillFg,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

String _formatSigned(int amountMinor, Currency currency) {
  final sign = amountMinor < 0 ? '-' : '+';
  return '$sign${formatMoney(amountMinor.abs(), currency)}';
}

class TransactionWithAccountIcon extends ConsumerWidget {
  final Transaction transaction;
  final bool showDivider;

  /// When set, the row draws its own rounded surface with these corners and
  /// the divider is skipped (used for the grouped day lists).
  final BorderRadius? borderRadius;

  const TransactionWithAccountIcon({
    super.key,
    required this.transaction,
    required this.showDivider,
    this.borderRadius,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final sourceId = transaction.financialSourceId;

    final logoPath = sourceId == null
        ? null
        : ref
        .watch(financialSourceByIdProvider(sourceId))
        .asData
        ?.value
        ?.logoPath;

    final categories =
        ref.watch(activeCategoriesProvider).asData?.value ?? const <Category>[];
    final category = _categoryFor(categories);
    final emoji = category?.icon?.trim();

    final currency = ref.watch(selectedCurrencyProvider);

    final tile = TransactionTile(
      transaction: transaction,
      currency: currency,
      borderRadius: borderRadius,
      appIcon: logoPath != null && logoPath.startsWith('app://')
          ? InstalledAppIcon(
        packageName: logoPath.substring(6),
        size: 46,
        borderRadius: BorderRadius.circular(16),
        fallback: _FallbackTransactionIcon(
          type: transaction.type,
          categoryEmoji: category?.icon?.trim(),
        ),
      )
          : null,
      categoryEmoji: emoji,
      onTap: () => showTransactionDetails(context, transaction),
    );

    if (borderRadius != null) return tile;

    return Column(
      children: [
        tile,
        if (showDivider)
          Divider(
            height: 1,
            indent: 74,
            endIndent: 16,
            color: scheme.outline.withValues(alpha: 0.12),
          ),
      ],
    );
  }

  Category? _categoryFor(List<Category> categories) {
    for (final category in categories) {
      if (category.id == transaction.categoryId) return category;
    }
    return null;
  }
}

class TransactionTile extends StatelessWidget {
  final Transaction transaction;
  final Currency currency;
  final Widget? appIcon;
  final String? categoryEmoji;
  final VoidCallback? onTap;

  /// When set, the tile draws its own rounded surface with these corners.
  /// When null it is a flat tappable row, to be placed inside a card.
  final BorderRadius? borderRadius;

  const TransactionTile({
    super.key,
    required this.transaction,
    required this.currency,
    this.appIcon,
    this.categoryEmoji,
    this.onTap,
    this.borderRadius,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final isExpense = transaction.type == 'expense';
    final isTransfer = transaction.type == 'transfer';
    final color = isTransfer
        ? scheme.onSurfaceVariant
        : (isExpense ? scheme.error : scheme.primary);
    final sign = isTransfer ? '\u2194' : (isExpense ? '-' : '+');

    final amountLabel = formatMoney(transaction.amountMinor.abs(), currency);
    final timeLabel = DateFormat('h:mm a').format(transaction.transactionDate);

    final merchant = transaction.merchant?.trim();
    final merchantName = merchant != null && merchant.isNotEmpty
        ? merchant
        : 'Unnamed';

    final note = transaction.note?.trim();
    final hasNote = note != null && note.isNotEmpty;

    final row = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
            width: 46,
            height: 46,
            child: appIcon ??
                (categoryEmoji != null && categoryEmoji!.isNotEmpty
                    ? ScallopBadge(emoji: categoryEmoji!, accent: color, size: 46)
                    : _FallbackTransactionIcon(type: transaction.type)),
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
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: scheme.onSurface,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    _TypeBadge(type: transaction.type),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        timeLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
                if (hasNote) ...[
                  const SizedBox(height: 5),
                  Text(
                    note,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                      fontStyle: FontStyle.italic,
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
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 150),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Text(
                    '$sign $amountLabel',
                    textAlign: TextAlign.right,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: color,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.2,
                    ),
                  ),
                ),
              ),
              if (transaction.isConfirmed) ...[
                const SizedBox(height: 5),
                Icon(
                  Icons.check_circle_rounded,
                  size: 14,
                  color: scheme.onSurfaceVariant.withValues(alpha: 0.7),
                ),
              ],
            ],
          ),
        ],
      ),
    );

    final tappable = InkWell(
      onTap: onTap,
      borderRadius: borderRadius,
      child: row,
    );

    if (borderRadius == null) return tappable;

    return Material(
      color: scheme.surfaceContainerHigh,
      shape: RoundedRectangleBorder(borderRadius: borderRadius!),
      clipBehavior: Clip.antiAlias,
      child: tappable,
    );
  }
}

class _TypeBadge extends StatelessWidget {
  final String type;

  const _TypeBadge({required this.type});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    final isTransfer = type == 'transfer';
    final isExpense = type == 'expense';

    final bg = isTransfer
        ? scheme.surfaceContainerHighest
        : (isExpense ? scheme.errorContainer : scheme.primaryContainer);
    final fg = isTransfer
        ? scheme.onSurfaceVariant
        : (isExpense ? scheme.onErrorContainer : scheme.onPrimaryContainer);

    final (label, icon) = isTransfer
        ? ('Transfer', Icons.swap_horiz_rounded)
        : isExpense
        ? ('Expense', Icons.arrow_upward_rounded)
        : ('Income', Icons.arrow_downward_rounded);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 10, color: fg),
          const SizedBox(width: 3),
          Text(
            label,
            style: TextStyle(
              color: fg,
              fontSize: 10.5,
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
  final String? categoryEmoji;

  const _FallbackTransactionIcon({this.type, this.categoryEmoji});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    final isTransfer = type == 'transfer';
    final isExpense = type == 'expense';

    final color = type == null || isTransfer
        ? scheme.onSurfaceVariant
        : (isExpense ? scheme.error : scheme.primary);

    if (categoryEmoji != null && categoryEmoji!.isNotEmpty) {
      return ScallopBadge(emoji: categoryEmoji!, accent: color, size: 46);
    }

    final icon = switch (type) {
      null => Icons.receipt_long_outlined,
      'transfer' => Icons.swap_horiz_rounded,
      'expense' => Icons.arrow_upward_rounded,
      _ => Icons.arrow_downward_rounded,
    };

    return ScallopBadge(icon: icon, accent: color, size: 46);
  }
}