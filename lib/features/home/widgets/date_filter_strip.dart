import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';

enum DateFilterOption {
  today,
  yesterday,
  last7Days,
  last15Days,
  last30Days,
  currentMonth,
  custom,
}

class DateFilterStrip extends StatelessWidget {
  final DateFilterOption selectedFilter;
  final ValueChanged<DateFilterOption> onFilterChanged;

  const DateFilterStrip({
    super.key,
    required this.selectedFilter,
    required this.onFilterChanged,
  });

  @override
  Widget build(BuildContext context) {
    const filters = [
      (label: 'Today', option: DateFilterOption.today),
      (label: 'Yesterday', option: DateFilterOption.yesterday),
      (label: '7 Days', option: DateFilterOption.last7Days),
      (label: '15 Days', option: DateFilterOption.last15Days),
      (label: '30 Days', option: DateFilterOption.last30Days),
      (label: 'Month', option: DateFilterOption.currentMonth),
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final filter in filters) ...[
            HomeFilterChip(
              label: filter.label,
              option: filter.option,
              selectedFilter: selectedFilter,
              onSelected: onFilterChanged,
            ),
            const SizedBox(width: 8),
          ],
          HomeFilterChip(
            label: 'Custom',
            option: DateFilterOption.custom,
            selectedFilter: selectedFilter,
            onSelected: onFilterChanged,
            icon: Icons.calendar_month_rounded,
          ),
        ],
      ),
    );
  }
}

class HomeFilterChip extends StatelessWidget {
  final String label;
  final DateFilterOption option;
  final DateFilterOption selectedFilter;
  final ValueChanged<DateFilterOption> onSelected;
  final IconData? icon;

  const HomeFilterChip({
    super.key,
    required this.label,
    required this.option,
    required this.selectedFilter,
    required this.onSelected,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isSelected = selectedFilter == option;

    return Material(
      color: isSelected
          ? colorScheme.secondaryContainer
          : colorScheme.surfaceContainerLow,
      shape: AppShapes.pill,
      child: InkWell(
        onTap: () => onSelected(option),
        customBorder: AppShapes.pill,
        child: Container(
          height: 40,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            borderRadius: AppShapes.largeRadius,
            border: Border.all(
              color: isSelected
                  ? Colors.transparent
                  : colorScheme.outlineVariant.withValues(alpha: 0.6),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(
                  icon,
                  size: 14,
                  color: isSelected
                      ? colorScheme.onSecondaryContainer
                      : colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 4),
              ],
              Text(
                label,
                maxLines: 1,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: isSelected
                      ? colorScheme.onSecondaryContainer
                      : colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
