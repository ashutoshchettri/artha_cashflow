import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/currency/currency.dart';
import '../../core/widgets/app_app_bar.dart';
import '../../core/database/app_database.dart';
import '../../providers/currency_provider.dart';
import '../../providers/loan_provider.dart';
import '../settings/category_page.dart';
import '../settings/widgets/expressive_bits.dart';
import 'widgets/add_loan_sheet.dart';
import 'widgets/loan_details_sheet.dart';
import 'widgets/loan_status_pill.dart';

const _kSheetShape = RoundedRectangleBorder(
  borderRadius: BorderRadius.vertical(top: Radius.circular(36)),
);

class LoansPage extends ConsumerStatefulWidget {
  const LoansPage({super.key});

  @override
  ConsumerState<LoansPage> createState() => _LoansPageState();
}

class _LoansPageState extends ConsumerState<LoansPage> {
  String _filter = 'all';

  String _formatMoney(int amountMinor, Currency currency) {
    final negative = amountMinor < 0;
    final parts = (amountMinor.abs() / 100).toStringAsFixed(2).split('.');
    final whole = parts[0].replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
          (_) => ',',
    );
    return '${negative ? '-' : ''}${moneySymbol(currency)}$whole.${parts[1]}';
  }

  Future<void> _addLoan() async {
    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerLow,
      shape: _kSheetShape,
      showDragHandle: false,
      builder: (_) => const AddLoanSheet(),
    );

    if (result == true && mounted) {
      ref.invalidate(allLoansProvider);
      ref.invalidate(loanOverviewProvider);
    }
  }

  void _openLoanDetails(Loan loan) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerLow,
      shape: _kSheetShape,
      showDragHandle: false,
      builder: (_) => LoanDetailsSheet(loan: loan),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final currency = ref.watch(selectedCurrencyProvider);
    final loansAsync = ref.watch(allLoansProvider);
    final overviewAsync = ref.watch(loanOverviewProvider);

    return Scaffold(
      backgroundColor: scheme.surface,
      appBar: AppAppBar(
        title: 'Loans',
        actions: [
          IconButton(
            icon: const Icon(Icons.add_rounded),
            tooltip: 'Add loan',
            onPressed: _addLoan,
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        bottom: false,
        child: RefreshIndicator(
          color: scheme.primary,
          backgroundColor: scheme.surfaceContainerHigh,
          onRefresh: () async {
            ref.invalidate(allLoansProvider);
            ref.invalidate(loanOverviewProvider);
          },
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.fromLTRB(
              20,
              8,
              20,
              bottomNavClearance(context),
            ),
            children: [
              _LoanHero(
                overviewAsync: overviewAsync,
                formatMoney: (v) => _formatMoney(v, currency),
              ),
              const SizedBox(height: 28),

              const _SectionLabel(text: 'Your loans'),
              const SizedBox(height: 10),
              _FilterSwitcher(
                value: _filter,
                onChanged: (v) => setState(() => _filter = v),
              ),
              const SizedBox(height: 16),

              loansAsync.when(
                loading: () => const _LoadingPanel(),
                error: (e, _) => _ErrorCard(message: e.toString()),
                data: (loans) {
                  final filtered =
                  loans
                      .where((l) => _filter == 'all' || l.type == _filter)
                      .toList()
                    ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

                  if (filtered.isEmpty) {
                    return _EmptyCard(filter: _filter, onAdd: _addLoan);
                  }

                  return Column(
                    children: [
                      for (int i = 0; i < filtered.length; i++) ...[
                        _LoanCard(
                          loan: filtered[i],
                          formatMoney: (v) => _formatMoney(v, currency),
                          onTap: () => _openLoanDetails(filtered[i]),
                        ),
                        if (i != filtered.length - 1)
                          const SizedBox(height: 10),
                      ],
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────
// Hero
// ─────────────────────────────────────────────────────────────────────────

class _LoanHero extends StatelessWidget {
  final AsyncValue<Map<String, int>> overviewAsync;
  final String Function(int) formatMoney;

  const _LoanHero({required this.overviewAsync, required this.formatMoney});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final m3e = M3ETheme.of(context);
    final onContainer = scheme.onTertiaryContainer;

    final loaded = overviewAsync.hasValue;
    final lent = overviewAsync.value?['lent'] ?? 0;
    final borrowed = overviewAsync.value?['borrowed'] ?? 0;
    final net = lent - borrowed;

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
                      'Net position',
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: onContainer.withValues(alpha: 0.8),
                      ),
                    ),
                    const SizedBox(height: 4),
                    overviewAsync.when(
                      loading: () => Text(
                        '…',
                        style: m3e.typography.emphasized.headlineMedium
                            .copyWith(color: onContainer, fontSize: 38),
                      ),
                      error: (_, _) => Text(
                        'Unavailable',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: onContainer,
                        ),
                      ),
                      data: (_) => FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          '${net >= 0 ? '+' : '-'}${formatMoney(net.abs())}',
                          style: m3e.typography.emphasized.headlineMedium
                              .copyWith(
                            color: onContainer,
                            fontSize: 38,
                            letterSpacing: -1,
                            fontFeatures: const [
                              FontFeature.tabularFigures(),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      net >= 0
                          ? 'More owed to you than by you.'
                          : 'More owed by you than to you.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: onContainer.withValues(alpha: 0.82),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Container(
                width: 80,
                height: 80,
                decoration: ShapeDecoration(
                  color: scheme.tertiary,
                  shape: kScallop,
                ),
                alignment: Alignment.center,
                child: Icon(
                  net >= 0
                      ? Icons.trending_up_rounded
                      : Icons.trending_down_rounded,
                  size: 36,
                  color: scheme.onTertiary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _HeroTile(
                  label: 'To receive',
                  icon: Icons.south_west_rounded,
                  badgeColor: scheme.primary,
                  onBadge: scheme.onPrimary,
                  amount: loaded ? formatMoney(lent) : null,
                  textColor: onContainer,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _HeroTile(
                  label: 'To repay',
                  icon: Icons.north_east_rounded,
                  badgeColor: scheme.tertiary,
                  onBadge: scheme.onTertiary,
                  amount: loaded ? formatMoney(borrowed) : null,
                  textColor: onContainer,
                ),
              ),
            ],
          ),
          if (loaded && lent + borrowed > 0) ...[
            const SizedBox(height: 16),
            _ShareBar(
              lent: lent,
              borrowed: borrowed,
              lentColor: scheme.primary,
              borrowedColor: scheme.tertiary,
              trackColor: onContainer.withValues(alpha: 0.18),
              textColor: onContainer,
            ),
          ],
        ],
      ),
    );
  }
}

class _HeroTile extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color badgeColor;
  final Color onBadge;
  final String? amount;
  final Color textColor;

  const _HeroTile({
    required this.label,
    required this.icon,
    required this.badgeColor,
    required this.onBadge,
    required this.amount,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    final m3e = M3ETheme.of(context);

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 16),
      decoration: BoxDecoration(
        color: textColor.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: ShapeDecoration(color: badgeColor, shape: kScallop),
                alignment: Alignment.center,
                child: Icon(icon, size: 16, color: onBadge),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: m3e.typography.emphasized.labelMedium.copyWith(
                    color: textColor.withValues(alpha: 0.9),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (amount == null)
            Text(
              '…',
              style: m3e.typography.emphasized.headlineSmall.copyWith(
                color: textColor,
              ),
            )
          else
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                amount!,
                style: m3e.typography.emphasized.headlineSmall.copyWith(
                  color: textColor,
                  fontSize: 22,
                  letterSpacing: -0.4,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ShareBar extends StatelessWidget {
  final int lent;
  final int borrowed;
  final Color lentColor;
  final Color borrowedColor;
  final Color trackColor;
  final Color textColor;

  const _ShareBar({
    required this.lent,
    required this.borrowed,
    required this.lentColor,
    required this.borrowedColor,
    required this.trackColor,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    final m3e = M3ETheme.of(context);
    final total = lent + borrowed;

    Widget legend(String label, int value, Color color) {
      final pct = (value * 100 / total).round();
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            '$label · $pct%',
            style: m3e.typography.emphasized.labelSmall.copyWith(
              color: textColor.withValues(alpha: 0.85),
            ),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: SizedBox(
            height: 12,
            child: Row(
              children: [
                if (lent > 0)
                  Expanded(
                    flex: lent,
                    child: ColoredBox(color: lentColor),
                  ),
                if (lent > 0 && borrowed > 0) const SizedBox(width: 3),
                if (borrowed > 0)
                  Expanded(
                    flex: borrowed,
                    child: ColoredBox(color: borrowedColor),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            legend('Lent', lent, lentColor),
            const SizedBox(width: 16),
            legend('Borrowed', borrowed, borrowedColor),
          ],
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────
// Section label + filter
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

/// Three-way pill with a thumb that slides between All, Lent and Borrowed.
class _FilterSwitcher extends StatelessWidget {
  final String value;
  final ValueChanged<String> onChanged;

  const _FilterSwitcher({required this.value, required this.onChanged});

  static const _options = [
    ('all', 'All', Icons.view_list_rounded),
    ('lent', 'Lent', Icons.south_west_rounded),
    ('borrowed', 'Borrowed', Icons.north_east_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    var index = _options.indexWhere((o) => o.$1 == value);
    if (index < 0) index = 0;
    final n = _options.length;
    final x = -1 + 2 * index / (n - 1);

    return Material(
      color: scheme.surfaceContainerHigh,
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: SizedBox(
        height: 56,
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: Stack(
            children: [
              AnimatedAlign(
                duration: const Duration(milliseconds: 280),
                curve: Curves.easeOutCubic,
                alignment: Alignment(x, 0),
                child: FractionallySizedBox(
                  widthFactor: 1 / n,
                  heightFactor: 1,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: scheme.primaryContainer,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
              ),
              Row(
                children: [
                  for (final option in _options)
                    Expanded(
                      child: _FilterSegment(
                        label: option.$2,
                        icon: option.$3,
                        selected: value == option.$1,
                        onTap: () => onChanged(option.$1),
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

class _FilterSegment extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _FilterSegment({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final color = selected
        ? scheme.onPrimaryContainer
        : scheme.onSurfaceVariant;

    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: color),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────
// Loan card
// ─────────────────────────────────────────────────────────────────────────

String _shortDate(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}/'
        '${d.month.toString().padLeft(2, '0')}/${d.year}';

class _LoanCard extends ConsumerWidget {
  final Loan loan;
  final String Function(int) formatMoney;
  final VoidCallback onTap;

  const _LoanCard({
    required this.loan,
    required this.formatMoney,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final isLent = loan.type == 'lent';
    final accent = isLent ? scheme.primary : scheme.tertiary;

    final paidAsync = ref.watch(loanTotalPaidProvider(loan.id));
    final remainingAsync = ref.watch(loanRemainingAmountProvider(loan.id));

    final paid = paidAsync.value ?? 0;
    final remaining = remainingAsync.value ?? loan.principalMinor;
    final principal = loan.principalMinor;
    final progress = principal > 0
        ? (paid / principal).clamp(0.0, 1.0).toDouble()
        : 0.0;

    final isPaid = loan.status == 'paid';
    final isOpen = loan.status != 'paid' && loan.status != 'cancelled';
    final due = loan.dueDate;
    final overdue = due != null && isOpen && due.isBefore(DateTime.now());

    return Material(
      color: scheme.surfaceContainerHigh,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(32)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  ScallopBadge(
                    icon: isLent
                        ? Icons.volunteer_activism_outlined
                        : Icons.request_quote_outlined,
                    accent: accent,
                    size: 48,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          loan.personName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: scheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          isLent ? 'You lent' : 'You borrowed',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  LoanStatusPill(status: loan.status),
                ],
              ),
              const SizedBox(height: 18),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Outstanding',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 4),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            remainingAsync.hasValue
                                ? formatMoney(remaining)
                                : '—',
                            style: theme.textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.5,
                              color: isPaid
                                  ? scheme.tertiary
                                  : scheme.onSurface,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        'Principal',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        formatMoney(principal),
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 14),
              M3EProgressIndicator.linear(
                value: progress,
                linearSize: M3EProgressIndicatorSize.s,
                color: isPaid ? scheme.tertiary : accent,
                trackColor: scheme.surfaceContainerHighest,
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Text(
                    '${(progress * 100).round()}% '
                        '${isLent ? 'received' : 'repaid'}',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '${formatMoney(paid)} ${isLent ? 'received' : 'paid'}',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: accent,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              if (due != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: overdue
                        ? scheme.errorContainer
                        : scheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        overdue
                            ? Icons.warning_amber_rounded
                            : Icons.event_rounded,
                        size: 14,
                        color: overdue
                            ? scheme.onErrorContainer
                            : scheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        overdue
                            ? 'Overdue · ${_shortDate(due)}'
                            : 'Due ${_shortDate(due)}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: overdue
                              ? scheme.onErrorContainer
                              : scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (loan.note?.isNotEmpty == true) ...[
                const SizedBox(height: 12),
                Text(
                  loan.note!,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                    height: 1.4,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────
// Loading, empty, error
// ─────────────────────────────────────────────────────────────────────────

class _LoadingPanel extends StatelessWidget {
  const _LoadingPanel();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 48),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(32),
      ),
      child: Center(
        child: SizedBox(
          width: 26,
          height: 26,
          child: CircularProgressIndicator(
            strokeWidth: 2.5,
            color: scheme.primary,
          ),
        ),
      ),
    );
  }
}

class _EmptyCard extends StatelessWidget {
  final String filter;
  final VoidCallback onAdd;

  const _EmptyCard({required this.filter, required this.onAdd});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final m3e = M3ETheme.of(context);

    final title = switch (filter) {
      'lent' => 'No loans lent',
      'borrowed' => 'No loans borrowed',
      _ => 'No loans yet',
    };

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 24),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(36),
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
              Icons.handshake_outlined,
              color: scheme.primary,
              size: 38,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            title,
            style: m3e.typography.emphasized.titleMedium.copyWith(
              color: scheme.onSurface,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Record your first one to start tracking.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: onAdd,
            icon: const Icon(Icons.add_rounded),
            label: const Text('Add loan'),
          ),
        ],
      ),
    );
  }
}

class _ErrorCard extends StatelessWidget {
  final String message;

  const _ErrorCard({required this.message});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: scheme.errorContainer,
        borderRadius: BorderRadius.circular(32),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ScallopBadge(
            icon: Icons.error_outline_rounded,
            accent: scheme.error,
            size: 46,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Could not load loans',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: scheme.onErrorContainer,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  message,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onErrorContainer.withValues(alpha: 0.85),
                    height: 1.4,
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