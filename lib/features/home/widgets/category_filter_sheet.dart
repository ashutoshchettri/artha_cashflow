import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/database/app_database.dart';
import '../../settings/widgets/expressive_bits.dart';

Future<void> showCategoryFilterSheet({
  required BuildContext context,
  required WidgetRef ref,
  required int? selectedCategoryId,
  required ValueChanged<int?> onCategorySelected,
  required List<Category> categories,
  required String title,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    constraints: const BoxConstraints(maxWidth: double.infinity),
    backgroundColor: Theme.of(context).colorScheme.surfaceContainerLow,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(36)),
    ),
    showDragHandle: false,
    builder: (_) => _CategoryFilterSheet(
      selectedCategoryId: selectedCategoryId,
      onCategorySelected: onCategorySelected,
      categories: categories,
      title: title,
    ),
  );
}

class _CategoryFilterSheet extends StatefulWidget {
  final int? selectedCategoryId;
  final ValueChanged<int?> onCategorySelected;
  final List<Category> categories;
  final String title;

  const _CategoryFilterSheet({
    required this.selectedCategoryId,
    required this.onCategorySelected,
    required this.categories,
    required this.title,
  });

  @override
  State<_CategoryFilterSheet> createState() => _CategoryFilterSheetState();
}

class _CategoryFilterSheetState extends State<_CategoryFilterSheet> {
  late final List<Category> _expenses;
  late final List<Category> _incomes;

  late int _tab;

  @override
  void initState() {
    super.initState();

    _expenses = [];
    _incomes = [];
    for (final category in widget.categories) {
      if (category.type == 'expense') {
        _expenses.add(category);
      } else {
        _incomes.add(category);
      }
    }

    final selectedId = widget.selectedCategoryId;
    _tab = selectedId != null && _incomes.any((c) => c.id == selectedId)
        ? 1
        : 0;
  }

  Category? get _selectedCategory {
    final id = widget.selectedCategoryId;
    if (id == null) return null;
    for (final category in widget.categories) {
      if (category.id == id) return category;
    }
    return null;
  }

  void _select(int? id) {
    widget.onCategorySelected(id);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final m3e = M3ETheme.of(context);
    final media = MediaQuery.of(context);

    final isExpenseTab = _tab == 0;
    final items = isExpenseTab ? _expenses : _incomes;
    final selected = _selectedCategory;

    return Padding(
      padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
      child: SizedBox(
        height: media.size.height * 0.5,
        width: double.infinity,
        child: Column(
          children: [
            const SizedBox(height: 12),
            const SheetHandle(),
            const SizedBox(height: 16),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  ScallopBadge(
                    icon: Icons.filter_list_rounded,
                    accent: scheme.primary,
                    size: 44,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: m3e.typography.emphasized.titleLarge.copyWith(
                            color: scheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          selected == null
                              ? 'Showing all categories'
                              : 'Filtering by ${selected.name}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    tooltip: 'Close',
                    style: IconButton.styleFrom(
                      backgroundColor: scheme.surfaceContainerHighest,
                      foregroundColor: scheme.onSurface,
                      fixedSize: const Size(44, 44),
                      shape: const CircleBorder(),
                    ),
                    icon: const Icon(Icons.close_rounded, size: 22),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: _TabSwitcher(
                index: _tab,
                expenseCount: _expenses.length,
                incomeCount: _incomes.length,
                onChanged: (value) {
                  if (value == _tab) return;
                  setState(() => _tab = value);
                },
              ),
            ),
            const SizedBox(height: 4),

            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                switchInCurve: Curves.easeOutCubic,
                child: SingleChildScrollView(
                  key: ValueKey(_tab),
                  padding: EdgeInsets.fromLTRB(
                    20,
                    14,
                    20,
                    16 + media.padding.bottom,
                  ),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _CategoryChip(
                        label: 'All categories',
                        icon: Icons.apps_rounded,
                        selected: widget.selectedCategoryId == null,
                        color: scheme.primary,
                        maxWidth: media.size.width - 40,
                        onTap: () => _select(null),
                      ),
                      for (final c in items)
                        _CategoryChip(
                          label: c.name,
                          emoji: c.icon?.trim(),
                          selected: c.id == widget.selectedCategoryId,
                          color:
                          _tryParseColor(c.color) ??
                              (isExpenseTab ? scheme.error : scheme.primary),
                          maxWidth: media.size.width - 40,
                          // Tapping the selected category again clears it.
                          onTap: () => _select(
                            c.id == widget.selectedCategoryId ? null : c.id,
                          ),
                        ),
                      if (items.isEmpty)
                        _EmptyTab(isExpense: isExpenseTab),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TabSwitcher extends StatelessWidget {
  final int index;
  final int expenseCount;
  final int incomeCount;
  final ValueChanged<int> onChanged;

  const _TabSwitcher({
    required this.index,
    required this.expenseCount,
    required this.incomeCount,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isExpense = index == 0;

    return Material(
      color: scheme.surfaceContainerHigh,
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: SizedBox(
        height: 56,
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: Stack(
            children: [
              AnimatedAlign(
                duration: const Duration(milliseconds: 280),
                curve: Curves.easeOutCubic,
                alignment: isExpense
                    ? Alignment.centerLeft
                    : Alignment.centerRight,
                child: FractionallySizedBox(
                  widthFactor: 0.5,
                  heightFactor: 1,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 280),
                    curve: Curves.easeOutCubic,
                    decoration: BoxDecoration(
                      color: isExpense
                          ? scheme.errorContainer
                          : scheme.primaryContainer,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: _TabSegment(
                      label: 'Expenses',
                      icon: Icons.arrow_upward_rounded,
                      count: expenseCount,
                      selected: isExpense,
                      selectedColor: scheme.onErrorContainer,
                      onTap: () => onChanged(0),
                    ),
                  ),
                  Expanded(
                    child: _TabSegment(
                      label: 'Income',
                      icon: Icons.arrow_downward_rounded,
                      count: incomeCount,
                      selected: !isExpense,
                      selectedColor: scheme.onPrimaryContainer,
                      onTap: () => onChanged(1),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TabSegment extends StatelessWidget {
  final String label;
  final IconData icon;
  final int count;
  final bool selected;
  final Color selectedColor;
  final VoidCallback onTap;

  const _TabSegment({
    required this.label,
    required this.icon,
    required this.count,
    required this.selected,
    required this.selectedColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final color = selected ? selectedColor : scheme.onSurfaceVariant;

    return Semantics(
      button: true,
      selected: selected,
      label: '$label, $count categories',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 17, color: color),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '$count',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: color,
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

class _CategoryChip extends StatelessWidget {
  final String label;
  final String? emoji;
  final IconData? icon;
  final bool selected;

  final Color color;
  final double maxWidth;
  final VoidCallback onTap;

  const _CategoryChip({
    required this.label,
    this.emoji,
    this.icon,
    required this.selected,
    required this.color,
    required this.maxWidth,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final m3e = M3ETheme.of(context);

    final onColor = color.computeLuminance() > 0.5
        ? Colors.black
        : Colors.white;

    final bg = selected ? color : scheme.surfaceContainerHigh;
    final fg = selected ? onColor : scheme.onSurface;
    final badgeAccent = selected ? onColor : color;

    final hasEmoji = emoji != null && emoji!.isNotEmpty;

    return Semantics(
      button: true,
      selected: selected,
      label: 'Category: $label',
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(999),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 8, 16, 8),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (hasEmoji)
                      ScallopBadge(
                        emoji: emoji!,
                        accent: badgeAccent,
                        size: 34,
                      )
                    else
                      ScallopBadge(
                        icon: icon ?? Icons.label_outline_rounded,
                        accent: badgeAccent,
                        size: 34,
                      ),
                    const SizedBox(width: 10),
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: m3e.typography.emphasized.labelLarge.copyWith(
                          color: fg,
                          fontWeight: selected
                              ? FontWeight.w700
                              : FontWeight.w600,
                        ),
                      ),
                    ),
                    if (selected) ...[
                      const SizedBox(width: 8),
                      Icon(Icons.check_rounded, size: 16, color: fg),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyTab extends StatelessWidget {
  final bool isExpense;

  const _EmptyTab({required this.isExpense});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return SizedBox(
      width: MediaQuery.of(context).size.width - 40,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 20),
        child: Column(
          children: [
            ScallopBadge(
              icon: isExpense
                  ? Icons.arrow_upward_rounded
                  : Icons.arrow_downward_rounded,
              accent: scheme.onSurfaceVariant,
              size: 60,
            ),
            const SizedBox(height: 12),
            Text(
              isExpense
                  ? 'No expense categories yet.'
                  : 'No income categories yet.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Color? _tryParseColor(String? hex) {
  if (hex == null) return null;

  var value = hex.trim().replaceAll('#', '');
  if (value.length == 6) value = 'ff$value';
  if (value.length != 8) return null;

  final parsed = int.tryParse(value, radix: 16);
  return parsed == null ? null : Color(parsed);
}