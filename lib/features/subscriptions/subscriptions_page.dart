import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/currency/currency.dart';
import '../../core/currency/exchange_rates.dart';
import '../../core/database/app_database.dart';
import '../../core/utils/billing_cycle.dart';
import '../../core/widgets/app_app_bar.dart';
import '../../providers/calendar_provider.dart';
import '../../providers/currency_provider.dart';
import '../../providers/exchange_rate_provider.dart';
import '../../providers/subscription_provider.dart';
import '../settings/category_page.dart';
import '../settings/widgets/expressive_bits.dart';
import 'subscription_catalog.dart';
import 'subscription_format.dart';
import 'widgets/subscription_details_sheet.dart';
import 'widgets/subscription_form_sheet.dart';
import 'widgets/subscription_status_pill.dart';

const _kSheetShape = RoundedRectangleBorder(
  borderRadius: BorderRadius.vertical(top: Radius.circular(36)),
);

class SubscriptionsPage extends ConsumerStatefulWidget {
  const SubscriptionsPage({super.key});

  @override
  ConsumerState<SubscriptionsPage> createState() => _SubscriptionsPageState();
}

class _SubscriptionsPageState extends ConsumerState<SubscriptionsPage> {
  String _filter = 'all';

  Future<void> _addSubscription() async {
    await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerLow,
      shape: _kSheetShape,
      showDragHandle: false,
      builder: (_) => const SubscriptionFormSheet(),
    );
  }

  void _openDetails(Subscription subscription) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerLow,
      shape: _kSheetShape,
      showDragHandle: false,
      builder: (_) => SubscriptionDetailsSheet(subscription: subscription),
    );
  }

  bool _matchesFilter(Subscription subscription) {
    final recurring =
        BillingCycleX.fromString(subscription.billingCycle).isRecurring;

    return switch (_filter) {
      'recurring' => recurring,
      'once' => !recurring,
      _ => true,
    };
  }

  /// Active first, soonest charge first; everything else after, newest first.
  static int _compare(Subscription a, Subscription b) {
    final aActive = a.status == 'active';
    final bActive = b.status == 'active';
    if (aActive != bActive) return aActive ? -1 : 1;

    if (aActive) {
      final aNext = a.nextBillingDate;
      final bNext = b.nextBillingDate;
      if (aNext != null && bNext != null) {
        final byDate = aNext.compareTo(bNext);
        if (byDate != 0) return byDate;
      } else if (aNext != bNext) {
        return aNext == null ? 1 : -1;
      }
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    }

    return b.updatedAt.compareTo(a.updatedAt);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final currency = ref.watch(selectedCurrencyProvider);
    final showBs = ref.watch(showBsDatesProvider);
    final subscriptionsAsync = ref.watch(allSubscriptionsProvider);
    final overviewAsync = ref.watch(subscriptionOverviewProvider);
    final rates = ref.watch(exchangeRatesProvider).value;

    return Scaffold(
      backgroundColor: scheme.surface,
      appBar: AppAppBar(
        title: 'Subscriptions',
        actions: [
          IconButton(
            icon: const Icon(Icons.add_rounded),
            tooltip: 'Add subscription',
            onPressed: _addSubscription,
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
            ref.invalidate(allSubscriptionsProvider);
            await ref.read(exchangeRatesProvider.notifier).refresh();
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
              _SubscriptionHero(
                overviewAsync: overviewAsync,
                local: currency,
              ),
              const SizedBox(height: 28),

              const _SectionLabel(text: 'Your subscriptions'),
              const SizedBox(height: 10),
              _FilterSwitcher(
                value: _filter,
                onChanged: (v) => setState(() => _filter = v),
              ),
              const SizedBox(height: 16),

              subscriptionsAsync.when(
                loading: () => const _LoadingPanel(),
                error: (e, _) => _ErrorCard(message: e.toString()),
                data: (subscriptions) {
                  final filtered = subscriptions
                      .where(_matchesFilter)
                      .toList()
                    ..sort(_compare);

                  if (filtered.isEmpty) {
                    return _EmptyCard(
                      filter: _filter,
                      onAdd: _addSubscription,
                    );
                  }

                  return Column(
                    children: [
                      for (int i = 0; i < filtered.length; i++) ...[
                        _SubscriptionCard(
                          subscription: filtered[i],
                          local: currency,
                          rates: rates,
                          showBs: showBs,
                          onTap: () => _openDetails(filtered[i]),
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

class _SubscriptionHero extends StatelessWidget {
  final AsyncValue<SubscriptionOverview> overviewAsync;

  /// The app's currency; what was actually paid is always shown in it.
  final Currency local;

  const _SubscriptionHero({
    required this.overviewAsync,
    required this.local,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final m3e = M3ETheme.of(context);
    final onContainer = scheme.onTertiaryContainer;

    final overview = overviewAsync.value;

    // Totals are in the overview's currency (the app's, or dollars offline).
    String formatMoney(int minor) =>
        formatSubscriptionMoney(minor, overview?.currency ?? local);

    final count = switch (overview?.activeCount) {
      null => ' ',
      0 => 'No active subscriptions.',
      1 => '1 active subscription',
      final n => '$n active subscriptions',
    };
    final usd = overview?.monthlyCostUsd;
    final subtitle = usd != null && overview?.currency.code != 'USD'
        ? '${formatMoneyIn(usd, 'USD')}/mo in dollars · $count'
        : count;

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
                      'Monthly cost',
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
                      data: (o) => FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          formatMoney(o.monthlyCost),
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
                      subtitle,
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
                  Icons.event_repeat_rounded,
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
                  label: 'Per year',
                  icon: Icons.date_range_rounded,
                  badgeColor: scheme.primary,
                  onBadge: scheme.onPrimary,
                  amount: overview == null
                      ? null
                      : formatMoney(overview.yearlyCost),
                  textColor: onContainer,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _HeroTile(
                  label: 'Due in 7 days',
                  icon: Icons.upcoming_rounded,
                  badgeColor: scheme.tertiary,
                  onBadge: scheme.onTertiary,
                  amount: overview == null
                      ? null
                      : formatMoney(overview.dueSoonAmount),
                  textColor: onContainer,
                ),
              ),
            ],
          ),
          if (overview != null) ...[
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                HeroPill(
                  icon: Icons.receipt_long_rounded,
                  label: '${formatSubscriptionMoney(
                    overview.paidThisMonth,
                    local,
                  )} paid this month',
                  color: onContainer,
                ),
                if (local.code != 'USD')
                  HeroPill(
                    icon: overview.usdRate == null
                        ? Icons.cloud_off_rounded
                        : Icons.currency_exchange_rounded,
                    label: overview.usdRate == null
                        ? 'Dollar rate unavailable offline'
                        : '${rateLabel('USD', local, overview.usdRate!)}'
                        '${overview.rates!.isStale ? ' · last saved' : ''}',
                    color: onContainer,
                  ),
                if (overview.incomplete)
                  HeroPill(
                    icon: Icons.info_outline_rounded,
                    label: 'Some prices couldn\'t be converted',
                    color: onContainer,
                  ),
                if (overview.overdueCount > 0)
                  HeroPill(
                    icon: Icons.warning_amber_rounded,
                    label: '${overview.overdueCount} overdue',
                    color: onContainer,
                  ),
              ],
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

/// Three-way pill with a thumb that slides between All, Recurring and
/// One-time.
class _FilterSwitcher extends StatelessWidget {
  final String value;
  final ValueChanged<String> onChanged;

  const _FilterSwitcher({required this.value, required this.onChanged});

  static const _options = [
    ('all', 'All', Icons.view_list_rounded),
    ('recurring', 'Recurring', Icons.autorenew_rounded),
    ('once', 'One-time', Icons.shopping_bag_outlined),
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
// Subscription card
// ─────────────────────────────────────────────────────────────────────────

class _SubscriptionCard extends StatelessWidget {
  final Subscription subscription;
  final Currency local;
  final ExchangeRates? rates;
  final bool showBs;
  final VoidCallback onTap;

  const _SubscriptionCard({
    required this.subscription,
    required this.local,
    required this.rates,
    required this.showBs,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final cycle = BillingCycleX.fromString(subscription.billingCycle);
    final isActive = subscription.status == 'active';
    final accent = cycle.isRecurring ? scheme.primary : scheme.tertiary;

    final next = subscription.nextBillingDate;
    final days = next == null ? null : daysUntil(next);
    final overdue = isActive && days != null && days < 0;
    final dueSoon = isActive && days != null && days >= 0 && days <= 7;

    // The price as billed (dollars), plus what it comes to locally today.
    final converted = subscription.currency == local.code
        ? null
        : rates?.convertMinor(
      subscription.amountMinor,
      subscription.currency,
      local.code,
    );

    return Opacity(
      opacity: isActive ? 1 : 0.72,
      child: Material(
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
                  children: [
                    ScallopBadge(
                      icon: subscriptionIcon(subscription.iconKey),
                      accent: accent,
                      size: 48,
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
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: scheme.onSurface,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            cycle.label,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text.rich(
                          TextSpan(
                            text: formatMoneyIn(
                              subscription.amountMinor,
                              subscription.currency,
                            ),
                            children: [
                              TextSpan(
                                text: cycle.perLabel,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.3,
                            color: scheme.onSurface,
                          ),
                        ),
                        if (converted != null)
                          Text(
                            '≈ ${formatSubscriptionMoney(converted, local)}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        if (!isActive) ...[
                          const SizedBox(height: 4),
                          SubscriptionStatusPill(status: subscription.status),
                        ],
                      ],
                    ),
                  ],
                ),
                if (isActive && next != null) ...[
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: overdue
                          ? scheme.errorContainer
                          : dueSoon
                          ? scheme.primaryContainer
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
                              : dueSoon
                              ? scheme.onPrimaryContainer
                              : scheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            '${dueInLabel(next)} · '
                                '${formatSubscriptionDate(next, showBs: showBs)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: overdue
                                  ? scheme.onErrorContainer
                                  : dueSoon
                                  ? scheme.onPrimaryContainer
                                  : scheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                if (subscription.note?.isNotEmpty == true) ...[
                  const SizedBox(height: 12),
                  Text(
                    subscription.note!,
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
      'recurring' => 'No recurring subscriptions',
      'once' => 'No one-time purchases',
      _ => 'No subscriptions yet',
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
              Icons.event_repeat_outlined,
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
            'Track services like Netflix or Claude and see what they cost '
                'you each month.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: onAdd,
            icon: const Icon(Icons.add_rounded),
            label: const Text('Add subscription'),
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
                  'Could not load subscriptions',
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
