import 'dart:ui';

import 'package:flutter/material.dart';

import '../features/budget/budget_page.dart';
import '../features/home/home_page.dart';
import '../features/insights/insights_page.dart';
import '../features/settings/settings_page.dart';
import '../features/transactions/transactions_page.dart';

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
    BudgetPage(),
    TransactionsPage(),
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
    if (_currentIndex == index) {
      return;
    }

    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeOutCubic,
    );
  }

  void _onPageChanged(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark =
        Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      extendBody: true,
      body: PageView(
        controller: _pageController,
        onPageChanged: _onPageChanged,
        children: _pages,
      ),
      bottomNavigationBar: RepaintBoundary(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              45,
              0,
              45,
              20,
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(32),
              child: BackdropFilter(
                filter: ImageFilter.blur(
                  sigmaX: 20,
                  sigmaY: 20,
                ),
                child: Container(
                  height: 64,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(32),
                    color: isDark
                        ? Colors.white.withOpacity(0.08)
                        : Colors.white.withOpacity(0.85),
                    border: Border.all(
                      color: isDark
                          ? Colors.white.withOpacity(0.2)
                          : Colors.black.withOpacity(0.15),
                      width: 1.0,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(
                          isDark ? 0.35 : 0.12,
                        ),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Center(
                    child: SizedBox(
                      width: 360,
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          const itemWidth = 46.0;
                          final itemSpacing =
                              constraints.maxWidth / 5;

                          return Stack(
                            children: [
                              AnimatedPositioned(
                                duration: const Duration(
                                  milliseconds: 400,
                                ),
                                curve: Curves.easeOutCubic,
                                left:
                                (itemSpacing * _currentIndex) +
                                    (itemSpacing -
                                        itemWidth) /
                                        2,
                                top: 12,
                                child: Container(
                                  width: itemWidth,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .primary
                                        .withOpacity(0.18),
                                    borderRadius:
                                    BorderRadius.circular(18),
                                  ),
                                ),
                              ),

                              Row(
                                children: [
                                  SizedBox(
                                    width: itemSpacing,
                                    child: Center(
                                      child: _NavItem(
                                        icon: Icons.home_outlined,
                                        activeIcon:
                                        Icons.home_rounded,
                                        isSelected:
                                        _currentIndex == 0,
                                        onTap: () =>
                                            _selectTab(0),
                                      ),
                                    ),
                                  ),

                                  SizedBox(
                                    width: itemSpacing,
                                    child: Center(
                                      child: _NavItem(
                                        icon: Icons
                                            .account_balance_wallet_outlined,
                                        activeIcon: Icons
                                            .account_balance_wallet_rounded,
                                        isSelected:
                                        _currentIndex == 1,
                                        onTap: () =>
                                            _selectTab(1),
                                      ),
                                    ),
                                  ),

                                  SizedBox(
                                    width: itemSpacing,
                                    child: Center(
                                      child: _NavItem(
                                        icon: Icons
                                            .receipt_long_outlined,
                                        activeIcon:
                                        Icons.receipt_long_rounded,
                                        isSelected:
                                        _currentIndex == 2,
                                        onTap: () =>
                                            _selectTab(2),
                                      ),
                                    ),
                                  ),

                                  SizedBox(
                                    width: itemSpacing,
                                    child: Center(
                                      child: _NavItem(
                                        icon: Icons
                                            .insights_outlined,
                                        activeIcon:
                                        Icons.insights_rounded,
                                        isSelected:
                                        _currentIndex == 3,
                                        onTap: () =>
                                            _selectTab(3),
                                      ),
                                    ),
                                  ),

                                  SizedBox(
                                    width: itemSpacing,
                                    child: Center(
                                      child: _NavItem(
                                        icon: Icons.settings_outlined,
                                        activeIcon:
                                        Icons.settings_rounded,
                                        isSelected:
                                        _currentIndex == 4,
                                        onTap: () =>
                                            _selectTab(4),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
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
    final colorScheme =
        Theme.of(context).colorScheme;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: 30,
        height: 30,
        child: Icon(
          isSelected ? activeIcon : icon,
          color: isSelected
              ? colorScheme.primary
              : Colors.grey.shade500,
          size: isSelected ? 26 : 24,
        ),
      ),
    );
  }
}