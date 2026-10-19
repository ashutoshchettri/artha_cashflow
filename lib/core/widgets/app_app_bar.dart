import 'package:material_ui/material_ui.dart';

/// Height of the header row (excluding the status bar and any [bottom]).
const double kAppAppBarHeight = 72;

/// A single, consistent app bar used across every screen in the app.
///
/// Styled after Material 3 Expressive: a flat header on the page background,
/// a round tonal back button, a bold title, and round tonal action buttons.
/// The constructor is unchanged, so existing screens work as before.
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

  /// Trailing widgets. Any [IconButton] in here is automatically drawn as a
  /// round tonal button to match the back button.
  final List<Widget>? actions;
  final Widget? leading;

  /// Optional bottom widget (tabs, filter strip, ...).
  final PreferredSizeWidget? bottom;

  final bool centerTitle;

  /// Overrides whether the leading back button is shown. Defaults to showing
  /// it when the route can be popped.
  final bool? showBackButton;

  @override
  Size get preferredSize =>
      Size.fromHeight(kAppAppBarHeight + (bottom?.preferredSize.height ?? 0));

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final canPop = Navigator.of(context).canPop();
    final showBack = leading == null && (showBackButton ?? canPop);

    final tonalButtonStyle = IconButton.styleFrom(
      backgroundColor: scheme.surfaceContainerHigh,
      foregroundColor: scheme.onSurface,
      fixedSize: const Size(46, 46),
      minimumSize: const Size(46, 46),
      padding: EdgeInsets.zero,
      shape: const CircleBorder(),
    );

    Widget? leadingWidget;
    if (leading != null) {
      leadingWidget = leading;
    } else if (showBack) {
      leadingWidget = IconButton(
        style: tonalButtonStyle,
        tooltip: MaterialLocalizations.of(context).backButtonTooltip,
        icon: const Icon(Icons.arrow_back_rounded, size: 22),
        onPressed: () => Navigator.of(context).maybePop(),
      );
    }

    final titleBlock = Semantics(
      header: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: centerTitle
            ? CrossAxisAlignment.center
            : CrossAxisAlignment.start,
        children: [
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: (theme.textTheme.headlineSmall ?? const TextStyle())
                .copyWith(
              fontSize: 26,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.4,
              height: 1.1,
              color: scheme.onSurface,
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 2),
            Text(
              subtitle!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: (theme.textTheme.labelMedium ?? const TextStyle())
                  .copyWith(
                fontWeight: FontWeight.w600,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );

    final actionWidgets = actions ?? const <Widget>[];

    return Material(
      color: theme.scaffoldBackgroundColor,
      child: SafeArea(
        bottom: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: kAppAppBarHeight,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
                child: Row(
                  children: [
                    if (leadingWidget != null) ...[
                      leadingWidget,
                      const SizedBox(width: 14),
                    ] else
                      const SizedBox(width: 4),
                    Expanded(
                      child: Align(
                        alignment: centerTitle
                            ? Alignment.center
                            : Alignment.centerLeft,
                        child: titleBlock,
                      ),
                    ),
                    if (actionWidgets.isNotEmpty) ...[
                      const SizedBox(width: 8),
                      Theme(
                        data: theme.copyWith(
                          iconButtonTheme: IconButtonThemeData(
                            style: tonalButtonStyle,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            for (int i = 0; i < actionWidgets.length; i++) ...[
                              if (i != 0) const SizedBox(width: 8),
                              actionWidgets[i],
                            ],
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            if (bottom != null) bottom!,
          ],
        ),
      ),
    );
  }
}