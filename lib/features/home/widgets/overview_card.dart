import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../providers/home_provider.dart';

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
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colorScheme.primary,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: colorScheme.primary.withOpacity(0.25),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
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
            Text(
              'NET CASH FLOW',
              style: TextStyle(
                color: Colors.white.withOpacity(0.7),
                fontSize: 12,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.2,
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.12),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.calendar_today_rounded,
                    size: 11,
                    color: Colors.white.withOpacity(0.8),
                  ),
                  const SizedBox(width: 5),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 120),
                    child: Text(
                      filterLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.9),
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

        const SizedBox(height: 10),

        if (hasError)
          const Text(
            'Unable to load',
            style: TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.w700,
            ),
          )
        else if (net == null)
          const OverviewAmountLoading()
        else
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  'NPR ',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.7),
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  _formatAmount(net),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 32,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                  ),
                ),
              ],
            ),
          ),

        const SizedBox(height: 20),

        Divider(
          color: Colors.white.withOpacity(0.12),
          height: 1,
        ),

        const SizedBox(height: 16),

        Row(
          children: [
            Expanded(
              child: OverviewValue(
                icon: Icons.arrow_downward_rounded,
                label: 'Income',
                value: income,
              ),
            ),
            Container(
              height: 28,
              width: 1,
              color: Colors.white.withOpacity(0.15),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: OverviewValue(
                icon: Icons.arrow_upward_rounded,
                label: 'Expenses',
                value: expense,
              ),
            ),
          ],
        ),
      ],
    );
  }

  String _formatAmount(int amountMinor) {
    return NumberFormat.currency(
      symbol: '',
      decimalDigits: 2,
    ).format(amountMinor / 100).trim();
  }
}

class OverviewValue extends StatelessWidget {
  final IconData icon;
  final String label;
  final int? value;

  const OverviewValue({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              icon,
              size: 15,
              color: Colors.white.withOpacity(0.75),
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: Colors.white.withOpacity(0.75),
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        if (value == null)
          const OverviewAmountLoading()
        else
          Text(
            _formatAmount(value!),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
      ],
    );
  }

  String _formatAmount(int amountMinor) {
    return NumberFormat.currency(
      symbol: 'NPR ',
      decimalDigits: 2,
    ).format(amountMinor / 100);
  }
}

class OverviewAmountLoading extends StatelessWidget {
  const OverviewAmountLoading({super.key});

  @override
  Widget build(BuildContext context) {
    return Text(
      '...',
      style: TextStyle(
        color: Colors.white.withOpacity(0.7),
        fontSize: 18,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}
