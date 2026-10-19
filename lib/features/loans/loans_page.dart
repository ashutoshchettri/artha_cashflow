import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/currency/currency.dart';
import '../../core/database/app_database.dart';
import '../../core/widgets/app_app_bar.dart';
import '../../providers/currency_provider.dart';
import '../../providers/loan_provider.dart';
import '../settings/category_page.dart';
import '../settings/widgets/expressive_bits.dart';
import 'widgets/add_loan_sheet.dart';
import 'widgets/loan_details_sheet.dart';
import 'widgets/loan_status_pill.dart';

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
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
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
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      showDragHandle: false,
      builder: (_) => LoanDetailsSheet(loan: loan),
    );
  }

  Widget _addLoanAction() {
    return Padding(
      padding: const EdgeInsets.only(right: 12),
      child: IconButton(
        icon: const Icon(Icons.add_rounded),
        tooltip: 'Add loan',
        onPressed: _addLoan,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    final currency = ref.watch(selectedCurrencyProvider);
    final loansAsync = ref.watch(allLoansProvider);
    final overviewAsync = ref.watch(loanOverviewProvider);

    return Scaffold(
      backgroundColor: scheme.surface,
      appBar: AppAppBar(
        title: 'Loans',
        actions: [_addLoanAction()],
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
              const SizedBox(height: 20),

              _FilterRow(
                value: _filter,
                onChanged: (v) => setState(() => _filter = v),
              ),
              const SizedBox(height: 20),

              loansAsync.when(
                loading: () => const Padding(
                  padding: EdgeInsets.symmetric(vertical: 48),
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (e, _) => _ErrorCard(message: e.toString()),
                data: (loans) {
                  final filtered =
                  loans
                      .where((l) => _filter == 'all' || l.type == _filter)
                      .toList()
                    ..sort(
                          (a, b) => b.createdAt.compareTo(a.createdAt),
                    );

                  if (filtered.isEmpty) {
                    return _EmptyCard(filter: _filter);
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

class _LoanHero extends StatelessWidget {
  final AsyncValue<Map<String, int>> overviewAsync;
  final String Function(int) formatMoney;

  const _LoanHero({
    required this.overviewAsync,
    required this.formatMoney,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final m3e = M3ETheme.of(context);
    final onContainer = scheme.onPrimaryContainer;

    final lent = overviewAsync.value?['lent'];
    final borrowed = overviewAsync.value?['borrowed'];
    final loading = overviewAsync.isLoading;
    final hasError = overviewAsync.hasError;

    return M3ECard(
      variant: M3ECardVariant.filled,
      color: scheme.primaryContainer,
      expanded: true,
      borderRadius: const BorderRadius.all(Radius.circular(36)),
      padding: const EdgeInsets.fromLTRB(22, 22, 22, 22),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Loans',
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: onContainer.withValues(alpha: 0.8),
                  ),
                ),
                const SizedBox(height: 16),
                _HeroAmount(
                  label: 'To receive',
                  icon: Icons.south_west_rounded,
                  accent: scheme.primary,
                  value: lent,
                  formatMoney: formatMoney,
                  loading: loading,
                  hasError: hasError,
                  emphasized: true,
                ),
                const SizedBox(height: 16),
                Container(
                  height: 1,
                  width: 56,
                  color: onContainer.withValues(alpha: 0.2),
                ),
                const SizedBox(height: 16),
                _HeroAmount(
                  label: 'To repay',
                  icon: Icons.north_east_rounded,
                  accent: scheme.tertiary,
                  value: borrowed,
                  formatMoney: formatMoney,
                  loading: loading,
                  hasError: hasError,
                  emphasized: false,
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            width: 96,
            height: 96,
            decoration: ShapeDecoration(
              color: scheme.primary.withValues(alpha: 0.22),
              shape: kScallop,
            ),
            alignment: Alignment.center,
            child: Icon(
              Icons.handshake_rounded,
              size: 44,
              color: onContainer,
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroAmount extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color accent;
  final int? value;
  final String Function(int) formatMoney;
  final bool loading;
  final bool hasError;
  final bool emphasized;

  const _HeroAmount({
    required this.label,
    required this.icon,
    required this.accent,
    required this.value,
    required this.formatMoney,
    required this.loading,
    required this.hasError,
    required this.emphasized,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final m3e = M3ETheme.of(context);
    final onContainer = scheme.onPrimaryContainer;

    final fontSize = emphasized ? 34.0 : 22.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 14, color: accent),
            const SizedBox(width: 6),
            Text(
              label,
              style: theme.textTheme.labelMedium?.copyWith(
                color: onContainer.withValues(alpha: 0.85),
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        if (hasError)
          Text(
            '—',
            style: m3e.typography.emphasized.headlineMedium.copyWith(
              color: onContainer,
              fontSize: fontSize,
            ),
          )
        else if (loading && value == null)
          Text(
            '…',
            style: m3e.typography.emphasized.headlineMedium.copyWith(
              color: onContainer,
              fontSize: fontSize,
            ),
          )
        else
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              formatMoney(value ?? 0),
              style: m3e.typography.emphasized.headlineMedium.copyWith(
                color: onContainer,
                fontSize: fontSize,
                letterSpacing: emphasized ? -1 : -0.6,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
      ],
    );
  }
}

class _HeroMetric extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color accent;
  final int? value;
  final String Function(int) formatMoney;
  final bool loading;
  final bool hasError;

  const _HeroMetric({
    required this.label,
    required this.icon,
    required this.accent,
    required this.value,
    required this.formatMoney,
    required this.loading,
    required this.hasError,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final m3e = M3ETheme.of(context);
    final onContainer = scheme.onPrimaryContainer;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 16, color: accent),
            const SizedBox(width: 6),
            Text(
              label,
              style: m3e.typography.emphasized.labelMedium.copyWith(
                color: onContainer.withValues(alpha: 0.9),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (hasError)
          Text(
            '—',
            style: m3e.typography.emphasized.headlineMedium.copyWith(
              color: onContainer,
              fontSize: 26,
            ),
          )
        else if (loading && value == null)
          Text(
            '…',
            style: m3e.typography.emphasized.headlineMedium.copyWith(
              color: onContainer,
              fontSize: 26,
            ),
          )
        else
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              formatMoney(value ?? 0),
              style: m3e.typography.emphasized.headlineMedium.copyWith(
                color: onContainer,
                fontSize: 26,
                letterSpacing: -0.6,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────
// Filter row
// ─────────────────────────────────────────────────────────────────────────

class _FilterRow extends StatelessWidget {
  final String value;
  final ValueChanged<String> onChanged;

  const _FilterRow({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final m3e = M3ETheme.of(context);

    final options = const [
      ('all', 'All', Icons.view_list_rounded),
      ('lent', 'Lent', Icons.south_west_rounded),
      ('borrowed', 'Borrowed', Icons.north_east_rounded),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Text(
            'Filter',
            style: m3e.typography.emphasized.titleSmall.copyWith(
              color: scheme.primary,
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            for (int i = 0; i < options.length; i++) ...[
              if (i != 0) const SizedBox(width: 8),
              Expanded(
                child: _FilterChip(
                  label: options[i].$2,
                  icon: options[i].$3,
                  selected: value == options[i].$1,
                  onTap: () => onChanged(options[i].$1),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final bg =
    selected ? scheme.primaryContainer : scheme.surfaceContainerHigh;
    final fg =
    selected ? scheme.onPrimaryContainer : scheme.onSurfaceVariant;

    return Material(
      color: bg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 16, color: fg),
              const SizedBox(width: 6),
              Text(
                label,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: fg,
                  fontWeight: FontWeight.w700,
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
    final progress =
    principal > 0 ? (paid / principal).clamp(0.0, 1.0).toDouble() : 0.0;

    final isPaid = loan.status == 'paid';

    return Material(
      color: scheme.surfaceContainerHigh,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(28),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ScallopBadge(
                    icon: isLent
                        ? Icons.volunteer_activism_outlined
                        : Icons.request_quote_outlined,
                    accent: accent,
                    size: 46,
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
              const SizedBox(height: 16),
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
                        Text(
                          remainingAsync.hasValue
                              ? formatMoney(remaining)
                              : '—',
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.5,
                            color: isPaid
                                ? scheme.primary
                                : scheme.onSurface,
                          ),
                        ),
                      ],
                    ),
                  ),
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
                color: isPaid ? scheme.primary : accent,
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
                    '${formatMoney(paid)} '
                        '${isLent ? 'received' : 'paid'}',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: accent,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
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
// Empty + error
// ─────────────────────────────────────────────────────────────────────────

class _EmptyCard extends StatelessWidget {
  final String filter;

  const _EmptyCard({required this.filter});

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
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 24),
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
              Icons.account_balance_wallet_outlined,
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
            'Tap Add loan to record your first one.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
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
        color: scheme.errorContainer.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(28),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ScallopBadge(
            icon: Icons.error_outline_rounded,
            accent: scheme.error,
            size: 44,
          ),
          const SizedBox(width: 12),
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