import 'package:material_ui/material_ui.dart';

/// Small status chip for a subscription: Active, Paused, Cancelled or Paid.
class SubscriptionStatusPill extends StatelessWidget {
  final String status;

  const SubscriptionStatusPill({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    final (label, bg, fg, icon) = switch (status) {
      'paused' => (
      'Paused',
      scheme.secondaryContainer,
      scheme.onSecondaryContainer,
      Icons.pause_circle_rounded,
      ),
      'cancelled' => (
      'Cancelled',
      scheme.surfaceContainerHighest,
      scheme.onSurfaceVariant,
      Icons.cancel_rounded,
      ),
      'completed' => (
      'Paid',
      scheme.tertiaryContainer,
      scheme.onTertiaryContainer,
      Icons.check_circle_rounded,
      ),
      _ => (
      'Active',
      scheme.primaryContainer,
      scheme.onPrimaryContainer,
      Icons.autorenew_rounded,
      ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: fg),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}
