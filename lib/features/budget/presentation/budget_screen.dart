import 'package:flutter/material.dart';

import '../../../app/widgets/floating_bottom_nav.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_dialogs.dart';
import '../../../core/widgets/app_header_actions.dart';
import '../../../core/widgets/app_selectors.dart';
import '../../../core/widgets/app_state_views.dart';
import '../../../core/widgets/budget_progress_bar.dart';
import '../../../core/widgets/transaction_list_item.dart';
import '../../transactions/models/transaction_models.dart';
import '../models/budget_models.dart';
import 'widgets/budget_form_sheet.dart';

enum BudgetViewState { standard, empty, loading, error }

class BudgetScreen extends StatefulWidget {
  const BudgetScreen({
    super.key,
    this.isDarkMode = false,
    this.onToggleTheme,
    this.onOpenSettings,
    this.hideAmounts = false,
    this.onToggleHideAmounts,
    this.showStatePreview = false,
  });

  final bool isDarkMode;
  final VoidCallback? onToggleTheme;
  final VoidCallback? onOpenSettings;
  final bool hideAmounts;
  final VoidCallback? onToggleHideAmounts;
  final bool showStatePreview;

  @override
  State<BudgetScreen> createState() => _BudgetScreenState();
}

class _BudgetScreenState extends State<BudgetScreen> {
  final List<BudgetRecord> _budgets = List.of(BudgetMockData.initial);
  BudgetViewState _viewState = BudgetViewState.standard;
  int _selectedMonth = 12;
  int _selectedYear = 2026;
  bool _localHideAmounts = false;

  bool get _hideAmounts =>
      widget.onToggleHideAmounts != null ? widget.hideAmounts : _localHideAmounts;

  void _toggleHideAmounts() {
    if (widget.onToggleHideAmounts != null) {
      widget.onToggleHideAmounts!();
    } else {
      setState(() => _localHideAmounts = !_localHideAmounts);
    }
  }

  List<BudgetRecord> get _monthBudgets => _budgets
      .where((b) => b.month == _selectedMonth && b.year == _selectedYear)
      .toList();

  double _allocated(AppCurrency currency) => _monthBudgets
      .where((b) => b.currency == currency)
      .fold(0.0, (s, b) => s + b.monthlyLimit);

  double _spent(AppCurrency currency) => _monthBudgets
      .where((b) => b.currency == currency)
      .fold(0.0, (s, b) => s + b.spent);

  Future<void> _openBudgetForm({BudgetRecord? existing}) {
    return BudgetFormSheet.show(
      context,
      existing: existing,
      initialMonth: _selectedMonth,
      initialYear: _selectedYear,
      onSave: (updated) {
        setState(() {
          if (existing == null) {
            _budgets.add(updated);
          } else {
            final idx = _budgets.indexWhere((b) => b.id == existing.id);
            if (idx != -1) _budgets[idx] = updated;
          }
          _selectedMonth = updated.month;
          _selectedYear = updated.year;
          _viewState = BudgetViewState.standard;
        });
        AppNotifications.showSuccess(
          context,
          existing == null ? 'Budget created' : 'Budget updated',
        );
      },
      onDelete: existing == null
          ? null
          : () async {
              setState(() {
                _budgets.removeWhere((b) => b.id == existing.id);
              });
              AppNotifications.showSuccess(context, 'Budget deleted');
            },
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;
    final items = _monthBudgets;

    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: AppSpacing.pagePadding,
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  // Header
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Budget', style: textTheme.headlineMedium),
                            const SizedBox(height: 2),
                            Text(
                              'Monthly limits in PHP & USD',
                              style: textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      AppHeaderActions(
                        hideAmounts: _hideAmounts,
                        onToggleHideAmounts: _toggleHideAmounts,
                        onOpenSettings: widget.onOpenSettings,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),

                  if (widget.showStatePreview) ...[
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: BudgetViewState.values.map((s) {
                          final label = switch (s) {
                            BudgetViewState.standard => 'Default',
                            BudgetViewState.empty => 'Empty',
                            BudgetViewState.loading => 'Loading',
                            BudgetViewState.error => 'Error',
                          };
                          final selected = s == _viewState;
                          return Padding(
                            padding: const EdgeInsets.only(right: AppSpacing.xs),
                            child: ChoiceChip(
                              label: Text(label),
                              selected: selected,
                              onSelected: (_) => setState(() => _viewState = s),
                              showCheckmark: false,
                              backgroundColor: colors.surface,
                              selectedColor: colors.accentSoft,
                              side: BorderSide(
                                color: selected
                                    ? colors.primaryAccent
                                    : colors.border,
                              ),
                              labelStyle: textTheme.labelSmall?.copyWith(
                                color: selected
                                    ? colors.primaryAccent
                                    : colors.secondaryText,
                                fontWeight:
                                    selected ? FontWeight.w600 : FontWeight.w500,
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],

                  if (_viewState == BudgetViewState.loading)
                    const AppLoadingState(cardCount: 3)
                  else if (_viewState == BudgetViewState.error)
                    AppErrorState(
                      onRetry: () =>
                          setState(() => _viewState = BudgetViewState.standard),
                    )
                  else if (_viewState == BudgetViewState.empty || items.isEmpty)
                    Column(
                      children: [
                        _MonthSelectorRow(
                          month: _selectedMonth,
                          year: _selectedYear,
                          onMonthChanged: (m) =>
                              setState(() => _selectedMonth = m),
                          onYearChanged: (y) =>
                              setState(() => _selectedYear = y),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        AppEmptyState(
                          icon: Icons.pie_chart_outline,
                          title: 'No budgets for this month',
                          message:
                              'Set monthly category limits in PHP or USD to track your spending pace.',
                          actionLabel: 'Add Budget',
                          onAction: () => _openBudgetForm(),
                        ),
                      ],
                    )
                  else ...[
                    _MonthSelectorRow(
                      month: _selectedMonth,
                      year: _selectedYear,
                      onMonthChanged: (m) =>
                          setState(() => _selectedMonth = m),
                      onYearChanged: (y) =>
                          setState(() => _selectedYear = y),
                    ),
                    const SizedBox(height: AppSpacing.md),

                    // Monthly Budget Overview (PHP & USD separate)
                    Container(
                      padding: AppSpacing.cardPadding,
                      decoration: BoxDecoration(
                        color: colors.surface,
                        borderRadius: BorderRadius.circular(AppRadii.card),
                        border: Border.all(color: colors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Monthly Budget Overview',
                            style: textTheme.titleLarge,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'PHP and USD allocations are calculated separately',
                            style: textTheme.bodySmall,
                          ),
                          const SizedBox(height: AppSpacing.md),
                          _CurrencyBudgetOverviewBlock(
                            currency: AppCurrency.php,
                            allocated: _allocated(AppCurrency.php),
                            spent: _spent(AppCurrency.php),
                            hideAmounts: _hideAmounts,
                          ),
                          const SizedBox(height: AppSpacing.md),
                          Divider(color: colors.border, height: 1),
                          const SizedBox(height: AppSpacing.md),
                          _CurrencyBudgetOverviewBlock(
                            currency: AppCurrency.usd,
                            allocated: _allocated(AppCurrency.usd),
                            spent: _spent(AppCurrency.usd),
                            hideAmounts: _hideAmounts,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),

                    AppPrimaryButton(
                      label: 'Add Budget',
                      icon: Icons.add_outlined,
                      onPressed: () => _openBudgetForm(),
                    ),
                    const SizedBox(height: AppSpacing.xl),

                    Text('Category Budgets', style: textTheme.titleLarge),
                    const SizedBox(height: AppSpacing.sm),

                    for (final budget in items) ...[
                      InkWell(
                        onTap: () => _openBudgetForm(existing: budget),
                        borderRadius: BorderRadius.circular(AppRadii.card),
                        child: Container(
                          padding: AppSpacing.cardPadding,
                          decoration: BoxDecoration(
                            color: colors.surface,
                            borderRadius: BorderRadius.circular(AppRadii.card),
                            border: Border.all(
                              color: budget.isExceeded
                                  ? colors.negative.withValues(alpha: 0.45)
                                  : colors.border,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      budget.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: textTheme.titleMedium,
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.xs),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: AppSpacing.xs,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: colors.secondarySurface,
                                      borderRadius: BorderRadius.circular(
                                        AppSpacing.xs,
                                      ),
                                    ),
                                    child: Text(
                                      budget.currency.code,
                                      style: textTheme.labelSmall,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              BudgetProgressBar(
                                categoryName: budget.category,
                                spent: budget.spent,
                                limit: budget.monthlyLimit,
                                currency: budget.currency,
                                svgAssetPath: TransactionCategories.svgAssetFor(
                                  budget.category,
                                  TransactionType.expense,
                                ),
                                fallbackIcon: TransactionCategories.iconFor(
                                  budget.category,
                                  TransactionType.expense,
                                ),
                                showProgressBar: false,
                                hideAmounts: _hideAmounts,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                    ],
                    const SizedBox(height: AppSpacing.xl),
                    if (MediaQuery.sizeOf(context).width < 720)
                      const SizedBox(height: kFloatingNavScrollClearance),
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

class _MonthSelectorRow extends StatelessWidget {
  const _MonthSelectorRow({
    required this.month,
    required this.year,
    required this.onMonthChanged,
    required this.onYearChanged,
  });

  final int month;
  final int year;
  final ValueChanged<int> onMonthChanged;
  final ValueChanged<int> onYearChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          flex: 2,
          child: AppDropdownField<int>(
            value: month,
            items: List.generate(12, (idx) {
              return DropdownMenuItem(
                value: idx + 1,
                child: Text(BudgetMockData.monthNames[idx]),
              );
            }),
            onChanged: (v) {
              if (v != null) onMonthChanged(v);
            },
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: AppDropdownField<int>(
            value: year,
            items: const [2025, 2026, 2027]
                .map((y) => DropdownMenuItem(value: y, child: Text('$y')))
                .toList(),
            onChanged: (v) {
              if (v != null) onYearChanged(v);
            },
          ),
        ),
      ],
    );
  }
}

class _CurrencyBudgetOverviewBlock extends StatelessWidget {
  const _CurrencyBudgetOverviewBlock({
    required this.currency,
    required this.allocated,
    required this.spent,
    required this.hideAmounts,
  });

  final AppCurrency currency;
  final double allocated;
  final double spent;
  final bool hideAmounts;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;
    final remaining = allocated - spent;
    final isExceeded = remaining < 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.xs,
                vertical: AppSpacing.xxs,
              ),
              decoration: BoxDecoration(
                color: currency == AppCurrency.php
                    ? colors.accentSoft
                    : colors.sand,
                borderRadius: BorderRadius.circular(AppSpacing.xs),
              ),
              child: Text(
                currency.code,
                style: textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: currency == AppCurrency.php
                      ? colors.primaryAccent
                      : colors.secondaryAccent,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                'Allocated ${CurrencyFormatter.format(allocated, currency, showDecimals: false, masked: hideAmounts)}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.figure(context, fontSize: 15),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        Row(
          children: [
            Expanded(
              child: Text(
                'Spent ${CurrencyFormatter.format(spent, currency, showDecimals: false, masked: hideAmounts)}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.figure(
                  context,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: colors.secondaryText,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            Flexible(
              child: Text(
                isExceeded
                    ? 'Over ${CurrencyFormatter.format(remaining.abs(), currency, showDecimals: false, masked: hideAmounts)}'
                    : 'Left ${CurrencyFormatter.format(remaining, currency, showDecimals: false, masked: hideAmounts)}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.end,
                style: AppTypography.figure(
                  context,
                  fontSize: 13,
                  color: isExceeded ? colors.negative : colors.positive,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
