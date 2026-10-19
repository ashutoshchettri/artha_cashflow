import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

import '../../transactions/add_transaction_page.dart';

Future<void> showAddTransactionSheet(BuildContext context) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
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

  void _close() {
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final m3e = M3ETheme.of(context);

    final media = MediaQuery.of(context);
    final keyboard = media.viewInsets.bottom;
    final height = (media.size.height * 0.9 - keyboard).clamp(
      300.0,
      media.size.height,
    );

    return Padding(
      padding: EdgeInsets.only(bottom: keyboard),
      child: SizedBox(
        height: height,
        child: Column(
          children: [
            const SizedBox(height: 12),
            Center(
              child: Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: isDark
                      ? scheme.outlineVariant.withValues(alpha: 0.6)
                      : scheme.outlineVariant.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Add transaction',
                  style: m3e.typography.emphasized.headlineSmall.copyWith(
                    color: scheme.onSurface,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 4),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Record an expense or income entry.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: SizedBox(
                width: double.infinity,
                child: M3ESegmentedButton<String>(
                  segments: const [
                    M3ESegment(value: 'expense', label: 'Expense'),
                    M3ESegment(value: 'income', label: 'Income'),
                  ],
                  selected: {_type},
                  onSelectionChanged: (values) {
                    if (values.isEmpty) return;
                    setState(() => _type = values.first);
                  },
                ),
              ),
            ),
            const SizedBox(height: 4),
            Expanded(
              child: IndexedStack(
                index: _type == 'expense' ? 0 : 1,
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
