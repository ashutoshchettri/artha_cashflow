import 'package:material_ui/material_ui.dart';

import '../../../core/database/app_database.dart';
import 'expressive_bits.dart';

class CategoryTile extends StatelessWidget {
  final Category category;
  final Color? accent;
  final VoidCallback onEdit;
  final VoidCallback onDeactivate;

  const CategoryTile({
    super.key,
    required this.category,
    required this.onEdit,
    required this.onDeactivate,
    this.accent,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final color = accent ?? scheme.primary;
    final hasEmoji = category.icon?.isNotEmpty == true;

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: ScallopBadge(
        emoji: hasEmoji ? category.icon! : '📁',
        accent: color,
        size: 40,
      ),
      title: Text(
        category.name,
        style: theme.textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w600,
          color: scheme.onSurface,
        ),
      ),
      subtitle: category.isDefault
          ? Text(
        'Default',
        style: theme.textTheme.bodySmall?.copyWith(
          color: scheme.onSurfaceVariant,
        ),
      )
          : null,
      trailing: PopupMenuButton<String>(
        icon: Icon(Icons.more_horiz_rounded, color: scheme.onSurfaceVariant),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        onSelected: (value) {
          if (value == 'edit') {
            onEdit();
          } else if (value == 'deactivate') {
            onDeactivate();
          }
        },
        itemBuilder: (context) => const [
          PopupMenuItem(
            value: 'edit',
            child: Row(
              children: [
                Icon(Icons.edit_outlined, size: 20),
                SizedBox(width: 12),
                Text('Edit'),
              ],
            ),
          ),
          PopupMenuItem(
            value: 'deactivate',
            child: Row(
              children: [
                Icon(Icons.visibility_off_outlined, size: 20),
                SizedBox(width: 12),
                Text('Deactivate'),
              ],
            ),
          ),
        ],
      ),
    );
  }
}