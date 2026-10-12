import 'package:flutter/material.dart';

import '../../../core/database/app_database.dart';

class CategoryTile extends StatelessWidget {
  final Category category;
  final VoidCallback onEdit;
  final VoidCallback onDeactivate;

  const CategoryTile({
    super.key,
    required this.category,
    required this.onEdit,
    required this.onDeactivate,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return ListTile(
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      leading: Container(
        width: 40,
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: colorScheme.primary.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          category.icon?.isNotEmpty == true ? category.icon! : '📁',
          style: const TextStyle(fontSize: 20),
        ),
      ),
      title: Text(
        category.name,
        style: const TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: 15,
        ),
      ),
      trailing: PopupMenuButton<String>(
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
