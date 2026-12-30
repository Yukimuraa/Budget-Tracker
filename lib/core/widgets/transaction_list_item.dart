import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import '../utils/currency_formatter.dart';
import '../utils/date_formatter.dart';
import 'category_icon.dart';

enum TransactionType { income, expense }

class TransactionListItem extends StatelessWidget {
  const TransactionListItem({
    super.key,
    required this.title,
    required this.category,
    required this.date,
    required this.amount,
    required this.currency,
    required this.type,
    required this.icon,
    this.svgAssetPath,
    this.hideAmount = false,
    this.hasReceipt = false,
    this.onTap,
  });

  final String title;
  final String category;
  final DateTime date;
  final double amount;
  final AppCurrency currency;
  final TransactionType type;
  final IconData icon;
  final String? svgAssetPath;
  final bool hideAmount;
  final bool hasReceipt;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;
    final isIncome = type == TransactionType.income;
    final amountColor = isIncome ? colors.positive : colors.primaryText;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadii.input),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSizes.minTouchTarget),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            vertical: AppSpacing.sm,
            horizontal: AppSpacing.xxs,
          ),
          child: Row(
          children: [
            CategoryIconBadge(
              icon: icon,
              svgAssetPath: svgAssetPath,
              tone: isIncome ? CategoryTone.positive : CategoryTone.neutral,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.titleSmall,
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          '$category • ${DateFormatter.dayMonth(date)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodySmall,
                        ),
                      ),
                      if (hasReceipt) ...[
                        const SizedBox(width: AppSpacing.xs),
                        Icon(
                          Icons.receipt_long_outlined,
                          size: 13,
                          color: colors.secondaryText,
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  CurrencyFormatter.format(
                    isIncome ? amount : -amount,
                    currency,
                    showSign: true,
                    masked: hideAmount,
                  ),
                  style: AppTypography.figure(
                    context,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: amountColor,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  isIncome ? 'Income' : 'Expense',
                  style: textTheme.labelSmall?.copyWith(fontSize: 11),
                ),
              ],
            ),
          ],
        ),
        ),
      ),
    );
  }
}
