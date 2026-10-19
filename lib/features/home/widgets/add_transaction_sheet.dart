import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

import '../../transactions/add_transaction_page.dart';
import '../../settings/widgets/expressive_bits.dart';

Future<void> showAddTransactionSheet(BuildContext context) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Theme.of(context).colorScheme.surfaceContainerLow,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(36)),
    ),
    showDragHandle: false,
    builder: (_) => const _AddTransactionSheet(),
  );
}

class _AddTransactionSheet extends StatefulWidget {
  const _AddTransactionSheet();

  @override
  State<_AddTransactionSheet> createState() => _AddTransactionSheetState();
}

class _AddTransactionSheetState extends State<_AddTransactionSheet> {
  String _type = 'expense';

  bool get _isExpense => _type == 'expense';

  void _close() {
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final m3e = M3ETheme.of(context);

    final media = MediaQuery.of(context);
    final keyboard = media.viewInsets.bottom;
    final height = (media.size.height * 0.9 - keyboard).clamp(
      300.0,
      media.size.height,
    );

    final accent = _isExpense ? scheme.error : scheme.primary;

    return Padding(
      padding: EdgeInsets.only(bottom: keyboard),
      child: SizedBox(
        height: height,
        child: Column(
          children: [
            const SizedBox(height: 12),
            const SheetHandle(),
            const SizedBox(height: 18),

            // ── Header: reacts to the selected type ─────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    transitionBuilder: (child, animation) => ScaleTransition(
                      scale: animation,
                      child: FadeTransition(opacity: animation, child: child),
                    ),
                    child: ScallopBadge(
                      key: ValueKey(_type),
                      icon: _isExpense
                          ? Icons.arrow_upward_rounded
                          : Icons.arrow_downward_rounded,
                      accent: accent,
                      size: 48,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 200),
                      child: Column(
                        key: ValueKey(_type),
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _isExpense ? 'Add expense' : 'Add income',
                            style: m3e.typography.emphasized.titleLarge
                                .copyWith(color: scheme.onSurface),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _isExpense
                                ? 'Record money going out.'
                                : 'Record money coming in.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: _close,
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
            const SizedBox(height: 18),

            // ── Type switcher ───────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: _TypeSwitcher(
                value: _type,
                onChanged: (value) {
                  if (value == _type) return;
                  setState(() => _type = value);
                },
              ),
            ),
            const SizedBox(height: 4),

            // Both forms stay alive so switching tabs doesn't lose input.
            Expanded(
              child: IndexedStack(
                index: _isExpense ? 0 : 1,
                children: [
                  AddTransactionForm(type: 'expense', onSaved: _close),
                  AddTransactionForm(type: 'income', onSaved: _close),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Two-option pill with a thumb that slides between Expense and Income.
class _TypeSwitcher extends StatelessWidget {
  final String value;
  final ValueChanged<String> onChanged;

  const _TypeSwitcher({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isExpense = value == 'expense';

    final thumbColor = isExpense
        ? scheme.errorContainer
        : scheme.primaryContainer;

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
                      color: thumbColor,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: _TypeSegment(
                      label: 'Expense',
                      icon: Icons.arrow_upward_rounded,
                      selected: isExpense,
                      selectedColor: scheme.onErrorContainer,
                      onTap: () => onChanged('expense'),
                    ),
                  ),
                  Expanded(
                    child: _TypeSegment(
                      label: 'Income',
                      icon: Icons.arrow_downward_rounded,
                      selected: !isExpense,
                      selectedColor: scheme.onPrimaryContainer,
                      onTap: () => onChanged('income'),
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

class _TypeSegment extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final Color selectedColor;
  final VoidCallback onTap;

  const _TypeSegment({
    required this.label,
    required this.icon,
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
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 18, color: color),
              const SizedBox(width: 8),
              Text(
                label,
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}