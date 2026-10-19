import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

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
      padding: const EdgeInsets.symmetric(vertical: 4),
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
    final isSelected = selectedFilter == option;

    return M3EChip(
      label: label,
      type: M3EChipType.filter,
      selected: isSelected,
      leading: icon == null ? null : Icon(icon, size: 18),
      onPressed: () => onSelected(option),
    );
  }
}
