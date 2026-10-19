import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

import '../../settings/widgets/expressive_bits.dart';

/// Scalloped shape used by the loading placeholders so they match the real
/// rows' [ScallopBadge] icons.
const _scallop = StarBorder(
  points: 8,
  innerRadiusRatio: 0.88,
  pointRounding: 0.5,
  valleyRounding: 0.5,
);

class TransactionEmptyState extends StatelessWidget {
  const TransactionEmptyState({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final m3e = M3ETheme.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ScallopBadge(
            icon: Icons.receipt_long_outlined,
            accent: scheme.primary,
            size: 88,
          ),
          const SizedBox(height: 20),
          Text(
            'No transactions in this period',
            textAlign: TextAlign.center,
            style: m3e.typography.emphasized.titleSmall.copyWith(
              color: scheme.onSurface,
              fontSize: 17,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Transactions will appear here.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

/// Pulsing skeleton rows that mimic the transaction list, instead of a lone
/// spinner, so the layout doesn't jump when data arrives.
class TransactionsLoading extends StatefulWidget {
  const TransactionsLoading({super.key});

  @override
  State<TransactionsLoading> createState() => _TransactionsLoadingState();
}

class _TransactionsLoadingState extends State<TransactionsLoading>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _opacity;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat(reverse: true);
    _opacity = Tween<double>(begin: 0.45, end: 1).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final block = scheme.onSurface.withValues(alpha: 0.10);

    return Semantics(
      label: 'Loading transactions',
      child: FadeTransition(
        opacity: _opacity,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            children: [
              for (int i = 0; i < 3; i++)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 46,
                        height: 46,
                        decoration: ShapeDecoration(
                          color: block,
                          shape: _scallop,
                        ),
                      ),
                      const SizedBox(width: 13),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _Bar(width: i.isEven ? 150 : 120, height: 14),
                            const SizedBox(height: 8),
                            _Bar(width: 90, height: 10),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      _Bar(width: 64, height: 14),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  final double width;
  final double height;

  const _Bar({required this.width, required this.height});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: scheme.onSurface.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(999),
      ),
    );
  }
}

class TransactionsError extends StatelessWidget {
  const TransactionsError({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final m3e = M3ETheme.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 36),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ScallopBadge(
            icon: Icons.error_outline_rounded,
            accent: scheme.error,
            size: 72,
          ),
          const SizedBox(height: 18),
          Text(
            'Unable to load transactions.',
            textAlign: TextAlign.center,
            style: m3e.typography.emphasized.titleSmall.copyWith(
              color: scheme.onSurface,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Something went wrong. Please try again.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}