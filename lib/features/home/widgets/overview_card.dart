import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../providers/home_provider.dart';

/// Accent colors chosen to stay readable on the dark card surface used in
/// both light and dark themes.
const Color _incomeColor = Color(0xFF6EE7B7);
const Color _expenseColor = Color(0xFFFCA5A5);

class OverviewCard extends StatelessWidget {
  final AsyncValue<HomeOverview> overview;
  final String filterLabel;

  const OverviewCard({
    super.key,
    required this.overview,
    required this.filterLabel,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final gradientStart = colorScheme.primary;
    final gradientEnd =
        Color.lerp(colorScheme.primary, Colors.black, 0.42)!;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [gradientStart, gradientEnd],
        ),
        boxShadow: [
          BoxShadow(
            color: colorScheme.primary.withValues(alpha: 0.28),
            blurRadius: 24,
            spreadRadius: -6,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
      child: overview.when(
        loading: () => _buildContent(
          context,
          expense: null,
          income: null,
          net: null,
        ),
        error: (_, __) => _buildContent(
          context,
          expense: null,
          income: null,
          net: null,
          hasError: true,
        ),
        data: (data) => _buildContent(
          context,
          expense: data.expense,
          income: data.income,
          net: data.net,
        ),
      ),
    );
  }

  Widget _buildContent(
    BuildContext context, {
    required int? expense,
    required int? income,
    required int? net,
    bool hasError = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const Text(
              'SUMMARY',
              style: TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.4,
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 5,
              ),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.calendar_today_rounded,
                    size: 11,
                    color: Colors.white,
                  ),
                  const SizedBox(width: 5),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 120),
                    child: Text(
                      filterLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),

        const SizedBox(height: 20),

        if (hasError)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 6),
            child: Text(
              'Unable to load',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.w700,
              ),
            ),
          )
        else
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _HeadlineMetric(
                  label: 'Income',
                  icon: Icons.arrow_downward_rounded,
                  color: _incomeColor,
                  value: income,
                ),
              ),
              Container(
                width: 1,
                height: 52,
                margin: const EdgeInsets.symmetric(horizontal: 16),
                color: Colors.white.withValues(alpha: 0.18),
              ),
              Expanded(
                child: _HeadlineMetric(
                  label: 'Expense',
                  icon: Icons.arrow_upward_rounded,
                  color: _expenseColor,
                  value: expense,
                ),
              ),
            ],
          ),

        const SizedBox(height: 18),

        _SplitBar(income: income, expense: expense),

        const SizedBox(height: 16),

        Divider(
          color: Colors.white.withValues(alpha: 0.18),
          height: 1,
        ),

        const SizedBox(height: 14),

        Row(
          children: [
            const Icon(
              Icons.account_balance_wallet_outlined,
              size: 16,
              color: Colors.white,
            ),
            const SizedBox(width: 7),
            const Text(
              'Net cash flow',
              style: TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            const Spacer(),
            if (hasError || net == null)
              const OverviewAmountLoading()
            else
              Text(
                _formatSigned(net),
                style: TextStyle(
                  color: net >= 0 ? _incomeColor : _expenseColor,
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// A headline metric shown as a large amount with a labeled, colored icon.
class _HeadlineMetric extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final int? value;

  const _HeadlineMetric({
    required this.label,
    required this.icon,
    required this.color,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 15, color: color),
            const SizedBox(width: 5),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (value == null)
          const OverviewAmountLoading()
        else
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              _formatPlain(value!),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.6,
              ),
            ),
          ),
      ],
    );
  }
}

/// A thin bar showing how income and expense compare within the period.
class _SplitBar extends StatelessWidget {
  final int? income;
  final int? expense;

  const _SplitBar({
    required this.income,
    required this.expense,
  });

  @override
  Widget build(BuildContext context) {
    final incomeValue = income ?? 0;
    final expenseValue = expense ?? 0;
    final total = incomeValue + expenseValue;

    const radius = BorderRadius.all(Radius.circular(6));

    Widget track;

    if (income == null || expense == null || total <= 0) {
      track = Container(
        height: 8,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.18),
          borderRadius: radius,
        ),
      );
    } else {
      track = ClipRRect(
        borderRadius: radius,
        child: SizedBox(
          height: 8,
          child: Row(
            children: [
              if (incomeValue > 0)
                Expanded(
                  flex: incomeValue,
                  child: const ColoredBox(color: _incomeColor),
                ),
              if (expenseValue > 0)
                Expanded(
                  flex: expenseValue,
                  child: const ColoredBox(color: _expenseColor),
                ),
            ],
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        track,
        const SizedBox(height: 8),
        Row(
          children: [
            _LegendDot(color: _incomeColor, label: 'Income'),
            const SizedBox(width: 14),
            _LegendDot(color: _expenseColor, label: 'Expense'),
          ],
        ),
      ],
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;

  const _LegendDot({
    required this.color,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 11.5,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

String _formatPlain(int amountMinor) {
  return NumberFormat.currency(
    symbol: 'NPR ',
    decimalDigits: 2,
  ).format(amountMinor / 100);
}

String _formatSigned(int amountMinor) {
  final sign = amountMinor < 0 ? '-' : '+';
  final absolute = amountMinor.abs();

  return '$sign ${NumberFormat.currency(
    symbol: 'NPR ',
    decimalDigits: 2,
  ).format(absolute / 100)}';
}

class OverviewAmountLoading extends StatelessWidget {
  const OverviewAmountLoading({super.key});

  @override
  Widget build(BuildContext context) {
    return const Text(
      '...',
      style: TextStyle(
        color: Colors.white,
        fontSize: 16,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}
