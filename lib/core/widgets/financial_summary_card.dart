import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import '../utils/currency_formatter.dart';

/// Displays a single-currency financial summary (PHP or USD, never combined).
class FinancialSummaryCard extends StatelessWidget {
  const FinancialSummaryCard({
    super.key,
    required this.title,
    required this.phpAmount,
    required this.usdAmount,
    this.hideAmounts = false,
    this.subtitle,
    this.incomePhp,
    this.expensePhp,
    this.incomeUsd,
    this.expenseUsd,
    this.trailingAction,
  });

  final String title;
  final double phpAmount;
  final double usdAmount;
  final bool hideAmounts;
  final String? subtitle;
  final double? incomePhp;
  final double? expensePhp;
  final double? incomeUsd;
  final double? expenseUsd;
  final Widget? trailingAction;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;

    return Container(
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: textTheme.labelMedium),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(subtitle!, style: textTheme.labelSmall),
                    ],
                  ],
                ),
              ),
              if (trailingAction != null) trailingAction!,
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          // Separate PHP and USD blocks — never combined into one total.
          _CurrencyBalanceRow(
            currency: AppCurrency.php,
            amount: phpAmount,
            hideAmounts: hideAmounts,
            isPrimary: true,
          ),
          const SizedBox(height: AppSpacing.sm),
          Divider(color: colors.border, height: 1),
          const SizedBox(height: AppSpacing.sm),
          _CurrencyBalanceRow(
            currency: AppCurrency.usd,
            amount: usdAmount,
            hideAmounts: hideAmounts,
            isPrimary: false,
          ),
          if (incomePhp != null && expensePhp != null) ...[
            const SizedBox(height: AppSpacing.md),
            Container(
              padding: const EdgeInsets.all(AppSpacing.sm),
              decoration: BoxDecoration(
                color: colors.secondarySurface,
                borderRadius: BorderRadius.circular(AppRadii.input),
              ),
              child: Column(
                children: [
                  _IncomeExpenseRow(
                    label: 'This Month (PHP)',
                    income: incomePhp!,
                    expense: expensePhp!,
                    currency: AppCurrency.php,
                    hideAmounts: hideAmounts,
                  ),
                  if (incomeUsd != null && expenseUsd != null) ...[
                    const SizedBox(height: AppSpacing.xs),
                    Divider(color: colors.border, height: 1),
                    const SizedBox(height: AppSpacing.xs),
                    _IncomeExpenseRow(
                      label: 'This Month (USD)',
                      income: incomeUsd!,
                      expense: expenseUsd!,
                      currency: AppCurrency.usd,
                      hideAmounts: hideAmounts,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _CurrencyBalanceRow extends StatelessWidget {
  const _CurrencyBalanceRow({
    required this.currency,
    required this.amount,
    required this.hideAmounts,
    required this.isPrimary,
  });

  final AppCurrency currency;
  final double amount;
  final bool hideAmounts;
  final bool isPrimary;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xs,
            vertical: AppSpacing.xxs,
          ),
          decoration: BoxDecoration(
            color: isPrimary ? colors.accentSoft : colors.sand,
            borderRadius: BorderRadius.circular(AppSpacing.xs),
          ),
          child: Text(
            currency.code,
            style: textTheme.labelSmall?.copyWith(
              color: isPrimary ? colors.primaryAccent : colors.secondaryAccent,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(
            CurrencyFormatter.format(amount, currency, masked: hideAmounts),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.figure(
              context,
              fontSize: isPrimary ? 30 : 22,
              fontWeight: FontWeight.w600,
              color: colors.primaryText,
            ),
          ),
        ),
      ],
    );
  }
}

class _IncomeExpenseRow extends StatelessWidget {
  const _IncomeExpenseRow({
    required this.label,
    required this.income,
    required this.expense,
    required this.currency,
    required this.hideAmounts,
  });

  final String label;
  final double income;
  final double expense;
  final AppCurrency currency;
  final bool hideAmounts;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: textTheme.labelSmall),
        const SizedBox(height: AppSpacing.xxs),
        Row(
          children: [
            Expanded(
              child: Row(
                children: [
                  Icon(
                    Icons.arrow_downward_outlined,
                    size: 14,
                    color: colors.positive,
                  ),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      'In ${CurrencyFormatter.format(income, currency, masked: hideAmounts)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.figure(
                        context,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: colors.positive,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Icon(
                    Icons.arrow_upward_outlined,
                    size: 14,
                    color: colors.negative,
                  ),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      'Out ${CurrencyFormatter.format(expense, currency, masked: hideAmounts)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.figure(
                        context,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: colors.negative,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}
