import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/database/app_database.dart';
import 'expressive_bits.dart';

/// A horizontal chip strip for picking a single category filter.
///
/// Shows an "All categories" chip followed by one chip per active category,
/// each rendered with its emoji and color. Selecting a category replaces the
/// current selection; tapping "All categories" clears the filter.
///
/// Used by both the Home and Insights pages (each page owns its own filter
/// state, so the two filters are independent).
class CategoryFilterStrip extends StatelessWidget {
  final int? selectedCategoryId;
  final ValueChanged<int?> onCategorySelected;
  final List<Category> categories;

  const CategoryFilterStrip({
    super.key,
    required this.selectedCategoryId,
    required this.onCategorySelected,
    required this.categories,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Semantics(
      container: true,
      label: 'Filter by category',
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Row(
          children: [
            _FilterChip(
              label: 'All categories',
              icon: Icons.category_outlined,
              selected: selectedCategoryId == null,
              onTap: () => onCategorySelected(null),
              selectedColor: scheme.primary,
              onSelectedColor: scheme.onPrimary,
            ),
            const SizedBox(width: 8),
            for (final category in categories) ...[
              _FilterChip(
                label: category.name,
                emoji: category.icon?.trim(),
                selected: category.id == selectedCategoryId,
                onTap: () =>
                    onCategorySelected(
                      category.id == selectedCategoryId ? null : category.id),
                selectedColor: category.color != null
                    ? _parseColor(category.color!)
                    : scheme.primary,
                onSelectedColor: scheme.onPrimary,
              ),
              const SizedBox(width: 8),
            ],
          ],
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final IconData? icon;
  final String? emoji;
  final bool selected;
  final VoidCallback onTap;
  final Color selectedColor;
  final Color onSelectedColor;

  const _FilterChip({
    required this.label,
    this.icon,
    this.emoji,
    required this.selected,
    required this.onTap,
    required this.selectedColor,
    required this.onSelectedColor,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final m3e = M3ETheme.of(context);

    return Material(
      color: selected
          ? selectedColor
          : scheme.surfaceContainerHigh,
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        customBorder: const StadiumBorder(),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (emoji != null && emoji!.isNotEmpty) ...[
                ScallopBadge(
                  emoji: emoji!,
                  accent: selected
                      ? onSelectedColor
                      : scheme.onSurfaceVariant,
                  size: 30,
                ),
                const SizedBox(width: 6),
              ] else if (icon != null) ...[
                Icon(
                  icon,
                  size: 16,
                  color: selected
                      ? onSelectedColor
                      : scheme.onSurfaceVariant,
                ),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                style: m3e.typography.emphasized.labelLarge.copyWith(
                  color: selected
                      ? onSelectedColor
                      : scheme.onSurface,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                ),
              ),
              if (selected) ...[
                const SizedBox(width: 4),
                Icon(
                  Icons.check_rounded,
                  size: 14,
                  color: onSelectedColor,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

Color _parseColor(String hex) {
  final buffer = StringBuffer();
  if (hex.length == 6 || hex.length == 7) buffer.write('ff');
  buffer.write(hex.replaceAll('#', ''));
  if (buffer.length < 8) buffer.write('000000'.substring(buffer.length - 8));
  return Color(int.parse(buffer.toString(), radix: 16));
}
