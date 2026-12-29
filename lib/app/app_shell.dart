import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_spacing.dart';
import '../features/auth/models/auth_controller.dart';
import '../features/budget/presentation/budget_screen.dart';
import '../features/dashboard/presentation/dashboard_screen.dart';
import '../features/reports/presentation/reports_screen.dart';
import '../features/settings/presentation/settings_screen.dart';
import '../features/transactions/presentation/transactions_screen.dart';
import '../features/utang/presentation/utang_screen.dart';
import 'app_preferences.dart';

class AppDestination {
  const AppDestination({
    required this.label,
    required this.icon,
    required this.activeIcon,
  });

  final String label;
  final IconData icon;
  final IconData activeIcon;
}

class AppShell extends StatefulWidget {
  const AppShell({
    super.key,
    required this.preferences,
    this.auth,
    this.onLogout,
    this.showStatePreview = false,
  });

  final AppPreferencesController preferences;
  final AuthController? auth;
  final VoidCallback? onLogout;
  final bool showStatePreview;

  static const List<AppDestination> destinations = [
    AppDestination(
      label: 'Home',
      icon: Icons.home_outlined,
      activeIcon: Icons.home,
    ),
    AppDestination(
      label: 'Transactions',
      icon: Icons.swap_horiz_outlined,
      activeIcon: Icons.swap_horiz,
    ),
    AppDestination(
      label: 'Budget',
      icon: Icons.pie_chart_outline,
      activeIcon: Icons.pie_chart,
    ),
    AppDestination(
      label: 'Utang List',
      icon: Icons.receipt_long_outlined,
      activeIcon: Icons.receipt_long,
    ),
    AppDestination(
      label: 'Reports',
      icon: Icons.bar_chart_outlined,
      activeIcon: Icons.bar_chart,
    ),
    AppDestination(
      label: 'Settings',
      icon: Icons.settings_outlined,
      activeIcon: Icons.settings,
    ),
  ];

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _currentIndex = 0;

  void _setIndex(int index) {
    setState(() => _currentIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final useRail = width >= 720;
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final prefs = widget.preferences;

    final pages = [
      DashboardScreen(
        isDarkMode: isDarkMode,
        onToggleTheme: prefs.toggleLightDark,
        onNavigateTab: _setIndex,
        hideAmounts: prefs.hideAmounts,
        onToggleHideAmounts: prefs.toggleHideAmounts,
        showStatePreview: widget.showStatePreview,
        safeToSpendCardColor: prefs.appearance.resolvedSafeToSpendColor,
      ),
      TransactionsScreen(
        isDarkMode: isDarkMode,
        onToggleTheme: prefs.toggleLightDark,
        hideAmounts: prefs.hideAmounts,
        onToggleHideAmounts: prefs.toggleHideAmounts,
        showStatePreview: widget.showStatePreview,
      ),
      BudgetScreen(
        isDarkMode: isDarkMode,
        onToggleTheme: prefs.toggleLightDark,
        hideAmounts: prefs.hideAmounts,
        onToggleHideAmounts: prefs.toggleHideAmounts,
        showStatePreview: widget.showStatePreview,
      ),
      UtangScreen(
        isDarkMode: isDarkMode,
        onToggleTheme: prefs.toggleLightDark,
        hideAmounts: prefs.hideAmounts,
        onToggleHideAmounts: prefs.toggleHideAmounts,
        showStatePreview: widget.showStatePreview,
      ),
      ReportsScreen(
        isDarkMode: isDarkMode,
        onToggleTheme: prefs.toggleLightDark,
        hideAmounts: prefs.hideAmounts,
        onToggleHideAmounts: prefs.toggleHideAmounts,
        initialCurrency: prefs.defaultCurrency,
        showStatePreview: widget.showStatePreview,
      ),
      SettingsScreen(
        preferences: prefs,
        auth: widget.auth,
        onLogout: widget.onLogout,
      ),
    ];

    if (useRail) {
      final colors = context.appColors;
      final textTheme = Theme.of(context).textTheme;
      return Scaffold(
        body: Row(
          children: [
            NavigationRail(
              selectedIndex: _currentIndex,
              onDestinationSelected: _setIndex,
              backgroundColor: colors.surface,
              indicatorColor: colors.accentSoft,
              labelType: NavigationRailLabelType.all,
              selectedIconTheme: IconThemeData(color: colors.primaryAccent),
              unselectedIconTheme: IconThemeData(color: colors.secondaryText),
              selectedLabelTextStyle: textTheme.labelSmall?.copyWith(
                color: colors.primaryAccent,
                fontWeight: FontWeight.w600,
              ),
              unselectedLabelTextStyle: textTheme.labelSmall?.copyWith(
                color: colors.secondaryText,
              ),
              destinations: AppShell.destinations
                  .map(
                    (d) => NavigationRailDestination(
                      icon: Icon(d.icon),
                      selectedIcon: Icon(d.activeIcon),
                      label: Text(d.label),
                    ),
                  )
                  .toList(),
            ),
            VerticalDivider(width: 1, color: colors.border),
            Expanded(
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 880),
                  child: IndexedStack(index: _currentIndex, children: pages),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      body: IndexedStack(index: _currentIndex, children: pages),
      bottomNavigationBar: _ResponsiveBottomBar(
        currentIndex: _currentIndex,
        onSelected: _setIndex,
      ),
    );
  }
}

class _ResponsiveBottomBar extends StatelessWidget {
  const _ResponsiveBottomBar({
    required this.currentIndex,
    required this.onSelected,
  });

  final int currentIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(
          top: BorderSide(color: colors.border, width: AppSizes.borderWidth),
        ),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: Row(
            children: List.generate(AppShell.destinations.length, (index) {
              final dest = AppShell.destinations[index];
              final isSelected = index == currentIndex;
              final fg = isSelected ? colors.primaryAccent : colors.secondaryText;

              return Expanded(
                child: InkWell(
                  onTap: () => onSelected(index),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 2,
                      vertical: AppSpacing.xs,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          isSelected ? dest.activeIcon : dest.icon,
                          size: 22,
                          color: fg,
                        ),
                        const SizedBox(height: 3),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            dest.label,
                            maxLines: 1,
                            style: textTheme.labelSmall?.copyWith(
                              fontSize: 11,
                              color: fg,
                              fontWeight: isSelected
                                  ? FontWeight.w600
                                  : FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}
