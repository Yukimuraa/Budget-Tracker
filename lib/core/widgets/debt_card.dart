import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import '../utils/currency_formatter.dart';
import '../utils/date_formatter.dart';
import 'category_icon.dart';

enum DebtStatus { upcoming, dueSoon, overdue, paid }

class DebtCard extends StatelessWidget {
  const DebtCard({
    super.key,
    required this.creditorName,
    required this.category,
    required this.originalAmount,
    required this.paidAmount,
    required this.currency,
    required this.dueDate,
    required this.status,
    this.hideAmounts = false,
    this.onTap,
  });

  final String creditorName;
  final String category;
  final double originalAmount;
  final double paidAmount;
  final AppCurrency currency;
  final DateTime dueDate;
  final DebtStatus status;
  final bool hideAmounts;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;
    final remaining = (originalAmount - paidAmount).clamp(0.0, originalAmount);
    final progress = originalAmount <= 0
        ? 0.0
        : (paidAmount / originalAmount).clamp(0.0, 1.0);

    final (statusLabel, statusColor, statusBg, statusIcon) = switch (status) {
      DebtStatus.upcoming => (
          'Upcoming',
          colors.neutral,
          colors.neutralSoft,
          Icons.schedule_outlined,
        ),
      DebtStatus.dueSoon => (
          'Due soon',
          colors.warning,
          colors.warningSoft,
          Icons.notifications_active_outlined,
        ),
      DebtStatus.overdue => (
          'Overdue',
          colors.negative,
          colors.negativeSoft,
          Icons.error_outline,
        ),
      DebtStatus.paid => (
          'Paid',
          colors.positive,
          colors.positiveSoft,
          Icons.check_circle_outline,
        ),
    };

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadii.card),
      child: Container(
        padding: AppSpacing.compactCardPadding,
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
                CategoryIconBadge(
                  icon: Icons.receipt_outlined,
                  tone: CategoryTone.warm,
                  size: 40,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        creditorName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleSmall,
                      ),
                      Text(
                        '$category • Due ${DateFormatter.dayMonth(dueDate)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xs,
                    vertical: AppSpacing.xxs,
                  ),
                  decoration: BoxDecoration(
                    color: statusBg,
                    borderRadius: BorderRadius.circular(AppRadii.pill),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(statusIcon, size: 12, color: statusColor),
                      const SizedBox(width: 4),
                      Text(
                        statusLabel,
                        style: textTheme.labelSmall?.copyWith(
                          color: statusColor,
                          fontWeight: FontWeight.w600,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadii.pill),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 6,
                backgroundColor: colors.secondarySurface,
                valueColor: AlwaysStoppedAnimation<Color>(colors.secondaryAccent),
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    'Paid ${CurrencyFormatter.format(paidAmount, currency, showDecimals: false, masked: hideAmounts)}',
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
                    '${CurrencyFormatter.format(remaining, currency, showDecimals: false, masked: hideAmounts)} left',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.end,
                    style: AppTypography.figure(
                      context,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: colors.primaryText,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class PaymentHistoryItem extends StatelessWidget {
  const PaymentHistoryItem({
    super.key,
    required this.amount,
    required this.currency,
    required this.date,
    this.note,
    this.hideAmount = false,
  });

  final double amount;
  final AppCurrency currency;
  final DateTime date;
  final String? note;
  final bool hideAmount;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: colors.positiveSoft,
              borderRadius: BorderRadius.circular(AppRadii.chip),
            ),
            child: Icon(
              Icons.check_outlined,
              size: 16,
              color: colors.positive,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  DateFormatter.shortDate(date),
                  style: textTheme.titleSmall,
                ),
                if (note != null && note!.isNotEmpty)
                  Text(
                    note!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodySmall,
                  ),
              ],
            ),
          ),
          Text(
            CurrencyFormatter.format(amount, currency, masked: hideAmount),
            style: AppTypography.figure(
              context,
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: colors.positive,
            ),
          ),
        ],
      ),
    );
  }
}
