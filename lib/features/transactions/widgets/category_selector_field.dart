import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/database/app_database.dart';
import '../../settings/widgets/expressive_bits.dart';

class CategorySelectorField extends StatelessWidget {
  final List<Category> categories;
  final int? selectedCategoryId;
  final ValueChanged<int?> onCategorySelected;

  const CategorySelectorField({
    super.key,
    required this.categories,
    required this.selectedCategoryId,
    required this.onCategorySelected,
  });

  Future<void> _openPicker(BuildContext context) async {
    FocusManager.instance.primaryFocus?.unfocus();

    final pickedId = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerLow,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      showDragHandle: false,
      builder: (_) => CategoryPickerSheet(
        categories: categories,
        selectedCategoryId: selectedCategoryId,
      ),
    );

    if (pickedId != null) {
      onCategorySelected(pickedId);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    Category? selectedCategory;
    try {
      selectedCategory = categories.firstWhere(
            (c) => c.id == selectedCategoryId,
      );
    } catch (_) {
      selectedCategory = null;
    }

    final emoji = selectedCategory?.icon?.trim();

    return Material(
      color: scheme.surfaceContainerHigh,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _openPicker(context),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          child: Row(
            children: [
              if (emoji != null && emoji.isNotEmpty)
                ScallopBadge(emoji: emoji, accent: scheme.primary, size: 40)
              else
                ScallopBadge(
                  icon: Icons.category_outlined,
                  accent: scheme.primary,
                  size: 40,
                ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Category',
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      selectedCategory?.name ?? 'Select a category',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: selectedCategory != null
                            ? scheme.onSurface
                            : scheme.onSurfaceVariant
                            .withValues(alpha: 0.7),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                Icons.keyboard_arrow_down_rounded,
                color: scheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class CategoryPickerSheet extends StatelessWidget {
  final List<Category> categories;
  final int? selectedCategoryId;

  const CategoryPickerSheet({
    super.key,
    required this.categories,
    required this.selectedCategoryId,
  });

  BorderRadius _radiusFor(int index, int count) {
    const outer = Radius.circular(28);
    const inner = Radius.circular(8);
    final isFirst = index == 0;
    final isLast = index == count - 1;

    return BorderRadius.only(
      topLeft: isFirst ? outer : inner,
      topRight: isFirst ? outer : inner,
      bottomLeft: isLast ? outer : inner,
      bottomRight: isLast ? outer : inner,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final m3e = M3ETheme.of(context);

    final media = MediaQuery.of(context);
    final maxHeight = media.size.height * 0.65;

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SheetHandle(),
              const SizedBox(height: 18),
              Row(
                children: [
                  ScallopBadge(
                    icon: Icons.category_outlined,
                    accent: scheme.primary,
                    size: 44,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Select category',
                          style:
                          m3e.typography.emphasized.titleLarge.copyWith(
                            color: scheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Choose a category for this transaction.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  padding: EdgeInsets.zero,
                  children: [
                    for (int i = 0; i < categories.length; i++) ...[
                      _CategoryPickerRow(
                        category: categories[i],
                        isSelected: categories[i].id == selectedCategoryId,
                        borderRadius: _radiusFor(i, categories.length),
                        onTap: () => Navigator.of(context).pop(
                          categories[i].id,
                        ),
                      ),
                      if (i != categories.length - 1)
                        const SizedBox(height: 3),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CategoryPickerRow extends StatelessWidget {
  final Category category;
  final bool isSelected;
  final BorderRadius borderRadius;
  final VoidCallback onTap;

  const _CategoryPickerRow({
    required this.category,
    required this.isSelected,
    required this.borderRadius,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final emoji = category.icon?.trim();

    final bg = isSelected
        ? scheme.primaryContainer
        : scheme.surfaceContainerHigh;
    final fg =
    isSelected ? scheme.onPrimaryContainer : scheme.onSurface;

    return Material(
      color: bg,
      shape: RoundedRectangleBorder(borderRadius: borderRadius),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              if (emoji != null && emoji.isNotEmpty)
                ScallopBadge(
                  emoji: emoji,
                  accent: scheme.primary,
                  size: 44,
                )
              else
                ScallopBadge(
                  icon: Icons.category_outlined,
                  accent: scheme.primary,
                  size: 44,
                ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  category.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: fg,
                  ),
                ),
              ),
              if (isSelected)
                Icon(
                  Icons.check_circle_rounded,
                  color: scheme.onPrimaryContainer,
                  size: 22,
                ),
            ],
          ),
        ),
      ),
    );
  }
}