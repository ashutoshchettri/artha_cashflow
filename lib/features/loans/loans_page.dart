import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import 'widgets/loan_details_sheet.dart';
import '../../core/database/app_database.dart';
import '../../providers/loan_provider.dart';
import '../../providers/loan_controller.dart';

class LoansPage extends ConsumerStatefulWidget {
  const LoansPage({super.key});

  @override
  ConsumerState<LoansPage> createState() => _LoansPageState();
}

class _LoansPageState extends ConsumerState<LoansPage> {
  String filter = 'all';

  String _formatMoney(int amountMinor) {
    final amount = amountMinor / 100;
    final parts = amount.toStringAsFixed(2).split('.');
    final whole = parts[0].replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
          (_) => ',',
    );
    return 'NPR $whole.${parts[1]}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    final surface = isDark ? scheme.surface : AppColors.neutral;
    final card = isDark ? scheme.surfaceContainerHigh : Colors.white;
    final sheetBg = isDark ? scheme.surfaceContainerHigh : Colors.white;
    final tile = isDark ? scheme.surfaceContainerHighest : Colors.white;
    final softTile = isDark
        ? scheme.surfaceContainerHighest
        : const Color(0xFFF1F5F9);
    final border = isDark
        ? scheme.outlineVariant.withValues(alpha: 0.4)
        : const Color(0xFFE2E8F0);
    final ink = scheme.onSurface;
    final muted = scheme.onSurfaceVariant;
    final primary = scheme.primary;
    final secondary = scheme.secondary;

    final loansAsync = ref.watch(allLoansProvider);
    final overviewAsync = ref.watch(loanOverviewProvider);

    final bottomInset = MediaQuery.of(context).padding.bottom;
    final navBarSpace = bottomInset + 58 + 20 + 24;

    return Scaffold(
      backgroundColor: surface,
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          color: primary,
          backgroundColor: card,
          onRefresh: () async {
            ref.invalidate(allLoansProvider);
            ref.invalidate(loanOverviewProvider);
          },
          child: ListView(
            padding: EdgeInsets.fromLTRB(20, 16, 20, navBarSpace),
            children: [
              _header(ink: ink, muted: muted, primary: primary),
              const SizedBox(height: 24),
              overviewAsync.when(
                loading: () => _SummarySkeleton(card: card, border: border),
                error: (_, __) => const SizedBox.shrink(),
                data: (summary) => Row(
                  children: [
                    Expanded(
                      child: _SummaryCard(
                        label: 'To receive',
                        amount: _formatMoney(summary['lent'] ?? 0),
                        icon: Icons.savings_outlined,
                        color: primary,
                        card: card,
                        border: border,
                        ink: ink,
                        muted: muted,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _SummaryCard(
                        label: 'To repay',
                        amount: _formatMoney(summary['borrowed'] ?? 0),
                        icon: Icons.account_balance_wallet_outlined,
                        color: secondary,
                        card: card,
                        border: border,
                        ink: ink,
                        muted: muted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              _filterRow(
                card: card,
                border: border,
                muted: muted,
                primary: primary,
              ),
              const SizedBox(height: 16),
              loansAsync.when(
                loading: () => Padding(
                  padding: const EdgeInsets.all(48),
                  child: Center(
                    child: CircularProgressIndicator(color: primary),
                  ),
                ),
                error: (e, _) => _errorState(
                  'Could not load loans: $e',
                  card: card,
                  border: border,
                  muted: muted,
                ),
                data: (loans) {
                  final filtered = loans
                      .where((l) => filter == 'all' || l.type == filter)
                      .toList()
                    ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

                  if (filtered.isEmpty) {
                    return _emptyState(
                      card: card,
                      border: border,
                      ink: ink,
                      muted: muted,
                      primary: primary,
                    );
                  }

                  return Column(
                    children: filtered
                        .map((loan) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _loanCard(
                        loan,
                        card: card,
                        border: border,
                        ink: ink,
                        muted: muted,
                        primary: primary,
                        secondary: secondary,
                        sheetBg: sheetBg,
                      ),
                    ))
                        .toList(),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _header({
    required Color ink,
    required Color muted,
    required Color primary,
  }) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Loans',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                  color: ink,
                ),
              ),
            ],
          ),
        ),
        Material(
          color: primary,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: _addLoan,
            child: const SizedBox(
              width: 44,
              height: 44,
              child: Icon(Icons.add_rounded, color: Colors.white, size: 22),
            ),
          ),
        ),
      ],
    );
  }

  Widget _filterRow({
    required Color card,
    required Color border,
    required Color muted,
    required Color primary,
  }) {
    return Row(
      children: [
        _filterChip('All', 'all',
            card: card, border: border, muted: muted, primary: primary),
        const SizedBox(width: 8),
        _filterChip('Lent', 'lent',
            card: card, border: border, muted: muted, primary: primary),
        const SizedBox(width: 8),
        _filterChip('Borrowed', 'borrowed',
            card: card, border: border, muted: muted, primary: primary),
      ],
    );
  }

  Widget _filterChip(
      String label,
      String value, {
        required Color card,
        required Color border,
        required Color muted,
        required Color primary,
      }) {
    final selected = filter == value;
    return GestureDetector(
      onTap: () => setState(() => filter = value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
        decoration: BoxDecoration(
          color: selected ? primary : card,
          borderRadius: BorderRadius.circular(100),
          border: Border.all(
            color: selected ? primary : border,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: selected ? Colors.white : muted,
          ),
        ),
      ),
    );
  }

  Widget _emptyState({
    required Color card,
    required Color border,
    required Color ink,
    required Color muted,
    required Color primary,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: border),
      ),
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: primary.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.account_balance_wallet_outlined,
              color: primary,
              size: 26,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            filter == 'all'
                ? 'No loans yet'
                : 'No ${filter == 'lent' ? 'lent' : 'borrowed'} loans',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: ink,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Tap + to add your first loan',
            style: TextStyle(fontSize: 13, color: muted),
          ),
        ],
      ),
    );
  }

  Widget _errorState(
      String message, {
        required Color card,
        required Color border,
        required Color muted,
      }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: border),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline_rounded, color: Colors.redAccent),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message,
              style: TextStyle(fontSize: 13, color: muted),
            ),
          ),
        ],
      ),
    );
  }

  Widget _loanCard(
      Loan loan, {
        required Color card,
        required Color border,
        required Color ink,
        required Color muted,
        required Color primary,
        required Color secondary,
        required Color sheetBg,
      }) {
    final isLent = loan.type == 'lent';
    final accent = isLent ? primary : secondary;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final paidAsync = ref.watch(loanTotalPaidProvider(loan.id));
    final remainingAsync = ref.watch(loanRemainingAmountProvider(loan.id));

    final paid = paidAsync.value ?? 0;
    final remaining = remainingAsync.value ?? loan.principalMinor;
    final principal = loan.principalMinor;
    final progress = principal > 0
        ? (paid / principal).clamp(0.0, 1.0).toDouble()
        : 0.0;

    final isPaid = loan.status == 'paid';
    final isCancelled = loan.status == 'cancelled';

    return Material(
      color: card,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () {
          showModalBottomSheet<void>(
            context: context,
            isScrollControlled: true,
            backgroundColor: sheetBg,
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            ),
            builder: (_) => LoanDetailsSheet(loan: loan),
          );
        },
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: border),
            boxShadow: isDark
                ? null
                : [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 14,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: isDark ? 0.20 : 0.10),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      isLent
                          ? Icons.volunteer_activism_outlined
                          : Icons.request_quote_outlined,
                      color: accent,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          loan.personName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: ink,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          isLent ? 'You lent' : 'You borrowed',
                          style: TextStyle(fontSize: 12, color: muted),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  _statusPill(isPaid, isCancelled, isDark: isDark),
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
                          style: TextStyle(fontSize: 11, color: muted),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          remainingAsync.hasValue
                              ? _formatMoney(remaining)
                              : '—',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.3,
                            color: isPaid
                                ? const Color(0xFF16A34A)
                                : ink,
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
                        style: TextStyle(fontSize: 11, color: muted),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _formatMoney(principal),
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: muted,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 14),
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 5,
                  backgroundColor:
                  isDark ? Colors.white10 : const Color(0xFFF1F5F9),
                  valueColor: AlwaysStoppedAnimation<Color>(
                    isPaid ? const Color(0xFF16A34A) : accent,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Text(
                    '${(progress * 100).round()}% ${isLent ? 'received' : 'repaid'}',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: muted,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '${_formatMoney(paid)} ${isLent ? 'received' : 'paid'}',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: accent,
                    ),
                  ),
                ],
              ),
              if (loan.note?.isNotEmpty == true) ...[
                const SizedBox(height: 14),
                Divider(height: 1, color: border),
                const SizedBox(height: 12),
                Text(
                  loan.note!,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.4,
                    color: muted,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _statusPill(bool isPaid, bool isCancelled, {required bool isDark}) {
    final label = isPaid ? 'Paid' : isCancelled ? 'Cancelled' : 'Active';

    final Color bg;
    final Color fg;

    if (isPaid) {
      bg = isDark ? const Color(0xFF14361F) : const Color(0xFFDCFCE7);
      fg = isDark ? const Color(0xFF86EFAC) : const Color(0xFF166534);
    } else if (isCancelled) {
      bg = isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9);
      fg = isDark ? const Color(0xFFCBD5E1) : const Color(0xFF475569);
    } else {
      bg = isDark ? const Color(0xFF3A2E12) : const Color(0xFFFEF3C7);
      fg = isDark ? const Color(0xFFFCD34D) : const Color(0xFF92400E);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(100),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: fg,
        ),
      ),
    );
  }

  Future<void> _addLoan() async {
    final name = TextEditingController();
    final amount = TextEditingController();
    final note = TextEditingController();
    String type = 'lent';
    final startDate = DateTime.now();
    DateTime? dueDate;

    final formKey = GlobalKey<FormState>();

    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final sheetBg = isDark ? scheme.surfaceContainerHigh : Colors.white;
    final border = isDark
        ? scheme.outlineVariant.withValues(alpha: 0.4)
        : const Color(0xFFE2E8F0);
    final ink = scheme.onSurface;
    final primary = scheme.primary;

    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: sheetBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            MediaQuery.of(context).viewInsets.bottom + 24,
          ),
          child: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: border,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Add loan',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.4,
                      color: ink,
                    ),
                  ),
                  const SizedBox(height: 20),
                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(value: 'lent', label: Text('I lent')),
                      ButtonSegment(
                          value: 'borrowed', label: Text('I borrowed')),
                    ],
                    selected: {type},
                    onSelectionChanged: (value) =>
                        setSheetState(() => type = value.first),
                    style: ButtonStyle(
                      shape: WidgetStateProperty.all(
                        RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: name,
                    decoration: const InputDecoration(
                      labelText: 'Person name',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) =>
                    value == null || value.trim().isEmpty
                        ? 'Enter a name'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: amount,
                    keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Amount (NPR)',
                      prefixText: 'Rs. ',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) {
                      final parsed = double.tryParse(value ?? '');
                      return parsed == null || parsed <= 0
                          ? 'Enter a valid amount'
                          : null;
                    },
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: dueDate ?? DateTime.now(),
                        firstDate: DateTime(2000),
                        lastDate: DateTime(2100),
                      );
                      if (picked != null) {
                        setSheetState(() => dueDate = picked);
                      }
                    },
                    icon: const Icon(Icons.calendar_month),
                    label: Text(
                      dueDate == null
                          ? 'Set due date (optional)'
                          : 'Due ${dueDate!.day}/${dueDate!.month}/${dueDate!.year}',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: note,
                    decoration: const InputDecoration(
                      labelText: 'Note (optional)',
                      border: OutlineInputBorder(),
                    ),
                    maxLines: 2,
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: primary,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: () async {
                        if (!formKey.currentState!.validate()) return;

                        final now = DateTime.now();
                        final minor =
                        (double.parse(amount.text.trim()) * 100).round();

                        try {
                          await ref.read(loanControllerProvider).addLoan(
                            LoansCompanion.insert(
                              personName: name.text.trim(),
                              type: type,
                              principalMinor: minor,
                              currency: const Value('NPR'),
                              startDate: startDate,
                              dueDate: Value(dueDate),
                              note: Value(
                                note.text.trim().isEmpty
                                    ? null
                                    : note.text.trim(),
                              ),
                              status: const Value('active'),
                              createdAt: now,
                              updatedAt: now,
                            ),
                          );

                          if (sheetContext.mounted) {
                            Navigator.pop(sheetContext, true);
                          }
                        } catch (e) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Could not add loan: $e'),
                              ),
                            );
                          }
                        }
                      },
                      child: const Text(
                        'Save loan',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    if (result == true && mounted) {
      ref.invalidate(allLoansProvider);
      ref.invalidate(loanOverviewProvider);
    }

    Future.delayed(const Duration(milliseconds: 300), () {
      name.dispose();
      amount.dispose();
      note.dispose();
    });
  }
}

class _SummaryCard extends StatelessWidget {
  final String label;
  final String amount;
  final IconData icon;
  final Color color;
  final Color card;
  final Color border;
  final Color ink;
  final Color muted;

  const _SummaryCard({
    required this.label,
    required this.amount,
    required this.icon,
    required this.color,
    required this.card,
    required this.border,
    required this.ink,
    required this.muted,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: border.withValues(alpha: isDark ? 0.8 : 0.65),
        ),
        boxShadow: isDark
            ? null
            : [
          BoxShadow(
            color: color.withValues(alpha: 0.045),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: isDark ? 0.16 : 0.10),
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: Icon(
                  icon,
                  size: 19,
                  color: color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(
              color: muted,
              fontSize: 12,
              fontWeight: FontWeight.w500,
              letterSpacing: 0.1,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            amount,
            maxLines: 1,
            softWrap: false,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleLarge?.copyWith(
              color: ink,
              fontSize: 21,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.7,
              height: 1.15,
              fontFeatures: const [
                FontFeature.tabularFigures(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SummarySkeleton extends StatelessWidget {
  final Color card;
  final Color border;

  const _SummarySkeleton({required this.card, required this.border});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Container(
            height: 92,
            decoration: BoxDecoration(
              color: card,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: border),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Container(
            height: 92,
            decoration: BoxDecoration(
              color: card,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: border),
            ),
          ),
        ),
      ],
    );
  }
}