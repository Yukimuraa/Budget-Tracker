import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_dialogs.dart';
import '../../../core/widgets/app_selectors.dart';
import '../../../core/widgets/app_state_views.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/budget_progress_bar.dart';
import '../models/budget_models.dart';

enum BudgetViewState { standard, empty, loading, error }

class BudgetScreen extends StatefulWidget {
  const BudgetScreen({
    super.key,
    required this.isDarkMode,
    required this.onToggleTheme,
    this.hideAmounts = false,
    this.onToggleHideAmounts,
    this.showStatePreview = false,
  });

  final bool isDarkMode;
  final VoidCallback onToggleTheme;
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

  Future<void> _openBudgetForm({BudgetRecord? existing}) async {
    final formKey = GlobalKey<FormState>();
    AppCurrency currency = existing?.currency ?? AppCurrency.php;
    String category = existing?.category ?? BudgetMockData.categories.first;
    int month = existing?.month ?? _selectedMonth;
    int year = existing?.year ?? _selectedYear;

    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final limitCtrl = TextEditingController(
      text: existing != null ? existing.monthlyLimit.toStringAsFixed(0) : '',
    );

    await AppBottomSheet.show<void>(
      context,
      title: existing == null ? 'Add Budget' : 'Edit Budget',
      child: StatefulBuilder(
        builder: (sheetCtx, setSheetState) {
          return Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  AppTextField(
                    controller: nameCtrl,
                    label: 'Budget Name',
                    hintText: 'e.g., Home Groceries',
                    prefixIcon: Icons.label_outline,
                    validator: (val) {
                      if (val == null || val.trim().isEmpty) {
                        return 'Please enter a budget name';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppCurrencySelector(
                    label: 'Currency',
                    selected: currency,
                    onChanged: (c) => setSheetState(() => currency = c),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppTextField(
                    controller: limitCtrl,
                    label: 'Monthly Limit (${currency.code})',
                    hintText: '0.00',
                    prefixIcon: Icons.payments_outlined,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    validator: (val) {
                      final parsed = double.tryParse(
                        (val ?? '').replaceAll(',', '').trim(),
                      );
                      if (parsed == null || parsed <= 0) {
                        return 'Enter a monthly limit greater than 0';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppDropdownField<String>(
                    label: 'Category',
                    value: category,
                    prefixIcon: Icons.category_outlined,
                    items: BudgetMockData.categories
                        .map(
                          (c) => DropdownMenuItem(value: c, child: Text(c)),
                        )
                        .toList(),
                    onChanged: (val) {
                      if (val != null) setSheetState(() => category = val);
                    },
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    children: [
                      Expanded(
                        child: AppDropdownField<int>(
                          label: 'Month',
                          value: month,
                          items: List.generate(12, (idx) {
                            final m = idx + 1;
                            return DropdownMenuItem(
                              value: m,
                              child: Text(BudgetMockData.monthNames[idx]),
                            );
                          }),
                          onChanged: (val) {
                            if (val != null) setSheetState(() => month = val);
                          },
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: AppDropdownField<int>(
                          label: 'Year',
                          value: year,
                          items: const [2025, 2026, 2027]
                              .map(
                                (y) => DropdownMenuItem(
                                  value: y,
                                  child: Text('$y'),
                                ),
                              )
                              .toList(),
                          onChanged: (val) {
                            if (val != null) setSheetState(() => year = val);
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AppPrimaryButton(
                    label: existing == null ? 'Save Budget' : 'Update Budget',
                    icon: Icons.check_outlined,
                    onPressed: () {
                      if (!(formKey.currentState?.validate() ?? false)) return;
                      final limit = double.parse(
                        limitCtrl.text.replaceAll(',', '').trim(),
                      );
                      final updated = BudgetRecord(
                        id: existing?.id ??
                            'b-${DateTime.now().millisecondsSinceEpoch}',
                        name: nameCtrl.text.trim(),
                        category: category,
                        currency: currency,
                        monthlyLimit: limit,
                        spent: existing?.spent ?? 0,
                        month: month,
                        year: year,
                      );
                      setState(() {
                        if (existing == null) {
                          _budgets.add(updated);
                        } else {
                          final idx =
                              _budgets.indexWhere((b) => b.id == existing.id);
                          if (idx != -1) _budgets[idx] = updated;
                        }
                        _selectedMonth = month;
                        _selectedYear = year;
                        _viewState = BudgetViewState.standard;
                      });
                      Navigator.of(sheetCtx).pop();
                      AppNotifications.showSuccess(
                        context,
                        existing == null ? 'Budget created' : 'Budget updated',
                      );
                    },
                  ),
                  if (existing != null) ...[
                    const SizedBox(height: AppSpacing.sm),
                    AppSecondaryButton(
                      label: 'Delete Budget',
                      icon: Icons.delete_outline,
                      onPressed: () async {
                        final confirmed = await AppConfirmDialog.show(
                          sheetCtx,
                          title: 'Delete budget?',
                          message:
                              'Remove "${existing.name}" for ${BudgetMockData.monthNames[existing.month - 1]} ${existing.year}?',
                          confirmLabel: 'Delete',
                          isDestructive: true,
                        );
                        if (!confirmed || !mounted) return;
                        setState(() {
                          _budgets.removeWhere((b) => b.id == existing.id);
                        });
                        if (sheetCtx.mounted) Navigator.of(sheetCtx).pop();
                        AppNotifications.showSuccess(context, 'Budget deleted');
                      },
                    ),
                  ],
                ],
              ),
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
                      _HeaderAction(
                        icon: _hideAmounts
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        tooltip:
                            _hideAmounts ? 'Reveal amounts' : 'Hide amounts',
                        onPressed: _toggleHideAmounts,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      _HeaderAction(
                        icon: widget.isDarkMode
                            ? Icons.light_mode_outlined
                            : Icons.dark_mode_outlined,
                        tooltip: 'Toggle theme',
                        onPressed: widget.onToggleTheme,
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
                                hideAmounts: _hideAmounts,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                    ],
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

class _HeaderAction extends StatelessWidget {
  const _HeaderAction({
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
        side: BorderSide(color: colors.border),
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
