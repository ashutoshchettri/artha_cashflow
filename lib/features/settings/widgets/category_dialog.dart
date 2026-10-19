import 'package:drift/drift.dart' as drift;
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../providers/category_controller.dart';
import 'expressive_bits.dart';

class CategoryDialog extends ConsumerStatefulWidget {
  final Category? category;
  final String initialType;

  const CategoryDialog({super.key, this.category, required this.initialType});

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
    _nameController = TextEditingController(text: widget.category?.name ?? '');
    _iconController = TextEditingController(text: widget.category?.icon ?? '');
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
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final m3e = M3ETheme.of(context);
    final accent = _type == 'expense' ? scheme.primary : scheme.tertiary;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(32)),
      backgroundColor: scheme.surface,
      surfaceTintColor: scheme.surfaceTint,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 22, 24, 24),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Header: scallop badge + title + close
                  Row(
                    children: [
                      ScallopBadge(
                        icon: isEditing
                            ? Icons.edit_rounded
                            : Icons.add_rounded,
                        accent: accent,
                        size: 44,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isEditing ? 'Edit Category' : 'New Category',
                              style:
                              m3e.typography.emphasized.titleLarge
                                  .copyWith(color: scheme.onSurface),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              isEditing
                                  ? 'Update this category'
                                  : 'Organize your financial tracking',
                              style: theme.textTheme.bodySmall
                                  ?.copyWith(color: scheme.onSurfaceVariant),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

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
                      onSelectionChanged: (s) =>
                          setState(() => _type = s.first),
                    ),
                    const SizedBox(height: 18),
                  ],

                  _Field(
                    controller: _nameController,
                    label: 'Category Name',
                    hint: 'e.g. Groceries, Freelance',
                    icon: Icons.label_outline_rounded,
                    autofocus: true,
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Please enter a category name';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),

                  _Field(
                    controller: _iconController,
                    label: 'Icon (Emoji)',
                    hint: 'e.g. 🍔, 💻, 🚗',
                    icon: Icons.emoji_emotions_outlined,
                  ),
                  const SizedBox(height: 22),

                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.of(context).pop(),
                          style: OutlinedButton.styleFrom(
                            padding:
                            const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: const Text('Cancel'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton(
                          onPressed: _save,
                          style: FilledButton.styleFrom(
                            padding:
                            const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: Text(isEditing ? 'Save' : 'Create'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Shared field style so name and emoji inputs match.
class _Field extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String hint;
  final IconData icon;
  final bool autofocus;
  final String? Function(String?)? validator;

  const _Field({
    required this.controller,
    required this.label,
    required this.hint,
    required this.icon,
    this.autofocus = false,
    this.validator,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return TextFormField(
      controller: controller,
      autofocus: autofocus,
      validator: validator,
      textCapitalization: TextCapitalization.words,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        filled: true,
        fillColor:
        scheme.surfaceContainerHighest.withValues(alpha: 0.3),
      ),
    );
  }
}