import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/widgets/category_icon.dart';
import '../../models/utang_models.dart';

/// Redesigned Add / Edit Debt modal sheet matching the visual language of
/// `TransactionFormSheet` and `BudgetFormSheet`.
///
/// Preserves every existing Debt field, validation rule (including blocking
/// original amounts below total paid), PHP/USD separation, edit pre-population,
/// statement placeholder attachment, existing payments, and save/update
/// callbacks without changing debt business logic or Drift schema.
class DebtFormSheet extends StatefulWidget {
  const DebtFormSheet({
    super.key,
    this.existing,
    required this.referenceDate,
    required this.onSave,
  });

  final DebtRecord? existing;
  final DateTime referenceDate;
  final ValueChanged<DebtRecord> onSave;

  static Future<void> show(
    BuildContext context, {
    DebtRecord? existing,
    required DateTime referenceDate,
    required ValueChanged<DebtRecord> onSave,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      constraints: const BoxConstraints(maxWidth: 560),
      builder: (_) => DebtFormSheet(
        existing: existing,
        referenceDate: referenceDate,
        onSave: onSave,
      ),
    );
  }

  @override
  State<DebtFormSheet> createState() => _DebtFormSheetState();
}

class _DebtFormSheetState extends State<DebtFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _creditorCtrl;
  late final TextEditingController _amountCtrl;
  late final TextEditingController _monthlyCtrl;
  late final TextEditingController _notesCtrl;

  late DebtType _debtType;
  late AppCurrency _currency;
  late DateTime _startDate;
  late bool _hasDueDate;
  late DateTime _dueDate;
  late PaymentArrangement _arrangement;
  String? _statementLabel;
  String? _amountError;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _debtType = existing?.debtType ?? DebtType.creditCards;
    _currency = existing?.currency ?? AppCurrency.php;
    _startDate = existing?.startDate ?? widget.referenceDate;
    _hasDueDate = existing?.dueDate != null;
    _dueDate =
        existing?.dueDate ?? widget.referenceDate.add(const Duration(days: 30));
    _arrangement = existing?.arrangement ?? PaymentArrangement.flexible;
    _statementLabel = existing?.statementLabel;

    _nameCtrl = TextEditingController(text: existing?.name ?? '');
    _creditorCtrl = TextEditingController(text: existing?.creditorName ?? '');
    _amountCtrl = TextEditingController(
      text: existing != null ? existing.originalAmount.toStringAsFixed(0) : '',
    );
    _monthlyCtrl = TextEditingController(
      text: existing?.expectedMonthlyPayment != null
          ? existing!.expectedMonthlyPayment!.toStringAsFixed(0)
          : '',
    );
    _notesCtrl = TextEditingController(text: existing?.notes ?? '');
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _creditorCtrl.dispose();
    _amountCtrl.dispose();
    _monthlyCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickStartDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _startDate,
      firstDate: DateTime(2015),
      lastDate: DateTime(2035),
    );
    if (picked != null && mounted) {
      setState(() => _startDate = picked);
    }
  }

  Future<void> _pickDueDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueDate,
      firstDate: DateTime(2015),
      lastDate: DateTime(2035),
    );
    if (picked != null && mounted) {
      setState(() => _dueDate = picked);
    }
  }

  void _handleSave() {
    final existing = widget.existing;
    final parsed = double.tryParse(
      _amountCtrl.text.replaceAll(',', '').trim(),
    );
    final formValid = _formKey.currentState?.validate() ?? false;

    if (parsed == null || parsed <= 0) {
      setState(() => _amountError = 'Enter an amount greater than 0');
      return;
    }
    if (existing != null && parsed < existing.totalPaid) {
      setState(
        () => _amountError =
            'Cannot be less than already paid (${CurrencyFormatter.format(existing.totalPaid, _currency)})',
      );
      return;
    }
    setState(() => _amountError = null);
    if (!formValid) return;

    final expectedMonthly = double.tryParse(
      _monthlyCtrl.text.replaceAll(',', '').trim(),
    );

    final updated = DebtRecord(
      id: existing?.id ?? 'd-${DateTime.now().millisecondsSinceEpoch}',
      name: _nameCtrl.text.trim(),
      debtType: _debtType,
      creditorName:
          _creditorCtrl.text.trim().isEmpty ? null : _creditorCtrl.text.trim(),
      originalAmount: parsed,
      currency: _currency,
      startDate: _startDate,
      dueDate: _hasDueDate ? _dueDate : null,
      arrangement: _arrangement,
      expectedMonthlyPayment: _arrangement == PaymentArrangement.fixedMonthly
          ? expectedMonthly
          : null,
      notes: _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
      statementLabel: _statementLabel,
      payments: existing?.payments ?? const [],
      isArchived: existing?.isArchived ?? false,
    );

    Navigator.of(context).pop();
    widget.onSave(updated);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;
    final viewInsetsBottom = MediaQuery.viewInsetsOf(context).bottom;
    final isEditing = widget.existing != null;
    final saveLabel = isEditing ? 'Update Debt' : 'Save Debt';

    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      child: Material(
        color: colors.background,
        child: Padding(
          padding: EdgeInsets.only(bottom: viewInsetsBottom),
          child: SizedBox(
            height: MediaQuery.sizeOf(context).height * 0.92,
            child: Column(
              children: [
                // Header: drag handle, circular close button, centered title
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
                                isEditing ? 'Edit Debt' : 'Add Debt',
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
                          // Hero Original Amount input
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
                                              controller: _amountCtrl,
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
                                                if (_amountError != null) {
                                                  setState(
                                                    () => _amountError = null,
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
                                  'Original Amount (${_currency.code})',
                                  style: textTheme.labelSmall?.copyWith(
                                    color: colors.secondaryText,
                                  ),
                                ),
                                if (_amountError != null) ...[
                                  const SizedBox(height: 6),
                                  Text(
                                    _amountError!,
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

                          // Debt Name card
                          _InputCard(
                            icon: Icons.receipt_long_outlined,
                            child: TextFormField(
                              controller: _nameCtrl,
                              textCapitalization: TextCapitalization.words,
                              style: textTheme.bodyMedium?.copyWith(
                                color: colors.primaryText,
                              ),
                              decoration: InputDecoration(
                                hintText:
                                    'Debt name (e.g., BPI Credit Card)',
                                hintStyle: textTheme.bodyMedium?.copyWith(
                                  color: colors.secondaryText,
                                ),
                                border: InputBorder.none,
                                enabledBorder: InputBorder.none,
                                focusedBorder: InputBorder.none,
                                filled: false,
                                contentPadding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                ),
                              ),
                              validator: (val) {
                                if (val == null || val.trim().isEmpty) {
                                  return 'Please enter a debt name';
                                }
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sm),

                          // Creditor Name card (optional)
                          _InputCard(
                            icon: Icons.person_outline,
                            child: TextFormField(
                              controller: _creditorCtrl,
                              textCapitalization: TextCapitalization.words,
                              style: textTheme.bodyMedium?.copyWith(
                                color: colors.primaryText,
                              ),
                              decoration: InputDecoration(
                                hintText: 'Creditor name (optional)',
                                hintStyle: textTheme.bodyMedium?.copyWith(
                                  color: colors.secondaryText,
                                ),
                                border: InputBorder.none,
                                enabledBorder: InputBorder.none,
                                focusedBorder: InputBorder.none,
                                filled: false,
                                contentPadding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.lg),

                          // Debt Type chips
                          Text(
                            'DEBT TYPE',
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
                            children: DebtType.values.map((t) {
                              return _SelectablePillChip(
                                label: t.label,
                                svgAssetPath: t.svgAssetPath,
                                fallbackIcon: t.fallbackIcon,
                                selected: t == _debtType,
                                onTap: () => setState(() => _debtType = t),
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: AppSpacing.lg),

                          // Dates card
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
                                  'DATES',
                                  style: textTheme.labelSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.8,
                                    color: colors.secondaryText,
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.sm),
                                _DateBox(
                                  label: 'Start Date',
                                  value: DateFormatter.fullDate(_startDate),
                                  onTap: _pickStartDate,
                                ),
                                const SizedBox(height: AppSpacing.xs),
                                SwitchListTile.adaptive(
                                  contentPadding: EdgeInsets.zero,
                                  title: Text(
                                    'Set a due date',
                                    style: textTheme.titleSmall?.copyWith(
                                      color: colors.primaryText,
                                    ),
                                  ),
                                  value: _hasDueDate,
                                  activeTrackColor: colors.primaryAccent,
                                  onChanged: (v) =>
                                      setState(() => _hasDueDate = v),
                                ),
                                if (_hasDueDate) ...[
                                  const SizedBox(height: AppSpacing.xxs),
                                  _DateBox(
                                    label: 'Due Date',
                                    value: DateFormatter.fullDate(_dueDate),
                                    onTap: _pickDueDate,
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),

                          // Payment Arrangement card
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
                                  'PAYMENT ARRANGEMENT',
                                  style: textTheme.labelSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.8,
                                    color: colors.secondaryText,
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.sm),
                                Wrap(
                                  spacing: AppSpacing.xs,
                                  runSpacing: AppSpacing.xs,
                                  children: PaymentArrangement.values.map((a) {
                                    return _SelectablePillChip(
                                      label: a.label,
                                      selected: a == _arrangement,
                                      onTap: () =>
                                          setState(() => _arrangement = a),
                                    );
                                  }).toList(),
                                ),
                                if (_arrangement ==
                                    PaymentArrangement.fixedMonthly) ...[
                                  const SizedBox(height: AppSpacing.sm),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: AppSpacing.sm,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: colors.secondarySurface,
                                      borderRadius: BorderRadius.circular(
                                        AppRadii.input,
                                      ),
                                    ),
                                    child: TextFormField(
                                      controller: _monthlyCtrl,
                                      keyboardType: const TextInputType
                                          .numberWithOptions(decimal: true),
                                      style: textTheme.bodyMedium?.copyWith(
                                        color: colors.primaryText,
                                      ),
                                      decoration: InputDecoration(
                                        icon: Icon(
                                          Icons.calendar_month_outlined,
                                          size: 18,
                                          color: colors.secondaryText,
                                        ),
                                        hintText:
                                            'Expected monthly payment (optional)',
                                        hintStyle:
                                            textTheme.bodySmall?.copyWith(
                                          color: colors.secondaryText,
                                        ),
                                        border: InputBorder.none,
                                        enabledBorder: InputBorder.none,
                                        focusedBorder: InputBorder.none,
                                        filled: false,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),

                          // Notes card
                          _InputCard(
                            icon: Icons.description_outlined,
                            alignTop: true,
                            child: TextFormField(
                              controller: _notesCtrl,
                              maxLines: 2,
                              style: textTheme.bodyMedium?.copyWith(
                                color: colors.primaryText,
                              ),
                              decoration: InputDecoration(
                                hintText: 'Notes (optional)',
                                hintStyle: textTheme.bodyMedium?.copyWith(
                                  color: colors.secondaryText,
                                ),
                                border: InputBorder.none,
                                enabledBorder: InputBorder.none,
                                focusedBorder: InputBorder.none,
                                filled: false,
                                contentPadding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),

                          // Statement / receipt attachment placeholder
                          Text(
                            'ATTACHMENT',
                            style: textTheme.labelSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.8,
                              color: colors.secondaryText,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Material(
                            color: _statementLabel != null
                                ? colors.accentSoft
                                : colors.surface,
                            borderRadius: BorderRadius.circular(
                              AppRadii.cardCompact,
                            ),
                            child: InkWell(
                              onTap: () => setState(() {
                                _statementLabel = _statementLabel == null
                                    ? 'statement_${_startDate.month}_${_startDate.day}.pdf'
                                    : null;
                              }),
                              borderRadius: BorderRadius.circular(
                                AppRadii.cardCompact,
                              ),
                              child: Container(
                                padding: const EdgeInsets.all(AppSpacing.md),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(
                                    AppRadii.cardCompact,
                                  ),
                                  border: Border.all(
                                    color: _statementLabel != null
                                        ? colors.primaryAccent
                                        : colors.border,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      _statementLabel != null
                                          ? Icons.description_outlined
                                          : Icons.attach_file_outlined,
                                      size: 20,
                                      color: _statementLabel != null
                                          ? colors.primaryAccent
                                          : colors.secondaryText,
                                    ),
                                    const SizedBox(width: AppSpacing.sm),
                                    Expanded(
                                      child: Text(
                                        _statementLabel ??
                                            'Attach statement or receipt (optional)',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: textTheme.bodyMedium?.copyWith(
                                          color: _statementLabel != null
                                              ? colors.primaryText
                                              : colors.secondaryText,
                                        ),
                                      ),
                                    ),
                                    if (_statementLabel != null)
                                      Text(
                                        'Remove',
                                        style: textTheme.labelSmall?.copyWith(
                                          color: colors.negative,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ),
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

class _InputCard extends StatelessWidget {
  const _InputCard({
    required this.icon,
    required this.child,
    this.alignTop = false,
  });

  final IconData icon;
  final Widget child;
  final bool alignTop;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(AppRadii.cardCompact),
        border: Border.all(color: colors.border),
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xxs,
      ),
      child: Row(
        crossAxisAlignment:
            alignTop ? CrossAxisAlignment.start : CrossAxisAlignment.center,
        children: [
          Padding(
            padding: EdgeInsets.only(top: alignTop ? 14 : 0),
            child: Icon(
              icon,
              size: 20,
              color: colors.secondaryText.withValues(alpha: 0.75),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(child: child),
        ],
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

class _SelectablePillChip extends StatelessWidget {
  const _SelectablePillChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.svgAssetPath,
    this.fallbackIcon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final String? svgAssetPath;
  final IconData? fallbackIcon;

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
              if (svgAssetPath != null || fallbackIcon != null) ...[
                CategorySvgIcon(
                  fallbackIcon: fallbackIcon ?? Icons.receipt_outlined,
                  svgAssetPath: svgAssetPath,
                  color: iconColor,
                  size: 18,
                ),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                style: textTheme.labelMedium?.copyWith(
                  color: colors.primaryText,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DateBox extends StatelessWidget {
  const _DateBox({
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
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
              vertical: AppSpacing.xs,
            ),
            child: Row(
              children: [
                Icon(
                  Icons.calendar_today_outlined,
                  size: 17,
                  color: colors.secondaryText,
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: textTheme.labelSmall?.copyWith(
                          fontSize: 10,
                          color: colors.secondaryText,
                        ),
                      ),
                      Text(
                        value,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodySmall?.copyWith(
                          color: colors.primaryText,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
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
