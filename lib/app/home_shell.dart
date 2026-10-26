import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../features/home/home_page.dart';
import '../features/insights/insights_page.dart';
import '../features/loans/loans_page.dart';
import '../features/settings/settings_page.dart';
import '../features/subscriptions/subscriptions_page.dart';

/// Height of the bar's content, above the system navigation inset.
const double kNavBarHeight = 76;

// Pill behind the selected icon.
const double _kIndicatorWidth = 60;
const double _kIndicatorHeight = 32;

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _currentIndex = 0;

  // True while a tap-triggered page animation is running, so the nav bar
  // doesn't flicker through the tabs in between.
  bool _isAnimatingToPage = false;

  late final PageController _pageController;

  final List<Widget> _pages = const [
    HomePage(),
    LoansPage(),
    SubscriptionsPage(),
    InsightsPage(),
    SettingsPage(),
  ];

  static const List<_NavItem> _items = [
    _NavItem(
      icon: Icons.home_outlined,
      selectedIcon: Icons.home_rounded,
      label: 'Home',
    ),
    _NavItem(
      icon: Icons.handshake_outlined,
      selectedIcon: Icons.handshake_rounded,
      label: 'Loans',
    ),
    _NavItem(
      icon: Icons.event_repeat_outlined,
      selectedIcon: Icons.event_repeat_rounded,
      label: 'Subs',
      semanticLabel: 'Subscriptions',
    ),
    _NavItem(
      icon: Icons.insights_outlined,
      selectedIcon: Icons.insights_rounded,
      label: 'Insights',
    ),
    _NavItem(
      icon: Icons.settings_outlined,
      selectedIcon: Icons.settings_rounded,
      label: 'Settings',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _selectTab(int index) async {
    if (_currentIndex == index) return;

    HapticFeedback.selectionClick();

    // Move the indicator immediately; the page transition follows.
    setState(() => _currentIndex = index);

    // Animating past intermediate tabs would build each of them (and run
    // their queries) just to scroll through, so only slide to a neighbour.
    final from = _pageController.page?.round() ?? _currentIndex;
    if ((index - from).abs() > 1) {
      _pageController.jumpToPage(index);
      return;
    }

    _isAnimatingToPage = true;
    await _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeOutCubic,
    );
    _isAnimatingToPage = false;
  }

  void _onPageChanged(int index) {
    if (_isAnimatingToPage) return;
    if (_currentIndex != index) {
      HapticFeedback.selectionClick();
      setState(() => _currentIndex = index);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: PageView(
        controller: _pageController,
        onPageChanged: _onPageChanged,
        children: _pages,
      ),
      bottomNavigationBar: _DockedNavBar(
        items: _items,
        selectedIndex: _currentIndex,
        onSelected: _selectTab,
      ),
    );
  }
}

class _NavItem {
  final IconData icon;
  final IconData selectedIcon;
  final String label;

  /// Read by screen readers when [label] is abbreviated.
  final String? semanticLabel;

  const _NavItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    this.semanticLabel,
  });
}

/// Bar docked to the bottom edge. Each destination is an icon over a label;
/// the selected one sits in an accent pill that grows in from the centre.
class _DockedNavBar extends StatelessWidget {
  final List<_NavItem> items;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  const _DockedNavBar({
    required this.items,
    required this.selectedIndex,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        border: Border(
          top: BorderSide(
            color: scheme.outlineVariant.withValues(alpha: 0.5),
          ),
        ),
      ),
      child: Padding(
        padding: EdgeInsets.only(bottom: bottomInset),
        child: SizedBox(
          height: kNavBarHeight,
          child: Row(
            children: [
              for (int i = 0; i < items.length; i++)
                Expanded(
                  child: _NavBarButton(
                    item: items[i],
                    selected: i == selectedIndex,
                    onTap: () => onSelected(i),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavBarButton extends StatelessWidget {
  final _NavItem item;
  final bool selected;
  final VoidCallback onTap;

  const _NavBarButton({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  static const _duration = Duration(milliseconds: 280);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Semantics(
      button: true,
      selected: selected,
      label: item.semanticLabel ?? item.label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: _kIndicatorWidth,
              height: _kIndicatorHeight,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  AnimatedScale(
                    duration: _duration,
                    curve: Curves.easeOutCubic,
                    scale: selected ? 1 : 0.5,
                    child: AnimatedOpacity(
                      duration: _duration,
                      opacity: selected ? 1 : 0,
                      child: Container(
                        width: _kIndicatorWidth,
                        height: _kIndicatorHeight,
                        decoration: BoxDecoration(
                          // The accent at a fixed strength: the theme's
                          // primaryContainer is too faint over the bar.
                          color: Color.alphaBlend(
                            scheme.primary.withValues(
                              alpha: theme.brightness == Brightness.dark
                                  ? 0.30
                                  : 0.20,
                            ),
                            scheme.surfaceContainer,
                          ),
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                  ),
                  // Ripple confined to the pill, as in Material 3.
                  Material(
                    type: MaterialType.transparency,
                    child: InkWell(
                      onTap: onTap,
                      borderRadius: BorderRadius.circular(999),
                      child: SizedBox(
                        width: _kIndicatorWidth,
                        height: _kIndicatorHeight,
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 200),
                          child: Icon(
                            selected ? item.selectedIcon : item.icon,
                            key: ValueKey(selected),
                            size: 24,
                            color: selected
                                ? (theme.brightness == Brightness.dark
                                ? scheme.primary
                                : scheme.onPrimaryContainer)
                                : scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 4),
            AnimatedDefaultTextStyle(
              duration: _duration,
              style: (theme.textTheme.labelMedium ?? const TextStyle()).copyWith(
                fontSize: 12,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected ? scheme.onSurface : scheme.onSurfaceVariant,
                letterSpacing: 0.2,
              ),
              child: Text(
                item.label,
                maxLines: 1,
                overflow: TextOverflow.fade,
                softWrap: false,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
