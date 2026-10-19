import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/currency/currency.dart';
import '../../../providers/currency_provider.dart';
import '../../../providers/home_provider.dart';
import '../../settings/widgets/expressive_bits.dart';

const _droplet = StarBorder(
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
      borderRadius: BorderRadius.all(Radius.circular(36)),
      padding: const EdgeInsets.fromLTRB(22, 22, 22, 18),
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
    final onContainer = scheme.onPrimaryContainer;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        _topRow(context, scheme, onContainer),
        const SizedBox(height: 20),
        if (hasError)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Text(
              'Unable to load',
              style: M3ETheme.of(context)
                  .typography
                  .emphasized
                  .titleMedium
                  .copyWith(color: onContainer),
            ),
          )
        else ...[
          _incomeExpenseRow(context, scheme, onContainer),
          const SizedBox(height: 18),
          _splitSplit(context, scheme, onContainer),
          if (net != null) ...[
            const SizedBox(height: 14),
            _netPill(context, scheme, onContainer),
          ],
        ],
      ],
    );
  }

  Widget _topRow(
      BuildContext context, ColorScheme scheme, Color onContainer) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        _SoftKnob(
          text: 'Summary',
          foreground: onContainer,
        ),
        _PillChip(
          icon: Icons.calendar_today_rounded,
          label: filterLabel,
          foreground: onContainer,
        ),
      ],
    );
  }

  Widget _incomeExpenseRow(
      BuildContext context, ColorScheme scheme, Color onContainer) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 5,
          child: Padding(
            padding: const EdgeInsets.only(top: 8),
            child: _StatTile(
              label: 'Income',
              amount: income,
              currency: currency,
              accent: scheme.primary,
              foreground: onContainer,
            ),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          flex: 6,
          child: Padding(
            padding: const EdgeInsets.only(top: 8),
            child: _DropletTile(
              label: 'Expense',
              amount: expense,
              currency: currency,
              fillColor: scheme.error,
              foreground: scheme.onError,
            ),
          ),
        ),
      ],
    );
  }

  Widget _splitSplit(
      BuildContext context, ColorScheme scheme, Color onContainer) {
    return _gradientSplit(context, scheme, onContainer);
  }

  Widget _gradientSplit(
      BuildContext context, ColorScheme scheme, Color onContainer) {
    final incomeValue = income ?? 0;
    final expenseValue = expense ?? 0;
    final total = incomeValue + expenseValue;

    if (total <= 0) {
      return const SizedBox(height: 10);
    }

    return ClipRRect(
      borderRadius: const BorderRadius.all(Radius.circular(999)),
      child: SizedBox(
        height: 10,
        child: Stack(
          children: [
            Container(color: onContainer.withValues(alpha: 0.16)),
            if (incomeValue > 0)
              FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: incomeValue / total,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        scheme.primary.withValues(alpha: 0.92),
                        scheme.primary,
                      ],
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                    ),
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(999),
                      bottomLeft: Radius.circular(999),
                    ),
                  ),
                ),
              ),
            if (expenseValue > 0 && incomeValue > 0)
              const SizedBox(width: 3),
            if (expenseValue > 0)
              FractionallySizedBox(
                alignment: Alignment.centerRight,
                widthFactor: expenseValue / total,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        scheme.error.withValues(alpha: 0.92),
                        scheme.error,
                      ],
                      begin: Alignment.centerRight,
                      end: Alignment.centerLeft,
                    ),
                    borderRadius: const BorderRadius.only(
                      topRight: Radius.circular(999),
                      bottomRight: Radius.circular(999),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _netPill(
      BuildContext context, ColorScheme scheme, Color onContainer) {
    final positive = net! >= 0;

    return Align(
      alignment: Alignment.centerRight,
      child: HeroPill(
        icon: positive ? Icons.trending_up_rounded : Icons.trending_down_rounded,
        label: '${positive ? '+' : '-'}${_shortAmount(net!, currency)}',
        color: positive ? scheme.primary : scheme.error,
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────
// Expressive stat tile — soft shadow, big expressive number
// ─────────────────────────────────────────────────────────────────────────

class _StatTile extends StatelessWidget {
  final String label;
  final int? amount;
  final Currency currency;
  final Color accent;
  final Color foreground;

  const _StatTile({
    required this.label,
    required this.amount,
    required this.currency,
    required this.accent,
    required this.foreground,
  });

  @override
  Widget build(BuildContext context) {
    final m3e = M3ETheme.of(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.08),
        borderRadius: const BorderRadius.all(Radius.circular(999)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _ScallopLabel(
            icon: Icons.south_west_rounded,
            label: label,
            iconColor: accent,
            labelForeground: foreground,
          ),
          const SizedBox(height: 12),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              amount == null ? '…' : formatMoney(amount!, currency),
              style: m3e.typography.emphasized.headlineMedium.copyWith(
                color: foreground,
                fontSize: 28,
                letterSpacing: -0.8,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────
// Expense droplet — faceted scallop with leading soft knob
// ─────────────────────────────────────────────────────────────────────────

class _DropletTile extends StatelessWidget {
  final String label;
  final int? amount;
  final Currency currency;
  final Color fillColor;
  final Color foreground;

  const _DropletTile({
    required this.label,
    required this.amount,
    required this.currency,
    required this.fillColor,
    required this.foreground,
  });

  @override
  Widget build(BuildContext context) {
    final m3e = M3ETheme.of(context);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
      decoration: ShapeDecoration(
        color: fillColor,
        shape: _droplet,
        shadows: [
          BoxShadow(
            color: fillColor.withValues(alpha: 0.32),
            offset: const Offset(0, 10),
            blurRadius: 18,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          _ScallopLabel(
            icon: Icons.north_east_rounded,
            label: label,
            iconColor: foreground.withValues(alpha: 0.9),
            labelForeground: foreground.withValues(alpha: 0.92),
          ),
          const SizedBox(height: 10),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              amount == null ? '…' : formatMoney(amount!, currency),
              style: m3e.typography.emphasized.headlineMedium.copyWith(
                color: foreground,
                fontSize: 36,
                letterSpacing: -1.0,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────
// Shared expressive label with soft scallop knob
// ─────────────────────────────────────────────────────────────────────────

class _ScallopLabel extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color iconColor;
  final Color labelForeground;

  const _ScallopLabel({
    required this.icon,
    required this.label,
    required this.iconColor,
    required this.labelForeground,
  });

  @override
  Widget build(BuildContext context) {
    final m3e = M3ETheme.of(context);

    return Row(
      children: [
        Container(
          width: 38,
          height: 38,
          padding: const EdgeInsets.all(9),
          decoration: BoxDecoration(
            color: iconColor.withValues(alpha: 0.14),
            borderRadius: const BorderRadius.all(Radius.circular(999)),
          ),
          child: Icon(icon, size: 18, color: iconColor),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            label,
            style: m3e.typography.emphasized.labelMedium.copyWith(
              color: labelForeground,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────
// Soft knob label pill
// ─────────────────────────────────────────────────────────────────────────

class _SoftKnob extends StatelessWidget {
  final String text;
  final Color foreground;

  const _SoftKnob({
    required this.text,
    required this.foreground,
  });

  @override
  Widget build(BuildContext context) {
    final m3e = M3ETheme.of(context);

    return Text(
      text,
      style: m3e.typography.emphasized.titleSmall.copyWith(
        color: foreground.withValues(alpha: 0.85),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────
// Calendar chip pill
// ─────────────────────────────────────────────────────────────────────────

class _PillChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color foreground;

  const _PillChip({
    required this.icon,
    required this.label,
    required this.foreground,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: foreground.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 12,
            color: foreground,
          ),
          const SizedBox(width: 6),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 140),
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelSmall?.copyWith(
                color: foreground,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────
// Helpers
// ─────────────────────────────────────────────────────────────────────────

String _shortAmount(int amountMinor, Currency currency) {
  final amount = amountMinor.abs();
  final whole = amount ~/ 100;
  final digits = whole.toString();

  final compact = digits.length >= 7
      ? '${(whole / 1000000).toStringAsFixed(1)}M'
      : digits.length >= 5
          ? '${(whole / 1000).toStringAsFixed(1)}K'
          : digits;

  return '${moneySymbol(currency)}$compact';
}
