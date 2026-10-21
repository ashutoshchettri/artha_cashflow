import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/database/app_database.dart';
import '../../settings/widgets/expressive_bits.dart';

final _kCategorySheetWidth = 340.0;

/// Opens a bottom sheet that lets the user pick a single category filter.
///
/// The sheet lists "All categories" first, then groups the remaining
/// categories into "Expenses" and "Income" sections so the user can tell at
/// a glance which is which. Each category chip shows its emoji and color.
///
/// When a category is tapped the sheet closes and [onCategorySelected] is
/// called with that category id; tapping "All categories" calls it with
/// `null`.
///
/// Pass a [title] so the sheet header makes sense from each page that uses
/// it (e.g. "Filter by category" on Ledger, "Filter expenses by category" on
/// Insights).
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

class _CategoryFilterSheet extends ConsumerWidget {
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
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final m3e = M3ETheme.of(context);

    // Split categories into expenses vs income so the user can tell them
    // apart.
    final expenses = <Category>[];
    final incomes = <Category>[];
    for (final category in categories) {
      if (category.type == 'expense') {
        expenses.add(category);
      } else {
        incomes.add(category);
      }
    }

    final media = MediaQuery.of(context);

    return Padding(
      padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
      child: SizedBox(
        width: _kCategorySheetWidth.clamp(
          280.0,
          media.size.width - 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 12),
            const SheetHandle(),
            const SizedBox(height: 18),

            // ── Header ────────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  ScallopBadge(
                    icon: Icons.category_outlined,
                    accent: scheme.primary,
                    size: 44,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: m3e.typography.emphasized.titleLarge
                              .copyWith(color: scheme.onSurface),
                        ),
                        const SizedBox(height: 2),
                        if (selectedCategoryId != null)
                          Text(
                            'Showing one category',
                            style:
                                Theme.of(context).textTheme.bodySmall?.copyWith(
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
            const SizedBox(height: 4),

            // ── Body: All + grouped lists ─────────────────────────────
            const Divider(height: 1),

            Flexible(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  // All categories chip first.
                  _CategoryTile(
                    label: 'All categories',
                    icon: Icons.category_outlined,
                    selected: selectedCategoryId == null,
                    onTap: () {
                      onCategorySelected(null);
                      Navigator.of(context).pop();
                    },
                    selectedColor: scheme.primary,
                    onSelectedColor: scheme.onPrimary,
                  ),
                  const SizedBox(height: 18),

                  if (expenses.isNotEmpty) ...[
                    _SectionHeader(
                      label: 'Expenses',
                      icon: Icons.arrow_upward_rounded,
                      color: scheme.error,
                    ),
                    const SizedBox(height: 8),
                    ...expenses.map(
                      (c) => _CategoryTile(
                        label: c.name,
                        emoji: c.icon?.trim(),
                        selected: c.id == selectedCategoryId,
                        onTap: () {
                          onCategorySelected(
                            c.id == selectedCategoryId ? null : c.id,
                          );
                          Navigator.of(context).pop();
                        },
                        selectedColor: c.color != null
                            ? _parseColor(c.color!)
                            : scheme.error,
                        onSelectedColor: scheme.onErrorContainer,
                        chipColor: c.color != null
                            ? _parseColor(c.color!)
                            : scheme.errorContainer,
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],

                  if (incomes.isNotEmpty) ...[
                    _SectionHeader(
                      label: 'Income',
                      icon: Icons.arrow_downward_rounded,
                      color: scheme.primary,
                    ),
                    const SizedBox(height: 8),
                    ...incomes.map(
                      (c) => _CategoryTile(
                        label: c.name,
                        emoji: c.icon?.trim(),
                        selected: c.id == selectedCategoryId,
                        onTap: () {
                          onCategorySelected(
                            c.id == selectedCategoryId ? null : c.id,
                          );
                          Navigator.of(context).pop();
                        },
                        selectedColor: c.color != null
                            ? _parseColor(c.color!)
                            : scheme.primary,
                        onSelectedColor: scheme.onPrimaryContainer,
                        chipColor: c.color != null
                            ? _parseColor(c.color!)
                            : scheme.primaryContainer,
                      ),
                    ),
                  ],

                  if (expenses.isEmpty && incomes.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 24),
                      child: Center(
                        child: Text(
                          'No categories yet.',
                          style:
                              Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;

  const _SectionHeader({
    required this.label,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final m3e = M3ETheme.of(context);

    return Row(
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 6),
        Text(
          label,
          style: m3e.typography.emphasized.labelSmall.copyWith(
            color: color,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _CategoryTile extends StatelessWidget {
  final String label;
  final String? emoji;
  final IconData? icon;
  final bool selected;
  final VoidCallback onTap;
  final Color selectedColor;
  final Color onSelectedColor;
  final Color? chipColor;

  const _CategoryTile({
    required this.label,
    this.emoji,
    this.icon,
    required this.selected,
    required this.onTap,
    required this.selectedColor,
    required this.onSelectedColor,
    this.chipColor,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final m3e = M3ETheme.of(context);

    final chipBg = selected
        ? (chipColor ?? selectedColor)
        : scheme.surfaceContainerHigh;

    return Semantics(
      button: true,
      selected: selected,
      label: 'Category: $label',
      child: Material(
        color: chipBg,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          customBorder: const StadiumBorder(),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            child: Row(
              children: [
                if (emoji != null && emoji!.isNotEmpty) ...[
                  ScallopBadge(
                    emoji: emoji!,
                    accent: selected
                        ? onSelectedColor
                        : scheme.onSurfaceVariant,
                    size: 30,
                  ),
                  const SizedBox(width: 8),
                ] else if (icon != null) ...[
                  Icon(
                    icon,
                    size: 16,
                    color: selected
                        ? onSelectedColor
                        : scheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: Text(
                    label,
                    style: m3e.typography.emphasized.labelLarge.copyWith(
                      color: selected ? onSelectedColor : scheme.onSurface,
                      fontWeight:
                          selected ? FontWeight.w700 : FontWeight.w600,
                    ),
                  ),
                ),
                if (selected) ...[
                  const SizedBox(width: 4),
                  Icon(
                    Icons.check_rounded,
                    size: 14,
                    color: onSelectedColor,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

Color _parseColor(String hex) {
  final buffer = StringBuffer();
  if (hex.length == 6 || hex.length == 7) buffer.write('ff');
  buffer.write(hex.replaceAll('#', ''));
  if (buffer.length < 8) {
    buffer.write('000000'.substring(buffer.length - 8));
  }
  return Color(int.parse(buffer.toString(), radix: 16));
}
