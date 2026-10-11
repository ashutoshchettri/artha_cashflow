import 'package:flutter/material.dart';

enum DateFilterOption {
  today,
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
    return Row(
      children: [
        Expanded(
          child: HomeFilterChip(
            label: 'Today',
            option: DateFilterOption.today,
            selectedFilter: selectedFilter,
            onSelected: onFilterChanged,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: HomeFilterChip(
            label: '30 Days',
            option: DateFilterOption.last30Days,
            selectedFilter: selectedFilter,
            onSelected: onFilterChanged,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: HomeFilterChip(
            label: 'Month',
            option: DateFilterOption.currentMonth,
            selectedFilter: selectedFilter,
            onSelected: onFilterChanged,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: HomeFilterChip(
            label: 'Custom',
            option: DateFilterOption.custom,
            selectedFilter: selectedFilter,
            onSelected: onFilterChanged,
            icon: Icons.calendar_month_rounded,
          ),
        ),
      ],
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
          ? colorScheme.primary.withOpacity(0.12)
          : colorScheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: () => onSelected(option),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          height: 40,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected
                  ? colorScheme.primary
                  : colorScheme.outline.withOpacity(0.2),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(
                  icon,
                  size: 14,
                  color: isSelected
                      ? colorScheme.primary
                      : colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 4),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: isSelected
                        ? colorScheme.primary
                        : colorScheme.onSurfaceVariant,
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
