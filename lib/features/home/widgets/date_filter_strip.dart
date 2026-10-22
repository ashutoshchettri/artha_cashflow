import 'package:material_ui/material_ui.dart';

enum DateFilterOption {
  today,
  yesterday,
  last7Days,
  last15Days,
  last30Days,
  currentMonth,
  all,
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
      (label: 'All', option: DateFilterOption.all),
    ];

    return Semantics(
      container: true,
      label: 'Date filter',
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            for (final filter in filters) ...[
              _HomeFilterChip(
                label: filter.label,
                option: filter.option,
                selectedFilter: selectedFilter,
                onSelected: onFilterChanged,
              ),
              const SizedBox(width: 8),
            ],
            _HomeFilterChip(
              label: 'Custom',
              option: DateFilterOption.custom,
              selectedFilter: selectedFilter,
              onSelected: onFilterChanged,
              icon: Icons.calendar_month_rounded,
            ),
          ],
        ),
      ),
    );
  }
}

class _HomeFilterChip extends StatelessWidget {
  final String label;
  final DateFilterOption option;
  final DateFilterOption selectedFilter;
  final ValueChanged<DateFilterOption> onSelected;
  final IconData? icon;

  const _HomeFilterChip({
    required this.label,
    required this.option,
    required this.selectedFilter,
    required this.onSelected,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final isSelected = selectedFilter == option;

    return Material(
      color: isSelected
          ? Theme.of(context).colorScheme.secondaryContainer
          : Theme.of(context).colorScheme.surfaceContainerHigh,
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => onSelected(option),
        customBorder: const StadiumBorder(),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(
                  icon,
                  size: 16,
                  color: isSelected
                      ? Theme.of(context).colorScheme.onSecondaryContainer
                      : Theme.of(context).colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: isSelected
                      ? Theme.of(context)
                      .colorScheme
                      .onSecondaryContainer
                      : Theme.of(context).colorScheme.onSurface,
                  fontWeight:
                  isSelected ? FontWeight.w700 : FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}