import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../providers/category_controller.dart';
import 'category_dialog.dart';
import 'category_empty_state.dart';
import 'category_tile.dart';

class CategorySection extends ConsumerWidget {
  final String title;
  final IconData icon;
  final Color color;
  final AsyncValue<List<Category>> categories;
  final String type;

  const CategorySection({
    super.key,
    required this.title,
    required this.icon,
    required this.color,
    required this.categories,
    required this.type,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 20, color: color),
            ),
            const SizedBox(width: 12),
            Text(
              title,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        categories.when(
          loading: () => Container(
            width: double.infinity,
            height: 100,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: colorScheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(18),
            ),
            child: const CircularProgressIndicator(strokeWidth: 2),
          ),
          error: (_, _) => Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: colorScheme.errorContainer.withValues(alpha: 0.4),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(
              'Unable to load categories.',
              style: TextStyle(color: colorScheme.error),
            ),
          ),
          data: (items) {
            if (items.isEmpty) {
              return CategoryEmptyState(type: type);
            }

            return Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: colorScheme.outline.withValues(alpha: 0.15),
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  for (int i = 0; i < items.length; i++) ...[
                    CategoryTile(
                      category: items[i],
                      onEdit: () {
                        showDialog(
                          context: context,
                          builder: (_) => CategoryDialog(
                            category: items[i],
                            initialType: items[i].type,
                          ),
                        );
                      },
                      onDeactivate: () {
                        _confirmDeactivate(context, ref, items[i]);
                      },
                    ),
                    if (i != items.length - 1)
                      Divider(
                        height: 1,
                        indent: 64,
                        color: colorScheme.outline.withValues(alpha: 0.15),
                      ),
                  ],
                ],
              ),
            );
          },
        ),
      ],
    );
  }

  Future<void> _confirmDeactivate(
    BuildContext context,
    WidgetRef ref,
    Category category,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Deactivate category?'),
          content: Text(
            '"${category.name}" will no longer appear when adding transactions. Existing transactions will remain unchanged.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Deactivate'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;

    await ref
        .read(categoryControllerProvider)
        .deactivateCategory(category.id);
  }
}
