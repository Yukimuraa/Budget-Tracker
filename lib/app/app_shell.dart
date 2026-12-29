import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/widgets/transaction_list_item.dart';
import '../features/auth/models/auth_controller.dart';
import '../features/budget/presentation/budget_screen.dart';
import '../features/dashboard/presentation/dashboard_screen.dart';
import '../features/reports/presentation/reports_screen.dart';
import '../features/settings/presentation/settings_screen.dart';
import '../features/transactions/presentation/transactions_screen.dart';
import '../features/utang/presentation/utang_screen.dart';
import 'app_preferences.dart';
import 'widgets/floating_bottom_nav.dart';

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
      label: 'Debt',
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
  final GlobalKey<TransactionsScreenState> _transactionsKey =
      GlobalKey<TransactionsScreenState>();
  int _currentIndex = 0;
  bool _isAddMenuOpen = false;

  void _setIndex(int index) {
    setState(() {
      _currentIndex = index;
      _isAddMenuOpen = false;
    });
  }

  void _toggleAddMenu() {
    setState(() => _isAddMenuOpen = !_isAddMenuOpen);
  }

  void _closeAddMenu() {
    if (_isAddMenuOpen) {
      setState(() => _isAddMenuOpen = false);
    }
  }

  void _openQuickTransaction(
    TransactionType type, {
    bool highlightReceipt = false,
    String? noticeMessage,
  }) {
    _closeAddMenu();
    _transactionsKey.currentState?.openTransactionForm(
      initialType: type,
      highlightReceipt: highlightReceipt,
      noticeMessage: noticeMessage,
    );
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final useRail = width >= 720;
    final keyboardVisible = MediaQuery.viewInsetsOf(context).bottom > 0;
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final prefs = widget.preferences;

    final pages = [
      DashboardScreen(
        isDarkMode: isDarkMode,
        onToggleTheme: prefs.toggleLightDark,
        onNavigateTab: _setIndex,
        onOpenSettings: () => _setIndex(5),
        onQuickAdd: _openQuickTransaction,
        hideAmounts: prefs.hideAmounts,
        onToggleHideAmounts: prefs.toggleHideAmounts,
        showStatePreview: widget.showStatePreview,
        safeToSpendCardColor: prefs.appearance.resolvedSafeToSpendColor,
      ),
      TransactionsScreen(
        key: _transactionsKey,
        isDarkMode: isDarkMode,
        onToggleTheme: prefs.toggleLightDark,
        onOpenSettings: () => _setIndex(5),
        hideAmounts: prefs.hideAmounts,
        onToggleHideAmounts: prefs.toggleHideAmounts,
        showStatePreview: widget.showStatePreview,
      ),
      BudgetScreen(
        isDarkMode: isDarkMode,
        onToggleTheme: prefs.toggleLightDark,
        onOpenSettings: () => _setIndex(5),
        hideAmounts: prefs.hideAmounts,
        onToggleHideAmounts: prefs.toggleHideAmounts,
        showStatePreview: widget.showStatePreview,
      ),
      UtangScreen(
        isDarkMode: isDarkMode,
        onToggleTheme: prefs.toggleLightDark,
        onOpenSettings: () => _setIndex(5),
        hideAmounts: prefs.hideAmounts,
        onToggleHideAmounts: prefs.toggleHideAmounts,
        showStatePreview: widget.showStatePreview,
      ),
      ReportsScreen(
        isDarkMode: isDarkMode,
        onToggleTheme: prefs.toggleLightDark,
        onOpenSettings: () => _setIndex(5),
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

    const navItems = [
      FloatingNavItem(
        index: 0,
        label: 'Home',
        assetPath: 'assets/icons/home.png',
        fallbackIcon: Icons.home_outlined,
      ),
      FloatingNavItem(
        index: 1,
        label: 'Transactions',
        assetPath: 'assets/icons/transactions.png',
        fallbackIcon: Icons.swap_horiz_outlined,
      ),
      FloatingNavItem(
        index: 2,
        label: 'Budget',
        assetPath: 'assets/icons/budget.png',
        fallbackIcon: Icons.pie_chart_outline,
      ),
      FloatingNavItem(
        index: 3,
        label: 'Debt',
        assetPath: 'assets/icons/debt.png',
        fallbackIcon: Icons.receipt_long_outlined,
      ),
    ];

    final addMenuActions = [
      FloatingAddMenuAction(
        label: 'Income',
        assetPath: 'assets/icons/income.png',
        fallbackIcon: Icons.arrow_downward_outlined,
        onTap: () => _openQuickTransaction(TransactionType.income),
      ),
      FloatingAddMenuAction(
        label: 'Expense',
        assetPath: 'assets/icons/expense.png',
        fallbackIcon: Icons.arrow_upward_outlined,
        onTap: () => _openQuickTransaction(TransactionType.expense),
      ),
      FloatingAddMenuAction(
        label: 'Reports',
        assetPath: 'assets/icons/reports.png',
        fallbackIcon: Icons.bar_chart_outlined,
        onTap: () => _setIndex(4),
      ),
      FloatingAddMenuAction(
        label: 'Scan Receipt',
        subtitle: 'Camera/OCR coming soon',
        assetPath: 'assets/icons/scan_receipt.png',
        fallbackIcon: Icons.document_scanner_outlined,
        onTap: () => _openQuickTransaction(
          TransactionType.expense,
          highlightReceipt: true,
          noticeMessage:
              'Camera/OCR receipt scanning is not yet implemented. You can attach a sample receipt placeholder below.',
        ),
      ),
    ];

    return PopScope(
      canPop: !_isAddMenuOpen,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _isAddMenuOpen) {
          _closeAddMenu();
        }
      },
      child: Scaffold(
        body: Stack(
          children: [
            IndexedStack(index: _currentIndex, children: pages),
            Positioned.fill(
              child: FloatingAddMenuOverlay(
                isOpen: _isAddMenuOpen,
                actions: addMenuActions,
                onDismiss: _closeAddMenu,
              ),
            ),
            if (!keyboardVisible)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: FloatingBottomNavBar(
                  currentIndex: _currentIndex,
                  items: navItems,
                  isMenuOpen: _isAddMenuOpen,
                  onSelected: _setIndex,
                  onToggleMenu: _toggleAddMenu,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
