import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/widgets/app_dialogs.dart';
import '../../../../core/widgets/category_icon.dart';
import '../../../../core/widgets/transaction_list_item.dart';
import '../../../transactions/models/transaction_models.dart';
import '../../models/budget_models.dart';

/// Redesigned Add / Edit Budget modal sheet matching the visual language of
/// `TransactionFormSheet`.
///
/// Preserves existing budget fields, validation rules, PHP/USD separation,
/// custom Expense SVG category icons, edit pre-population, save/update, and
/// delete callbacks without modifying budget calculations or Drift schema.
class BudgetFormSheet extends StatefulWidget {
  const BudgetFormSheet({
    super.key,
    this.existing,
    required this.initialMonth,
    required this.initialYear,
    required this.onSave,
    this.onDelete,
  });

  final BudgetRecord? existing;
  final int initialMonth;
  final int initialYear;
  final ValueChanged<BudgetRecord> onSave;
  final Future<void> Function()? onDelete;

  static Future<void> show(
    BuildContext context, {
    BudgetRecord? existing,
    required int initialMonth,
    required int initialYear,
    required ValueChanged<BudgetRecord> onSave,
    Future<void> Function()? onDelete,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      constraints: const BoxConstraints(maxWidth: 560),
      builder: (_) => BudgetFormSheet(
        existing: existing,
        initialMonth: initialMonth,
        initialYear: initialYear,
        onSave: onSave,
        onDelete: onDelete,
      ),
    );
  }

  @override
  State<BudgetFormSheet> createState() => _BudgetFormSheetState();
}

class _BudgetFormSheetState extends State<BudgetFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _limitCtrl;

  late AppCurrency _currency;
  late String _category;
  late int _month;
  late int _year;
  String? _limitError;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _currency = existing?.currency ?? AppCurrency.php;
    _category = existing?.category ?? BudgetMockData.categories.first;
    _month = existing?.month ?? widget.initialMonth;
    _year = existing?.year ?? widget.initialYear;
    _nameCtrl = TextEditingController(text: existing?.name ?? '');
    _limitCtrl = TextEditingController(
      text: existing != null ? existing.monthlyLimit.toStringAsFixed(0) : '',
    );
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _limitCtrl.dispose();
    super.dispose();
  }

  void _handleSave() {
    final parsed = double.tryParse(
      _limitCtrl.text.replaceAll(',', '').trim(),
    );
    final formValid = _formKey.currentState?.validate() ?? false;
    if (parsed == null || parsed <= 0) {
      setState(() => _limitError = 'Enter a monthly limit greater than 0');
      return;
    }
    setState(() => _limitError = null);
    if (!formValid) return;

    final existing = widget.existing;
    final updated = BudgetRecord(
      id: existing?.id ?? 'b-${DateTime.now().millisecondsSinceEpoch}',
      name: _nameCtrl.text.trim(),
      category: _category,
      currency: _currency,
      monthlyLimit: parsed,
      spent: existing?.spent ?? 0,
      month: _month,
      year: _year,
    );
    Navigator.of(context).pop();
    widget.onSave(updated);
  }

  Future<void> _pickMonth() async {
    final colors = context.appColors;
    final chosen = await showModalBottomSheet<int>(
      context: context,
      useSafeArea: true,
      backgroundColor: colors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            AppSpacing.lg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Select Month', style: Theme.of(ctx).textTheme.titleLarge),
              const SizedBox(height: AppSpacing.sm),
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: BudgetMockData.monthNames.length,
                  itemBuilder: (_, idx) {
                    final m = idx + 1;
                    final selected = m == _month;
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(BudgetMockData.monthNames[idx]),
                      trailing: selected
                          ? Icon(
                              Icons.check_circle_outline,
                              color: colors.primaryAccent,
                            )
                          : null,
                      onTap: () => Navigator.of(ctx).pop(m),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (chosen != null && mounted) {
      setState(() => _month = chosen);
    }
  }

  Future<void> _pickYear() async {
    final colors = context.appColors;
    final chosen = await showModalBottomSheet<int>(
      context: context,
      useSafeArea: true,
      backgroundColor: colors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            AppSpacing.lg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Select Year', style: Theme.of(ctx).textTheme.titleLarge),
              const SizedBox(height: AppSpacing.sm),
              for (final y in const [2025, 2026, 2027])
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text('$y'),
                  trailing: y == _year
                      ? Icon(
                          Icons.check_circle_outline,
                          color: colors.primaryAccent,
                        )
                      : null,
                  onTap: () => Navigator.of(ctx).pop(y),
                ),
            ],
          ),
        ),
      ),
    );
    if (chosen != null && mounted) {
      setState(() => _year = chosen);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;
    final viewInsetsBottom = MediaQuery.viewInsetsOf(context).bottom;
    final isEditing = widget.existing != null;
    final saveLabel = isEditing ? 'Update Budget' : 'Save Budget';

    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      child: Material(
        color: colors.background,
        child: Padding(
          padding: EdgeInsets.only(bottom: viewInsetsBottom),
          child: SizedBox(
            height: MediaQuery.sizeOf(context).height * 0.88,
            child: Column(
              children: [
                // Header: centered drag handle, circular close button, centered title
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    AppSpacing.sm,
                    AppSpacing.md,
                    AppSpacing.xs,
                  ),
                  child: Column(
                    children: [
                      Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: colors.border,
                          borderRadius: BorderRadius.circular(AppRadii.pill),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Row(
                        children: [
                          Material(
                            color: colors.surface,
                            shape: CircleBorder(
                              side: BorderSide(color: colors.border),
                            ),
                            child: InkWell(
                              onTap: () => Navigator.of(context).pop(),
                              customBorder: const CircleBorder(),
                              child: Tooltip(
                                message: 'Close',
                                child: SizedBox(
                                  width: 44,
                                  height: 44,
                                  child: Icon(
                                    Icons.close_rounded,
                                    size: 20,
                                    color: colors.primaryText,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          Expanded(
                            child: Center(
                              child: Text(
                                isEditing ? 'Edit Budget' : 'Add Budget',
                                style: textTheme.titleLarge,
                              ),
                            ),
                          ),
                          const SizedBox(width: 44),
                        ],
                      ),
                    ],
                  ),
                ),

                // Scrollable body
                Expanded(
                  child: Form(
                    key: _formKey,
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.lg,
                        AppSpacing.xs,
                        AppSpacing.lg,
                        AppSpacing.xl,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Hero Monthly Limit input
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: AppSpacing.md,
                            ),
                            child: Column(
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    _InlineCurrencyButton(
                                      selected: _currency,
                                      onToggle: () => setState(
                                        () => _currency =
                                            _currency == AppCurrency.php
                                                ? AppCurrency.usd
                                                : AppCurrency.php,
                                      ),
                                    ),
                                    Expanded(
                                      child: Center(
                                        child: IntrinsicWidth(
                                          child: ConstrainedBox(
                                            constraints: const BoxConstraints(
                                              minWidth: 96,
                                              maxWidth: 240,
                                            ),
                                            child: TextFormField(
                                              controller: _limitCtrl,
                                              textAlign: TextAlign.center,
                                              keyboardType: const TextInputType
                                                  .numberWithOptions(
                                                decimal: true,
                                              ),
                                              style: textTheme.displayMedium
                                                  ?.copyWith(
                                                fontSize: 44,
                                                fontWeight: FontWeight.w800,
                                                letterSpacing: -1.0,
                                                color: colors.primaryText,
                                                fontFeatures: const [
                                                  FontFeature.tabularFigures(),
                                                ],
                                              ),
                                              decoration: InputDecoration(
                                                hintText: '0',
                                                hintStyle: textTheme
                                                    .displayMedium
                                                    ?.copyWith(
                                                  fontSize: 44,
                                                  fontWeight: FontWeight.w800,
                                                  letterSpacing: -1.0,
                                                  color: colors.secondaryText
                                                      .withValues(alpha: 0.4),
                                                  fontFeatures: const [
                                                    FontFeature
                                                        .tabularFigures(),
                                                  ],
                                                ),
                                                border: InputBorder.none,
                                                enabledBorder: InputBorder.none,
                                                focusedBorder: InputBorder.none,
                                                errorBorder: InputBorder.none,
                                                focusedErrorBorder:
                                                    InputBorder.none,
                                                filled: false,
                                                contentPadding: EdgeInsets.zero,
                                                isDense: true,
                                              ),
                                              onChanged: (_) {
                                                if (_limitError != null) {
                                                  setState(
                                                    () => _limitError = null,
                                                  );
                                                }
                                              },
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 48),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Monthly Limit (${_currency.code})',
                                  style: textTheme.labelSmall?.copyWith(
                                    color: colors.secondaryText,
                                  ),
                                ),
                                if (_limitError != null) ...[
                                  const SizedBox(height: 6),
                                  Text(
                                    _limitError!,
                                    textAlign: TextAlign.center,
                                    style: textTheme.bodySmall?.copyWith(
                                      color: colors.negative,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),

                          // Budget Name card
                          Container(
                            decoration: BoxDecoration(
                              color: colors.surface,
                              borderRadius:
                                  BorderRadius.circular(AppRadii.cardCompact),
                              border: Border.all(color: colors.border),
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.md,
                              vertical: AppSpacing.xxs,
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.label_outline,
                                  size: 20,
                                  color: colors.secondaryText
                                      .withValues(alpha: 0.75),
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                Expanded(
                                  child: TextFormField(
                                    controller: _nameCtrl,
                                    textCapitalization:
                                        TextCapitalization.words,
                                    style: textTheme.bodyMedium?.copyWith(
                                      color: colors.primaryText,
                                    ),
                                    decoration: InputDecoration(
                                      hintText: 'Budget name (e.g., Home Groceries)',
                                      hintStyle: textTheme.bodyMedium?.copyWith(
                                        color: colors.secondaryText,
                                      ),
                                      border: InputBorder.none,
                                      enabledBorder: InputBorder.none,
                                      focusedBorder: InputBorder.none,
                                      filled: false,
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                        vertical: 14,
                                      ),
                                    ),
                                    validator: (val) {
                                      if (val == null || val.trim().isEmpty) {
                                        return 'Please enter a budget name';
                                      }
                                      return null;
                                    },
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: AppSpacing.lg),

                          // Category section with custom Expense SVG icons
                          Text(
                            'CATEGORY',
                            style: textTheme.labelSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.8,
                              color: colors.secondaryText,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Wrap(
                            spacing: AppSpacing.xs,
                            runSpacing: AppSpacing.xs,
                            children: BudgetMockData.categories.map((cat) {
                              return _BudgetCategoryChip(
                                label: cat,
                                icon: TransactionCategories.iconFor(
                                  cat,
                                  TransactionType.expense,
                                ),
                                svgAssetPath: TransactionCategories.svgAssetFor(
                                  cat,
                                  TransactionType.expense,
                                ),
                                selected: cat == _category,
                                onTap: () => setState(() => _category = cat),
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: AppSpacing.lg),

                          // Budget Period card (side-by-side Month & Year boxes)
                          Container(
                            padding: const EdgeInsets.all(AppSpacing.md),
                            decoration: BoxDecoration(
                              color: colors.surface,
                              borderRadius:
                                  BorderRadius.circular(AppRadii.cardCompact),
                              border: Border.all(color: colors.border),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'BUDGET PERIOD',
                                  style: textTheme.labelSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.8,
                                    color: colors.secondaryText,
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.sm),
                                Row(
                                  children: [
                                    Expanded(
                                      flex: 3,
                                      child: _PeriodBox(
                                        icon: Icons.calendar_today_outlined,
                                        value:
                                            BudgetMockData.monthNames[_month - 1],
                                        onTap: _pickMonth,
                                      ),
                                    ),
                                    const SizedBox(width: AppSpacing.xs),
                                    Expanded(
                                      flex: 2,
                                      child: _PeriodBox(
                                        icon: Icons.event_outlined,
                                        value: '$_year',
                                        onTap: _pickYear,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),

                          if (isEditing && widget.onDelete != null) ...[
                            const SizedBox(height: AppSpacing.md),
                            OutlinedButton.icon(
                              onPressed: () async {
                                final existing = widget.existing!;
                                final confirmed = await AppConfirmDialog.show(
                                  context,
                                  title: 'Delete budget?',
                                  message:
                                      'Remove "${existing.name}" for ${BudgetMockData.monthNames[existing.month - 1]} ${existing.year}?',
                                  confirmLabel: 'Delete',
                                  isDestructive: true,
                                );
                                if (!confirmed || !context.mounted) return;
                                await widget.onDelete!();
                                if (context.mounted) {
                                  Navigator.of(context).pop();
                                }
                              },
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size.fromHeight(48),
                                foregroundColor: colors.negative,
                                side: BorderSide(
                                  color: colors.negative.withValues(alpha: 0.4),
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius:
                                      BorderRadius.circular(AppRadii.button),
                                ),
                              ),
                              icon: const Icon(Icons.delete_outline),
                              label: const Text('Delete Budget'),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),

                // Sticky bottom Save button
                Container(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    AppSpacing.sm,
                    AppSpacing.md,
                    AppSpacing.md,
                  ),
                  decoration: BoxDecoration(
                    color: colors.background,
                    border: Border(top: BorderSide(color: colors.border)),
                  ),
                  child: SafeArea(
                    top: false,
                    child: _RaisedSaveButton(
                      label: saveLabel,
                      onPressed: _handleSave,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _InlineCurrencyButton extends StatelessWidget {
  const _InlineCurrencyButton({
    required this.selected,
    required this.onToggle,
  });

  final AppCurrency selected;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(AppRadii.pill),
      child: InkWell(
        onTap: onToggle,
        borderRadius: BorderRadius.circular(AppRadii.pill),
        child: Tooltip(
          message: 'Switch currency (${selected.code})',
          child: SizedBox(
            width: 48,
            height: 44,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  selected.symbol,
                  style: textTheme.titleMedium?.copyWith(
                    color: colors.secondaryText,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Icon(
                  Icons.arrow_drop_down_rounded,
                  size: 18,
                  color: colors.secondaryText,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BudgetCategoryChip extends StatelessWidget {
  const _BudgetCategoryChip({
    required this.label,
    required this.icon,
    this.svgAssetPath,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final String? svgAssetPath;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;
    final iconColor = selected ? colors.primaryAccent : colors.secondaryText;

    return Material(
      color: selected ? colors.accentSoft : colors.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? colors.primaryAccent : colors.border,
              width: selected ? 1.4 : 1.0,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              CategorySvgIcon(
                fallbackIcon: icon,
                svgAssetPath: svgAssetPath,
                color: iconColor,
                size: 18,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.labelMedium?.copyWith(
                    color: colors.primaryText,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PeriodBox extends StatelessWidget {
  const _PeriodBox({
    required this.icon,
    required this.value,
    required this.onTap,
  });

  final IconData icon;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;
    return Material(
      color: colors.secondarySurface,
      borderRadius: BorderRadius.circular(AppRadii.input),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadii.input),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.minTouchTarget),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.sm,
            ),
            child: Row(
              children: [
                Icon(icon, size: 17, color: colors.secondaryText),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodySmall?.copyWith(
                      color: colors.primaryText,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RaisedSaveButton extends StatelessWidget {
  const _RaisedSaveButton({
    required this.label,
    required this.onPressed,
  });

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final bottomEdge = Color.lerp(colors.primaryAccent, Colors.black, 0.22)!;
    return Container(
      height: 54,
      width: double.infinity,
      decoration: BoxDecoration(
        color: bottomEdge,
        borderRadius: BorderRadius.circular(AppRadii.button),
        boxShadow: [
          BoxShadow(
            color: colors.primaryAccent.withValues(alpha: 0.26),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.only(bottom: 3),
      child: Material(
        color: colors.primaryAccent,
        borderRadius: BorderRadius.circular(AppRadii.button),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(AppRadii.button),
          child: Center(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: colors.onPrimaryAccent,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
