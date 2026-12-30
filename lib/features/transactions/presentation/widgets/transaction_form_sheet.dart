import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/widgets/app_dialogs.dart';
import '../../../../core/widgets/category_icon.dart';
import '../../../../core/widgets/transaction_list_item.dart';
import '../../models/transaction_models.dart';

const List<String> _kDefaultAccounts = [
  'Cash',
  'GCash',
  'Bank Account',
  'Wallet',
];

/// Redesigned Add/Edit Income & Expense modal sheet.
///
/// Preserves existing transaction validation, PHP/USD separation, categories,
/// note input, date picker, receipt attachment placeholder, save/update, and
/// delete behavior while delivering the soft minimalist layout with a sticky
/// account + raised Save footer.
class TransactionFormSheet extends StatefulWidget {
  const TransactionFormSheet({
    super.key,
    this.existing,
    this.initialType = TransactionType.expense,
    this.highlightReceipt = false,
    this.noticeMessage,
    required this.onSave,
    this.onDelete,
  });

  final TransactionRecord? existing;
  final TransactionType initialType;
  final bool highlightReceipt;
  final String? noticeMessage;
  final ValueChanged<TransactionRecord> onSave;
  final Future<void> Function()? onDelete;

  static Future<void> show(
    BuildContext context, {
    TransactionRecord? existing,
    TransactionType initialType = TransactionType.expense,
    bool highlightReceipt = false,
    String? noticeMessage,
    required ValueChanged<TransactionRecord> onSave,
    Future<void> Function()? onDelete,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      constraints: const BoxConstraints(maxWidth: 560),
      builder: (_) => TransactionFormSheet(
        existing: existing,
        initialType: initialType,
        highlightReceipt: highlightReceipt,
        noticeMessage: noticeMessage,
        onSave: onSave,
        onDelete: onDelete,
      ),
    );
  }

  @override
  State<TransactionFormSheet> createState() => _TransactionFormSheetState();
}

class _TransactionFormSheetState extends State<TransactionFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amountCtrl;
  late final TextEditingController _noteCtrl;

  late TransactionType _type;
  late AppCurrency _currency;
  late String _category;
  late DateTime _selectedDate;
  late TimeOfDay _selectedTime;
  String? _receiptLabel;
  String _selectedAccount = _kDefaultAccounts.first;
  bool _isRecurring = false;
  bool _showAllCategories = false;
  String? _amountError;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _type = existing?.type ?? widget.initialType;
    _currency = existing?.currency ?? AppCurrency.php;
    _category =
        existing?.category ?? TransactionCategories.forType(_type).first;
    _selectedDate = existing?.date ?? DateTime(2026, 12, 29);
    _selectedTime = const TimeOfDay(hour: 17, minute: 2);
    _receiptLabel = existing?.receiptLabel;
    _amountCtrl = TextEditingController(
      text: existing != null ? existing.amount.toStringAsFixed(2) : '',
    );
    _noteCtrl = TextEditingController(text: existing?.title ?? '');
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  void _switchType(TransactionType next) {
    if (_type == next) return;
    setState(() {
      _type = next;
      final cats = TransactionCategories.forType(next);
      if (!cats.contains(_category)) {
        _category = cats.first;
      }
      _showAllCategories = false;
    });
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked != null && mounted) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime,
    );
    if (picked != null && mounted) {
      setState(() => _selectedTime = picked);
    }
  }

  Future<void> _pickAccount() async {
    final colors = context.appColors;
    final chosen = await showModalBottomSheet<String>(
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
              Text(
                'Select Account',
                style: Theme.of(ctx).textTheme.titleLarge,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Account selection is a local UI preview and does not change the saved database schema.',
                style: Theme.of(ctx).textTheme.bodySmall,
              ),
              const SizedBox(height: AppSpacing.sm),
              for (final account in _kDefaultAccounts)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    Icons.account_balance_wallet_outlined,
                    color: account == _selectedAccount
                        ? colors.primaryAccent
                        : colors.secondaryText,
                  ),
                  title: Text(account),
                  trailing: account == _selectedAccount
                      ? Icon(
                          Icons.check_circle_outline,
                          color: colors.primaryAccent,
                        )
                      : null,
                  onTap: () => Navigator.of(ctx).pop(account),
                ),
            ],
          ),
        ),
      ),
    );
    if (chosen != null && mounted) {
      setState(() => _selectedAccount = chosen);
    }
  }

  Future<String?> _showAddCategoryDialog(BuildContext dialogParentContext) {
    return showDialog<String>(
      context: dialogParentContext,
      builder: (_) => _AddCategoryDialog(type: _type),
    );
  }

  Future<void> _handleAddCategory({BuildContext? fromSheet}) async {
    final targetCtx = fromSheet ?? context;
    final created = await _showAddCategoryDialog(targetCtx);
    if (created != null && mounted) {
      setState(() {
        _category = created;
        _showAllCategories = true;
      });
      if (fromSheet != null && fromSheet.mounted) {
        Navigator.of(fromSheet).pop(created);
      }
    }
  }

  Future<void> _openAllCategories() async {
    final colors = context.appColors;
    final categories = TransactionCategories.forType(_type);
    final chosen = await showModalBottomSheet<String>(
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
              Text(
                _type == TransactionType.income
                    ? 'Income Categories'
                    : 'Expense Categories',
                style: Theme.of(ctx).textTheme.titleLarge,
              ),
              const SizedBox(height: AppSpacing.md),
              Flexible(
                child: SingleChildScrollView(
                  child: Wrap(
                    spacing: AppSpacing.xs,
                    runSpacing: AppSpacing.xs,
                    children: [
                      ...categories.map((cat) {
                        return _CategoryChip(
                          label: cat,
                          icon: TransactionCategories.iconFor(cat, _type),
                          svgAssetPath:
                              TransactionCategories.svgAssetFor(cat, _type),
                          selected: cat == _category,
                          onTap: () => Navigator.of(ctx).pop(cat),
                        );
                      }),
                      _AddCategoryChip(
                        onTap: () => _handleAddCategory(fromSheet: ctx),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (chosen != null && mounted) {
      setState(() => _category = chosen);
    }
  }

  void _toggleReceiptPlaceholder(String source) {
    setState(() {
      if (_receiptLabel != null) {
        _receiptLabel = null;
      } else {
        _receiptLabel =
            'receipt_${source}_${_selectedDate.month}_${_selectedDate.day}.jpg';
      }
    });
  }

  void _handleSave() {
    final parsedAmount = double.tryParse(
      _amountCtrl.text.replaceAll(',', '').trim(),
    );
    final formValid = _formKey.currentState?.validate() ?? false;
    if (parsedAmount == null || parsedAmount <= 0) {
      setState(() => _amountError = 'Enter a valid amount greater than 0');
      return;
    }
    setState(() => _amountError = null);
    if (!formValid) return;

    final combinedDate = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
      _selectedTime.hour,
      _selectedTime.minute,
    );

    final record = TransactionRecord(
      id: widget.existing?.id ?? 'tx-${DateTime.now().millisecondsSinceEpoch}',
      title: _noteCtrl.text.trim(),
      category: _category,
      date: combinedDate,
      amount: parsedAmount,
      currency: _currency,
      type: _type,
      icon: TransactionCategories.iconFor(_category, _type),
      receiptLabel: _receiptLabel,
    );
    Navigator.of(context).pop();
    widget.onSave(record);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;
    final viewInsetsBottom = MediaQuery.viewInsetsOf(context).bottom;
    final categories = TransactionCategories.forType(_type);
    final visibleCategories = _showAllCategories
        ? categories
        : categories.take(6).toList();
    if (!visibleCategories.contains(_category) &&
        categories.contains(_category)) {
      visibleCategories.add(_category);
    }
    final isIncome = _type == TransactionType.income;
    final saveLabel = widget.existing == null
        ? (isIncome ? 'Save Income' : 'Save Expense')
        : (isIncome ? 'Update Income' : 'Update Expense');
    final recurringLabel = isIncome
        ? 'Set as recurring income'
        : 'Set as recurring expense';
    final formattedTime = _selectedTime.format(context);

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
                // Header: centered drag handle, circular close button, compact segmented control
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
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: _CompactTypeSwitch(
                                  selectedType: _type,
                                  onChanged: _switchType,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 44),
                        ],
                      ),
                    ],
                  ),
                ),

                // Scrollable main form content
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
                          if (widget.noticeMessage != null) ...[
                            Container(
                              padding: const EdgeInsets.all(AppSpacing.sm),
                              decoration: BoxDecoration(
                                color: colors.accentSoft,
                                borderRadius:
                                    BorderRadius.circular(AppRadii.cardCompact),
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
                                      widget.noticeMessage!,
                                      style: textTheme.bodySmall?.copyWith(
                                        color: colors.primaryText,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: AppSpacing.md),
                          ],

                          // Amount hero section: compact currency selector left, bold centered amount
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
                                              autofocus: false,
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
                                    // Balance the left currency button so amount stays centered
                                    const SizedBox(width: 48),
                                  ],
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

                          // Note field card with subtle leading document icon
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
                                  Icons.description_outlined,
                                  size: 20,
                                  color: colors.secondaryText
                                      .withValues(alpha: 0.75),
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                Expanded(
                                  child: TextFormField(
                                    controller: _noteCtrl,
                                    textCapitalization:
                                        TextCapitalization.sentences,
                                    style: textTheme.bodyMedium?.copyWith(
                                      color: colors.primaryText,
                                    ),
                                    decoration: InputDecoration(
                                      hintText: 'Add a note...',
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
                                        return 'Please enter a description';
                                      }
                                      return null;
                                    },
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: AppSpacing.lg),

                          // Category section
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'CATEGORY',
                                  style: textTheme.labelSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.8,
                                    color: colors.secondaryText,
                                  ),
                                ),
                              ),
                              TextButton(
                                onPressed: _openAllCategories,
                                style: TextButton.styleFrom(
                                  minimumSize: const Size(0, 36),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppSpacing.xs,
                                  ),
                                  foregroundColor: colors.primaryAccent,
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      'View all',
                                      style: textTheme.labelMedium?.copyWith(
                                        color: colors.primaryAccent,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(width: 2),
                                    Icon(
                                      Icons.keyboard_arrow_down_rounded,
                                      size: 16,
                                      color: colors.primaryAccent,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Wrap(
                            spacing: AppSpacing.xs,
                            runSpacing: AppSpacing.xs,
                            children: [
                              ...visibleCategories.map((cat) {
                                return _CategoryChip(
                                  label: cat,
                                  icon: TransactionCategories.iconFor(
                                    cat,
                                    _type,
                                  ),
                                  svgAssetPath: TransactionCategories
                                      .svgAssetFor(cat, _type),
                                  selected: cat == _category,
                                  onTap: () => setState(() => _category = cat),
                                );
                              }),
                              _AddCategoryChip(onTap: _handleAddCategory),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.lg),

                          // LOGGED AT section (side-by-side Date & Time boxes)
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
                                  'LOGGED AT',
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
                                      child: _LoggedAtBox(
                                        icon: Icons.calendar_today_outlined,
                                        value: DateFormatter.fullDate(
                                          _selectedDate,
                                        ),
                                        onTap: _pickDate,
                                      ),
                                    ),
                                    const SizedBox(width: AppSpacing.xs),
                                    Expanded(
                                      flex: 2,
                                      child: _LoggedAtBox(
                                        icon: Icons.access_time_rounded,
                                        value: formattedTime,
                                        onTap: _pickTime,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),

                          // IMAGE attachment section (matches reference: plain label, square camera btn + wide photos card)
                          Text(
                            'IMAGE',
                            style: textTheme.labelSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.8,
                              color: colors.secondaryText,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          if (_receiptLabel != null)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.md,
                                vertical: AppSpacing.sm,
                              ),
                              decoration: BoxDecoration(
                                color: colors.accentSoft,
                                borderRadius: BorderRadius.circular(
                                  AppRadii.cardCompact,
                                ),
                                border: Border.all(
                                  color: widget.highlightReceipt
                                      ? colors.primaryAccent
                                      : colors.border,
                                  width: widget.highlightReceipt ? 1.5 : 1.0,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.receipt_long_outlined,
                                    size: AppSizes.iconMd,
                                    color: colors.primaryAccent,
                                  ),
                                  const SizedBox(width: AppSpacing.sm),
                                  Expanded(
                                    child: Text(
                                      _receiptLabel!,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: textTheme.bodyMedium,
                                    ),
                                  ),
                                  TextButton(
                                    onPressed: () => setState(
                                      () => _receiptLabel = null,
                                    ),
                                    style: TextButton.styleFrom(
                                      foregroundColor: colors.negative,
                                      minimumSize: const Size(0, 36),
                                    ),
                                    child: const Text('Remove'),
                                  ),
                                ],
                              ),
                            )
                          else
                            Row(
                              children: [
                                Material(
                                  color: colors.surface,
                                  borderRadius: BorderRadius.circular(
                                    AppRadii.cardCompact,
                                  ),
                                  child: InkWell(
                                    onTap: () => _toggleReceiptPlaceholder(
                                      'camera',
                                    ),
                                    borderRadius: BorderRadius.circular(
                                      AppRadii.cardCompact,
                                    ),
                                    child: Tooltip(
                                      message: 'Attach photo',
                                      child: Container(
                                        width: 52,
                                        height: 52,
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(
                                            AppRadii.cardCompact,
                                          ),
                                          border: Border.all(
                                            color: widget.highlightReceipt
                                                ? colors.primaryAccent
                                                : colors.border,
                                            width: widget.highlightReceipt
                                                ? 1.5
                                                : 1.0,
                                          ),
                                        ),
                                        child: Icon(
                                          Icons.photo_camera_outlined,
                                          size: 22,
                                          color: colors.secondaryText,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                Expanded(
                                  child: Material(
                                    color: colors.surface,
                                    borderRadius: BorderRadius.circular(
                                      AppRadii.cardCompact,
                                    ),
                                    child: InkWell(
                                      onTap: () => _toggleReceiptPlaceholder(
                                        'photo',
                                      ),
                                      borderRadius: BorderRadius.circular(
                                        AppRadii.cardCompact,
                                      ),
                                      child: Container(
                                        height: 52,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: AppSpacing.md,
                                        ),
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(
                                            AppRadii.cardCompact,
                                          ),
                                          border: Border.all(
                                            color: widget.highlightReceipt
                                                ? colors.primaryAccent
                                                : colors.border,
                                            width: widget.highlightReceipt
                                                ? 1.5
                                                : 1.0,
                                          ),
                                        ),
                                        child: Row(
                                          children: [
                                            Icon(
                                              Icons.photo_library_outlined,
                                              size: 20,
                                              color: colors.primaryAccent,
                                            ),
                                            const SizedBox(
                                              width: AppSpacing.sm,
                                            ),
                                            Expanded(
                                              child: Text(
                                                'Choose from photos',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: textTheme.bodyMedium
                                                    ?.copyWith(
                                                  color: colors.secondaryText,
                                                  fontWeight: FontWeight.w500,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          const SizedBox(height: AppSpacing.md),

                          // Recurring transaction section (ultra-clean card matching reference)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.md,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: colors.surface,
                              borderRadius:
                                  BorderRadius.circular(AppRadii.cardCompact),
                              border: Border.all(color: colors.border),
                            ),
                            child: SwitchListTile.adaptive(
                              contentPadding: EdgeInsets.zero,
                              title: Text(
                                recurringLabel,
                                style: textTheme.titleSmall?.copyWith(
                                  color: colors.primaryText,
                                ),
                              ),
                              value: _isRecurring,
                              activeTrackColor: colors.primaryAccent,
                              onChanged: (v) =>
                                  setState(() => _isRecurring = v),
                            ),
                          ),

                          if (widget.existing != null &&
                              widget.onDelete != null) ...[
                            const SizedBox(height: AppSpacing.md),
                            OutlinedButton.icon(
                              onPressed: () async {
                                final confirmed = await AppConfirmDialog.show(
                                  context,
                                  title: 'Delete transaction?',
                                  message:
                                      'Remove "${widget.existing!.title}" from your transaction list?',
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
                              label: const Text('Delete Transaction'),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),

                // Sticky bottom footer: Account selector (left) + Raised Save button (right)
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
                    child: Row(
                      children: [
                        Expanded(
                          flex: 4,
                          child: _AccountSelectorButton(
                            accountName: _selectedAccount,
                            onTap: _pickAccount,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          flex: 5,
                          child: _RaisedSaveButton(
                            label: saveLabel,
                            onPressed: _handleSave,
                          ),
                        ),
                      ],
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

class _CompactTypeSwitch extends StatelessWidget {
  const _CompactTypeSwitch({
    required this.selectedType,
    required this.onChanged,
  });

  final TransactionType selectedType;
  final ValueChanged<TransactionType> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: colors.secondarySurface,
        borderRadius: BorderRadius.circular(AppRadii.pill),
        border: Border.all(color: colors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _CompactTypePill(
            label: 'Expense',
            selected: selectedType == TransactionType.expense,
            onTap: () => onChanged(TransactionType.expense),
          ),
          _CompactTypePill(
            label: 'Income',
            selected: selectedType == TransactionType.income,
            onTap: () => onChanged(TransactionType.income),
          ),
        ],
      ),
    );
  }
}

class _CompactTypePill extends StatelessWidget {
  const _CompactTypePill({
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
    final textTheme = Theme.of(context).textTheme;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? colors.primaryAccent : Colors.transparent,
          borderRadius: BorderRadius.circular(AppRadii.pill),
        ),
        child: Text(
          label,
          style: textTheme.labelMedium?.copyWith(
            fontWeight: FontWeight.w700,
            color: selected ? colors.onPrimaryAccent : colors.secondaryText,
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

class _AddCategoryDialog extends StatefulWidget {
  const _AddCategoryDialog({required this.type});

  final TransactionType type;

  @override
  State<_AddCategoryDialog> createState() => _AddCategoryDialogState();
}

class _AddCategoryDialogState extends State<_AddCategoryDialog> {
  final TextEditingController _ctrl = TextEditingController();
  String? _errorText;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _submit() {
    final err = TransactionCategories.addCustom(_ctrl.text, widget.type);
    if (err != null) {
      setState(() => _errorText = err);
      return;
    }
    Navigator.of(context).pop(_ctrl.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;
    final typeLabel =
        widget.type == TransactionType.income ? 'Income' : 'Expense';

    return AlertDialog(
      backgroundColor: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.card),
      ),
      title: Text('Add Category', style: textTheme.titleLarge),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _ctrl,
              autofocus: true,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                labelText: 'Category name',
                hintText: widget.type == TransactionType.income
                    ? 'e.g., Royalties'
                    : 'e.g., Subscriptions',
                errorText: _errorText,
              ),
              onChanged: (_) {
                if (_errorText != null) {
                  setState(() => _errorText = null);
                }
              },
              onSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Available for $typeLabel in this session. Persistent storage will connect to the existing Drift Categories table in Phase 3.',
              style: textTheme.labelSmall?.copyWith(
                color: colors.secondaryText,
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _submit,
          style: FilledButton.styleFrom(
            backgroundColor: colors.primaryAccent,
            foregroundColor: colors.onPrimaryAccent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadii.button),
            ),
          ),
          child: const Text('Add Category'),
        ),
      ],
    );
  }
}

class _AddCategoryChip extends StatelessWidget {
  const _AddCategoryChip({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;
    return Material(
      color: colors.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: colors.primaryAccent.withValues(alpha: 0.65),
              width: 1.2,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.add_rounded, size: 16, color: colors.primaryAccent),
              const SizedBox(width: 4),
              Text(
                'Add',
                style: textTheme.labelMedium?.copyWith(
                  color: colors.primaryAccent,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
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
                    color: selected ? colors.primaryText : colors.primaryText,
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

class _LoggedAtBox extends StatelessWidget {
  const _LoggedAtBox({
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

class _AccountSelectorButton extends StatelessWidget {
  const _AccountSelectorButton({
    required this.accountName,
    required this.onTap,
  });

  final String accountName;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;
    return Material(
      color: colors.surface,
      borderRadius: BorderRadius.circular(AppRadii.button),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadii.button),
        child: Container(
          height: 54,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadii.button),
            border: Border.all(color: colors.border),
          ),
          child: Row(
            children: [
              Icon(
                Icons.account_balance_wallet_outlined,
                size: 18,
                color: colors.secondaryText,
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'ACCOUNT',
                      style: textTheme.labelSmall?.copyWith(
                        fontSize: 9,
                        letterSpacing: 0.6,
                        fontWeight: FontWeight.w700,
                        color: colors.secondaryText,
                      ),
                    ),
                    Text(
                      accountName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.labelMedium?.copyWith(
                        color: colors.primaryText,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 18,
                color: colors.secondaryText,
              ),
            ],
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
