import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/currency/currency.dart';
import '../../../core/database/app_database.dart';
import '../../../core/utils/billing_cycle.dart';
import '../../../providers/calendar_provider.dart';
import '../../../providers/category_provider.dart';
import '../../../providers/currency_provider.dart';
import '../../../providers/exchange_rate_provider.dart';
import '../../../providers/financial_source_provider.dart';
import '../../../providers/subscription_controller.dart';
import '../../../providers/subscription_provider.dart';
import '../../settings/widgets/expressive_bits.dart';
import '../subscription_catalog.dart';
import '../subscription_format.dart';
import 'subscription_form_sheet.dart';
import 'subscription_status_pill.dart';

const _kSheetShape = RoundedRectangleBorder(
  borderRadius: BorderRadius.vertical(top: Radius.circular(36)),
);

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

class SubscriptionDetailsSheet extends ConsumerStatefulWidget {
  final Subscription subscription;

  const SubscriptionDetailsSheet({super.key, required this.subscription});

  @override
  ConsumerState<SubscriptionDetailsSheet> createState() =>
      _SubscriptionDetailsSheetState();
}

class _SubscriptionDetailsSheetState
    extends ConsumerState<SubscriptionDetailsSheet> {
  bool _busy = false;

  int get _id => widget.subscription.id;

  String _money(int minor) =>
      formatSubscriptionMoney(minor, ref.read(selectedCurrencyProvider));

  String _date(DateTime value) => formatSubscriptionDate(
    value,
    showBs: ref.read(showBsDatesProvider),
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final m3e = M3ETheme.of(context);

    final local = ref.watch(selectedCurrencyProvider);
    ref.watch(showBsDatesProvider);
    final rates = ref.watch(exchangeRatesProvider).value;

    // Re-read after each action so the sheet reflects the saved row.
    final subscription =
        ref.watch(subscriptionByIdProvider(_id)).value ?? widget.subscription;
    final paymentsAsync = ref.watch(subscriptionPaymentsProvider(_id));
    final totalPaid = ref.watch(subscriptionTotalPaidProvider(_id)).value;
    final categories = ref.watch(expenseCategoriesProvider).value ?? const [];
    final source = subscription.financialSourceId == null
        ? null
        : ref
        .watch(financialSourceByIdProvider(subscription.financialSourceId!))
        .value;

    final cycle = BillingCycleX.fromString(subscription.billingCycle);
    final isActive = subscription.status == 'active';
    final isPaused = subscription.status == 'paused';
    final isClosed = subscription.status == 'cancelled' ||
        subscription.status == 'completed';
    final accent = cycle.isRecurring ? scheme.primary : scheme.tertiary;

    final next = subscription.nextBillingDate;
    final overdue = next != null && isActive && daysUntil(next) < 0;
    final canPay = isActive && canRecordPayment(next);
    final localRate = rates?.rate(subscription.currency, local.code);

    Category? category;
    for (final c in categories) {
      if (c.id == subscription.categoryId) category = c;
    }

    final meta = <_MetaData>[
      _MetaData(
        icon: Icons.calendar_today_outlined,
        label: cycle.isRecurring ? 'First billed' : 'Purchase date',
        value: _date(subscription.startDate),
      ),
      if (next != null && !isClosed)
        _MetaData(
          icon: overdue ? Icons.warning_amber_rounded : Icons.event_rounded,
          label: isPaused
              ? 'Next billing · Paused'
              : '${cycle.isRecurring ? 'Next billing' : 'Due'} · '
              '${dueInLabel(next)}',
          value: _date(next),
          isWarning: overdue,
        ),
      if (category != null)
        _MetaData(
          icon: Icons.category_outlined,
          label: 'Category',
          value: [category.icon, category.name]
              .where((part) => part != null && part.trim().isNotEmpty)
              .join(' '),
        ),
      if (source != null)
        _MetaData(
          icon: Icons.account_balance_wallet_outlined,
          label: 'Paid from',
          value: source.name,
        ),
      if (subscription.note?.isNotEmpty == true)
        _MetaData(
          icon: Icons.notes_rounded,
          label: 'Note',
          value: subscription.note!,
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
                  icon: subscriptionIcon(subscription.iconKey),
                  accent: accent,
                  size: 52,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        subscription.name,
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
                          SubscriptionStatusPill(status: subscription.status),
                          Text(
                            cycle.isRecurring
                                ? '${cycle.label} subscription'
                                : 'One-time purchase',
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

            _PriceHero(
              subscription: subscription,
              cycle: cycle,
              totalPaid: totalPaid,
              formatMoney: _money,
              local: local,
              localRate: localRate,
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

            const SizedBox(height: 24),
            const _SectionLabel(text: 'Actions'),
            const SizedBox(height: 10),
            if (canPay) ...[
              _WideButton(
                label: cycle.isRecurring ? 'Mark as paid' : 'Mark purchase paid',
                icon: Icons.check_circle_outline_rounded,
                background: accent,
                foreground:
                cycle.isRecurring ? scheme.onPrimary : scheme.onTertiary,
                busy: _busy,
                onPressed: () => _recordPayment(subscription, localRate),
              ),
              const SizedBox(height: 10),
            ] else if (isActive && next != null) ...[
              _PaidUpBanner(
                nextLabel: '${_date(next)} · ${dueInLabel(next)}',
              ),
              const SizedBox(height: 10),
            ],
            _WideButton(
              label: 'Edit',
              icon: Icons.edit_outlined,
              background: scheme.secondaryContainer,
              foreground: scheme.onSecondaryContainer,
              onPressed: _busy ? null : () => _edit(subscription),
            ),
            if (cycle.isRecurring && !isClosed) ...[
              const SizedBox(height: 10),
              _WideButton(
                label: isPaused ? 'Resume' : 'Pause',
                icon: isPaused
                    ? Icons.play_circle_outline_rounded
                    : Icons.pause_circle_outline_rounded,
                background: scheme.secondaryContainer,
                foreground: scheme.onSecondaryContainer,
                onPressed: _busy
                    ? null
                    : () => _runAction(
                      () => isPaused
                      ? ref.read(subscriptionControllerProvider).resume(_id)
                      : ref.read(subscriptionControllerProvider).pause(_id),
                  isPaused ? 'Subscription resumed.' : 'Subscription paused.',
                ),
              ),
            ],
            const SizedBox(height: 10),
            Row(
              children: [
                if (!isClosed) ...[
                  Expanded(
                    child: _WideButton(
                      label: 'Cancel',
                      icon: Icons.block_rounded,
                      background: scheme.surfaceContainerHighest,
                      foreground: scheme.onSurface,
                      onPressed: _busy ? null : () => _cancel(subscription),
                    ),
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: _WideButton(
                    label: 'Delete',
                    icon: Icons.delete_outline_rounded,
                    background: scheme.errorContainer,
                    foreground: scheme.onErrorContainer,
                    onPressed: _busy ? null : () => _delete(subscription),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 28),
            _PaymentHistory(
              paymentsAsync: paymentsAsync,
              formatMoney: _money,
              formatDate: _date,
              accent: accent,
              onDelete: _busy ? null : _undoPayment,
            ),
          ],
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────────
  // Actions
  // ─────────────────────────────────────────────────────────────────────

  Future<void> _recordPayment(
      Subscription subscription,
      double? todaysRate,
      ) async {
    final local = ref.read(selectedCurrencyProvider);

    final result = await showDialog<(int, double, DateTime)>(
      context: context,
      builder: (_) => _RecordPaymentDialog(
        priceCurrency: currencyFromCode(subscription.currency),
        localCurrency: local,
        initialRate: todaysRate,
        initialAmountMinor: subscription.amountMinor,
        periodLabel: subscription.nextBillingDate == null
            ? null
            : _date(subscription.nextBillingDate!),
        formatDate: _date,
      ),
    );

    if (result == null || !mounted) return;

    await _runAction(
          () => ref
          .read(subscriptionControllerProvider)
          .recordPayment(
        subscriptionId: subscription.id,
        amountMinor: result.$1,
        exchangeRate: result.$2,
        paymentDate: result.$3,
      ),
      'Payment recorded and added to transactions.',
    );
  }

  Future<void> _edit(Subscription subscription) async {
    await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerLow,
      shape: _kSheetShape,
      showDragHandle: false,
      builder: (_) => SubscriptionFormSheet(subscription: subscription),
    );
  }

  Future<void> _cancel(Subscription subscription) async {
    final confirm = await _confirm(
      icon: Icons.block_rounded,
      title: 'Cancel ${subscription.name}?',
      message: 'It will stop showing upcoming charges. '
          'Past payments stay in your history.',
      action: 'Cancel it',
    );
    if (confirm != true || !mounted) return;

    await _runAction(
          () => ref.read(subscriptionControllerProvider).cancel(_id),
      'Subscription cancelled.',
    );
  }

  Future<void> _delete(Subscription subscription) async {
    final confirm = await _confirm(
      icon: Icons.delete_outline_rounded,
      title: 'Delete ${subscription.name}?',
      message: 'This removes the subscription and its payment history. '
          'Expenses already recorded stay in your transactions.',
      action: 'Delete',
      destructive: true,
    );
    if (confirm != true || !mounted) return;

    final navigator = Navigator.of(context);
    setState(() => _busy = true);

    try {
      await ref.read(subscriptionControllerProvider).deleteSubscription(_id);
      navigator.pop();
    } catch (e) {
      if (mounted) {
        _snack(context, 'Could not delete subscription: $e', isError: true);
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _undoPayment(SubscriptionPayment payment) async {
    final confirm = await _confirm(
      icon: Icons.undo_rounded,
      title: 'Remove this payment?',
      message: 'The ${_money(payment.amountMinor)} expense from '
          '${_date(payment.paymentDate)} will also be removed from your '
          'transactions.',
      action: 'Remove',
      destructive: true,
    );
    if (confirm != true || !mounted) return;

    await _runAction(
          () => ref
          .read(subscriptionControllerProvider)
          .deletePayment(paymentId: payment.id, subscriptionId: _id),
      'Payment removed.',
    );
  }

  Future<bool?> _confirm({
    required IconData icon,
    required String title,
    required String message,
    required String action,
    bool destructive = false,
  }) {
    return showDialog<bool>(
      context: context,
      builder: (_) => _ConfirmDialog(
        icon: icon,
        title: title,
        message: message,
        action: action,
        destructive: destructive,
      ),
    );
  }

  Future<void> _runAction(
      Future<void> Function() action,
      String successMessage,
      ) async {
    setState(() => _busy = true);

    try {
      await action();
      if (!mounted) return;
      _snack(context, successMessage);
    } catch (e) {
      if (mounted) {
        _snack(context, 'Could not update subscription: $e', isError: true);
      }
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

class _PriceHero extends StatelessWidget {
  final Subscription subscription;
  final BillingCycle cycle;
  final int? totalPaid;

  /// Formats amounts in the app's currency.
  final String Function(int) formatMoney;
  final Currency local;

  /// App-currency units per unit of the subscription's currency.
  final double? localRate;

  const _PriceHero({
    required this.subscription,
    required this.cycle,
    required this.totalPaid,
    required this.formatMoney,
    required this.local,
    required this.localRate,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final m3e = M3ETheme.of(context);
    final onContainer = scheme.onTertiaryContainer;

    final perMonth = monthlyEquivalentMinor(subscription.amountMinor, cycle);
    final perYear = yearlyEquivalentMinor(subscription.amountMinor, cycle);
    String price(int minor) => formatMoneyIn(minor, subscription.currency);
    final converted = subscription.currency != local.code;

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
                      cycle.isRecurring ? 'Price' : 'One-time price',
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: onContainer.withValues(alpha: 0.8),
                      ),
                    ),
                    const SizedBox(height: 4),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text.rich(
                        TextSpan(
                          text: price(subscription.amountMinor),
                          children: [
                            TextSpan(
                              text: cycle.perLabel,
                              style: theme.textTheme.titleMedium?.copyWith(
                                color: onContainer.withValues(alpha: 0.75),
                                letterSpacing: 0,
                              ),
                            ),
                          ],
                        ),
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
                  subscriptionIcon(subscription.iconKey),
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
              if (converted && localRate != null)
                HeroPill(
                  icon: Icons.currency_exchange_rounded,
                  label: '≈ ${formatMoney(
                    (subscription.amountMinor * localRate!).round(),
                  )} today',
                  color: onContainer,
                ),
              if (converted && localRate == null)
                HeroPill(
                  icon: Icons.cloud_off_rounded,
                  label: 'No ${local.code} rate yet',
                  color: onContainer,
                ),
              if (cycle.isRecurring && cycle != BillingCycle.monthly)
                HeroPill(
                  icon: Icons.calendar_view_month_rounded,
                  label: '≈ ${price(perMonth)}/mo',
                  color: onContainer,
                ),
              if (cycle.isRecurring && cycle != BillingCycle.yearly)
                HeroPill(
                  icon: Icons.date_range_rounded,
                  label: '${price(perYear)}/yr',
                  color: onContainer,
                ),
              HeroPill(
                icon: Icons.check_circle_outline_rounded,
                label: totalPaid == null
                    ? 'Paid …'
                    : '${formatMoney(totalPaid!)} paid so far',
                color: onContainer,
              ),
            ],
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
// Buttons
// ─────────────────────────────────────────────────────────────────────────

/// Shown instead of "Mark as paid" while the current period is paid and
/// the next charge isn't due yet.
class _PaidUpBanner extends StatelessWidget {
  final String nextLabel;

  const _PaidUpBanner({required this.nextLabel});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: scheme.tertiaryContainer,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Row(
        children: [
          ScallopBadge(
            icon: Icons.verified_rounded,
            accent: scheme.onTertiaryContainer,
            size: 44,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Paid for this period',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: scheme.onTertiaryContainer,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Next charge $nextLabel. You can mark it paid from '
                      '$kPayAheadDays days before.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onTertiaryContainer.withValues(alpha: 0.85),
                    height: 1.35,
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

class _WideButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color background;
  final Color foreground;
  final VoidCallback? onPressed;
  final bool busy;

  const _WideButton({
    required this.label,
    required this.icon,
    required this.background,
    required this.foreground,
    required this.onPressed,
    this.busy = false,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: FilledButton.icon(
        onPressed: busy ? null : onPressed,
        icon: busy
            ? SizedBox(
          width: 18,
          height: 18,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: foreground,
          ),
        )
            : Icon(icon),
        label: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
        style: FilledButton.styleFrom(
          backgroundColor: background,
          foregroundColor: foreground,
          shape: const StadiumBorder(),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────
// Payment history
// ─────────────────────────────────────────────────────────────────────────

class _PaymentHistory extends StatelessWidget {
  final AsyncValue<List<SubscriptionPayment>> paymentsAsync;
  final String Function(int) formatMoney;
  final String Function(DateTime) formatDate;
  final Color accent;
  final ValueChanged<SubscriptionPayment>? onDelete;

  const _PaymentHistory({
    required this.paymentsAsync,
    required this.formatMoney,
    required this.formatDate,
    required this.accent,
    required this.onDelete,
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
                      'Use "Mark as paid" when you\'re charged.',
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
                    onDelete: onDelete == null
                        ? null
                        : () => onDelete!(payments[i]),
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
  final SubscriptionPayment payment;
  final String Function(int) formatMoney;
  final String Function(DateTime) formatDate;
  final Color accent;
  final BorderRadius borderRadius;
  final VoidCallback? onDelete;

  const _PaymentRow({
    required this.payment,
    required this.formatMoney,
    required this.formatDate,
    required this.accent,
    required this.borderRadius,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Material(
      color: scheme.surfaceContainerHigh,
      shape: RoundedRectangleBorder(borderRadius: borderRadius),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 6, 10),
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
                  Text(
                    [
                      'For ${formatDate(payment.periodDate)}',
                      if (payment.originalAmountMinor != null &&
                          payment.originalCurrency != null)
                        '${formatMoneyIn(
                          payment.originalAmountMinor!,
                          payment.originalCurrency!,
                        )} @ ${formatRate(payment.exchangeRate ?? 1)}',
                    ].join(' · '),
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
            IconButton(
              onPressed: onDelete,
              tooltip: 'Remove payment',
              icon: Icon(
                Icons.undo_rounded,
                size: 20,
                color: scheme.onSurfaceVariant,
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

class _RecordPaymentDialog extends StatefulWidget {
  /// The currency the subscription is priced in (usually US dollars).
  final Currency priceCurrency;

  /// The app's currency, which the expense is recorded in.
  final Currency localCurrency;

  /// Today's rate, when known, to prefill the rate field.
  final double? initialRate;
  final int initialAmountMinor;
  final String? periodLabel;
  final String Function(DateTime) formatDate;

  const _RecordPaymentDialog({
    required this.priceCurrency,
    required this.localCurrency,
    required this.initialRate,
    required this.initialAmountMinor,
    required this.periodLabel,
    required this.formatDate,
  });

  @override
  State<_RecordPaymentDialog> createState() => _RecordPaymentDialogState();
}

class _RecordPaymentDialogState extends State<_RecordPaymentDialog> {
  late final TextEditingController _amountController;
  late final TextEditingController _rateController;
  late DateTime _paidOn;
  String? _amountError;
  String? _rateError;

  bool get _converts =>
      widget.priceCurrency.code != widget.localCurrency.code;

  @override
  void initState() {
    super.initState();
    _amountController = TextEditingController(
      text: (widget.initialAmountMinor / 100).toStringAsFixed(2),
    )..addListener(_refresh);
    _rateController = TextEditingController(
      text: widget.initialRate == null ? '' : formatRate(widget.initialRate!),
    )..addListener(_refresh);
    final now = DateTime.now();
    _paidOn = DateTime(now.year, now.month, now.day, now.hour, now.minute);
  }

  void _refresh() => setState(() {});

  @override
  void dispose() {
    _amountController.dispose();
    _rateController.dispose();
    super.dispose();
  }

  /// The typed rate — or, while the prefilled (rounded) rate is untouched,
  /// today's exact rate so the expense matches the converted price shown
  /// elsewhere.
  double? get _rate {
    final initial = widget.initialRate;
    if (initial != null && _rateController.text == formatRate(initial)) {
      return initial;
    }
    return parseRate(_rateController.text);
  }

  int? get _amountMinor {
    final parsed = double.tryParse(
      _amountController.text.trim().replaceAll(',', ''),
    );
    return parsed == null || parsed <= 0 ? null : (parsed * 100).round();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _paidOn,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );
    if (picked == null) return;

    setState(() {
      _paidOn = DateTime(
        picked.year,
        picked.month,
        picked.day,
        _paidOn.hour,
        _paidOn.minute,
      );
    });
  }

  void _submit() {
    final amount = _amountMinor;
    final rate = _converts ? _rate : 1.0;

    setState(() {
      _amountError = amount == null ? 'Enter a valid amount' : null;
      _rateError = rate == null ? 'Enter the exchange rate' : null;
    });
    if (amount == null || rate == null) return;

    Navigator.of(context).pop((amount, rate, _paidOn));
  }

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

    InputDecoration decoration({
      required String label,
      String? prefix,
      String? error,
      String? helper,
    }) {
      return InputDecoration(
        labelText: label,
        prefixText: prefix,
        errorText: error,
        helperText: helper,
        filled: true,
        fillColor: scheme.surfaceContainerHighest,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        border: border(),
        enabledBorder: border(),
        focusedBorder: border(BorderSide(color: scheme.primary, width: 2)),
      );
    }

    final amount = _amountMinor;
    final rate = _rate;
    final total = amount != null && rate != null
        ? formatMoney((amount * rate).round(), widget.localCurrency)
        : null;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(36)),
      backgroundColor: scheme.surfaceContainerHigh,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: SingleChildScrollView(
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
                        if (widget.periodLabel != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            'For the charge due ${widget.periodLabel}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              TextField(
                controller: _amountController,
                autofocus: true,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                onSubmitted: (_) => _submit(),
                style: theme.textTheme.bodyMedium,
                decoration: decoration(
                  label: 'Amount charged (${widget.priceCurrency.code})',
                  prefix: moneySymbol(widget.priceCurrency),
                  error: _amountError,
                ),
              ),
              if (_converts) ...[
                const SizedBox(height: 10),
                TextField(
                  controller: _rateController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  onSubmitted: (_) => _submit(),
                  style: theme.textTheme.bodyMedium,
                  decoration: decoration(
                    label: '${widget.localCurrency.code} per '
                        '${widget.priceCurrency.code}',
                    error: _rateError,
                    helper: widget.initialRate == null
                        ? 'No rate saved yet — enter your bank\'s rate'
                        : 'Today\'s rate. Change it to match your bank.',
                  ),
                ),
              ],
              const SizedBox(height: 10),
              Material(
                color: scheme.surfaceContainerHighest,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: _pickDate,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.calendar_month_rounded,
                          color: scheme.primary,
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Text(
                            'Paid on ${widget.formatDate(_paidOn)}',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        Icon(
                          Icons.arrow_forward_rounded,
                          size: 20,
                          color: scheme.onSurfaceVariant,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if (_converts) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: scheme.primaryContainer,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Recorded as expense',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: scheme.onPrimaryContainer,
                          ),
                        ),
                      ),
                      Text(
                        total ?? '—',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: scheme.onPrimaryContainer,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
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
                        onPressed: _submit,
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

class _ConfirmDialog extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final String action;
  final bool destructive;

  const _ConfirmDialog({
    required this.icon,
    required this.title,
    required this.message,
    required this.action,
    required this.destructive,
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
                  icon: icon,
                  accent: destructive ? scheme.error : scheme.primary,
                  size: 76,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                title,
                textAlign: TextAlign.center,
                style: m3e.typography.emphasized.titleLarge.copyWith(
                  color: scheme.onSurface,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                message,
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
                          'Keep',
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
                          backgroundColor:
                          destructive ? scheme.error : scheme.primary,
                          foregroundColor:
                          destructive ? scheme.onError : scheme.onPrimary,
                          shape: const StadiumBorder(),
                        ),
                        child: Text(
                          action,
                          style: const TextStyle(fontWeight: FontWeight.w700),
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
