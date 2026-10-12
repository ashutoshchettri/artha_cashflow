import 'package:drift/drift.dart' as drift;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../providers/category_controller.dart';

class CategoryDialog extends ConsumerStatefulWidget {
  final Category? category;
  final String initialType;

  const CategoryDialog({
    super.key,
    this.category,
    required this.initialType,
  });

  @override
  ConsumerState<CategoryDialog> createState() => _CategoryDialogState();
}

class _CategoryDialogState extends ConsumerState<CategoryDialog> {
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
    if (!_formKey.currentState!.validate()) return;

    final now = DateTime.now();
    final controller = ref.read(categoryControllerProvider);

    if (isEditing) {
      final companion = CategoriesCompanion(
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

      await controller.updateCategory(companion);
    } else {
      final companion = CategoriesCompanion(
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

      await controller.addCategory(companion);
    }

    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(28),
      ),
      backgroundColor: colorScheme.surface,
      surfaceTintColor: colorScheme.surfaceTint,
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      isEditing ? 'Edit Category' : 'New Category',
                      style:
                          Theme.of(context).textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                Text(
                  'Organize your financial tracking',
                  style: TextStyle(
                    color: colorScheme.onSurfaceVariant,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 20),

                // Type switcher (add only)
                if (!isEditing) ...[
                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(
                        value: 'expense',
                        label: Text('Expense'),
                        icon:
                            Icon(Icons.arrow_upward_rounded, size: 16),
                      ),
                      ButtonSegment(
                        value: 'income',
                        label: Text('Income'),
                        icon: Icon(Icons.arrow_downward_rounded, size: 16),
                      ),
                    ],
                    selected: {_type},
                    onSelectionChanged: (newSelection) {
                      setState(() => _type = newSelection.first);
                    },
                  ),
                  const SizedBox(height: 18),
                ],

                // Name field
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
                    fillColor: colorScheme.surfaceContainerHighest
                        .withValues(alpha: 0.3),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter a category name';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // Icon emoji field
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
                    fillColor: colorScheme.surfaceContainerHighest
                        .withValues(alpha: 0.3),
                  ),
                ),
                const SizedBox(height: 24),

                // Actions
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Cancel'),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      onPressed: _save,
                      style: FilledButton.styleFrom(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(isEditing ? 'Save' : 'Create'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
