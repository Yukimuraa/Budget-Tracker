import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_dialogs.dart';
import '../../../core/widgets/app_selectors.dart';
import '../../../core/widgets/app_state_views.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/debt_card.dart';
import '../models/utang_models.dart';

enum UtangViewState { standard, empty, loading, error }

class UtangScreen extends StatefulWidget {
  const UtangScreen({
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
  State<UtangScreen> createState() => _UtangScreenState();
}

class _UtangScreenState extends State<UtangScreen> {
  final DateTime _referenceDate = DateTime(2026, 12, 7);
  final List<DebtRecord> _debts = List.of(UtangMockData.initial);

  UtangViewState _viewState = UtangViewState.standard;
  bool _showArchived = false;
  DebtType? _typeFilter;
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

  List<DebtRecord> get _filteredDebts => _debts.where((d) {
        if (d.isArchived != _showArchived) return false;
        if (_typeFilter != null && d.debtType != _typeFilter) return false;
        return true;
      }).toList();

  double _remainingTotal(AppCurrency currency) => _debts
      .where((d) => !d.isArchived && d.currency == currency)
      .fold(0.0, (sum, d) => sum + d.remainingBalance);

  Future<void> _openDebtForm({DebtRecord? existing}) async {
    final formKey = GlobalKey<FormState>();
    DebtType debtType = existing?.debtType ?? DebtType.creditCards;
    AppCurrency currency = existing?.currency ?? AppCurrency.php;
    DateTime startDate = existing?.startDate ?? _referenceDate;
    bool hasDueDate = existing?.dueDate != null;
    DateTime dueDate =
        existing?.dueDate ?? _referenceDate.add(const Duration(days: 30));
    PaymentArrangement arrangement =
        existing?.arrangement ?? PaymentArrangement.flexible;
    String? statementLabel = existing?.statementLabel;

    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final creditorCtrl =
        TextEditingController(text: existing?.creditorName ?? '');
    final amountCtrl = TextEditingController(
      text: existing != null ? existing.originalAmount.toStringAsFixed(0) : '',
    );
    final monthlyCtrl = TextEditingController(
      text: existing?.expectedMonthlyPayment != null
          ? existing!.expectedMonthlyPayment!.toStringAsFixed(0)
          : '',
    );
    final notesCtrl = TextEditingController(text: existing?.notes ?? '');

    await AppBottomSheet.show<void>(
      context,
      title: existing == null ? 'Add Debt' : 'Edit Debt',
      child: StatefulBuilder(
        builder: (sheetCtx, setSheetState) {
          final colors = sheetCtx.appColors;
          return Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  AppTextField(
                    controller: nameCtrl,
                    label: 'Debt Name',
                    hintText: 'e.g., BPI Credit Card, Laptop Installment',
                    prefixIcon: Icons.receipt_long_outlined,
                    validator: (val) {
                      if (val == null || val.trim().isEmpty) {
                        return 'Please enter a debt name';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppDropdownField<DebtType>(
                    label: 'Debt Type',
                    value: debtType,
                    prefixIcon: Icons.category_outlined,
                    items: DebtType.values
                        .map(
                          (t) => DropdownMenuItem(
                            value: t,
                            child: Text(t.label),
                          ),
                        )
                        .toList(),
                    onChanged: (val) {
                      if (val != null) setSheetState(() => debtType = val);
                    },
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppTextField(
                    controller: creditorCtrl,
                    label: 'Creditor Name (optional)',
                    hintText: 'e.g., Bank, Store, or Person',
                    prefixIcon: Icons.person_outline,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppCurrencySelector(
                    label: 'Currency',
                    selected: currency,
                    onChanged: (c) => setSheetState(() => currency = c),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppTextField(
                    controller: amountCtrl,
                    label: 'Original Amount (${currency.code})',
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
                        return 'Enter an amount greater than 0';
                      }
                      if (existing != null && parsed < existing.totalPaid) {
                        return 'Cannot be less than already paid (${CurrencyFormatter.format(existing.totalPaid, currency)})';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppDatePickerField(
                    label: 'Start Date',
                    selectedDate: startDate,
                    onDateSelected: (d) => setSheetState(() => startDate = d),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      'Set a due date',
                      style: Theme.of(sheetCtx).textTheme.titleSmall,
                    ),
                    value: hasDueDate,
                    onChanged: (v) => setSheetState(() => hasDueDate = v),
                  ),
                  if (hasDueDate) ...[
                    AppDatePickerField(
                      label: 'Due Date',
                      selectedDate: dueDate,
                      onDateSelected: (d) => setSheetState(() => dueDate = d),
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  AppDropdownField<PaymentArrangement>(
                    label: 'Payment Arrangement',
                    value: arrangement,
                    items: PaymentArrangement.values
                        .map(
                          (a) => DropdownMenuItem(
                            value: a,
                            child: Text(a.label),
                          ),
                        )
                        .toList(),
                    onChanged: (val) {
                      if (val != null) setSheetState(() => arrangement = val);
                    },
                  ),
                  if (arrangement == PaymentArrangement.fixedMonthly) ...[
                    const SizedBox(height: AppSpacing.md),
                    AppTextField(
                      controller: monthlyCtrl,
                      label: 'Expected Monthly Payment (optional)',
                      hintText: '0.00',
                      prefixIcon: Icons.calendar_month_outlined,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.md),
                  AppTextField(
                    controller: notesCtrl,
                    label: 'Notes (optional)',
                    hintText: 'Any helpful reminders or terms',
                    maxLines: 2,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  InkWell(
                    onTap: () => setSheetState(() {
                      statementLabel = statementLabel == null
                          ? 'statement_${startDate.month}_${startDate.day}.pdf'
                          : null;
                    }),
                    borderRadius: BorderRadius.circular(AppRadii.input),
                    child: Container(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      decoration: BoxDecoration(
                        color: colors.secondarySurface,
                        borderRadius: BorderRadius.circular(AppRadii.input),
                        border: Border.all(color: colors.border),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            statementLabel != null
                                ? Icons.description_outlined
                                : Icons.attach_file_outlined,
                            color: statementLabel != null
                                ? colors.primaryAccent
                                : colors.secondaryText,
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Text(
                              statementLabel ??
                                  'Attach statement or receipt (optional)',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(sheetCtx).textTheme.bodyMedium,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AppPrimaryButton(
                    label: existing == null ? 'Save Debt' : 'Update Debt',
                    icon: Icons.check_outlined,
                    onPressed: () {
                      if (!(formKey.currentState?.validate() ?? false)) return;
                      final orig = double.parse(
                        amountCtrl.text.replaceAll(',', '').trim(),
                      );
                      final expectedMonthly = double.tryParse(
                        monthlyCtrl.text.replaceAll(',', '').trim(),
                      );
                      final updated = DebtRecord(
                        id: existing?.id ??
                            'd-${DateTime.now().millisecondsSinceEpoch}',
                        name: nameCtrl.text.trim(),
                        debtType: debtType,
                        creditorName: creditorCtrl.text.trim().isEmpty
                            ? null
                            : creditorCtrl.text.trim(),
                        originalAmount: orig,
                        currency: currency,
                        startDate: startDate,
                        dueDate: hasDueDate ? dueDate : null,
                        arrangement: arrangement,
                        expectedMonthlyPayment:
                            arrangement == PaymentArrangement.fixedMonthly
                                ? expectedMonthly
                                : null,
                        notes: notesCtrl.text.trim().isEmpty
                            ? null
                            : notesCtrl.text.trim(),
                        statementLabel: statementLabel,
                        payments: existing?.payments ?? const [],
                        isArchived: existing?.isArchived ?? false,
                      );
                      setState(() {
                        if (existing == null) {
                          _debts.insert(0, updated);
                        } else {
                          final idx =
                              _debts.indexWhere((d) => d.id == existing.id);
                          if (idx != -1) _debts[idx] = updated;
                        }
                        _viewState = UtangViewState.standard;
                      });
                      Navigator.of(sheetCtx).pop();
                      AppNotifications.showSuccess(
                        context,
                        existing == null ? 'Debt added' : 'Debt updated',
                      );
                    },
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _openAddPaymentSheet(DebtRecord debt) async {
    final formKey = GlobalKey<FormState>();
    final amountCtrl = TextEditingController();
    final notesCtrl = TextEditingController();
    DateTime paymentDate = _referenceDate;
    String? receiptLabel;
    final remaining = debt.remainingBalance;

    await AppBottomSheet.show<void>(
      context,
      title: 'Add Payment',
      child: StatefulBuilder(
        builder: (sheetCtx, setSheetState) {
          final colors = sheetCtx.appColors;
          return Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Remaining balance: ${CurrencyFormatter.format(remaining, debt.currency)}',
                    style: Theme.of(sheetCtx).textTheme.labelMedium?.copyWith(
                      color: colors.primaryText,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppTextField(
                    controller: amountCtrl,
                    label: 'Payment Amount (${debt.currency.code})',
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
                        return 'Enter a payment amount greater than 0';
                      }
                      if (parsed > remaining + 0.0001) {
                        return 'Payment cannot exceed remaining balance (${CurrencyFormatter.format(remaining, debt.currency)})';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppDatePickerField(
                    label: 'Payment Date',
                    selectedDate: paymentDate,
                    onDateSelected: (d) =>
                        setSheetState(() => paymentDate = d),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppTextField(
                    controller: notesCtrl,
                    label: 'Notes (optional)',
                    hintText: 'e.g., Bank transfer, cash payment',
                  ),
                  const SizedBox(height: AppSpacing.md),
                  InkWell(
                    onTap: () => setSheetState(() {
                      receiptLabel = receiptLabel == null
                          ? 'payment_receipt_${paymentDate.month}_${paymentDate.day}.jpg'
                          : null;
                    }),
                    borderRadius: BorderRadius.circular(AppRadii.input),
                    child: Container(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      decoration: BoxDecoration(
                        color: colors.secondarySurface,
                        borderRadius: BorderRadius.circular(AppRadii.input),
                        border: Border.all(color: colors.border),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            receiptLabel != null
                                ? Icons.receipt_long_outlined
                                : Icons.add_a_photo_outlined,
                            color: receiptLabel != null
                                ? colors.primaryAccent
                                : colors.secondaryText,
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Text(
                              receiptLabel ?? 'Attach receipt photo (optional)',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(sheetCtx).textTheme.bodyMedium,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AppPrimaryButton(
                    label: 'Record Payment',
                    icon: Icons.check_outlined,
                    onPressed: () {
                      if (!(formKey.currentState?.validate() ?? false)) return;
                      final amt = double.parse(
                        amountCtrl.text.replaceAll(',', '').trim(),
                      );
                      final newPayment = DebtPaymentRecord(
                        id: 'p-${DateTime.now().millisecondsSinceEpoch}',
                        amount: amt,
                        date: paymentDate,
                        notes: notesCtrl.text.trim().isEmpty
                            ? null
                            : notesCtrl.text.trim(),
                        receiptLabel: receiptLabel,
                      );
                      setState(() {
                        final idx = _debts.indexWhere((d) => d.id == debt.id);
                        if (idx != -1) {
                          _debts[idx] = debt.copyWith(
                            payments: [newPayment, ...debt.payments],
                          );
                        }
                      });
                      Navigator.of(sheetCtx).pop();
                      AppNotifications.showSuccess(
                        context,
                        'Payment recorded (${CurrencyFormatter.format(amt, debt.currency)})',
                      );
                    },
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _openDebtDetails(DebtRecord debt) async {
    await AppBottomSheet.show<void>(
      context,
      title: debt.name,
      child: SingleChildScrollView(
        child: Builder(
          builder: (sheetCtx) {
            final colors = sheetCtx.appColors;
            final textTheme = Theme.of(sheetCtx).textTheme;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${debt.debtType.label}${debt.creditorName != null ? ' • ${debt.creditorName}' : ''}',
                  style: textTheme.bodyMedium,
                ),
                const SizedBox(height: AppSpacing.md),
                Container(
                  padding: AppSpacing.compactCardPadding,
                  decoration: BoxDecoration(
                    color: colors.secondarySurface,
                    borderRadius: BorderRadius.circular(AppRadii.input),
                  ),
                  child: Column(
                    children: [
                      _DetailRow(
                        label: 'Original Amount',
                        value: CurrencyFormatter.format(
                          debt.originalAmount,
                          debt.currency,
                          masked: _hideAmounts,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      _DetailRow(
                        label: 'Amount Paid',
                        value: CurrencyFormatter.format(
                          debt.totalPaid,
                          debt.currency,
                          masked: _hideAmounts,
                        ),
                        valueColor: colors.positive,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      _DetailRow(
                        label: 'Remaining Balance',
                        value: CurrencyFormatter.format(
                          debt.remainingBalance,
                          debt.currency,
                          masked: _hideAmounts,
                        ),
                      ),
                      if (debt.dueDate != null) ...[
                        const SizedBox(height: AppSpacing.xs),
                        _DetailRow(
                          label: 'Due Date',
                          value: DateFormatter.shortDate(debt.dueDate!),
                        ),
                      ],
                      const SizedBox(height: AppSpacing.xs),
                      _DetailRow(
                        label: 'Arrangement',
                        value: debt.arrangement.label,
                      ),
                      if (debt.expectedMonthlyPayment != null) ...[
                        const SizedBox(height: AppSpacing.xs),
                        _DetailRow(
                          label: 'Monthly Payment',
                          value: CurrencyFormatter.format(
                            debt.expectedMonthlyPayment!,
                            debt.currency,
                            masked: _hideAmounts,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (debt.notes != null && debt.notes!.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.md),
                  Text('Notes', style: textTheme.labelMedium),
                  const SizedBox(height: 4),
                  Text(debt.notes!, style: textTheme.bodyMedium),
                ],
                if (debt.statementLabel != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    children: [
                      Icon(
                        Icons.description_outlined,
                        size: 16,
                        color: colors.primaryAccent,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: Text(
                          debt.statementLabel!,
                          style: textTheme.bodySmall,
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: AppSpacing.lg),
                Text('Payment History', style: textTheme.titleMedium),
                const SizedBox(height: AppSpacing.xs),
                if (debt.payments.isEmpty)
                  Text(
                    'No payments recorded yet.',
                    style: textTheme.bodySmall,
                  )
                else
                  for (final p in debt.payments)
                    PaymentHistoryItem(
                      amount: p.amount,
                      currency: debt.currency,
                      date: p.date,
                      note: p.notes,
                      hideAmount: _hideAmounts,
                    ),
                const SizedBox(height: AppSpacing.lg),
                if (debt.remainingBalance > 0 && !debt.isArchived) ...[
                  AppPrimaryButton(
                    label: 'Add Payment',
                    icon: Icons.add_outlined,
                    onPressed: () {
                      Navigator.of(sheetCtx).pop();
                      _openAddPaymentSheet(debt);
                    },
                  ),
                  const SizedBox(height: AppSpacing.sm),
                ],
                Row(
                  children: [
                    Expanded(
                      child: AppSecondaryButton(
                        label: 'Edit Debt',
                        icon: Icons.edit_outlined,
                        onPressed: () {
                          Navigator.of(sheetCtx).pop();
                          _openDebtForm(existing: debt);
                        },
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: AppSecondaryButton(
                        label: debt.isArchived ? 'Unarchive' : 'Archive',
                        icon: debt.isArchived
                            ? Icons.unarchive_outlined
                            : Icons.archive_outlined,
                        onPressed: () async {
                          final confirmed = await AppConfirmDialog.show(
                            sheetCtx,
                            title: debt.isArchived
                                ? 'Restore debt?'
                                : 'Archive debt?',
                            message: debt.isArchived
                                ? 'Move "${debt.name}" back to active Utang List?'
                                : 'Archive "${debt.name}"? Payment history will remain preserved.',
                            confirmLabel:
                                debt.isArchived ? 'Restore' : 'Archive',
                          );
                          if (!confirmed || !mounted) return;
                          setState(() {
                            final idx =
                                _debts.indexWhere((d) => d.id == debt.id);
                            if (idx != -1) {
                              _debts[idx] = debt.copyWith(
                                isArchived: !debt.isArchived,
                              );
                            }
                          });
                          if (sheetCtx.mounted) Navigator.of(sheetCtx).pop();
                          AppNotifications.showSuccess(
                            context,
                            debt.isArchived
                                ? 'Debt restored'
                                : 'Debt archived',
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;
    final filtered = _filteredDebts;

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
                            Text('Utang List', style: textTheme.headlineMedium),
                            const SizedBox(height: 2),
                            Text(
                              'Personal debt notebook (separate from expenses)',
                              style: textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      _UtangIconBtn(
                        icon: _hideAmounts
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        tooltip:
                            _hideAmounts ? 'Reveal amounts' : 'Hide amounts',
                        onPressed: _toggleHideAmounts,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      _UtangIconBtn(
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
                        children: UtangViewState.values.map((s) {
                          final label = switch (s) {
                            UtangViewState.standard => 'Default',
                            UtangViewState.empty => 'Empty',
                            UtangViewState.loading => 'Loading',
                            UtangViewState.error => 'Error',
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

                  if (_viewState == UtangViewState.loading)
                    const AppLoadingState(cardCount: 3)
                  else if (_viewState == UtangViewState.error)
                    AppErrorState(
                      onRetry: () =>
                          setState(() => _viewState = UtangViewState.standard),
                    )
                  else if (_viewState == UtangViewState.empty)
                    AppEmptyState(
                      icon: Icons.receipt_long_outlined,
                      title: 'No debts recorded',
                      message:
                          'Keep track of credit cards, loans, installments, or borrowed money in one calm notebook.',
                      actionLabel: 'Add Debt',
                      onAction: () => _openDebtForm(),
                    )
                  else ...[
                    // Summary Card (PHP & USD remaining separate)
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
                            'Remaining Balances',
                            style: textTheme.labelMedium,
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          _RemainingLine(
                            currency: AppCurrency.php,
                            amount: _remainingTotal(AppCurrency.php),
                            hideAmounts: _hideAmounts,
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Divider(color: colors.border, height: 1),
                          const SizedBox(height: AppSpacing.sm),
                          _RemainingLine(
                            currency: AppCurrency.usd,
                            amount: _remainingTotal(AppCurrency.usd),
                            hideAmounts: _hideAmounts,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),

                    AppPrimaryButton(
                      label: 'Add Debt',
                      icon: Icons.add_outlined,
                      onPressed: () => _openDebtForm(),
                    ),
                    const SizedBox(height: AppSpacing.md),

                    // Active / Archived + DebtType filter
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _UtangFilterChip(
                            label: 'Active',
                            selected: !_showArchived && _typeFilter == null,
                            onTap: () => setState(() {
                              _showArchived = false;
                              _typeFilter = null;
                            }),
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          for (final t in DebtType.values) ...[
                            _UtangFilterChip(
                              label: t.label,
                              selected: !_showArchived && _typeFilter == t,
                              onTap: () => setState(() {
                                _showArchived = false;
                                _typeFilter = t;
                              }),
                            ),
                            const SizedBox(width: AppSpacing.xs),
                          ],
                          _UtangFilterChip(
                            label: 'Archived',
                            selected: _showArchived,
                            onTap: () => setState(() {
                              _showArchived = true;
                              _typeFilter = null;
                            }),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),

                    if (filtered.isEmpty)
                      AppEmptyState(
                        icon: Icons.receipt_long_outlined,
                        title: _showArchived
                            ? 'No archived debts'
                            : 'No debts in this category',
                        message: _showArchived
                            ? 'Archived debts and their payment histories will appear here.'
                            : 'Add a debt record or switch filters to view other entries.',
                      )
                    else
                      for (final debt in filtered) ...[
                        DebtCard(
                          creditorName: debt.displayTitle,
                          category: debt.debtType.label,
                          originalAmount: debt.originalAmount,
                          paidAmount: debt.totalPaid,
                          currency: debt.currency,
                          dueDate: debt.dueDate ?? debt.startDate,
                          status: debt.statusOn(_referenceDate),
                          hideAmounts: _hideAmounts,
                          onTap: () => _openDebtDetails(debt),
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

class _RemainingLine extends StatelessWidget {
  const _RemainingLine({
    required this.currency,
    required this.amount,
    required this.hideAmounts,
  });

  final AppCurrency currency;
  final double amount;
  final bool hideAmounts;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;
    return Row(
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
            CurrencyFormatter.format(amount, currency, masked: hideAmounts),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.figure(context, fontSize: 22),
          ),
        ),
      ],
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.label,
    required this.value,
    this.valueColor,
  });

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(child: Text(label, style: textTheme.bodySmall)),
        const SizedBox(width: AppSpacing.sm),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: AppTypography.figure(
              context,
              fontSize: 14,
              color: valueColor,
            ),
          ),
        ),
      ],
    );
  }
}

class _UtangIconBtn extends StatelessWidget {
  const _UtangIconBtn({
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

class _UtangFilterChip extends StatelessWidget {
  const _UtangFilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      showCheckmark: false,
      backgroundColor: colors.surface,
      selectedColor: colors.accentSoft,
      side: BorderSide(
        color: selected ? colors.primaryAccent : colors.border,
      ),
      labelStyle: Theme.of(context).textTheme.labelSmall?.copyWith(
        color: selected ? colors.primaryAccent : colors.secondaryText,
        fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
      ),
    );
  }
}
