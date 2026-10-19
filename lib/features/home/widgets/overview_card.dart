import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/currency/currency.dart';
import '../../../core/theme/app_theme.dart';
import '../../../providers/currency_provider.dart';
import '../../../providers/home_provider.dart';

const Color _incomeColor = Color(0xFF6EE7B7);
const Color _expenseColor = Color(0xFFFCA5A5);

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
    final colorScheme = Theme.of(context).colorScheme;
    final currency = ref.watch(selectedCurrencyProvider);

    // Derive the whole gradient from the primary hue. Material You's tertiary
    // role intentionally uses a different hue, so blending it into the card
    // made wallpaper palettes look muddy. Keeping one deep, saturated hue also
    // keeps the white card content legible in every scheme.
    final deepPrimary = _deepPrimary(colorScheme.primary);
    final gradientStart = Color.lerp(deepPrimary, Colors.white, 0.08)!;
    final gradientEnd = Color.lerp(deepPrimary, Colors.black, 0.22)!;

    return Container(
      decoration: BoxDecoration(
        borderRadius: AppShapes.hugeRadius,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [gradientStart, gradientEnd],
        ),
        boxShadow: [
          BoxShadow(
            color: deepPrimary.withValues(alpha: 0.28),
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
          currency: currency,
          expense: null,
          income: null,
          net: null,
        ),
        error: (_, _) => _buildContent(
          context,
          currency: currency,
          expense: null,
          income: null,
          net: null,
          hasError: true,
        ),
        data: (data) => _buildContent(
          context,
          currency: currency,
          expense: data.expense,
          income: data.income,
          net: data.net,
        ),
      ),
    );
  }

  Widget _buildContent(
    BuildContext context, {
    required Currency currency,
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
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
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
                  currency: currency,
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
                  currency: currency,
                ),
              ),
            ],
          ),

        const SizedBox(height: 18),

        _SplitBar(income: income, expense: expense),

        const SizedBox(height: 18),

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
                _formatSigned(net, currency),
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

class _HeadlineMetric extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final int? value;
  final Currency currency;

  const _HeadlineMetric({
    required this.label,
    required this.icon,
    required this.color,
    required this.value,
    required this.currency,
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
              _formatPlain(value!, currency),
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

class _SplitBar extends StatelessWidget {
  final int? income;
  final int? expense;

  const _SplitBar({required this.income, required this.expense});

  @override
  Widget build(BuildContext context) {
    final incomeValue = income ?? 0;
    final expenseValue = expense ?? 0;
    final total = incomeValue + expenseValue;

    const radius = BorderRadius.all(Radius.circular(6));

    if (income == null || expense == null || total <= 0) {
      return Container(
        height: 8,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.18),
          borderRadius: radius,
        ),
      );
    }

    return ClipRRect(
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
}

/// Narrows [color] to a deep tone with the same hue until white text is
/// readable on it. This keeps the hero card rich and coherent for both custom
/// accents and wallpaper-derived Material You palettes.
Color _deepPrimary(Color color) {
  var result = color;

  for (var i = 0; i < 14 && result.computeLuminance() > 0.14; i++) {
    result = Color.lerp(result, Colors.black, 0.08)!;
  }

  return result;
}

String _formatPlain(int amountMinor, Currency currency) {
  return formatMoney(amountMinor, currency);
}

String _formatSigned(int amountMinor, Currency currency) {
  final sign = amountMinor < 0 ? '-' : '+';

  return '$sign ${formatMoney(amountMinor.abs(), currency)}';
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
