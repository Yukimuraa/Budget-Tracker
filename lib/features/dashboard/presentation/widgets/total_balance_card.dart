import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/appearance_settings.dart';
import '../../../../core/utils/currency_formatter.dart';

/// Persisted account snapshot used to calculate balances honestly.
@immutable
class AccountBalanceEntry {
  const AccountBalanceEntry({
    required this.id,
    required this.name,
    required this.currency,
    required this.startingBalance,
    this.incomeTotal = 0,
    this.expenseTotal = 0,
    this.icon = Icons.account_balance_wallet_outlined,
  });

  final String id;
  final String name;
  final AppCurrency currency;
  final double startingBalance;
  final double incomeTotal;
  final double expenseTotal;
  final IconData icon;

  /// `Account Balance = Starting Balance + Income - Expenses`.
  double get currentBalance => startingBalance + incomeTotal - expenseTotal;
}

/// Pure balance calculator keeping PHP and USD strictly separated.
abstract final class AccountBalanceCalculator {
  static double totalForCurrency(
    List<AccountBalanceEntry> accounts,
    AppCurrency currency,
  ) {
    return accounts
        .where((a) => a.currency == currency)
        .fold(0.0, (sum, a) => sum + a.currentBalance);
  }

  static double incomeForCurrency(
    List<AccountBalanceEntry> accounts,
    AppCurrency currency,
  ) {
    return accounts
        .where((a) => a.currency == currency)
        .fold(0.0, (sum, a) => sum + a.incomeTotal);
  }

  static double expenseForCurrency(
    List<AccountBalanceEntry> accounts,
    AppCurrency currency,
  ) {
    return accounts
        .where((a) => a.currency == currency)
        .fold(0.0, (sum, a) => sum + a.expenseTotal);
  }
}

/// Prominent Home Total Balance card styled with the editorial acid-lime
/// visual identity (`#D9F24B`, 32px radius, halftone corner texture, dark
/// wallet badge, Instrument Serif display figure, and accessible ink contrast)
/// across Light, Dark, AMOLED, and System theme modes.
///
/// Strictly separates PHP and USD totals and never displays hardcoded fake
/// balances when no persisted accounts are connected.
class TotalBalanceCard extends StatefulWidget {
  const TotalBalanceCard({
    super.key,
    required this.accounts,
    required this.currency,
    required this.hideAmounts,
    this.surfaceColor,
    this.onCurrencyChanged,
    this.initiallyExpanded = false,
  });

  final List<AccountBalanceEntry> accounts;
  final AppCurrency currency;
  final bool hideAmounts;
  final Color? surfaceColor;
  final ValueChanged<AppCurrency>? onCurrencyChanged;
  final bool initiallyExpanded;

  @override
  State<TotalBalanceCard> createState() => _TotalBalanceCardState();
}

class _TotalBalanceCardState extends State<TotalBalanceCard> {
  late bool _expanded = widget.initiallyExpanded;

  @override
  Widget build(BuildContext context) {
    final cardColor = widget.surfaceColor ?? AppColorUtils.defaultLimeColor;
    final ink = AppColorUtils.accessibleForegroundFor(cardColor);
    final isCompact = MediaQuery.sizeOf(context).width < 380;

    final filteredAccounts =
        widget.accounts.where((a) => a.currency == widget.currency).toList();
    final totalBalance = AccountBalanceCalculator.totalForCurrency(
      widget.accounts,
      widget.currency,
    );
    final totalIncome = AccountBalanceCalculator.incomeForCurrency(
      widget.accounts,
      widget.currency,
    );
    final totalExpense = AccountBalanceCalculator.expenseForCurrency(
      widget.accounts,
      widget.currency,
    );

    return ClipRRect(
      borderRadius: BorderRadius.circular(32),
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(32),
        ),
        child: Stack(
          children: [
            // Top-right halftone dot texture matching SafeToSpendCard
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _HalftoneCornerPainter(
                    dotColor: ink.withValues(alpha: 0.14),
                  ),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                isCompact ? 20 : 24,
                isCompact ? 20 : 24,
                isCompact ? 20 : 24,
                isCompact ? 16 : 20,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header row: Dark circular wallet badge + heading + currency pill
                  Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: ink,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.account_balance_wallet_outlined,
                          size: 18,
                          color: cardColor,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'TOTAL BALANCE',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: 'InstrumentSans',
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.9,
                            color: ink,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      if (widget.onCurrencyChanged != null)
                        _CurrencyPill(
                          selected: widget.currency,
                          ink: ink,
                          cardColor: cardColor,
                          onChanged: widget.onCurrencyChanged!,
                        )
                      else
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: ink,
                            borderRadius: BorderRadius.circular(AppRadii.pill),
                          ),
                          child: Text(
                            widget.currency.code,
                            style: TextStyle(
                              fontFamily: 'InstrumentSans',
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: cardColor,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 18),

                  // Hero Balance Figure in Instrument Serif
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      CurrencyFormatter.format(
                        totalBalance,
                        widget.currency,
                        masked: widget.hideAmounts,
                      ),
                      style: TextStyle(
                        fontFamily: 'InstrumentSerif',
                        fontSize: isCompact ? 46 : 52,
                        fontWeight: FontWeight.w400,
                        color: ink,
                        height: 1.05,
                        letterSpacing: -0.8,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Income & Expenses Summary Tiles
                  Row(
                    children: [
                      Expanded(
                        child: _BalanceSummaryTile(
                          label: 'Income',
                          value: CurrencyFormatter.format(
                            totalIncome,
                            widget.currency,
                            masked: widget.hideAmounts,
                          ),
                          icon: Icons.arrow_downward_outlined,
                          ink: ink,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: _BalanceSummaryTile(
                          label: 'Expenses',
                          value: CurrencyFormatter.format(
                            totalExpense,
                            widget.currency,
                            masked: widget.hideAmounts,
                          ),
                          icon: Icons.arrow_upward_outlined,
                          ink: ink,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Subtle dashed divider
                  SizedBox(
                    height: 1,
                    width: double.infinity,
                    child: CustomPaint(
                      painter: _DashedLinePainter(
                        color: ink.withValues(alpha: 0.22),
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),

                  // Expandable Account Breakdown toggle
                  InkWell(
                    onTap: () => setState(() => _expanded = !_expanded),
                    borderRadius: BorderRadius.circular(AppRadii.chip),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 44),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: AppSpacing.xxs,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                filteredAccounts.isEmpty
                                    ? 'Account Breakdown (0)'
                                    : 'Account Breakdown (${filteredAccounts.length})',
                                style: TextStyle(
                                  fontFamily: 'InstrumentSans',
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: ink,
                                ),
                              ),
                            ),
                            AnimatedRotation(
                              turns: _expanded ? 0.5 : 0.0,
                              duration: const Duration(milliseconds: 180),
                              child: Icon(
                                Icons.keyboard_arrow_down_rounded,
                                color: ink,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  AnimatedCrossFade(
                    duration: const Duration(milliseconds: 200),
                    crossFadeState: _expanded
                        ? CrossFadeState.showSecond
                        : CrossFadeState.showFirst,
                    firstChild: const SizedBox(width: double.infinity),
                    secondChild: Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.xs),
                      child: filteredAccounts.isEmpty
                          ? Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(AppSpacing.sm),
                              decoration: BoxDecoration(
                                color: ink.withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(
                                  AppRadii.input,
                                ),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Icon(
                                    Icons.info_outline,
                                    size: AppSizes.iconSm,
                                    color: ink.withValues(alpha: 0.8),
                                  ),
                                  const SizedBox(width: AppSpacing.xs),
                                  Expanded(
                                    child: Text(
                                      'No persisted ${widget.currency.code} accounts yet. Real account balances will appear once an Accounts table and account_id link are added to Drift.',
                                      style: TextStyle(
                                        fontFamily: 'InstrumentSans',
                                        fontSize: 12.5,
                                        height: 1.35,
                                        color: ink.withValues(alpha: 0.85),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            )
                          : Column(
                              children: [
                                for (var i = 0;
                                    i < filteredAccounts.length;
                                    i++) ...[
                                  if (i > 0)
                                    Divider(
                                      color: ink.withValues(alpha: 0.14),
                                      height: 1,
                                    ),
                                  _AccountBreakdownRow(
                                    account: filteredAccounts[i],
                                    ink: ink,
                                    cardColor: cardColor,
                                    hideAmounts: widget.hideAmounts,
                                  ),
                                ],
                              ],
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CurrencyPill extends StatelessWidget {
  const _CurrencyPill({
    required this.selected,
    required this.ink,
    required this.cardColor,
    required this.onChanged,
  });

  final AppCurrency selected;
  final Color ink;
  final Color cardColor;
  final ValueChanged<AppCurrency> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: ink.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppRadii.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: AppCurrency.values.map((c) {
          final isSelected = c == selected;
          return GestureDetector(
            onTap: () => onChanged(c),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: isSelected ? ink : Colors.transparent,
                borderRadius: BorderRadius.circular(AppRadii.pill),
              ),
              child: Text(
                c.code,
                style: TextStyle(
                  fontFamily: 'InstrumentSans',
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: isSelected ? cardColor : ink.withValues(alpha: 0.8),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _BalanceSummaryTile extends StatelessWidget {
  const _BalanceSummaryTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.ink,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color ink;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: ink.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 14, color: ink.withValues(alpha: 0.8)),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'InstrumentSans',
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: ink.withValues(alpha: 0.78),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: TextStyle(
                fontFamily: 'InstrumentSans',
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: ink,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AccountBreakdownRow extends StatelessWidget {
  const _AccountBreakdownRow({
    required this.account,
    required this.ink,
    required this.cardColor,
    required this.hideAmounts,
  });

  final AccountBalanceEntry account;
  final Color ink;
  final Color cardColor;
  final bool hideAmounts;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: ink,
              borderRadius: BorderRadius.circular(AppRadii.chip),
            ),
            child: Icon(
              account.icon,
              size: 17,
              color: cardColor,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  account.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'InstrumentSans',
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: ink,
                  ),
                ),
                Text(
                  account.currency.code,
                  style: TextStyle(
                    fontFamily: 'InstrumentSans',
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: ink.withValues(alpha: 0.7),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          Text(
            CurrencyFormatter.format(
              account.currentBalance,
              account.currency,
              masked: hideAmounts,
            ),
            style: TextStyle(
              fontFamily: 'InstrumentSans',
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: ink,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _HalftoneCornerPainter extends CustomPainter {
  const _HalftoneCornerPainter({required this.dotColor});

  final Color dotColor;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.fill;
    const spacing = 11.0;
    final startX = size.width * 0.48;
    final maxY = size.height * 0.52;

    for (double y = 10; y < maxY; y += spacing) {
      for (double x = startX; x < size.width - 6; x += spacing) {
        final nx = ((x - startX) / (size.width - startX)).clamp(0.0, 1.0);
        final ny = (1.0 - (y / maxY)).clamp(0.0, 1.0);
        final weight = nx * ny;
        if (weight < 0.06) continue;
        final radius = 0.9 + (weight * 1.9);
        paint.color = dotColor.withValues(
          alpha: (dotColor.a * (0.35 + weight * 0.65)).clamp(0.0, 1.0),
        );
        canvas.drawCircle(Offset(x, y), radius, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _HalftoneCornerPainter oldDelegate) =>
      oldDelegate.dotColor != dotColor;
}

class _DashedLinePainter extends CustomPainter {
  const _DashedLinePainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;

    const dashWidth = 5.0;
    const dashSpace = 4.0;
    double x = 0;
    final y = size.height / 2;
    while (x < size.width) {
      canvas.drawLine(
        Offset(x, y),
        Offset(math.min(x + dashWidth, size.width), y),
        paint,
      );
      x += dashWidth + dashSpace;
    }
  }

  @override
  bool shouldRepaint(covariant _DashedLinePainter oldDelegate) =>
      oldDelegate.color != color;
}
