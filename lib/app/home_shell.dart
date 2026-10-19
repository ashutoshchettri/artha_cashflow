import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../features/home/home_page.dart';
import '../features/insights/insights_page.dart';
import '../features/loans/loans_page.dart';
import '../features/settings/settings_page.dart';

// Kept as-is so other pages that reserve space for the bar don't shift.
const double kNavBarHeight = 80;
const double kNavBarBottomMargin = 12;
const double kNavBarHorizontalMargin = 16;

// Actual height of the floating capsule.
const double _kBarHeight = 60;
const double _kBarPadding = 6;

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _currentIndex = 0;

  // True while a tap-triggered page animation is running, so the nav bar
  // doesn't flicker through the tabs in between (e.g. Home -> Settings).
  bool _isAnimatingToPage = false;

  late final PageController _pageController;

  final List<Widget> _pages = const [
    HomePage(),
    LoansPage(),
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

    // Move the selection pill immediately; the page transition follows.
    setState(() => _currentIndex = index);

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
        clipBehavior: Clip.none,
        children: _pages,
      ),
      bottomNavigationBar: Padding(
        padding: EdgeInsets.fromLTRB(
          kNavBarHorizontalMargin,
          0,
          kNavBarHorizontalMargin,
          MediaQuery.of(context).padding.bottom + kNavBarBottomMargin,
        ),
        child: Center(
          heightFactor: 1,
          child: _FloatingNavBar(
            items: _items,
            selectedIndex: _currentIndex,
            onSelected: _selectTab,
          ),
        ),
      ),
    );
  }
}

class _NavItem {
  final IconData icon;
  final IconData selectedIcon;
  final String label;

  const _NavItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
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

  static const double _itemWidth = 48;
  static const double _selectedWidth = 68;
  static const double _gap = 4;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final barColor =
    isDark ? scheme.surfaceContainerHigh : scheme.secondaryContainer;
    final onBar =
    isDark ? scheme.onSurfaceVariant : scheme.onSecondaryContainer;
    final pillColor =
    isDark ? scheme.primaryContainer : scheme.primary;
    final onPill =
    isDark ? scheme.onPrimaryContainer : scheme.onPrimary;

    final innerHeight = _kBarHeight - _kBarPadding * 2;
    final pillRadius = BorderRadius.circular(innerHeight / 2);

    double leftForIndex(int index) {
      double x = 0;
      for (int i = 0; i < index; i++) {
        x += (i == selectedIndex ? _selectedWidth : _itemWidth) + _gap;
      }
      return x;
    }

    final pillLeft = leftForIndex(selectedIndex);

    return Container(
      height: _kBarHeight,
      padding: const EdgeInsets.all(_kBarPadding),
      decoration: BoxDecoration(
        color: barColor,
        borderRadius: BorderRadius.circular(_kBarHeight / 2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.14),
            blurRadius: 24,
            spreadRadius: -4,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.centerLeft,
        children: [
          AnimatedPositioned(
            duration: const Duration(milliseconds: 320),
            curve: Curves.easeOutCubic,
            left: pillLeft,
            top: 0,
            bottom: 0,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 320),
              curve: Curves.easeOutCubic,
              width: _selectedWidth,
              decoration: BoxDecoration(
                color: pillColor,
                borderRadius: pillRadius,
              ),
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (int i = 0; i < items.length; i++) ...[
                if (i != 0) const SizedBox(width: _gap),
                _NavBarButton(
                  item: items[i],
                  selected: i == selectedIndex,
                  width: i == selectedIndex ? _selectedWidth : _itemWidth,
                  onBar: onBar,
                  onPill: onPill,
                  onTap: () => onSelected(i),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _NavBarButton extends StatelessWidget {
  final _NavItem item;
  final bool selected;
  final double width;
  final Color onBar;
  final Color onPill;
  final VoidCallback onTap;

  const _NavBarButton({
    required this.item,
    required this.selected,
    required this.width,
    required this.onBar,
    required this.onPill,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular((_kBarHeight - _kBarPadding * 2) / 2);
    final contentColor = selected ? onPill : onBar;

    return Semantics(
      button: true,
      selected: selected,
      label: item.label,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
        width: width,
        decoration: BoxDecoration(borderRadius: radius),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onTap,
            borderRadius: radius,
            child: Center(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                child: Icon(
                  selected ? item.selectedIcon : item.icon,
                  key: ValueKey(selected),
                  size: 24,
                  color: contentColor,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}