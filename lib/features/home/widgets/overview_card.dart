import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/currency/currency.dart';
import '../../../providers/currency_provider.dart';
import '../../../providers/home_provider.dart';

const _scallop = StarBorder(
  points: 8,
  innerRadiusRatio: 0.88,
  pointRounding: 0.5,
  valleyRounding: 0.5,
);

class OverviewCard extends ConsumerWidget {
  final AsyncValue<HomeOverview> overview;
  final String filterLabel;

  const OverviewCard({
    super.key,
    required this.overview,
    required this.filterLabel,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final currency = ref.watch(selectedCurrencyProvider);

    return M3ECard(
      variant: M3ECardVariant.filled,
      color: scheme.primaryContainer,
      expanded: true,
      borderRadius: const BorderRadius.all(Radius.circular(36)),
      padding: const EdgeInsets.fromLTRB(22, 20, 22, 20),
      child: overview.when(
        loading: () => _Content(
          currency: currency,
          filterLabel: filterLabel,
          expense: null,
          income: null,
          net: null,
        ),
        error: (_, _) => _Content(
          currency: currency,
          filterLabel: filterLabel,
          expense: null,
          income: null,
          net: null,
          hasError: true,
        ),
        data: (data) => _Content(
          currency: currency,
          filterLabel: filterLabel,
          expense: data.expense,
          income: data.income,
          net: data.net,
        ),
      ),
    );
  }
}

class _Content extends StatelessWidget {
  final Currency currency;
  final String filterLabel;
  final int? income;
  final int? expense;
  final int? net;
  final bool hasError;

  const _Content({
    required this.currency,
    required this.filterLabel,
    required this.income,
    required this.expense,
    required this.net,
    this.hasError = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final m3e = M3ETheme.of(context);
    final onContainer = scheme.onPrimaryContainer;

    final loading = !hasError && net == null;

    final trendIcon = net == null
        ? Icons.show_chart_rounded
        : net! >= 0
        ? Icons.trending_up_rounded
        : Icons.trending_down_rounded;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Net cash flow',
                    style: m3e.typography.emphasized.labelLarge.copyWith(
                      color: onContainer.withValues(alpha: 0.85),
                    ),
                  ),
                  const SizedBox(height: 4),
                  if (hasError)
                    Text(
                      'Unable to load',
                      style: m3e.typography.emphasized.headlineSmall.copyWith(
                        color: onContainer,
                      ),
                    )
                  else if (loading)
                    Text(
                      '…',
                      style: m3e.typography.emphasized.headlineMedium.copyWith(
                        color: onContainer,
                        fontSize: 40,
                      ),
                    )
                  else
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        _formatSigned(net!, currency),
                        style: m3e.typography.emphasized.headlineMedium
                            .copyWith(
                          color: onContainer,
                          fontSize: 40,
                          letterSpacing: -1,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Container(
              width: 64,
              height: 64,
              decoration: ShapeDecoration(
                color: scheme.primary,
                shape: _scallop,
              ),
              alignment: Alignment.center,
              child: Icon(trendIcon, size: 28, color: scheme.onPrimary),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (!hasError)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _MetricTile(
                    label: 'Income',
                    icon: Icons.arrow_downward_rounded,
                    badgeColor: scheme.primary,
                    onBadge: scheme.onPrimary,
                    value: income,
                    currency: currency,
                    textColor: onContainer,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _MetricTile(
                    label: 'Expense',
                    icon: Icons.arrow_upward_rounded,
                    badgeColor: scheme.error,
                    onBadge: scheme.onError,
                    value: expense,
                    currency: currency,
                    textColor: onContainer,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _MetricTile extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color badgeColor;
  final Color onBadge;
  final int? value;
  final Currency currency;
  final Color textColor;

  const _MetricTile({
    required this.label,
    required this.icon,
    required this.badgeColor,
    required this.onBadge,
    required this.value,
    required this.currency,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    final m3e = M3ETheme.of(context);

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 14),
      decoration: BoxDecoration(
        color: textColor.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration:
                ShapeDecoration(color: badgeColor, shape: _scallop),
                alignment: Alignment.center,
                child: Icon(icon, size: 14, color: onBadge),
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
          const SizedBox(height: 10),
          if (value == null)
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
                formatMoney(value!, currency),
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

String _formatSigned(int amountMinor, Currency currency) {
  final sign = amountMinor < 0 ? '-' : '+';
  return '$sign${formatMoney(amountMinor.abs(), currency)}';
}