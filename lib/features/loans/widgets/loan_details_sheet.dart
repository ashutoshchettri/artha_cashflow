import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/currency/currency.dart';
import '../../../core/database/app_database.dart';
import '../../../providers/currency_provider.dart';
import '../../../providers/loan_provider.dart';
import '../../../providers/loan_controller.dart';

class LoanDetailsSheet extends ConsumerStatefulWidget {
  final Loan loan;

  const LoanDetailsSheet({super.key, required this.loan});

  @override
  ConsumerState<LoanDetailsSheet> createState() => _LoanDetailsSheetState();
}

class _LoanDetailsSheetState extends ConsumerState<LoanDetailsSheet> {
  static const teal = Color(0xFF0F766E);
  static const purple = Color(0xFF7C3AED);

  final _amountController = TextEditingController();
  bool _busy = false;

  Loan get loan => widget.loan;

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  String money(int minor) {
    final currency = ref.read(selectedCurrencyProvider);
    final parts = (minor.abs() / 100).toStringAsFixed(2).split('.');
    final whole = parts[0].replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
          (_) => ',',
    );
    return '${minor < 0 ? '-' : ''}${moneySymbol(currency)}'
        '$whole.${parts[1]}';
  }

  String date(DateTime value) =>
      '${value.day.toString().padLeft(2, '0')}/'
          '${value.month.toString().padLeft(2, '0')}/${value.year}';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    final ink = scheme.onSurface;
    final muted = scheme.onSurfaceVariant;
    final border = isDark
        ? scheme.outlineVariant.withValues(alpha: 0.4)
        : const Color(0xFFE2E8F0);
    final softTile = isDark
        ? scheme.surfaceContainerHighest
        : const Color(0xFFF1F5F9);

    final isLent = loan.type == 'lent';
    final accent = isLent ? teal : purple;

    // Rebuild the sheet when the currency changes so amounts relabel.
    ref.watch(selectedCurrencyProvider);

    final remainingAsync = ref.watch(loanRemainingAmountProvider(loan.id));
    final paidAsync = ref.watch(loanTotalPaidProvider(loan.id));
    final paymentsAsync = ref.watch(loanPaymentsProvider(loan.id));

    final remaining = remainingAsync.value ?? loan.principalMinor;
    final paid = paidAsync.value ?? 0;
    final principal = loan.principalMinor;
    final progress =
    principal <= 0 ? 0.0 : (paid / principal).clamp(0.0, 1.0);

    final settled = loan.status == 'paid' || loan.status == 'cancelled';

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: border,
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  CircleAvatar(
                    radius: 25,
                    backgroundColor: accent.withValues(alpha: isDark ? 0.20 : 0.12),
                    child: Icon(
                      isLent
                          ? Icons.volunteer_activism_outlined
                          : Icons.request_quote_outlined,
                      color: accent,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          loan.personName,
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: ink,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          isLent ? 'Money you lent' : 'Money you borrowed',
                          style: TextStyle(color: muted),
                        ),
                      ],
                    ),
                  ),
                  _statusPill(loan.status, isDark: isDark),
                ],
              ),
              const SizedBox(height: 24),

              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: accent,
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'OUTSTANDING BALANCE',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        letterSpacing: 1,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    remainingAsync.when(
                      loading: () => const Text(
                        'Calculating...',
                        style: TextStyle(color: Colors.white),
                      ),
                      error: (_, _) => const Text(
                        'Unable to calculate',
                        style: TextStyle(color: Colors.white),
                      ),
                      data: (value) => Text(
                        money(value),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 30,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        _balanceColumn('Original amount', money(principal)),
                        const Spacer(),
                        _balanceColumn('Paid so far', money(paid)),
                      ],
                    ),
                    const SizedBox(height: 16),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 7,
                        backgroundColor: Colors.white24,
                        valueColor:
                        const AlwaysStoppedAnimation(Colors.white),
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      '${(progress * 100).round()}% repaid',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 18),
              _infoRow(
                Icons.calendar_today_outlined,
                'Started ${date(loan.startDate)}',
                loan.dueDate == null ? null : 'Due ${date(loan.dueDate!)}',
                muted: muted,
              ),
              if (loan.note?.isNotEmpty == true) ...[
                const SizedBox(height: 12),
                _infoRow(
                  Icons.notes_rounded,
                  loan.note!,
                  null,
                  muted: muted,
                ),
              ],

              if (!settled) ...[
                const SizedBox(height: 22),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _busy || remaining <= 0
                            ? null
                            : () => _recordPayment(remaining),
                        icon: const Icon(Icons.payments_outlined),
                        label: const Text('Record payment'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: accent,
                          side: BorderSide(color: accent.withValues(alpha: 0.5)),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: _busy
                            ? null
                            : () => _settleLoan(remaining),
                        icon: const Icon(Icons.check_circle_outline),
                        label: const Text('Settle loan'),
                        style: FilledButton.styleFrom(
                          backgroundColor: accent,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                      ),
                    ),
                  ],
                ),
              ],

              const SizedBox(height: 28),
              Text(
                'Payment history',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: ink,
                ),
              ),
              const SizedBox(height: 12),
              paymentsAsync.when(
                loading: () => const Center(
                  child: Padding(
                    padding: EdgeInsets.all(20),
                    child: CircularProgressIndicator(),
                  ),
                ),
                error: (_, _) => Text(
                  'Could not load payment history.',
                  style: TextStyle(color: muted),
                ),
                data: (payments) {
                  if (payments.isEmpty) {
                    return Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(22),
                      decoration: BoxDecoration(
                        color: softTile,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        children: [
                          Icon(
                            Icons.receipt_long_outlined,
                            size: 30,
                            color: muted,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'No payments recorded yet',
                            style: TextStyle(color: muted),
                          ),
                        ],
                      ),
                    );
                  }

                  return Column(
                    children: payments.map((payment) {
                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: scheme.surfaceContainerHigh,
                          borderRadius: BorderRadius.circular(15),
                        ),
                        child: Row(
                          children: [
                            CircleAvatar(
                              backgroundColor: isDark
                                  ? const Color(0xFF14361F)
                                  : const Color(0xFFDCFCE7),
                              child: Icon(
                                Icons.check_rounded,
                                color: isDark
                                    ? const Color(0xFF86EFAC)
                                    : const Color(0xFF166534),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    date(payment.paymentDate),
                                    style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                      color: ink,
                                    ),
                                  ),
                                  if (payment.note?.isNotEmpty == true)
                                    Text(
                                      payment.note!,
                                      style: TextStyle(
                                        color: muted,
                                        fontSize: 12,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            Text(
                              money(payment.amountMinor),
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: accent,
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _balanceColumn(String title, String amount) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        title,
        style: const TextStyle(color: Colors.white, fontSize: 12),
      ),
      const SizedBox(height: 5),
      Text(
        amount,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w600,
        ),
      ),
    ],
  );

  Widget _infoRow(
      IconData icon,
      String title,
      String? trailing, {
        required Color muted,
      }) =>
      Row(
        children: [
          Icon(icon, size: 18, color: muted),
          const SizedBox(width: 8),
          Expanded(
            child: Text(title, style: TextStyle(color: muted)),
          ),
          if (trailing != null)
            Text(trailing, style: TextStyle(color: muted)),
        ],
      );

  Widget _statusPill(String status, {required bool isDark}) {
    final label = status[0].toUpperCase() + status.substring(1);

    final Color bg;
    final Color fg;

    if (status == 'paid') {
      bg = isDark ? const Color(0xFF14361F) : const Color(0xFFDCFCE7);
      fg = isDark ? const Color(0xFF86EFAC) : const Color(0xFF166534);
    } else if (status == 'cancelled') {
      bg = isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9);
      fg = isDark ? const Color(0xFFCBD5E1) : const Color(0xFF475569);
    } else {
      bg = isDark ? const Color(0xFF3A2E12) : const Color(0xFFFEF3C7);
      fg = isDark ? const Color(0xFFFCD34D) : const Color(0xFF92400E);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: fg,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Future<void> _recordPayment(int remaining) async {
    _amountController.clear();

    final currency = ref.read(selectedCurrencyProvider);

    final amount = await showDialog<int>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Record payment'),
        content: TextField(
          controller: _amountController,
          autofocus: true,
          keyboardType:
          const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            labelText: 'Amount (${currency.code})',
            prefixText: moneySymbol(currency),
            helperText: 'Remaining: ${money(remaining)}',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final parsed = double.tryParse(_amountController.text.trim());
              if (parsed == null || parsed <= 0) return;

              final minor = (parsed * 100).round();
              if (minor > remaining) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Payment exceeds the remaining balance.'),
                  ),
                );
                return;
              }
              Navigator.pop(dialogContext, minor);
            },
            child: const Text('Continue'),
          ),
        ],
      ),
    );

    if (amount == null || !mounted) return;

    await _runAction(() async {
      final now = DateTime.now();
      await ref.read(loanControllerProvider).addPayment(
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
      builder: (dialogContext) => AlertDialog(
        title: const Text('Settle this loan?'),
        content: Text(
          remaining > 0
              ? 'Record ${money(remaining)} as the final payment and mark this loan as paid?'
              : 'Mark this loan as paid?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Confirm settlement'),
          ),
        ],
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

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Loan updated successfully')),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not update loan: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}