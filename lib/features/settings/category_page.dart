import 'package:drift/drift.dart' as drift;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../../providers/category_controller.dart';
import '../../providers/category_provider.dart';

class CategoryPage extends ConsumerWidget {
  const CategoryPage({super.key});

  void _showCategorySheet(
      BuildContext context, {
        Category? category,
        String initialType = 'expense',
      }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: _CategoryBottomSheet(
          category: category,
          initialType: initialType,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final expenses = ref.watch(expenseCategoriesProvider);
    final income = ref.watch(incomeCategoriesProvider);
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Categories'),
        centerTitle: true,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showCategorySheet(context),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Category'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 100),
        children: [
          _CategorySection(
            title: 'Expenses',
            icon: Icons.arrow_upward_rounded,
            color: colorScheme.primary,
            categories: expenses,
            type: 'expense',
            onAdd: () => _showCategorySheet(context, initialType: 'expense'),
          ),
          const SizedBox(height: 32),
          _CategorySection(
            title: 'Income',
            icon: Icons.arrow_downward_rounded,
            color: colorScheme.tertiary,
            categories: income,
            type: 'income',
            onAdd: () => _showCategorySheet(context, initialType: 'income'),
          ),
        ],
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
  final VoidCallback onAdd;

  const _CategorySection({
    required this.title,
    required this.icon,
    required this.color,
    required this.categories,
    required this.type,
    required this.onAdd,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    icon,
                    size: 20,
                    color: color,
                  ),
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
            IconButton(
              onPressed: onAdd,
              icon: Icon(Icons.add_circle_outline_rounded, color: color),
              tooltip: 'Add $title Category',
            ),
          ],
        ),
        const SizedBox(height: 12),
        categories.when(
          loading: () => Container(
            height: 100,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: colorScheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(18),
            ),
            child: const CircularProgressIndicator(strokeWidth: 2),
          ),
          error: (_, __) => Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: colorScheme.errorContainer.withOpacity(0.4),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(
              'Unable to load categories.',
              style: TextStyle(color: colorScheme.error),
            ),
          ),
          data: (items) {
            if (items.isEmpty) {
              return _EmptyCategories(type: type, onAdd: onAdd);
            }

            return Container(
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: colorScheme.outline.withOpacity(0.15),
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  for (int i = 0; i < items.length; i++) ...[
                    _CategoryTile(
                      category: items[i],
                      onEdit: () {
                        showModalBottomSheet(
                          context: context,
                          isScrollControlled: true,
                          backgroundColor: colorScheme.surface,
                          shape: const RoundedRectangleBorder(
                            borderRadius:
                            BorderRadius.vertical(top: Radius.circular(24)),
                          ),
                          builder: (_) => Padding(
                            padding: EdgeInsets.only(
                              bottom: MediaQuery.of(context).viewInsets.bottom,
                            ),
                            child: _CategoryBottomSheet(
                              category: items[i],
                              initialType: items[i].type,
                            ),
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
                        color: colorScheme.outline.withOpacity(0.15),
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
    final colorScheme = Theme.of(context).colorScheme;

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      leading: Container(
        width: 40,
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: colorScheme.primary.withOpacity(0.08),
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

class _EmptyCategories extends StatelessWidget {
  final String type;
  final VoidCallback onAdd;

  const _EmptyCategories({
    required this.type,
    required this.onAdd,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: colorScheme.outline.withOpacity(0.15),
        ),
      ),
      child: Column(
        children: [
          Icon(
            Icons.category_outlined,
            size: 36,
            color: colorScheme.onSurfaceVariant.withOpacity(0.6),
          ),
          const SizedBox(height: 10),
          Text(
            'No ${type == 'expense' ? 'expense' : 'income'} categories yet.',
            style: TextStyle(
              fontWeight: FontWeight.w500,
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: onAdd,
            icon: const Icon(Icons.add_rounded, size: 18),
            label: const Text('Add Category'),
            style: OutlinedButton.styleFrom(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryBottomSheet extends ConsumerStatefulWidget {
  final Category? category;
  final String initialType;

  const _CategoryBottomSheet({
    this.category,
    required this.initialType,
  });

  @override
  ConsumerState<_CategoryBottomSheet> createState() =>
      _CategoryBottomSheetState();
}

class _CategoryBottomSheetState
    extends ConsumerState<_CategoryBottomSheet> {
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
    _type = widget.category?.type ?? widget.initialType;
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
    final controller = ref.read(categoryControllerProvider);

    if (isEditing) {
      final categoryCompanion = CategoriesCompanion(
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

      await controller.updateCategory(categoryCompanion);
    } else {
      final categoryCompanion = CategoriesCompanion(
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

      await controller.addCategory(categoryCompanion);
    }

    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(24, 12, 24, bottomInset + 24),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: colorScheme.onSurfaceVariant.withOpacity(0.3),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                isEditing ? 'Edit Category' : 'New Category',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Organize your financial tracking',
                style: TextStyle(
                  color: colorScheme.onSurfaceVariant,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 24),

              // Type Switcher Segmented Control
              if (!isEditing) ...[
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(
                      value: 'expense',
                      label: Text('Expense'),
                      icon: Icon(Icons.arrow_upward_rounded, size: 16),
                    ),
                    ButtonSegment(
                      value: 'income',
                      label: Text('Income'),
                      icon: Icon(Icons.arrow_downward_rounded, size: 16),
                    ),
                  ],
                  selected: {_type},
                  onSelectionChanged: (newSelection) {
                    setState(() {
                      _type = newSelection.first;
                    });
                  },
                ),
                const SizedBox(height: 20),
              ],

              // Name Field
              TextFormField(
                controller: _nameController,
                autofocus: true,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                  labelText: 'Category Name',
                  hintText: 'e.g. Groceries, Freelance',
                  prefixIcon: const Icon(Icons.label_outline_rounded),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  filled: true,
                  fillColor: colorScheme.surfaceContainerHighest.withOpacity(0.3),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter a category name';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Icon Emoji Field
              TextFormField(
                controller: _iconController,
                decoration: InputDecoration(
                  labelText: 'Icon (Emoji)',
                  hintText: 'e.g. 🍔, 💻, 🚗',
                  prefixIcon: const Icon(Icons.emoji_emotions_outlined),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  filled: true,
                  fillColor: colorScheme.surfaceContainerHighest.withOpacity(0.3),
                ),
              ),
              const SizedBox(height: 28),

              // Submit Button
              SizedBox(
                height: 52,
                child: FilledButton(
                  onPressed: _save,
                  style: FilledButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: Text(
                    isEditing ? 'Save Changes' : 'Create Category',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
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