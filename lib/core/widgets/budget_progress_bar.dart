import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import '../utils/currency_formatter.dart';

/// Budget progress bar that communicates status with both color and text/icon.
class BudgetProgressBar extends StatelessWidget {
  const BudgetProgressBar({
    super.key,
    required this.categoryName,
    required this.spent,
    required this.limit,
    required this.currency,
    this.hideAmounts = false,
  });

  final String categoryName;
  final double spent;
  final double limit;
  final AppCurrency currency;
  final bool hideAmounts;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;
    final ratio = limit <= 0 ? 0.0 : (spent / limit);
    final clamped = ratio.clamp(0.0, 1.0);
    final isExceeded = spent > limit;
    final isWarning = !isExceeded && ratio >= 0.8;

    final (barColor, statusLabel, statusIcon) = isExceeded
        ? (colors.negative, 'Exceeded', Icons.error_outline)
        : isWarning
            ? (colors.warning, 'Near limit', Icons.warning_amber_outlined)
            : (colors.primaryAccent, 'On track', Icons.check_circle_outline);

    final remaining = limit - spent;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                categoryName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.titleSmall,
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            Icon(statusIcon, size: 14, color: barColor),
            const SizedBox(width: 4),
            Text(
              statusLabel,
              style: textTheme.labelSmall?.copyWith(
                color: barColor,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadii.pill),
          child: LinearProgressIndicator(
            value: clamped,
            minHeight: 8,
            backgroundColor: colors.secondarySurface,
            valueColor: AlwaysStoppedAnimation<Color>(barColor),
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Text(
                '${CurrencyFormatter.format(spent, currency, showDecimals: false, masked: hideAmounts)} of ${CurrencyFormatter.format(limit, currency, showDecimals: false, masked: hideAmounts)}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.figure(
                  context,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: colors.secondaryText,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            Flexible(
              child: Text(
                isExceeded
                    ? 'Over by ${CurrencyFormatter.format(remaining.abs(), currency, showDecimals: false, masked: hideAmounts)}'
                    : '${CurrencyFormatter.format(remaining, currency, showDecimals: false, masked: hideAmounts)} left',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.end,
                style: AppTypography.figure(
                  context,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: isExceeded ? colors.negative : colors.primaryText,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
