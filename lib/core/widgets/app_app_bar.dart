import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

/// A single, consistent app bar used across every screen in the app.
///
/// Built on the Material 3 Expressive [M3EAppBar], so every header shares the
/// same expressive type scale, spacing and motion in light and dark themes.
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
  Size get preferredSize {
    if (bottom != null) {
      return Size.fromHeight(kToolbarHeight + bottom!.preferredSize.height);
    }

    return M3EAppBar.top(
      titleText: title,
      subtitleText: subtitle,
      leading: leading,
      actions: actions,
      centerTitle: centerTitle,
      automaticallyImplyLeading: leading == null && (showBackButton ?? true),
    ).preferredSize;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    // M3E has no bottom slot on the top bar. Keep the standard Material app bar
    // for the rare screen that needs tabs or a filter strip attached.
    if (bottom != null) {
      return AppBar(
        backgroundColor: theme.scaffoldBackgroundColor,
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
        title: _titleColumn(theme, scheme),
        actions: actions,
        bottom: bottom,
      );
    }

    return M3EAppBar.top(
      titleText: title,
      subtitleText: subtitle,
      leading: leading,
      actions: actions,
      centerTitle: centerTitle,
      automaticallyImplyLeading: leading == null && (showBackButton ?? true),
      backgroundColor: theme.scaffoldBackgroundColor,
      foregroundColor: scheme.onSurface,
      elevation: 0,
      variant: M3EAppBarVariant.small,
    );
  }

  Widget _titleColumn(ThemeData theme, ColorScheme scheme) {
    return Column(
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
  }
}
