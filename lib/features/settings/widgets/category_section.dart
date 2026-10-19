import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/app_database.dart';
import '../../../providers/category_controller.dart';
import 'category_dialog.dart';
import 'category_empty_state.dart';
import 'category_tile.dart';
import 'expressive_bits.dart';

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
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return categories.when(
      loading: () => _SectionShell(
        title: title,
        icon: icon,
        color: color,
        count: null,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 32),
          child: Center(
            child: SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: color,
              ),
            ),
          ),
        ),
      ),
      error: (_, _) => _SectionShell(
        title: title,
        icon: icon,
        color: color,
        count: null,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              Icon(Icons.error_outline_rounded,
                  size: 20, color: scheme.error),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Unable to load $title.',
                  style: theme.textTheme.bodyMedium
                      ?.copyWith(color: scheme.error),
                ),
              ),
            ],
          ),
        ),
      ),
      data: (items) => _SectionShell(
        title: title,
        icon: icon,
        color: color,
        count: items.length,
        child: items.isEmpty
            ? CategoryEmptyState(type: type)
            : Column(
          children: [
            for (int i = 0; i < items.length; i++) ...[
              CategoryTile(
                category: items[i],
                accent: color,
                onEdit: () {
                  showDialog(
                    context: context,
                    builder: (_) => CategoryDialog(
                      category: items[i],
                      initialType: items[i].type,
                    ),
                  );
                },
                onDeactivate: () =>
                    _confirmDeactivate(context, ref, items[i]),
              ),
              if (i != items.length - 1)
                Divider(
                  height: 1,
                  indent: 72,
                  endIndent: 16,
                  color: scheme.outlineVariant.withValues(alpha: 0.4),
                ),
            ],
          ],
        ),
      ),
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
            '"${category.name}" will no longer appear when adding transactions. '
                'Existing transactions will remain unchanged.',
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

    await ref.read(categoryControllerProvider).deactivateCategory(category.id);
  }
}

// ─────────────────────────────────────────────────────────────────────────
// Shared shell: header + rounded content surface
// ─────────────────────────────────────────────────────────────────────────

class _SectionShell extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  final int? count;
  final Widget child;

  const _SectionShell({
    required this.title,
    required this.icon,
    required this.color,
    required this.count,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final m3e = M3ETheme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header row: scallop badge + title + count pill
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Row(
            children: [
              ScallopBadge(icon: icon, accent: color, size: 40),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: m3e.typography.emphasized.titleMedium
                      .copyWith(color: color),
                ),
              ),
              if (count != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '$count',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: color,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: scheme.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(28),
          ),
          clipBehavior: Clip.antiAlias,
          child: child,
        ),
      ],
    );
  }
}