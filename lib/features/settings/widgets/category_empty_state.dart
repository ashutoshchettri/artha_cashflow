import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';
import 'expressive_bits.dart';

class CategoryEmptyState extends StatelessWidget {
  final String type;

  const CategoryEmptyState({super.key, required this.type});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final m3e = M3ETheme.of(context);
    final isExpense = type == 'expense';
    final accent = isExpense ? scheme.primary : scheme.tertiary;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
      child: Column(
        children: [
          ScallopBadge(
            icon: isExpense
                ? Icons.arrow_upward_rounded
                : Icons.arrow_downward_rounded,
            accent: accent,
            size: 56,
          ),
          const SizedBox(height: 14),
          Text(
            'No ${isExpense ? 'expense' : 'income'} categories yet',
            style: m3e.typography.emphasized.titleSmall
                .copyWith(color: scheme.onSurface),
          ),
          const SizedBox(height: 4),
          Text(
            isExpense
                ? 'Add one to start tracking where money goes.'
                : 'Add one to start tracking where money comes from.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall
                ?.copyWith(color: scheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}