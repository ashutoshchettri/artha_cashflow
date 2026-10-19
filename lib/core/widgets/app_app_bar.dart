import 'package:flutter/material.dart';

/// A single, consistent app bar used across every screen in the app.
///
/// Centralising the look here keeps every header identical: the same title
/// weight, colour, spacing and icon treatment, in both light and dark themes.
class AppAppBar extends StatelessWidget implements PreferredSizeWidget {
  const AppAppBar({
    super.key,
    required this.title,
    this.subtitle,
    this.actions,
    this.leading,
    this.bottom,
    this.centerTitle = false,
    this.showBackButton,
  });

  final String title;

  /// Optional smaller line shown under the title.
  final String? subtitle;

  final List<Widget>? actions;
  final Widget? leading;

  /// Optional bottom widget (tabs, filter strip, ...).
  final PreferredSizeWidget? bottom;

  final bool centerTitle;

  /// Overrides whether the leading back button is shown. Defaults to the
  /// framework's behaviour (shown when the route can be popped).
  final bool? showBackButton;

  @override
  Size get preferredSize =>
      Size.fromHeight(kToolbarHeight + (bottom?.preferredSize.height ?? 0));

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    // Keep the bar flush with the scaffold so there is no visible seam.
    final background = theme.scaffoldBackgroundColor;

    final titleColumn = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: centerTitle
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: (theme.textTheme.titleLarge ?? const TextStyle()).copyWith(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
            color: scheme.onSurface,
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 2),
          Text(
            subtitle!,
            style: (theme.textTheme.labelMedium ?? const TextStyle()).copyWith(
              fontWeight: FontWeight.w600,
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );

    return AppBar(
      backgroundColor: background,
      foregroundColor: scheme.onSurface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: centerTitle,
      toolbarHeight: kToolbarHeight,
      titleSpacing: 20,
      leading: leading,
      automaticallyImplyLeading: leading == null && (showBackButton ?? true),
      iconTheme: IconThemeData(color: scheme.onSurface, size: 22),
      actionsIconTheme: IconThemeData(color: scheme.onSurface, size: 22),
      title: titleColumn,
      actions: actions,
      bottom: bottom,
    );
  }
}
