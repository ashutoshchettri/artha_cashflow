import 'package:flutter/material.dart';

import '../features/home/home_page.dart';
import '../features/insights/insights_page.dart';
import '../features/loans/loans_page.dart';
import '../features/settings/settings_page.dart';

const double kNavBarHeight = 58;
const double kNavBarBottomMargin = 20;
const double kNavBarHorizontalMargin = 90;

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _currentIndex = 0;

  late final PageController _pageController;

  final List<Widget> _pages = const [
    HomePage(),
    LoansPage(),
    InsightsPage(),
    SettingsPage(),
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

  void _selectTab(int index) {
    if (_currentIndex == index) return;

    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeOutCubic,
    );
  }

  void _onPageChanged(int index) {
    setState(() => _currentIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    final barColor = isDark ? scheme.surfaceContainerHighest : Colors.white;

    final barBorder = isDark
        ? Colors.white.withValues(alpha: 0.2)
        : Colors.black.withValues(alpha: 0.2);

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
        child: Container(
          height: kNavBarHeight,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(32),
            color: barColor,
            border: Border.all(color: barBorder, width: 1),
            boxShadow: isDark
                ? [
                    BoxShadow(
                      color: Colors.white.withValues(alpha: 0.04),
                      blurRadius: 12,
                      spreadRadius: -2,
                    ),
                  ]
                : [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.10),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
          ),
          child: Row(
            children: [
              _buildNavItem(
                index: 0,
                icon: Icons.home_outlined,
                activeIcon: Icons.home_rounded,
              ),
              _buildNavItem(
                index: 1,
                icon: Icons.handshake_outlined,
                activeIcon: Icons.handshake_rounded,
              ),
              _buildNavItem(
                index: 2,
                icon: Icons.insights_outlined,
                activeIcon: Icons.insights_rounded,
              ),
              _buildNavItem(
                index: 3,
                icon: Icons.settings_outlined,
                activeIcon: Icons.settings_rounded,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem({
    required int index,
    required IconData icon,
    required IconData activeIcon,
  }) {
    return Expanded(
      child: Center(
        child: _NavItem(
          icon: icon,
          activeIcon: activeIcon,
          isSelected: _currentIndex == index,
          onTap: () => _selectTab(index),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final IconData activeIcon;
  final bool isSelected;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: 46,
        height: 48,
        child: Center(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 180),
            switchInCurve: Curves.easeOut,
            switchOutCurve: Curves.easeIn,
            transitionBuilder: (child, animation) {
              return FadeTransition(opacity: animation, child: child);
            },
            child: Icon(
              isSelected ? activeIcon : icon,
              key: ValueKey(isSelected),
              color: isSelected ? scheme.primary : scheme.onSurfaceVariant,
              size: isSelected ? 26 : 24,
            ),
          ),
        ),
      ),
    );
  }
}
