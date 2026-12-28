import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/widgets/app_selectors.dart';
import '../../../core/widgets/app_state_views.dart';
import '../models/reports_mock_data.dart';

enum ReportsViewState { standard, empty, loading, error }

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({
    super.key,
    required this.isDarkMode,
    required this.onToggleTheme,
    required this.hideAmounts,
    required this.onToggleHideAmounts,
    this.initialCurrency = AppCurrency.php,
    this.showStatePreview = false,
  });

  final bool isDarkMode;
  final VoidCallback onToggleTheme;
  final bool hideAmounts;
  final VoidCallback onToggleHideAmounts;
  final AppCurrency initialCurrency;
  final bool showStatePreview;

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  late AppCurrency _currency = widget.initialCurrency;
  int _selectedMonth = 12;
  int _selectedYear = 2026;
  ReportDateRange _dateRange = ReportDateRange.fullMonth;
  ReportsViewState _viewState = ReportsViewState.standard;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;
    final report = ReportsMockData.getReport(
      currency: _currency,
      month: _selectedMonth,
      year: _selectedYear,
      range: _dateRange,
    );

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
                            Text('Reports', style: textTheme.headlineMedium),
                            const SizedBox(height: 2),
                            Text(
                              '${_currency.code} financial analytics',
                              style: textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      _ReportHeaderBtn(
                        icon: widget.hideAmounts
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        tooltip: widget.hideAmounts
                            ? 'Reveal amounts'
                            : 'Hide amounts',
                        onPressed: widget.onToggleHideAmounts,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      _ReportHeaderBtn(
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
                        children: ReportsViewState.values.map((s) {
                          final label = switch (s) {
                            ReportsViewState.standard => 'Default',
                            ReportsViewState.empty => 'Empty',
                            ReportsViewState.loading => 'Loading',
                            ReportsViewState.error => 'Error',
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

                  // Currency Selector (PHP / USD kept strictly separate)
                  AppCurrencySelector(
                    label: 'Report Currency (kept separate)',
                    selected: _currency,
                    onChanged: (c) => setState(() => _currency = c),
                  ),
                  const SizedBox(height: AppSpacing.md),

                  // Month / Year & Date Range filters
                  Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: AppDropdownField<int>(
                          label: 'Month',
                          value: _selectedMonth,
                          items: List.generate(12, (idx) {
                            return DropdownMenuItem(
                              value: idx + 1,
                              child: Text(ReportsMockData.monthNames[idx]),
                            );
                          }),
                          onChanged: (v) {
                            if (v != null) setState(() => _selectedMonth = v);
                          },
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: AppDropdownField<int>(
                          label: 'Year',
                          value: _selectedYear,
                          items: const [2025, 2026]
                              .map(
                                (y) => DropdownMenuItem(
                                  value: y,
                                  child: Text('$y'),
                                ),
                              )
                              .toList(),
                          onChanged: (v) {
                            if (v != null) setState(() => _selectedYear = v);
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  AppDropdownField<ReportDateRange>(
                    label: 'Date Range',
                    value: _dateRange,
                    prefixIcon: Icons.date_range_outlined,
                    items: ReportDateRange.values
                        .map(
                          (r) => DropdownMenuItem(
                            value: r,
                            child: Text(r.label),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _dateRange = v);
                    },
                  ),
                  const SizedBox(height: AppSpacing.lg),

                  if (_viewState == ReportsViewState.loading)
                    const AppLoadingState(cardCount: 3)
                  else if (_viewState == ReportsViewState.error)
                    AppErrorState(
                      onRetry: () => setState(
                        () => _viewState = ReportsViewState.standard,
                      ),
                    )
                  else if (_viewState == ReportsViewState.empty ||
                      report == null)
                    AppEmptyState(
                      icon: Icons.bar_chart_outlined,
                      title: 'No report data for this period',
                      message:
                          'Try selecting December 2026 or November 2026, or add transactions for this month.',
                      actionLabel: 'View Dec 2026',
                      onAction: () => setState(() {
                        _selectedMonth = 12;
                        _selectedYear = 2026;
                        _viewState = ReportsViewState.standard;
                      }),
                    )
                  else ...[
                    // Income, Expense, Net Difference Overview Card
                    _OverviewTotalsCard(
                      report: report,
                      hideAmounts: widget.hideAmounts,
                    ),
                    const SizedBox(height: AppSpacing.md),

                    // Income vs Expenses Chart
                    _IncomeVsExpenseChartCard(
                      report: report,
                      hideAmounts: widget.hideAmounts,
                    ),
                    const SizedBox(height: AppSpacing.md),

                    // Spending Breakdown by Category
                    _CategoryBreakdownCard(
                      report: report,
                      hideAmounts: widget.hideAmounts,
                    ),
                    const SizedBox(height: AppSpacing.md),

                    // Monthly Expense Trends (6 months)
                    _MonthlyTrendsCard(
                      report: report,
                      hideAmounts: widget.hideAmounts,
                    ),
                    const SizedBox(height: AppSpacing.md),

                    // Monthly Comparison & Summary Insights
                    _MonthlyComparisonCard(
                      report: report,
                      hideAmounts: widget.hideAmounts,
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

class _OverviewTotalsCard extends StatelessWidget {
  const _OverviewTotalsCard({
    required this.report,
    required this.hideAmounts,
  });

  final CurrencyReportSnapshot report;
  final bool hideAmounts;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;
    final netPositive = report.netDifference >= 0;

    return Container(
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(AppRadii.card),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Period Summary (${report.currency.code})',
                  style: textTheme.titleLarge,
                ),
              ),
              Text(
                '${report.transactionCount} txns',
                style: textTheme.labelSmall,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: _MetricTile(
                  label: 'Income',
                  value: CurrencyFormatter.format(
                    report.incomeTotal,
                    report.currency,
                    masked: hideAmounts,
                  ),
                  color: colors.positive,
                  icon: Icons.arrow_downward_outlined,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _MetricTile(
                  label: 'Expenses',
                  value: CurrencyFormatter.format(
                    report.expenseTotal,
                    report.currency,
                    masked: hideAmounts,
                  ),
                  color: colors.negative,
                  icon: Icons.arrow_upward_outlined,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpacing.sm),
            decoration: BoxDecoration(
              color: colors.secondarySurface,
              borderRadius: BorderRadius.circular(AppRadii.input),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(
                      netPositive
                          ? Icons.trending_up_outlined
                          : Icons.trending_down_outlined,
                      size: 18,
                      color: netPositive ? colors.positive : colors.negative,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Text('Net Difference', style: textTheme.titleSmall),
                  ],
                ),
                Flexible(
                  child: Text(
                    CurrencyFormatter.format(
                      report.netDifference,
                      report.currency,
                      showSign: true,
                      masked: hideAmounts,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.figure(
                      context,
                      fontSize: 16,
                      color: netPositive ? colors.positive : colors.negative,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.label,
    required this.value,
    required this.color,
    required this.icon,
  });

  final String label;
  final String value;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: colors.secondarySurface,
        borderRadius: BorderRadius.circular(AppRadii.input),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 14, color: color),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.labelSmall,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.figure(
              context,
              fontSize: 16,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _IncomeVsExpenseChartCard extends StatelessWidget {
  const _IncomeVsExpenseChartCard({
    required this.report,
    required this.hideAmounts,
  });

  final CurrencyReportSnapshot report;
  final bool hideAmounts;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;
    final maxVal = math.max(report.incomeTotal, report.expenseTotal);
    final safeMax = maxVal <= 0 ? 1.0 : maxVal;

    return Container(
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(AppRadii.card),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Income vs Expenses', style: textTheme.titleLarge),
          const SizedBox(height: AppSpacing.xs),
          Row(
            children: [
              _LegendDot(color: colors.positive, label: 'Income'),
              const SizedBox(width: AppSpacing.md),
              _LegendDot(color: colors.secondaryAccent, label: 'Expenses'),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          _HorizontalComparisonBar(
            label: 'Income',
            amount: CurrencyFormatter.format(
              report.incomeTotal,
              report.currency,
              showDecimals: false,
              masked: hideAmounts,
            ),
            ratio: (report.incomeTotal / safeMax).clamp(0.0, 1.0),
            barColor: colors.positive,
          ),
          const SizedBox(height: AppSpacing.sm),
          _HorizontalComparisonBar(
            label: 'Expenses',
            amount: CurrencyFormatter.format(
              report.expenseTotal,
              report.currency,
              showDecimals: false,
              masked: hideAmounts,
            ),
            ratio: (report.expenseTotal / safeMax).clamp(0.0, 1.0),
            barColor: colors.secondaryAccent,
          ),
        ],
      ),
    );
  }
}

class _HorizontalComparisonBar extends StatelessWidget {
  const _HorizontalComparisonBar({
    required this.label,
    required this.amount,
    required this.ratio,
    required this.barColor,
  });

  final String label;
  final String amount;
  final double ratio;
  final Color barColor;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: textTheme.labelMedium),
            Text(amount, style: AppTypography.figure(context, fontSize: 13)),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadii.pill),
          child: LinearProgressIndicator(
            value: ratio,
            minHeight: 10,
            backgroundColor: colors.secondarySurface,
            valueColor: AlwaysStoppedAnimation<Color>(barColor),
          ),
        ),
      ],
    );
  }
}

class _CategoryBreakdownCard extends StatelessWidget {
  const _CategoryBreakdownCard({
    required this.report,
    required this.hideAmounts,
  });

  final CurrencyReportSnapshot report;
  final bool hideAmounts;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;
    final total = report.expenseTotal <= 0 ? 1.0 : report.expenseTotal;
    final highest = report.highestCategory;

    return Container(
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(AppRadii.card),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Spending by Category', style: textTheme.titleLarge),
          if (highest != null) ...[
            const SizedBox(height: 2),
            Text(
              'Highest: ${highest.category}',
              style: textTheme.bodySmall,
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          for (int i = 0; i < report.categoryBreakdown.length; i++) ...[
            Builder(
              builder: (context) {
                final item = report.categoryBreakdown[i];
                final pct = ((item.amount / total) * 100).round();
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            item.category,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.titleSmall,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Text(
                          '$pct% • ${CurrencyFormatter.format(item.amount, report.currency, showDecimals: false, masked: hideAmounts)}',
                          style: AppTypography.figure(
                            context,
                            fontSize: 13,
                            color: colors.secondaryText,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadii.pill),
                      child: LinearProgressIndicator(
                        value: (item.amount / total).clamp(0.0, 1.0),
                        minHeight: 8,
                        backgroundColor: colors.secondarySurface,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          i == 0 ? colors.secondaryAccent : colors.primaryAccent,
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
            if (i != report.categoryBreakdown.length - 1)
              const SizedBox(height: AppSpacing.md),
          ],
        ],
      ),
    );
  }
}

class _MonthlyTrendsCard extends StatelessWidget {
  const _MonthlyTrendsCard({
    required this.report,
    required this.hideAmounts,
  });

  final CurrencyReportSnapshot report;
  final bool hideAmounts;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;
    final maxExpense = report.monthlyTrends
        .map((e) => e.expense)
        .fold<double>(1.0, math.max);

    return Container(
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(AppRadii.card),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Monthly Expense Trend', style: textTheme.titleLarge),
          const SizedBox(height: 2),
          Text(
            '6-month expense pace (${report.currency.code})',
            style: textTheme.bodySmall,
          ),
          const SizedBox(height: AppSpacing.md),
          SizedBox(
            height: 140,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: report.monthlyTrends.map((point) {
                final ratio = (point.expense / maxExpense).clamp(0.08, 1.0);
                final isLatest = point == report.monthlyTrends.last;
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            CurrencyFormatter.format(
                              point.expense,
                              report.currency,
                              showDecimals: false,
                              masked: hideAmounts,
                            ),
                            style: AppTypography.figure(
                              context,
                              fontSize: 10,
                              color: colors.secondaryText,
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Expanded(
                          child: Align(
                            alignment: Alignment.bottomCenter,
                            child: FractionallySizedBox(
                              heightFactor: ratio,
                              widthFactor: 0.72,
                              child: Container(
                                decoration: BoxDecoration(
                                  color: isLatest
                                      ? colors.primaryAccent
                                      : colors.accentSoft,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          point.monthLabel,
                          style: textTheme.labelSmall?.copyWith(
                            color: isLatest
                                ? colors.primaryText
                                : colors.secondaryText,
                            fontWeight:
                                isLatest ? FontWeight.w600 : FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}

class _MonthlyComparisonCard extends StatelessWidget {
  const _MonthlyComparisonCard({
    required this.report,
    required this.hideAmounts,
  });

  final CurrencyReportSnapshot report;
  final bool hideAmounts;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;
    final expenseDiff = report.expenseTotal - report.previousExpenseTotal;
    final expenseDown = expenseDiff <= 0;

    return Container(
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(AppRadii.card),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Monthly Comparison & Summary', style: textTheme.titleLarge),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Icon(
                expenseDown
                    ? Icons.arrow_downward_outlined
                    : Icons.arrow_upward_outlined,
                size: 16,
                color: expenseDown ? colors.positive : colors.warning,
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  expenseDown
                      ? 'Expenses ${CurrencyFormatter.format(expenseDiff.abs(), report.currency, showDecimals: false, masked: hideAmounts)} lower than prior month'
                      : 'Expenses ${CurrencyFormatter.format(expenseDiff.abs(), report.currency, showDecimals: false, masked: hideAmounts)} higher than prior month',
                  style: textTheme.titleSmall?.copyWith(
                    color: expenseDown ? colors.positive : colors.warning,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(report.summaryNote, style: textTheme.bodyMedium),
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 6),
        Text(label, style: Theme.of(context).textTheme.labelSmall),
      ],
    );
  }
}

class _ReportHeaderBtn extends StatelessWidget {
  const _ReportHeaderBtn({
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
