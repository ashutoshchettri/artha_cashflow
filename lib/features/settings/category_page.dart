import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drift/drift.dart' as drift;

import '../../core/database/app_database.dart';
import '../../providers/category_controller.dart';
import '../../providers/category_provider.dart';

class CategoryPage extends ConsumerWidget {
  const CategoryPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final expenses = ref.watch(expenseCategoriesProvider);
    final income = ref.watch(incomeCategoriesProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Categories'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          _showCategoryDialog(context);
        },
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Category'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
        children: [
          _CategorySection(
            title: 'Expenses',
            icon: Icons.arrow_upward_rounded,
            color: Theme.of(context).colorScheme.primary,
            categories: expenses,
            type: 'expense',
          ),
          const SizedBox(height: 28),
          _CategorySection(
            title: 'Income',
            icon: Icons.arrow_downward_rounded,
            color: Theme.of(context).colorScheme.secondary,
            categories: income,
            type: 'income',
          ),
        ],
      ),
    );
  }

  void _showCategoryDialog(
      BuildContext context, {
        Category? category,
      }) {
    showDialog(
      context: context,
      builder: (_) => _CategoryDialog(
        category: category,
      ),
    );
  }
}

class _CategorySection extends ConsumerWidget {
  final String title;
  final IconData icon;
  final Color color;
  final AsyncValue<List<Category>> categories;
  final String type;

  const _CategorySection({
    required this.title,
    required this.icon,
    required this.color,
    required this.categories,
    required this.type,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                icon,
                size: 19,
                color: color,
              ),
            ),
            const SizedBox(width: 10),
            Text(
              title,
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        categories.when(
          loading: () => const Padding(
            padding: EdgeInsets.all(20),
            child: Center(
              child: CircularProgressIndicator(),
            ),
          ),
          error: (_, __) => Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Theme.of(context)
                  .colorScheme
                  .errorContainer,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Text(
              'Unable to load categories.',
            ),
          ),
          data: (items) {
            if (items.isEmpty) {
              return _EmptyCategories(
                type: type,
              );
            }

            return Container(
              decoration: BoxDecoration(
                color: Theme.of(context)
                    .colorScheme
                    .surfaceContainerLow,
                borderRadius: BorderRadius.circular(18),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  for (int i = 0; i < items.length; i++) ...[
                    _CategoryTile(
                      category: items[i],
                      onEdit: () {
                        _showEditDialog(
                          context,
                          items[i],
                        );
                      },
                      onDeactivate: () {
                        _confirmDeactivate(
                          context,
                          ref,
                          items[i],
                        );
                      },
                    ),
                    if (i != items.length - 1)
                      Divider(
                        height: 1,
                        indent: 58,
                        color: Theme.of(context)
                            .dividerColor
                            .withOpacity(0.5),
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

  void _showEditDialog(
      BuildContext context,
      Category category,
      ) {
    showDialog(
      context: context,
      builder: (_) => _CategoryDialog(
        category: category,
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
            '"${category.name}" will no longer appear when '
                'adding transactions. Existing transactions will '
                'remain unchanged.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text('Deactivate'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) {
      return;
    }

    await ref
        .read(categoryControllerProvider)
        .deactivateCategory(category.id);
  }
}

class _CategoryTile extends StatelessWidget {
  final Category category;
  final VoidCallback onEdit;
  final VoidCallback onDeactivate;

  const _CategoryTile({
    required this.category,
    required this.onEdit,
    required this.onDeactivate,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 4,
      ),
      leading: Container(
        width: 38,
        height: 38,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Theme.of(context)
              .colorScheme
              .primary
              .withOpacity(0.08),
          borderRadius: BorderRadius.circular(11),
        ),
        child: Text(
          category.icon?.isNotEmpty == true
              ? category.icon!
              : '•',
          style: const TextStyle(
            fontSize: 19,
          ),
        ),
      ),
      title: Text(
        category.name,
        style: const TextStyle(
          fontWeight: FontWeight.w600,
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
            child: ListTile(
              leading: Icon(Icons.edit_outlined),
              title: Text('Edit'),
            ),
          ),
          PopupMenuItem(
            value: 'deactivate',
            child: ListTile(
              leading: Icon(Icons.visibility_off_outlined),
              title: Text('Deactivate'),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyCategories extends StatelessWidget {
  final String type;

  const _EmptyCategories({
    required this.type,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context)
            .colorScheme
            .surfaceContainerLow,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.category_outlined,
            size: 32,
          ),
          const SizedBox(height: 8),
          Text(
            'No ${type == 'expense' ? 'expense' : 'income'} '
                'categories yet.',
          ),
        ],
      ),
    );
  }
}

class _CategoryDialog extends ConsumerStatefulWidget {
  final Category? category;

  const _CategoryDialog({
    this.category,
  });

  @override
  ConsumerState<_CategoryDialog> createState() =>
      _CategoryDialogState();
}

class _CategoryDialogState
    extends ConsumerState<_CategoryDialog> {
  late final TextEditingController _nameController;
  late final TextEditingController _iconController;

  late String _type;

  final _formKey = GlobalKey<FormState>();

  bool get isEditing => widget.category != null;

  @override
  void initState() {
    super.initState();

    _nameController = TextEditingController(
      text: widget.category?.name ?? '',
    );

    _iconController = TextEditingController(
      text: widget.category?.icon ?? '',
    );

    _type = widget.category?.type ?? 'expense';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _iconController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final now = DateTime.now();

    if (isEditing) {
      final category = CategoriesCompanion(
        id: drift.Value(widget.category!.id),
        name: drift.Value(_nameController.text.trim()),
        type: drift.Value(_type),
        icon: drift.Value(
          _iconController.text.trim().isEmpty
              ? null
              : _iconController.text.trim(),
        ),
        color: drift.Value(widget.category!.color),
        parentId: drift.Value(widget.category!.parentId),
        isDefault: drift.Value(widget.category!.isDefault),
        isActive: const drift.Value(true),
        createdAt: drift.Value(widget.category!.createdAt),
        updatedAt: drift.Value(now),
      );

      await ref
          .read(categoryControllerProvider)
          .updateCategory(category);
    } else {
      final category = CategoriesCompanion(
        name: drift.Value(_nameController.text.trim()),
        type: drift.Value(_type),
        icon: drift.Value(
          _iconController.text.trim().isEmpty
              ? null
              : _iconController.text.trim(),
        ),
        isDefault: const drift.Value(false),
        isActive: const drift.Value(true),
        createdAt: drift.Value(now),
        updatedAt: drift.Value(now),
      );

      await ref
          .read(categoryControllerProvider)
          .addCategory(category);
    }

    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        isEditing ? 'Edit Category' : 'Add Category',
      ),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _nameController,
              autofocus: true,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Name',
                hintText: 'e.g. Coffee',
              ),
              validator: (value) {
                if (value == null ||
                    value.trim().isEmpty) {
                  return 'Enter a category name';
                }

                return null;
              },
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: _type,
              decoration: const InputDecoration(
                labelText: 'Type',
              ),
              items: const [
                DropdownMenuItem(
                  value: 'expense',
                  child: Text('Expense'),
                ),
                DropdownMenuItem(
                  value: 'income',
                  child: Text('Income'),
                ),
              ],
              onChanged: isEditing
                  ? null
                  : (value) {
                if (value == null) {
                  return;
                }

                setState(() {
                  _type = value;
                });
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _iconController,
              decoration: const InputDecoration(
                labelText: 'Icon',
                hintText: 'Optional emoji, e.g. ☕',
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () {
            Navigator.of(context).pop();
          },
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _save,
          child: Text(
            isEditing ? 'Save' : 'Add',
          ),
        ),
      ],
    );
  }
}