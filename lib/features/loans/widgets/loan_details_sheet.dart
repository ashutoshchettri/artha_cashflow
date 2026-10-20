import 'package:drift/drift.dart' show Value;
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/currency/currency.dart';
import '../../../core/database/app_database.dart';
import '../../../providers/currency_provider.dart';
import '../../../providers/loan_provider.dart';
import '../../../providers/loan_controller.dart';
import '../../settings/widgets/expressive_bits.dart';
import 'loan_status_pill.dart';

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

class _MetaData {
  final IconData icon;
  final String label;
  final String value;
  final bool isWarning;

  const _MetaData({
    required this.icon,
    required this.label,
    required this.value,
    this.isWarning = false,
  });
}

class LoanDetailsSheet extends ConsumerStatefulWidget {
  final Loan loan;

  const LoanDetailsSheet({super.key, required this.loan});

  @override
  ConsumerState<LoanDetailsSheet> createState() => _LoanDetailsSheetState();
}

class _LoanDetailsSheetState extends ConsumerState<LoanDetailsSheet> {
  final _amountController = TextEditingController();
  bool _busy = false;

  Loan get loan => widget.loan;

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  String _money(int minor) {
    final currency = ref.read(selectedCurrencyProvider);
    final parts = (minor.abs() / 100).toStringAsFixed(2).split('.');
    final whole = parts[0].replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
          (_) => ',',
    );
    return '${minor < 0 ? '-' : ''}${moneySymbol(currency)}'
        '$whole.${parts[1]}';
  }

  String _date(DateTime value) =>
      '${value.day.toString().padLeft(2, '0')}/'
          '${value.month.toString().padLeft(2, '0')}/${value.year}';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final m3e = M3ETheme.of(context);

    final isLent = loan.type == 'lent';
    final accent = isLent ? scheme.primary : scheme.tertiary;

    ref.watch(selectedCurrencyProvider);

    final remainingAsync = ref.watch(loanRemainingAmountProvider(loan.id));
    final paidAsync = ref.watch(loanTotalPaidProvider(loan.id));
    final paymentsAsync = ref.watch(loanPaymentsProvider(loan.id));

    final remaining = remainingAsync.value ?? loan.principalMinor;
    final paid = paidAsync.value ?? 0;
    final principal = loan.principalMinor;
    final progress = principal <= 0
        ? 0.0
        : (paid / principal).clamp(0.0, 1.0).toDouble();

    final settled = loan.status == 'paid' || loan.status == 'cancelled';

    final due = loan.dueDate;
    final overdue = due != null && !settled && due.isBefore(DateTime.now());

    final meta = <_MetaData>[
      _MetaData(
        icon: Icons.calendar_today_outlined,
        label: 'Started',
        value: _date(loan.startDate),
      ),
      if (due != null)
        _MetaData(
          icon: overdue ? Icons.warning_amber_rounded : Icons.event_rounded,
          label: overdue ? 'Due date · Overdue' : 'Due date',
          value: _date(due),
          isWarning: overdue,
        ),
      if (loan.note?.isNotEmpty == true)
        _MetaData(
          icon: Icons.notes_rounded,
          label: 'Note',
          value: loan.note!,
        ),
    ];

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SheetHandle(),
            const SizedBox(height: 18),

            // ── Header ──────────────────────────────────────────────────
            Row(
              children: [
                ScallopBadge(
                  icon: isLent
                      ? Icons.volunteer_activism_outlined
                      : Icons.request_quote_outlined,
                  accent: accent,
                  size: 52,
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
                        style: m3e.typography.emphasized.titleLarge.copyWith(
                          color: scheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          LoanStatusPill(status: loan.status),
                          Text(
                            isLent ? 'Money you lent' : 'Money you borrowed',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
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

            _BalanceHero(
              accent: accent,
              remaining: remaining,
              principal: principal,
              paid: paid,
              progress: progress,
              settled: settled,
              remainingAsync: remainingAsync,
              formatMoney: _money,
            ),

            const SizedBox(height: 24),
            const _SectionLabel(text: 'Details'),
            const SizedBox(height: 10),
            for (int i = 0; i < meta.length; i++) ...[
              _MetaTile(
                data: meta[i],
                borderRadius: _groupRadius(i, meta.length),
              ),
              if (i != meta.length - 1) const SizedBox(height: 3),
            ],

            if (!settled) ...[
              const SizedBox(height: 24),
              const _SectionLabel(text: 'Actions'),
              const SizedBox(height: 10),
              _ActionRow(
                busy: _busy,
                accent: accent,
                onAccent: isLent ? scheme.onPrimary : scheme.onTertiary,
                remaining: remaining,
                onRecord: () => _recordPayment(remaining),
                onSettle: () => _settleLoan(remaining),
              ),
            ],

            const SizedBox(height: 28),
            _PaymentHistory(
              paymentsAsync: paymentsAsync,
              formatMoney: _money,
              formatDate: _date,
              accent: accent,
            ),
          ],
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────────
  // Actions
  // ─────────────────────────────────────────────────────────────────────

  Future<void> _recordPayment(int remaining) async {
    _amountController.clear();
    final currency = ref.read(selectedCurrencyProvider);

    final amount = await showDialog<int>(
      context: context,
      builder: (dialogContext) => _RecordPaymentDialog(
        controller: _amountController,
        currency: currency,
        remainingLabel: _money(remaining),
        validateAmount: (minor) {
          if (minor > remaining) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Payment exceeds the remaining balance.'),
              ),
            );
            return false;
          }
          return true;
        },
      ),
    );

    if (amount == null || !mounted) return;

    await _runAction(() async {
      final now = DateTime.now();
      await ref
          .read(loanControllerProvider)
          .addPayment(
        LoanPaymentsCompanion.insert(
          loanId: loan.id,
          amountMinor: amount,
          paymentDate: now,
          note: const Value(null),
          createdAt: now,
        ),
      );
    });
  }

  Future<void> _settleLoan(int remaining) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => _SettleConfirmDialog(
        remaining: remaining,
        remainingLabel: _money(remaining),
      ),
    );

    if (confirm != true || !mounted) return;

    await _runAction(() async {
      final controller = ref.read(loanControllerProvider);

      if (remaining > 0) {
        final now = DateTime.now();
        await controller.addPayment(
          LoanPaymentsCompanion.insert(
            loanId: loan.id,
            amountMinor: remaining,
            paymentDate: now,
            note: const Value('Final settlement'),
            createdAt: now,
          ),
        );
      }

      await controller.markLoanAsPaid(loan.id);
    });
  }

  Future<void> _runAction(Future<void> Function() action) async {
    setState(() => _busy = true);

    try {
      await action();
      if (!mounted) return;

      ref.invalidate(loanByIdProvider(loan.id));
      ref.invalidate(loanPaymentsProvider(loan.id));
      ref.invalidate(loanTotalPaidProvider(loan.id));
      ref.invalidate(loanRemainingAmountProvider(loan.id));
      ref.invalidate(allLoansProvider);
      ref.invalidate(activeLoansProvider);
      ref.invalidate(lentLoansProvider);
      ref.invalidate(borrowedLoansProvider);
      ref.invalidate(loanOverviewProvider);

      _snack(context, 'Loan updated successfully.');
    } catch (e) {
      if (mounted) _snack(context, 'Could not update loan: $e', isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _snack(BuildContext context, String message, {bool isError = false}) {
    final scheme = Theme.of(context).colorScheme;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(
                isError
                    ? Icons.error_outline_rounded
                    : Icons.check_circle_outline_rounded,
                color: isError
                    ? scheme.onErrorContainer
                    : scheme.onPrimaryContainer,
                size: 20,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  message,
                  style: TextStyle(
                    color: isError
                        ? scheme.onErrorContainer
                        : scheme.onPrimaryContainer,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          behavior: SnackBarBehavior.floating,
          backgroundColor: isError
              ? scheme.errorContainer
              : scheme.primaryContainer,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
        ),
      );
  }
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
// Hero
// ─────────────────────────────────────────────────────────────────────────

class _BalanceHero extends StatelessWidget {
  final Color accent;
  final int remaining;
  final int principal;
  final int paid;
  final double progress;
  final bool settled;
  final AsyncValue<int> remainingAsync;
  final String Function(int) formatMoney;

  const _BalanceHero({
    required this.accent,
    required this.remaining,
    required this.principal,
    required this.paid,
    required this.progress,
    required this.settled,
    required this.remainingAsync,
    required this.formatMoney,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final m3e = M3ETheme.of(context);
    final onContainer = scheme.onTertiaryContainer;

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
                      'Outstanding balance',
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: onContainer.withValues(alpha: 0.8),
                      ),
                    ),
                    const SizedBox(height: 4),
                    remainingAsync.when(
                      loading: () => Text(
                        'Calculating…',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: onContainer,
                        ),
                      ),
                      error: (_, _) => Text(
                        'Unable to calculate',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: onContainer,
                        ),
                      ),
                      data: (value) => FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          formatMoney(value),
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
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Container(
                width: 76,
                height: 76,
                decoration: ShapeDecoration(
                  color: scheme.tertiary,
                  shape: kScallop,
                ),
                alignment: Alignment.center,
                child: Icon(
                  settled
                      ? Icons.check_rounded
                      : Icons.account_balance_wallet_rounded,
                  size: 34,
                  color: scheme.onTertiary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              HeroPill(
                icon: Icons.payments_outlined,
                label: 'Principal ${formatMoney(principal)}',
                color: onContainer,
              ),
              HeroPill(
                icon: Icons.check_circle_outline_rounded,
                label: '${formatMoney(paid)} ${settled ? 'settled' : 'repaid'}',
                color: onContainer,
              ),
            ],
          ),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 10,
              backgroundColor: onContainer.withValues(alpha: 0.2),
              valueColor: AlwaysStoppedAnimation(onContainer),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${(progress * 100).round()}% of principal '
                '${settled ? 'settled' : 'repaid'}',
            style: theme.textTheme.bodySmall?.copyWith(
              color: onContainer.withValues(alpha: 0.82),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────
// Detail tiles
// ─────────────────────────────────────────────────────────────────────────

class _MetaTile extends StatelessWidget {
  final _MetaData data;
  final BorderRadius borderRadius;

  const _MetaTile({required this.data, required this.borderRadius});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final accent = data.isWarning ? scheme.error : scheme.primary;

    return Material(
      color: data.isWarning
          ? scheme.errorContainer
          : scheme.surfaceContainerHigh,
      shape: RoundedRectangleBorder(borderRadius: borderRadius),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            ScallopBadge(icon: data.icon, accent: accent, size: 44),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    data.label,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: data.isWarning
                          ? scheme.onErrorContainer.withValues(alpha: 0.8)
                          : scheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    data.value,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      height: 1.35,
                      color: data.isWarning
                          ? scheme.onErrorContainer
                          : scheme.onSurface,
                    ),
                  ),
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
// Action row
// ─────────────────────────────────────────────────────────────────────────

class _ActionRow extends StatelessWidget {
  final bool busy;
  final Color accent;
  final Color onAccent;
  final int remaining;
  final VoidCallback onRecord;
  final VoidCallback onSettle;

  const _ActionRow({
    required this.busy,
    required this.accent,
    required this.onAccent,
    required this.remaining,
    required this.onRecord,
    required this.onSettle,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          height: 56,
          child: FilledButton.icon(
            onPressed: busy ? null : onSettle,
            icon: busy
                ? SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: onAccent,
              ),
            )
                : const Icon(Icons.check_circle_outline_rounded),
            label: const Text(
              'Settle loan',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
            ),
            style: FilledButton.styleFrom(
              backgroundColor: accent,
              foregroundColor: onAccent,
              shape: const StadiumBorder(),
            ),
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          height: 56,
          child: FilledButton.icon(
            onPressed: busy || remaining <= 0 ? null : onRecord,
            icon: const Icon(Icons.payments_outlined),
            label: const Text(
              'Record payment',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
            ),
            style: FilledButton.styleFrom(
              backgroundColor: scheme.secondaryContainer,
              foregroundColor: scheme.onSecondaryContainer,
              shape: const StadiumBorder(),
            ),
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────
// Payment history
// ─────────────────────────────────────────────────────────────────────────

class _PaymentHistory extends StatelessWidget {
  final AsyncValue<List<LoanPayment>> paymentsAsync;
  final String Function(int) formatMoney;
  final String Function(DateTime) formatDate;
  final Color accent;

  const _PaymentHistory({
    required this.paymentsAsync,
    required this.formatMoney,
    required this.formatDate,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionLabel(text: 'Payment history'),
        const SizedBox(height: 10),
        paymentsAsync.when(
          loading: () => Container(
            padding: const EdgeInsets.symmetric(vertical: 32),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(28),
            ),
            child: Center(
              child: SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: scheme.primary,
                ),
              ),
            ),
          ),
          error: (_, _) => Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: scheme.errorContainer,
              borderRadius: BorderRadius.circular(28),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.error_outline_rounded,
                  color: scheme.onErrorContainer,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Could not load payment history.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onErrorContainer,
                    ),
                  ),
                ),
              ],
            ),
          ),
          data: (payments) {
            if (payments.isEmpty) {
              return Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  vertical: 28,
                  horizontal: 20,
                ),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(28),
                ),
                child: Column(
                  children: [
                    ScallopBadge(
                      icon: Icons.receipt_long_outlined,
                      accent: scheme.primary,
                      size: 60,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'No payments recorded yet',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Payments you record will appear here.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              );
            }

            return Column(
              children: [
                for (int i = 0; i < payments.length; i++) ...[
                  _PaymentRow(
                    payment: payments[i],
                    formatMoney: formatMoney,
                    formatDate: formatDate,
                    accent: accent,
                    borderRadius: _groupRadius(i, payments.length),
                  ),
                  if (i != payments.length - 1) const SizedBox(height: 3),
                ],
              ],
            );
          },
        ),
      ],
    );
  }
}

class _PaymentRow extends StatelessWidget {
  final LoanPayment payment;
  final String Function(int) formatMoney;
  final String Function(DateTime) formatDate;
  final Color accent;
  final BorderRadius borderRadius;

  const _PaymentRow({
    required this.payment,
    required this.formatMoney,
    required this.formatDate,
    required this.accent,
    required this.borderRadius,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Material(
      color: scheme.surfaceContainerHigh,
      shape: RoundedRectangleBorder(borderRadius: borderRadius),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            ScallopBadge(icon: Icons.check_rounded, accent: accent, size: 42),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    formatDate(payment.paymentDate),
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (payment.note?.isNotEmpty == true)
                    Text(
                      payment.note!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              formatMoney(payment.amountMinor),
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: accent,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────
// Dialogs
// ─────────────────────────────────────────────────────────────────────────

class _RecordPaymentDialog extends StatelessWidget {
  final TextEditingController controller;
  final Currency currency;
  final String remainingLabel;
  final bool Function(int) validateAmount;

  const _RecordPaymentDialog({
    required this.controller,
    required this.currency,
    required this.remainingLabel,
    required this.validateAmount,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final m3e = M3ETheme.of(context);

    OutlineInputBorder border([BorderSide side = BorderSide.none]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(24),
          borderSide: side,
        );

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(36)),
      backgroundColor: scheme.surfaceContainerHigh,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  ScallopBadge(
                    icon: Icons.payments_outlined,
                    accent: scheme.primary,
                    size: 52,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Record payment',
                          style: m3e.typography.emphasized.titleLarge.copyWith(
                            color: scheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Remaining: $remainingLabel',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              TextField(
                controller: controller,
                autofocus: true,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                style: theme.textTheme.bodyMedium,
                decoration: InputDecoration(
                  labelText: 'Amount (${currency.code})',
                  prefixText: moneySymbol(currency),
                  filled: true,
                  fillColor: scheme.surfaceContainerHighest,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 16,
                  ),
                  border: border(),
                  enabledBorder: border(),
                  focusedBorder: border(
                    BorderSide(color: scheme.primary, width: 2),
                  ),
                ),
              ),
              const SizedBox(height: 22),
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 52,
                      child: FilledButton.tonal(
                        onPressed: () => Navigator.of(context).pop(),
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
                        onPressed: () {
                          final parsed = double.tryParse(
                            controller.text.trim(),
                          );
                          if (parsed == null || parsed <= 0) return;
                          final minor = (parsed * 100).round();
                          if (!validateAmount(minor)) return;
                          Navigator.of(context).pop(minor);
                        },
                        style: FilledButton.styleFrom(
                          shape: const StadiumBorder(),
                        ),
                        child: const Text(
                          'Record',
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

class _SettleConfirmDialog extends StatelessWidget {
  final int remaining;
  final String remainingLabel;

  const _SettleConfirmDialog({
    required this.remaining,
    required this.remainingLabel,
  });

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
                  icon: Icons.check_circle_rounded,
                  accent: scheme.primary,
                  size: 76,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Settle this loan?',
                textAlign: TextAlign.center,
                style: m3e.typography.emphasized.titleLarge.copyWith(
                  color: scheme.onSurface,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                remaining > 0
                    ? 'Record $remainingLabel as the final payment and mark '
                    'this loan as paid?'
                    : 'Mark this loan as paid?',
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
                          shape: const StadiumBorder(),
                        ),
                        child: const Text(
                          'Settle',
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