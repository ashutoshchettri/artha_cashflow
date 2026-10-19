import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

const kScallop = StarBorder(
  points: 8,
  innerRadiusRatio: 0.88,
  pointRounding: 0.5,
  valleyRounding: 0.5,
);

class HeroPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  const HeroPill({
    super.key,
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final labelStyle = M3ETheme.of(context).typography.emphasized.labelSmall;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: color),
          const SizedBox(width: 6),
          Text(label, style: labelStyle.copyWith(color: color)),
        ],
      ),
    );
  }
}

class ScallopBadge extends StatelessWidget {
  final IconData? icon;
  final String? emoji;
  final Color accent;
  final double size;

  const ScallopBadge({
    super.key,
    this.icon,
    this.emoji,
    required this.accent,
    this.size = 46,
  }) : assert(icon != null || emoji != null,
  'ScallopBadge needs either icon or emoji');

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: size,
      height: size,
      decoration: ShapeDecoration(
        color: accent.withValues(alpha: isDark ? 0.24 : 0.14),
        shape: kScallop,
      ),
      alignment: Alignment.center,
      child: icon != null
          ? Icon(icon, size: size * 0.46, color: accent)
          : Text(emoji!, style: TextStyle(fontSize: size * 0.46)),
    );
  }
}

class ScallopFab extends StatelessWidget {
  final VoidCallback onPressed;
  final IconData icon;
  final String label;
  final String? semanticLabel;

  const ScallopFab({
    super.key,
    required this.onPressed,
    this.label = '',
    this.icon = Icons.add_rounded,
    this.semanticLabel,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Semantics(
      button: true,
      label: semanticLabel ?? label,
      child: Material(
        color: scheme.primary,
        shape: kScallop,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 18),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, color: scheme.onPrimary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class SheetHandle extends StatelessWidget {
  const SheetHandle({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Center(
      child: Container(
        width: 40,
        height: 4,
        decoration: BoxDecoration(
          color: scheme.onSurfaceVariant.withValues(alpha: 0.4),
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    );
  }
}