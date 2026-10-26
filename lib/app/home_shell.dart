import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../features/home/home_page.dart';
import '../features/insights/insights_page.dart';
import '../features/loans/loans_page.dart';
import '../features/settings/settings_page.dart';
import '../features/subscriptions/subscriptions_page.dart';

const double kNavBarHeight = 68;

const double _kNavBarBottomMargin = 8;

const double _kIndicatorWidth = 52;

const double _kIndicatorHeight = 44;

const double _kBarPadding = 8;

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _currentIndex = 0;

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
    setState(() => _currentIndex = index);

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
      extendBody: true,
      body: PageView(
        controller: _pageController,
        onPageChanged: _onPageChanged,
        children: _pages,
      ),
      bottomNavigationBar: _FloatingNavBar(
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

  final String? semanticLabel;

  const _NavItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    this.semanticLabel,
  });
}

class _FloatingNavBar extends StatelessWidget {
  final List<_NavItem> items;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  const _FloatingNavBar({
    required this.items,
    required this.selectedIndex,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Align(
      alignment: Alignment.bottomCenter,
      heightFactor: 1,
      child: Padding(
        padding: EdgeInsets.only(
          bottom: bottomInset + _kNavBarBottomMargin,
        ),
        child: Material(
          color: scheme.surfaceContainer,
          borderRadius: BorderRadius.circular(999),
          clipBehavior: Clip.antiAlias,
          child: Container(
            height: kNavBarHeight,
            padding: const EdgeInsets.symmetric(horizontal: _kBarPadding),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: scheme.outlineVariant.withValues(alpha: 0.5),
                width: 0.8,
              ),
              boxShadow: [
                BoxShadow(
                  color: scheme.shadow.withValues(alpha: isDark ? 0.5 : 0.08),
                  blurRadius: 20,
                  offset: const Offset(0, 6),
                  spreadRadius: -4,
                ),
                BoxShadow(
                  color: scheme.shadow.withValues(alpha: isDark ? 0.3 : 0.04),
                  blurRadius: 4,
                  offset: const Offset(0, 1),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (int i = 0; i < items.length; i++)
                  _NavBarButton(
                    item: items[i],
                    selected: i == selectedIndex,
                    onTap: () => onSelected(i),
                  ),
              ],
            ),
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
  static const _curve = Curves.easeOutCubic;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    final activeColor = isDark ? scheme.primary : scheme.onPrimaryContainer;
    final inactiveColor = scheme.onSurfaceVariant;

    final pillColor = Color.alphaBlend(
      scheme.primary.withValues(alpha: isDark ? 0.30 : 0.18),
      scheme.surfaceContainer,
    );

    return Semantics(
      button: true,
      selected: selected,
      label: item.semanticLabel ?? item.label,
      excludeSemantics: true,
      child: InkResponse(
        onTap: onTap,
        radius: _kIndicatorWidth / 2 + 4,
        containedInkWell: false,
        splashColor: scheme.primary.withValues(alpha: 0.08),
        highlightColor: Colors.transparent,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Center(
            child: AnimatedContainer(
              duration: _duration,
              curve: _curve,
              width: _kIndicatorWidth,
              height: _kIndicatorHeight,
              decoration: BoxDecoration(
                color: selected ? pillColor : Colors.transparent,
                borderRadius: BorderRadius.circular(999),
              ),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                switchInCurve: _curve,
                switchOutCurve: _curve,
                transitionBuilder: (child, animation) => FadeTransition(
                  opacity: animation,
                  child: ScaleTransition(
                    scale: Tween<double>(begin: 0.85, end: 1).animate(animation),
                    child: child,
                  ),
                ),
                child: Icon(
                  selected ? item.selectedIcon : item.icon,
                  key: ValueKey(selected),
                  size: 24,
                  color: selected ? activeColor : inactiveColor,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}