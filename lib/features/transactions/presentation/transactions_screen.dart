import 'package:flutter/material.dart';

import '../../../app/widgets/floating_bottom_nav.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_dialogs.dart';
import '../../../core/widgets/app_header_actions.dart';
import '../../../core/widgets/app_selectors.dart';
import '../../../core/widgets/app_state_views.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/transaction_list_item.dart';
import '../models/transaction_models.dart';

enum TransactionsViewState { standard, empty, loading, error, longHistory }

enum TransactionTypeFilter { all, income, expense }

enum TransactionDateFilter { all, december2026, november2026 }

class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({
    super.key,
    this.isDarkMode = false,
    this.onToggleTheme,
    this.onOpenSettings,
    this.hideAmounts = false,
    this.onToggleHideAmounts,
    this.showStatePreview = false,
  });

  final bool isDarkMode;
  final VoidCallback? onToggleTheme;
  final VoidCallback? onOpenSettings;
  final bool hideAmounts;
  final VoidCallback? onToggleHideAmounts;
  final bool showStatePreview;

  @override
  State<TransactionsScreen> createState() => TransactionsScreenState();
}

class TransactionsScreenState extends State<TransactionsScreen> {
  final TextEditingController _searchController = TextEditingController();
  final List<TransactionRecord> _records =
      List.of(TransactionsMockData.initial);

  TransactionsViewState _viewState = TransactionsViewState.standard;
  TransactionTypeFilter _typeFilter = TransactionTypeFilter.all;
  TransactionDateFilter _dateFilter = TransactionDateFilter.all;
  String _categoryFilter = 'All';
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

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<TransactionRecord> get _sourceRecords {
    if (_viewState == TransactionsViewState.longHistory) {
      return TransactionsMockData.longHistory;
    }
    return _records;
  }

  List<String> get _availableCategories {
    final cats = _sourceRecords.map((e) => e.category).toSet().toList()..sort();
    return ['All', ...cats];
  }

  List<TransactionRecord> get _filteredRecords {
    final query = _searchController.text.trim().toLowerCase();
    return _sourceRecords.where((tx) {
      if (_typeFilter == TransactionTypeFilter.income &&
          tx.type != TransactionType.income) {
        return false;
      }
      if (_typeFilter == TransactionTypeFilter.expense &&
          tx.type != TransactionType.expense) {
        return false;
      }
      if (_dateFilter == TransactionDateFilter.december2026 &&
          !(tx.date.year == 2026 && tx.date.month == 12)) {
        return false;
      }
      if (_dateFilter == TransactionDateFilter.november2026 &&
          !(tx.date.year == 2026 && tx.date.month == 11)) {
        return false;
      }
      if (_categoryFilter != 'All' && tx.category != _categoryFilter) {
        return false;
      }
      if (query.isNotEmpty) {
        final matchesTitle = tx.title.toLowerCase().contains(query);
        final matchesCategory = tx.category.toLowerCase().contains(query);
        if (!matchesTitle && !matchesCategory) return false;
      }
      return true;
    }).toList()
      ..sort((a, b) => b.date.compareTo(a.date));
  }

  Map<String, List<TransactionRecord>> _groupByDate(
    List<TransactionRecord> items,
  ) {
    final grouped = <String, List<TransactionRecord>>{};
    for (final item in items) {
      final key = DateFormatter.shortDate(item.date);
      grouped.putIfAbsent(key, () => []).add(item);
    }
    return grouped;
  }

  double _sumFor(
    List<TransactionRecord> items,
    AppCurrency currency,
    TransactionType type,
  ) {
    return items
        .where((e) => e.currency == currency && e.type == type)
        .fold(0.0, (sum, e) => sum + e.amount);
  }

  Future<void> openTransactionForm({
    TransactionType initialType = TransactionType.expense,
    bool highlightReceipt = false,
    String? noticeMessage,
  }) =>
      _openTransactionForm(
        initialType: initialType,
        highlightReceipt: highlightReceipt,
        noticeMessage: noticeMessage,
      );

  Future<void> _openTransactionForm({
    TransactionRecord? existing,
    TransactionType? initialType,
    bool highlightReceipt = false,
    String? noticeMessage,
  }) async {
    final formKey = GlobalKey<FormState>();
    TransactionType type =
        existing?.type ?? initialType ?? TransactionType.expense;
    AppCurrency currency = existing?.currency ?? AppCurrency.php;
    String category = existing?.category ??
        TransactionCategories.forType(type).first;
    DateTime selectedDate = existing?.date ?? DateTime(2026, 12, 6);
    String? receiptLabel = existing?.receiptLabel;

    final amountCtrl = TextEditingController(
      text: existing != null ? existing.amount.toStringAsFixed(2) : '',
    );
    final descCtrl = TextEditingController(text: existing?.title ?? '');

    await AppBottomSheet.show<void>(
      context,
      title: existing == null ? 'Add Transaction' : 'Edit Transaction',
      child: StatefulBuilder(
        builder: (sheetCtx, setSheetState) {
          final categories = TransactionCategories.forType(type);
          if (!categories.contains(category)) {
            category = categories.first;
          }
          final colors = sheetCtx.appColors;

          return Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (noticeMessage != null) ...[
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.sm),
                      decoration: BoxDecoration(
                        color: colors.accentSoft,
                        borderRadius: BorderRadius.circular(AppRadii.input),
                        border: Border.all(color: colors.border),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.info_outline,
                            size: AppSizes.iconSm,
                            color: colors.primaryAccent,
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Expanded(
                            child: Text(
                              noticeMessage,
                              style: Theme.of(sheetCtx)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(color: colors.primaryText),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  Row(
                    children: [
                      Expanded(
                        child: _SegmentChip(
                          label: 'Expense',
                          icon: Icons.arrow_upward_outlined,
                          selected: type == TransactionType.expense,
                          onTap: () => setSheetState(() {
                            type = TransactionType.expense;
                            category =
                                TransactionCategories.forType(type).first;
                          }),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: _SegmentChip(
                          label: 'Income',
                          icon: Icons.arrow_downward_outlined,
                          selected: type == TransactionType.income,
                          onTap: () => setSheetState(() {
                            type = TransactionType.income;
                            category =
                                TransactionCategories.forType(type).first;
                          }),
                        ),
                      ),
                    ],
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
                    label: 'Amount (${currency.code})',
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
                        return 'Enter a valid amount greater than 0';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppDropdownField<String>(
                    label: 'Category',
                    value: category,
                    prefixIcon: Icons.category_outlined,
                    items: categories
                        .map(
                          (cat) => DropdownMenuItem(
                            value: cat,
                            child: Text(cat),
                          ),
                        )
                        .toList(),
                    onChanged: (val) {
                      if (val != null) setSheetState(() => category = val);
                    },
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppTextField(
                    controller: descCtrl,
                    label: 'Description',
                    hintText: 'e.g., Weekly groceries, Client invoice',
                    prefixIcon: Icons.edit_note_outlined,
                    validator: (val) {
                      if (val == null || val.trim().isEmpty) {
                        return 'Please enter a description';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppDatePickerField(
                    selectedDate: selectedDate,
                    onDateSelected: (d) =>
                        setSheetState(() => selectedDate = d),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  // Optional receipt photo attachment
                  InkWell(
                    onTap: () => setSheetState(() {
                      receiptLabel = receiptLabel == null
                          ? 'receipt_${selectedDate.month}_${selectedDate.day}.jpg'
                          : null;
                    }),
                    borderRadius: BorderRadius.circular(AppRadii.input),
                    child: Container(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      decoration: BoxDecoration(
                        color: highlightReceipt
                            ? colors.accentSoft
                            : colors.secondarySurface,
                        borderRadius: BorderRadius.circular(AppRadii.input),
                        border: Border.all(
                          color: highlightReceipt
                              ? colors.primaryAccent
                              : colors.border,
                          width: highlightReceipt ? 1.5 : 1.0,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            receiptLabel != null
                                ? Icons.receipt_long_outlined
                                : Icons.add_a_photo_outlined,
                            size: AppSizes.iconMd,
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
                          if (receiptLabel != null)
                            Text(
                              'Remove',
                              style: Theme.of(sheetCtx)
                                  .textTheme
                                  .labelSmall
                                  ?.copyWith(color: colors.negative),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AppPrimaryButton(
                    label: existing == null
                        ? 'Save Transaction'
                        : 'Update Transaction',
                    icon: Icons.check_outlined,
                    onPressed: () {
                      if (!(formKey.currentState?.validate() ?? false)) return;
                      final amount = double.parse(
                        amountCtrl.text.replaceAll(',', '').trim(),
                      );
                      final updated = TransactionRecord(
                        id: existing?.id ??
                            'tx-${DateTime.now().millisecondsSinceEpoch}',
                        title: descCtrl.text.trim(),
                        category: category,
                        date: selectedDate,
                        amount: amount,
                        currency: currency,
                        type: type,
                        icon: TransactionCategories.iconFor(category, type),
                        receiptLabel: receiptLabel,
                      );
                      setState(() {
                        if (existing == null) {
                          _records.insert(0, updated);
                        } else {
                          final idx = _records
                              .indexWhere((e) => e.id == existing.id);
                          if (idx != -1) _records[idx] = updated;
                        }
                        if (_viewState == TransactionsViewState.empty) {
                          _viewState = TransactionsViewState.standard;
                        }
                      });
                      Navigator.of(sheetCtx).pop();
                      AppNotifications.showSuccess(
                        context,
                        existing == null
                            ? 'Transaction added'
                            : 'Transaction updated',
                      );
                    },
                  ),
                  if (existing != null) ...[
                    const SizedBox(height: AppSpacing.sm),
                    AppSecondaryButton(
                      label: 'Delete Transaction',
                      icon: Icons.delete_outline,
                      onPressed: () async {
                        final confirmed = await AppConfirmDialog.show(
                          sheetCtx,
                          title: 'Delete transaction?',
                          message:
                              'Remove "${existing.title}" from your transaction list?',
                          confirmLabel: 'Delete',
                          isDestructive: true,
                        );
                        if (!confirmed || !mounted) return;
                        setState(() {
                          _records.removeWhere((e) => e.id == existing.id);
                        });
                        if (sheetCtx.mounted) Navigator.of(sheetCtx).pop();
                        AppNotifications.showSuccess(
                          context,
                          'Transaction deleted',
                        );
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
    final filtered = _filteredRecords;
    final grouped = _groupByDate(filtered);

    final incomePhp =
        _sumFor(filtered, AppCurrency.php, TransactionType.income);
    final expensePhp =
        _sumFor(filtered, AppCurrency.php, TransactionType.expense);
    final incomeUsd =
        _sumFor(filtered, AppCurrency.usd, TransactionType.income);
    final expenseUsd =
        _sumFor(filtered, AppCurrency.usd, TransactionType.expense);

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
                            Text(
                              'Transactions',
                              style: textTheme.headlineMedium,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'PHP and USD totals shown separately',
                              style: textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      AppHeaderActions(
                        hideAmounts: _hideAmounts,
                        onToggleHideAmounts: _toggleHideAmounts,
                        onOpenSettings: widget.onOpenSettings,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),

                  if (widget.showStatePreview) ...[
                    _TxStateStrip(
                      selected: _viewState,
                      onChanged: (s) => setState(() => _viewState = s),
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],

                  if (_viewState == TransactionsViewState.loading)
                    const AppLoadingState(cardCount: 3)
                  else if (_viewState == TransactionsViewState.error)
                    AppErrorState(
                      onRetry: () => setState(
                        () => _viewState = TransactionsViewState.standard,
                      ),
                    )
                  else if (_viewState == TransactionsViewState.empty)
                    AppEmptyState(
                      icon: Icons.swap_horiz_outlined,
                      title: 'No transactions yet',
                      message:
                          'Record your income or expenses in PHP or USD to see your history here.',
                      actionLabel: 'Add Transaction',
                      onAction: () => _openTransactionForm(),
                    )
                  else ...[
                    // Monthly Summary Card (PHP & USD separate)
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
                            'Filtered Summary',
                            style: textTheme.labelMedium,
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          _CurrencySummaryLine(
                            currency: AppCurrency.php,
                            income: incomePhp,
                            expense: expensePhp,
                            hideAmounts: _hideAmounts,
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Divider(color: colors.border, height: 1),
                          const SizedBox(height: AppSpacing.sm),
                          _CurrencySummaryLine(
                            currency: AppCurrency.usd,
                            income: incomeUsd,
                            expense: expenseUsd,
                            hideAmounts: _hideAmounts,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),

                    AppPrimaryButton(
                      label: 'Add Transaction',
                      icon: Icons.add_outlined,
                      onPressed: () => _openTransactionForm(),
                    ),
                    const SizedBox(height: AppSpacing.md),

                    // Search
                    AppSearchField(
                      controller: _searchController,
                      hintText: 'Search description or category...',
                      onChanged: (_) => setState(() {}),
                      onClear: () => setState(() {}),
                    ),
                    const SizedBox(height: AppSpacing.sm),

                    // Type filter chips
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _FilterChip(
                            label: 'All',
                            selected:
                                _typeFilter == TransactionTypeFilter.all,
                            onTap: () => setState(
                              () => _typeFilter = TransactionTypeFilter.all,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          _FilterChip(
                            label: 'Income',
                            selected:
                                _typeFilter == TransactionTypeFilter.income,
                            onTap: () => setState(
                              () => _typeFilter = TransactionTypeFilter.income,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          _FilterChip(
                            label: 'Expense',
                            selected:
                                _typeFilter == TransactionTypeFilter.expense,
                            onTap: () => setState(
                              () => _typeFilter = TransactionTypeFilter.expense,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),

                    // Date & Category filters
                    Row(
                      children: [
                        Expanded(
                          child: AppDropdownField<TransactionDateFilter>(
                            value: _dateFilter,
                            items: const [
                              DropdownMenuItem(
                                value: TransactionDateFilter.all,
                                child: Text('All Dates'),
                              ),
                              DropdownMenuItem(
                                value: TransactionDateFilter.december2026,
                                child: Text('Dec 2026'),
                              ),
                              DropdownMenuItem(
                                value: TransactionDateFilter.november2026,
                                child: Text('Nov 2026'),
                              ),
                            ],
                            onChanged: (val) {
                              if (val != null) {
                                setState(() => _dateFilter = val);
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: AppDropdownField<String>(
                            value: _availableCategories.contains(_categoryFilter)
                                ? _categoryFilter
                                : 'All',
                            items: _availableCategories
                                .map(
                                  (c) => DropdownMenuItem(
                                    value: c,
                                    child: Text(
                                      c,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (val) {
                              if (val != null) {
                                setState(() => _categoryFilter = val);
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.lg),

                    if (filtered.isEmpty)
                      AppEmptyState(
                        icon: Icons.search_off_outlined,
                        title: 'No matching transactions',
                        message:
                            'Try clearing your search or adjusting the date and category filters.',
                        actionLabel: 'Reset Filters',
                        onAction: () => setState(() {
                          _searchController.clear();
                          _typeFilter = TransactionTypeFilter.all;
                          _dateFilter = TransactionDateFilter.all;
                          _categoryFilter = 'All';
                        }),
                      )
                    else
                      for (final entry in grouped.entries) ...[
                        Padding(
                          padding: const EdgeInsets.only(
                            bottom: AppSpacing.xs,
                            top: AppSpacing.xs,
                          ),
                          child: Text(
                            entry.key,
                            style: textTheme.labelMedium,
                          ),
                        ),
                        Container(
                          margin: const EdgeInsets.only(bottom: AppSpacing.md),
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md,
                            vertical: AppSpacing.xs,
                          ),
                          decoration: BoxDecoration(
                            color: colors.surface,
                            borderRadius: BorderRadius.circular(AppRadii.card),
                            border: Border.all(color: colors.border),
                          ),
                          child: Column(
                            children: [
                              for (int i = 0;
                                  i < entry.value.length;
                                  i++) ...[
                                TransactionListItem(
                                  title: entry.value[i].title,
                                  category: entry.value[i].category,
                                  date: entry.value[i].date,
                                  amount: entry.value[i].amount,
                                  currency: entry.value[i].currency,
                                  type: entry.value[i].type,
                                  icon: entry.value[i].icon,
                                  hasReceipt: entry.value[i].hasReceipt,
                                  hideAmount: _hideAmounts,
                                  onTap: () => _openTransactionForm(
                                    existing: entry.value[i],
                                  ),
                                ),
                                if (i != entry.value.length - 1)
                                  Divider(color: colors.border, height: 1),
                              ],
                            ],
                          ),
                        ),
                      ],
                    const SizedBox(height: AppSpacing.xl),
                    if (MediaQuery.sizeOf(context).width < 720)
                      const SizedBox(height: kFloatingNavScrollClearance),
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

class _CurrencySummaryLine extends StatelessWidget {
  const _CurrencySummaryLine({
    required this.currency,
    required this.income,
    required this.expense,
    required this.hideAmounts,
  });

  final AppCurrency currency;
  final double income;
  final double expense;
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
            'In ${CurrencyFormatter.format(income, currency, showDecimals: false, masked: hideAmounts)}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.figure(
              context,
              fontSize: 13,
              color: colors.positive,
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
        Expanded(
          child: Text(
            'Out ${CurrencyFormatter.format(expense, currency, showDecimals: false, masked: hideAmounts)}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.end,
            style: AppTypography.figure(
              context,
              fontSize: 13,
              color: colors.negative,
            ),
          ),
        ),
      ],
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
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

class _SegmentChip extends StatelessWidget {
  const _SegmentChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadii.button),
      child: Container(
        height: AppSizes.minTouchTarget,
        decoration: BoxDecoration(
          color: selected ? colors.accentSoft : colors.secondarySurface,
          borderRadius: BorderRadius.circular(AppRadii.button),
          border: Border.all(
            color: selected ? colors.primaryAccent : colors.border,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 16,
              color: selected ? colors.primaryAccent : colors.secondaryText,
            ),
            const SizedBox(width: AppSpacing.xs),
            Text(
              label,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                fontSize: 14,
                color: selected ? colors.primaryAccent : colors.secondaryText,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TxStateStrip extends StatelessWidget {
  const _TxStateStrip({
    required this.selected,
    required this.onChanged,
  });

  final TransactionsViewState selected;
  final ValueChanged<TransactionsViewState> onChanged;

  @override
  Widget build(BuildContext context) {
    final labels = {
      TransactionsViewState.standard: 'Default',
      TransactionsViewState.empty: 'Empty',
      TransactionsViewState.loading: 'Loading',
      TransactionsViewState.error: 'Error',
      TransactionsViewState.longHistory: 'Long',
    };

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: TransactionsViewState.values.map((s) {
          return Padding(
            padding: const EdgeInsets.only(right: AppSpacing.xs),
            child: _FilterChip(
              label: labels[s]!,
              selected: s == selected,
              onTap: () => onChanged(s),
            ),
          );
        }).toList(),
      ),
    );
  }
}
