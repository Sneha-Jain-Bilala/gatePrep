import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/app_theme.dart';
import 'responsive_layout.dart';

/// Light-only Swiss Minimalist responsive shell:
/// - Mobile (<600dp): Material 3 NavigationBar with top hairline border
/// - Tablet (600-1023dp): Compact NavigationRail
/// - Desktop (>=1024dp): Extended sidebar NavigationRail with brand header
class MainShellScaffold extends StatelessWidget {
  const MainShellScaffold({
    super.key,
    required this.navigationShell,
  });

  final StatefulNavigationShell navigationShell;

  static const _destinations = [
    (
      label: 'Home',
      icon: Icons.home_outlined,
      selectedIcon: Icons.home_rounded,
    ),
    (
      label: 'Papers',
      icon: Icons.description_outlined,
      selectedIcon: Icons.description_rounded,
    ),
    (
      label: 'Practice',
      icon: Icons.quiz_outlined,
      selectedIcon: Icons.quiz_rounded,
    ),
    (
      label: 'Performance',
      icon: Icons.insights_outlined,
      selectedIcon: Icons.insights_rounded,
    ),
    (
      label: 'Profile',
      icon: Icons.person_outline_rounded,
      selectedIcon: Icons.person_rounded,
    ),
  ];

  void _onDestinationSelected(int index) {
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    final sizeClass = ResponsiveLayout.of(context);

    if (sizeClass == ScreenSizeClass.mobile) {
      return Scaffold(
        body: navigationShell,
        bottomNavigationBar: DecoratedBox(
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: AppTheme.subtleBorder)),
          ),
          child: NavigationBar(
            selectedIndex: navigationShell.currentIndex,
            onDestinationSelected: _onDestinationSelected,
            destinations: [
              for (final d in _destinations)
                NavigationDestination(
                  icon: Icon(d.icon),
                  selectedIcon: Icon(d.selectedIcon),
                  label: d.label,
                ),
            ],
          ),
        ),
      );
    }

    final isDesktop = sizeClass == ScreenSizeClass.desktop;

    return Scaffold(
      body: Row(
        children: [
          NavigationRail(
            extended: isDesktop,
            minExtendedWidth: 224,
            backgroundColor: AppTheme.cardSurface,
            indicatorColor: const Color(0xFFDBEAFE),
            selectedIndex: navigationShell.currentIndex,
            onDestinationSelected: _onDestinationSelected,
            labelType: isDesktop
                ? NavigationRailLabelType.none
                : NavigationRailLabelType.all,
            leading: Padding(
              padding: EdgeInsets.fromLTRB(
                isDesktop ? 16 : 8,
                18,
                isDesktop ? 16 : 8,
                22,
              ),
              child: isDesktop
                  ? Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: AppTheme.primaryBlue,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.school_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 10),
                        const Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'GATE Prep',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.headingBlue,
                                letterSpacing: -0.3,
                              ),
                            ),
                            Text(
                              'PYQ Analyzer',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.inkMuted,
                              ),
                            ),
                          ],
                        ),
                      ],
                    )
                  : Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: AppTheme.primaryBlue,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.school_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
            ),
            destinations: [
              for (final d in _destinations)
                NavigationRailDestination(
                  icon: Icon(d.icon, color: AppTheme.inkMuted),
                  selectedIcon: Icon(
                    d.selectedIcon,
                    color: AppTheme.primaryBlue,
                  ),
                  label: Text(
                    d.label,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
            ],
          ),
          const VerticalDivider(width: 1, color: AppTheme.subtleBorder),
          Expanded(child: navigationShell),
        ],
      ),
    );
  }
}
