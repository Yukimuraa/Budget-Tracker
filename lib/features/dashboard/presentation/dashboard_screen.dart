import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_dialogs.dart';
import '../../../core/widgets/app_selectors.dart';
import '../../../core/widgets/app_state_views.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/budget_progress_bar.dart';
import '../../../core/widgets/debt_card.dart';
import '../../../core/widgets/transaction_list_item.dart';
import '../models/dashboard_mock_data.dart';
import 'widgets/safe_to_spend_card.dart';

enum DashboardViewState { standard, empty, loading, error, longContent }

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({
    super.key,
    required this.isDarkMode,
    required this.onToggleTheme,
    required this.onNavigateTab,
    this.hideAmounts = false,
    this.onToggleHideAmounts,
    this.showStatePreview = false,
    this.safeToSpendCardColor,
  });

  final bool isDarkMode;
  final VoidCallback onToggleTheme;
  final ValueChanged<int> onNavigateTab;
  final bool hideAmounts;
  final VoidCallback? onToggleHideAmounts;
  final bool showStatePreview;
  final Color? safeToSpendCardColor;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  bool _localHideAmounts = false;
  DashboardViewState _viewState = DashboardViewState.standard;
  AppCurrency _heroCurrency = AppCurrency.php;

  bool get _hideAmounts =>
      widget.onToggleHideAmounts != null ? widget.hideAmounts : _localHideAmounts;

  void _toggleHideAmounts() {
    if (widget.onToggleHideAmounts != null) {
      widget.onToggleHideAmounts!();
    } else {
      setState(() => _localHideAmounts = !_localHideAmounts);
    }
  }

  void _openQuickAddSheet() {
    AppCurrency selectedCurrency = AppCurrency.php;
    TransactionType selectedType = TransactionType.expense;
    DateTime selectedDate = DateTime(2026, 12, 6);
    final amountController = TextEditingController();
    final descController = TextEditingController();

    AppBottomSheet.show<void>(
      context,
      title: 'Quick Add Transaction',
      child: StatefulBuilder(
        builder: (sheetContext, setSheetState) {
          final colors = sheetContext.appColors;
          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _TypeToggleChip(
                        label: 'Expense',
                        icon: Icons.arrow_upward_outlined,
                        selected: selectedType == TransactionType.expense,
                        onTap: () => setSheetState(
                          () => selectedType = TransactionType.expense,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: _TypeToggleChip(
                        label: 'Income',
                        icon: Icons.arrow_downward_outlined,
                        selected: selectedType == TransactionType.income,
                        onTap: () => setSheetState(
                          () => selectedType = TransactionType.income,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                AppCurrencySelector(
                  label: 'Currency (kept separate)',
                  selected: selectedCurrency,
                  onChanged: (val) =>
                      setSheetState(() => selectedCurrency = val),
                ),
                const SizedBox(height: AppSpacing.md),
                AppTextField(
                  controller: amountController,
                  label: 'Amount (${selectedCurrency.code})',
                  hintText: '0.00',
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  prefixIcon: Icons.payments_outlined,
                ),
                const SizedBox(height: AppSpacing.md),
                AppTextField(
                  controller: descController,
                  label: 'Description',
                  hintText: 'e.g., Groceries, Salary, Coffee',
                  prefixIcon: Icons.edit_note_outlined,
                ),
                const SizedBox(height: AppSpacing.md),
                AppDatePickerField(
                  selectedDate: selectedDate,
                  onDateSelected: (d) =>
                      setSheetState(() => selectedDate = d),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Demo preview only — no records are persisted in Phase 0.',
                  style: Theme.of(sheetContext).textTheme.labelSmall?.copyWith(
                    color: colors.secondaryText,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                AppPrimaryButton(
                  label: 'Save Transaction',
                  icon: Icons.check_outlined,
                  onPressed: () {
                    Navigator.of(sheetContext).pop();
                    AppNotifications.showSuccess(
                      context,
                      'Sample transaction recorded (${selectedCurrency.code})',
                    );
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;
    final today = DateTime(2026, 12, 6);

    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: AppSpacing.pagePadding,
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  // Header: Greeting, date, privacy toggle, theme toggle
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Good afternoon, Alex',
                              style: textTheme.headlineMedium,
                            ),
                            const SizedBox(height: AppSpacing.xxs),
                            Text(
                              DateFormatter.fullDate(today),
                              style: textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      _HeaderIconButton(
                        icon: _hideAmounts
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        tooltip:
                            _hideAmounts ? 'Reveal amounts' : 'Hide amounts',
                        onPressed: _toggleHideAmounts,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      _HeaderIconButton(
                        icon: widget.isDarkMode
                            ? Icons.light_mode_outlined
                            : Icons.dark_mode_outlined,
                        tooltip: widget.isDarkMode
                            ? 'Switch to light theme'
                            : 'Switch to dark theme',
                        onPressed: widget.onToggleTheme,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),

                  if (widget.showStatePreview) ...[
                    _StatePreviewStrip(
                      selected: _viewState,
                      onChanged: (s) => setState(() => _viewState = s),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                  ] else
                    const SizedBox(height: AppSpacing.md),

                  if (_viewState == DashboardViewState.loading)
                    const AppLoadingState(cardCount: 3)
                  else if (_viewState == DashboardViewState.error)
                    AppErrorState(
                      onRetry: () => setState(
                        () => _viewState = DashboardViewState.standard,
                      ),
                    )
                  else if (_viewState == DashboardViewState.empty)
                    AppEmptyState(
                      icon: Icons.account_balance_wallet_outlined,
                      title: 'Your financial notebook is ready',
                      message:
                          'Add your first income, expense, or monthly budget in PHP or USD to see your overview here.',
                      actionLabel: 'Quick add transaction',
                      onAction: _openQuickAddSheet,
                    )
                  else ...[
                    // Safe to Spend Editorial Hero Card (PHP & USD kept separate)
                    SafeToSpendCard(
                      currency: _heroCurrency,
                      surfaceColor: widget.safeToSpendCardColor,
                      wholeAmount: _heroCurrency == AppCurrency.php
                          ? DashboardMockData.safeToSpendPhpWhole
                          : DashboardMockData.safeToSpendUsdWhole,
                      cents: _heroCurrency == AppCurrency.php
                          ? DashboardMockData.safeToSpendPhpCents
                          : DashboardMockData.safeToSpendUsdCents,
                      description:
                          'Preview estimate after upcoming bills & set-aside goals',
                      statusLabel: 'PREVIEW',
                      currentDate: today,
                      billsDue: _heroCurrency == AppCurrency.php
                          ? DashboardMockData.billsDuePhp
                          : DashboardMockData.billsDueUsd,
                      unassignedAmount: _heroCurrency == AppCurrency.php
                          ? DashboardMockData.unassignedPhp
                          : DashboardMockData.unassignedUsd,
                      setAsideAmount: _heroCurrency == AppCurrency.php
                          ? DashboardMockData.setAsidePhp
                          : DashboardMockData.setAsideUsd,
                      hideAmounts: _hideAmounts,
                      onCurrencyChanged: (c) =>
                          setState(() => _heroCurrency = c),
                      onToggleHideAmounts: _toggleHideAmounts,
                    ),
                    const SizedBox(height: AppSpacing.md),

                    // Quick-Add Transaction Action
                    AppPrimaryButton(
                      label: 'Quick Add Transaction',
                      icon: Icons.add_outlined,
                      onPressed: _openQuickAddSheet,
                    ),
                    const SizedBox(height: AppSpacing.xl),

                    // Monthly Budget Overview
                    _SectionHeader(
                      title: 'Monthly Budget Overview',
                      actionLabel: 'See all',
                      onAction: () => widget.onNavigateTab(2),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Container(
                      padding: AppSpacing.cardPadding,
                      decoration: BoxDecoration(
                        color: colors.surface,
                        borderRadius: BorderRadius.circular(AppRadii.card),
                        border: Border.all(
                          color: colors.border,
                          width: AppSizes.borderWidth,
                        ),
                      ),
                      child: Column(
                        children: [
                          for (int i = 0;
                              i < DashboardMockData.budgets.length;
                              i++) ...[
                            BudgetProgressBar(
                              categoryName:
                                  DashboardMockData.budgets[i].categoryName,
                              spent: DashboardMockData.budgets[i].spent,
                              limit: DashboardMockData.budgets[i].limit,
                              currency: DashboardMockData.budgets[i].currency,
                              hideAmounts: _hideAmounts,
                            ),
                            if (i != DashboardMockData.budgets.length - 1) ...[
                              const SizedBox(height: AppSpacing.md),
                              Divider(color: colors.border, height: 1),
                              const SizedBox(height: AppSpacing.md),
                            ],
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),

                    // Upcoming Debt Payments (Utang List)
                    _SectionHeader(
                      title: 'Upcoming Debt Payments',
                      actionLabel: 'Utang List',
                      onAction: () => widget.onNavigateTab(3),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    for (int i = 0;
                        i < DashboardMockData.upcomingDebts.length;
                        i++) ...[
                      DebtCard(
                        creditorName:
                            DashboardMockData.upcomingDebts[i].creditorName,
                        category: DashboardMockData.upcomingDebts[i].category,
                        originalAmount:
                            DashboardMockData.upcomingDebts[i].originalAmount,
                        paidAmount:
                            DashboardMockData.upcomingDebts[i].paidAmount,
                        currency: DashboardMockData.upcomingDebts[i].currency,
                        dueDate: DashboardMockData.upcomingDebts[i].dueDate,
                        status: DashboardMockData.upcomingDebts[i].status,
                        hideAmounts: _hideAmounts,
                        onTap: () => widget.onNavigateTab(3),
                      ),
                      if (i != DashboardMockData.upcomingDebts.length - 1)
                        const SizedBox(height: AppSpacing.sm),
                    ],
                    const SizedBox(height: AppSpacing.xl),

                    // Recent Transactions
                    _SectionHeader(
                      title: 'Recent Transactions',
                      actionLabel: 'View all',
                      onAction: () => widget.onNavigateTab(1),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Builder(
                      builder: (context) {
                        final items =
                            _viewState == DashboardViewState.longContent
                                ? DashboardMockData.longContentTransactions
                                : DashboardMockData.recentTransactions;
                        return Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md,
                            vertical: AppSpacing.xs,
                          ),
                          decoration: BoxDecoration(
                            color: colors.surface,
                            borderRadius: BorderRadius.circular(AppRadii.card),
                            border: Border.all(
                              color: colors.border,
                              width: AppSizes.borderWidth,
                            ),
                          ),
                          child: Column(
                            children: [
                              for (int i = 0; i < items.length; i++) ...[
                                TransactionListItem(
                                  title: items[i].title,
                                  category: items[i].category,
                                  date: items[i].date,
                                  amount: items[i].amount,
                                  currency: items[i].currency,
                                  type: items[i].type,
                                  icon: items[i].icon,
                                  hasReceipt: items[i].hasReceipt,
                                  hideAmount: _hideAmounts,
                                  onTap: () => widget.onNavigateTab(1),
                                ),
                                if (i != items.length - 1)
                                  Divider(color: colors.border, height: 1),
                              ],
                            ],
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: AppSpacing.xl),
                  ],
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeaderIconButton extends StatelessWidget {
  const _HeaderIconButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Material(
      color: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.button),
        side: BorderSide(color: colors.border, width: AppSizes.borderWidth),
      ),
      child: IconButton(
        onPressed: onPressed,
        tooltip: tooltip,
        constraints: const BoxConstraints(
          minWidth: AppSizes.minTouchTarget,
          minHeight: AppSizes.minTouchTarget,
        ),
        icon: Icon(icon, size: AppSizes.iconMd, color: colors.primaryText),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    required this.actionLabel,
    required this.onAction,
  });

  final String title;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;
    return Row(
      children: [
        Expanded(
          child: Text(title, style: textTheme.titleLarge),
        ),
        TextButton(
          onPressed: onAction,
          style: TextButton.styleFrom(
            minimumSize: const Size(0, AppSizes.minTouchTarget),
            foregroundColor: colors.primaryAccent,
          ),
          child: Text(
            actionLabel,
            style: textTheme.labelMedium?.copyWith(
              color: colors.primaryAccent,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

class _StatePreviewStrip extends StatelessWidget {
  const _StatePreviewStrip({
    required this.selected,
    required this.onChanged,
  });

  final DashboardViewState selected;
  final ValueChanged<DashboardViewState> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final labels = {
      DashboardViewState.standard: 'Default',
      DashboardViewState.empty: 'Empty',
      DashboardViewState.loading: 'Loading',
      DashboardViewState.error: 'Error',
      DashboardViewState.longContent: 'Long',
    };

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: DashboardViewState.values.map((state) {
          final isSelected = state == selected;
          return Padding(
            padding: const EdgeInsets.only(right: AppSpacing.xs),
            child: ChoiceChip(
              label: Text(labels[state]!),
              selected: isSelected,
              onSelected: (_) => onChanged(state),
              showCheckmark: false,
              backgroundColor: colors.secondarySurface,
              selectedColor: colors.accentSoft,
              side: BorderSide(
                color: isSelected ? colors.primaryAccent : colors.border,
              ),
              labelStyle: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: isSelected ? colors.primaryAccent : colors.secondaryText,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _TypeToggleChip extends StatelessWidget {
  const _TypeToggleChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadii.button),
      child: Container(
        height: AppSizes.minTouchTarget,
        decoration: BoxDecoration(
          color: selected ? colors.accentSoft : colors.secondarySurface,
          borderRadius: BorderRadius.circular(AppRadii.button),
          border: Border.all(
            color: selected ? colors.primaryAccent : colors.border,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 16,
              color: selected ? colors.primaryAccent : colors.secondaryText,
            ),
            const SizedBox(width: AppSpacing.xs),
            Text(
              label,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                fontSize: 14,
                color: selected ? colors.primaryAccent : colors.secondaryText,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
