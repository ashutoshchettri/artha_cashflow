import 'package:material_ui/material_ui.dart';
import '../../settings/widgets/expressive_bits.dart';

class LoanStatusPill extends StatelessWidget {
  final String status;

  const LoanStatusPill({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    final (label, color, icon) = switch (status) {
      'paid' => ('Paid', scheme.tertiary, Icons.check_circle_outline_rounded),
      'cancelled' => (
      'Cancelled',
      scheme.onSurfaceVariant,
      Icons.cancel_outlined,
      ),
      _ => ('Active', scheme.primary, Icons.schedule_rounded),
    };

    return HeroPill(icon: icon, label: label, color: color);
  }
}