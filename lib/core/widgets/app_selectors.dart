import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../utils/currency_formatter.dart';
import '../utils/date_formatter.dart';

class AppDropdownField<T> extends StatelessWidget {
  const AppDropdownField({
    super.key,
    required this.value,
    required this.items,
    required this.onChanged,
    this.label,
    this.hintText,
    this.prefixIcon,
  });

  final T? value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?>? onChanged;
  final String? label;
  final String? hintText;
  final IconData? prefixIcon;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (label != null) ...[
          Text(
            label!,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: colors.primaryText,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
        ],
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.inputHeight),
          child: DropdownButtonFormField<T>(
            initialValue: value,
            isExpanded: true,
            items: items,
            onChanged: onChanged,
            icon: Icon(
              Icons.keyboard_arrow_down_outlined,
              color: colors.secondaryText,
            ),
            dropdownColor: colors.surface,
            borderRadius: BorderRadius.circular(AppRadii.input),
            decoration: InputDecoration(
              hintText: hintText,
              prefixIcon: prefixIcon != null
                  ? Icon(prefixIcon, size: AppSizes.iconMd, color: colors.secondaryText)
                  : null,
            ),
          ),
        ),
      ],
    );
  }
}

class AppDatePickerField extends StatelessWidget {
  const AppDatePickerField({
    super.key,
    required this.selectedDate,
    required this.onDateSelected,
    this.label = 'Date',
    this.firstDate,
    this.lastDate,
  });

  final DateTime selectedDate;
  final ValueChanged<DateTime> onDateSelected;
  final String label;
  final DateTime? firstDate;
  final DateTime? lastDate;

  Future<void> _pickDate(BuildContext context) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: selectedDate,
      firstDate: firstDate ?? DateTime(now.year - 5),
      lastDate: lastDate ?? DateTime(now.year + 5),
    );
    if (picked != null) {
      onDateSelected(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
            color: colors.primaryText,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        InkWell(
          onTap: () => _pickDate(context),
          borderRadius: BorderRadius.circular(AppRadii.input),
          child: Container(
            height: AppSizes.inputHeight,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(AppRadii.input),
              border: Border.all(
                color: colors.border,
                width: AppSizes.borderWidth,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.calendar_today_outlined,
                  size: AppSizes.iconSm,
                  color: colors.secondaryText,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    DateFormatter.shortDate(selectedDate),
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                ),
                Icon(
                  Icons.keyboard_arrow_down_outlined,
                  size: AppSizes.iconMd,
                  color: colors.secondaryText,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Segmented selector for PHP (₱) or USD ($).
class AppCurrencySelector extends StatelessWidget {
  const AppCurrencySelector({
    super.key,
    required this.selected,
    required this.onChanged,
    this.label,
  });

  final AppCurrency selected;
  final ValueChanged<AppCurrency> onChanged;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (label != null) ...[
          Text(
            label!,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: colors.primaryText,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
        ],
        Container(
          height: AppSizes.minTouchTarget,
          padding: const EdgeInsets.all(AppSpacing.xxs),
          decoration: BoxDecoration(
            color: colors.secondarySurface,
            borderRadius: BorderRadius.circular(AppRadii.input),
            border: Border.all(
              color: colors.border,
              width: AppSizes.borderWidth,
            ),
          ),
          child: Row(
            children: AppCurrency.values.map((currency) {
              final isSelected = currency == selected;
              return Expanded(
                child: InkWell(
                  onTap: () => onChanged(currency),
                  borderRadius: BorderRadius.circular(AppRadii.chip),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: isSelected ? colors.surface : Colors.transparent,
                      borderRadius: BorderRadius.circular(AppRadii.chip),
                      border: isSelected
                          ? Border.all(
                              color: colors.border,
                              width: AppSizes.borderWidth,
                            )
                          : null,
                    ),
                    child: Text(
                      '${currency.symbol}  ${currency.code}',
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        fontSize: 14,
                        color: isSelected
                            ? colors.primaryText
                            : colors.secondaryText,
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }
}
