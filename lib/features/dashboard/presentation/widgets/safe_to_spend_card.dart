import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/appearance_settings.dart';
import '../../../../core/utils/currency_formatter.dart';

/// Editorial "Safe to Spend" hero card with customizable surface color,
/// accessible dynamic ink contrast, Instrument Serif display typography,
/// halftone corner texture, dynamic monthly day timeline, and ticket-stub footer.
class SafeToSpendCard extends StatefulWidget {
  const SafeToSpendCard({
    super.key,
    required this.currency,
    required this.wholeAmount,
    required this.cents,
    required this.description,
    required this.statusLabel,
    required this.currentDate,
    required this.billsDue,
    required this.unassignedAmount,
    required this.setAsideAmount,
    this.surfaceColor,
    this.hideAmounts = false,
    this.onCurrencyChanged,
    this.onToggleHideAmounts,
  });

  final AppCurrency currency;
  final int wholeAmount;
  final int cents;
  final String description;
  final String statusLabel;
  final DateTime currentDate;
  final double billsDue;
  final double unassignedAmount;
  final double setAsideAmount;
  final Color? surfaceColor;
  final bool hideAmounts;
  final ValueChanged<AppCurrency>? onCurrencyChanged;
  final VoidCallback? onToggleHideAmounts;

  @override
  State<SafeToSpendCard> createState() => _SafeToSpendCardState();
}

class _SafeToSpendCardState extends State<SafeToSpendCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );

  late final Animation<double> _fade = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOutCubic,
  );

  late final Animation<Offset> _slide = Tween<Offset>(
    begin: const Offset(0, 0.04),
    end: Offset.zero,
  ).animate(CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOutCubic,
  ));

  bool _startedAnimation = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    if (disableAnimations) {
      _controller.value = 1.0;
      _startedAnimation = true;
    } else if (!_startedAnimation) {
      _startedAnimation = true;
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cardColor = widget.surfaceColor ?? AppColorUtils.defaultLimeColor;
    final ink = AppColorUtils.accessibleForegroundFor(cardColor);
    final notchColor = Theme.of(context).scaffoldBackgroundColor;
    final daysInMonth = DateUtils.getDaysInMonth(
      widget.currentDate.year,
      widget.currentDate.month,
    );
    final currentDay = widget.currentDate.day.clamp(1, daysInMonth);
    final formattedWhole = NumberFormat('#,##0', 'en_US').format(
      widget.wholeAmount.abs(),
    );
    final formattedCents = widget.cents.clamp(0, 99).toString().padLeft(2, '0');
    final isCompact = MediaQuery.sizeOf(context).width < 380;

    return FadeTransition(
      opacity: _fade,
      child: SlideTransition(
        position: _slide,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(32),
          child: Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: cardColor,
              borderRadius: BorderRadius.circular(32),
            ),
            child: Stack(
              children: [
                // Top-right halftone dot texture
                Positioned.fill(
                  child: IgnorePointer(
                    child: CustomPaint(
                      painter: _HalftoneCornerPainter(
                        dotColor: ink.withValues(alpha: 0.14),
                      ),
                    ),
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                        isCompact ? 20 : 24,
                        isCompact ? 20 : 24,
                        isCompact ? 20 : 24,
                        18,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Header Row: Wallet badge + Title + Status pill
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
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Safe to Spend',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontFamily: 'InstrumentSans',
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                        color: ink,
                                        letterSpacing: -0.2,
                                      ),
                                    ),
                                    if (widget.onCurrencyChanged != null)
                                      _CurrencySwitchRow(
                                        selected: widget.currency,
                                        ink: ink,
                                        onChanged: widget.onCurrencyChanged!,
                                      ),
                                  ],
                                ),
                              ),
                              if (widget.onToggleHideAmounts != null)
                                IconButton(
                                  onPressed: widget.onToggleHideAmounts,
                                  tooltip: widget.hideAmounts
                                      ? 'Show balances'
                                      : 'Hide balances',
                                  constraints: const BoxConstraints(
                                    minWidth: 44,
                                    minHeight: 44,
                                  ),
                                  icon: Icon(
                                    widget.hideAmounts
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                    size: 18,
                                    color: ink,
                                  ),
                                ),
                              const SizedBox(width: 4),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: ink,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  widget.statusLabel,
                                  style: TextStyle(
                                    fontFamily: 'InstrumentSans',
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: cardColor,
                                    letterSpacing: 0.4,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),

                          // Hero Display Amount + Superscript Cents
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: widget.hideAmounts
                                ? Text(
                                    '${widget.currency.symbol} ••••••',
                                    style: TextStyle(
                                      fontFamily: 'InstrumentSerif',
                                      fontSize: isCompact ? 46 : 54,
                                      fontWeight: FontWeight.w400,
                                      color: ink,
                                      height: 1.0,
                                      letterSpacing: -1.0,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  )
                                : RichText(
                                    text: TextSpan(
                                      style: TextStyle(
                                        fontFamily: 'InstrumentSerif',
                                        fontSize: isCompact ? 48 : 56,
                                        fontWeight: FontWeight.w400,
                                        color: ink,
                                        height: 1.0,
                                        letterSpacing: -1.2,
                                        fontFeatures: const [
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                      children: [
                                        TextSpan(
                                          text:
                                              '${widget.currency.symbol}$formattedWhole',
                                        ),
                                        WidgetSpan(
                                          alignment:
                                              PlaceholderAlignment.top,
                                          child: Padding(
                                            padding: const EdgeInsets.only(
                                              left: 2,
                                              top: 4,
                                            ),
                                            child: Text(
                                              '.$formattedCents',
                                              style: TextStyle(
                                                fontFamily: 'InstrumentSerif',
                                                fontSize: isCompact ? 22 : 24,
                                                fontWeight: FontWeight.w400,
                                                color: ink.withValues(
                                                  alpha: 0.82,
                                                ),
                                                height: 1.0,
                                                fontFeatures: const [
                                                  FontFeature.tabularFigures(),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                          ),
                          const SizedBox(height: 10),

                          // Supporting Sentence
                          Text(
                            widget.description,
                            style: TextStyle(
                              fontFamily: 'InstrumentSans',
                              fontSize: 13.5,
                              fontWeight: FontWeight.w400,
                              color: ink.withValues(alpha: 0.78),
                              height: 1.35,
                            ),
                          ),
                          const SizedBox(height: 18),

                          // Monthly Day Timeline
                          SizedBox(
                            width: double.infinity,
                            height: 18,
                            child: CustomPaint(
                              painter: _DayTimelinePainter(
                                totalDays: daysInMonth,
                                currentDay: currentDay,
                                inkColor: ink,
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Flexible(
                                child: Text(
                                  'Day $currentDay of $daysInMonth',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontFamily: 'InstrumentSans',
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: ink.withValues(alpha: 0.82),
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  '${daysInMonth - currentDay}d remaining',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.end,
                                  style: TextStyle(
                                    fontFamily: 'InstrumentSans',
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w500,
                                    color: ink.withValues(alpha: 0.68),
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    // Ticket-stub dashed divider with circular punched notches
                    SizedBox(
                      height: 20,
                      width: double.infinity,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            child: SizedBox(
                              width: double.infinity,
                              height: 1,
                              child: CustomPaint(
                                painter: _DashedLinePainter(
                                  color: ink.withValues(alpha: 0.28),
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            left: -10,
                            child: Container(
                              width: 20,
                              height: 20,
                              decoration: BoxDecoration(
                                color: notchColor,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                          Positioned(
                            right: -10,
                            child: Container(
                              width: 20,
                              height: 20,
                              decoration: BoxDecoration(
                                color: notchColor,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Three-column ticket-stub footer
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                        isCompact ? 20 : 24,
                        10,
                        isCompact ? 20 : 24,
                        isCompact ? 20 : 22,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: _FooterMetric(
                              label: 'Bills Due',
                              value: CurrencyFormatter.format(
                                widget.billsDue,
                                widget.currency,
                                showDecimals: false,
                                masked: widget.hideAmounts,
                              ),
                              ink: ink,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _FooterMetric(
                              label: 'Unassigned',
                              value: CurrencyFormatter.format(
                                widget.unassignedAmount,
                                widget.currency,
                                showDecimals: false,
                                masked: widget.hideAmounts,
                              ),
                              ink: ink,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _FooterMetric(
                              label: 'Set Aside',
                              value: CurrencyFormatter.format(
                                widget.setAsideAmount,
                                widget.currency,
                                showDecimals: false,
                                masked: widget.hideAmounts,
                              ),
                              ink: ink,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CurrencySwitchRow extends StatelessWidget {
  const _CurrencySwitchRow({
    required this.selected,
    required this.ink,
    required this.onChanged,
  });

  final AppCurrency selected;
  final Color ink;
  final ValueChanged<AppCurrency> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 2),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: AppCurrency.values.map((c) {
            final isSelected = c == selected;
            return GestureDetector(
              onTap: () => onChanged(c),
              child: Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Text(
                  c.code,
                  style: TextStyle(
                    fontFamily: 'InstrumentSans',
                    fontSize: 11.5,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    color: ink.withValues(alpha: isSelected ? 0.95 : 0.48),
                    decoration: isSelected ? TextDecoration.underline : null,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}

class _FooterMetric extends StatelessWidget {
  const _FooterMetric({
    required this.label,
    required this.value,
    required this.ink,
  });

  final String label;
  final String value;
  final Color ink;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontFamily: 'InstrumentSans',
            fontSize: 11.5,
            fontWeight: FontWeight.w500,
            color: ink.withValues(alpha: 0.68),
          ),
        ),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            maxLines: 1,
            style: TextStyle(
              fontFamily: 'InstrumentSans',
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: ink,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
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

class _DayTimelinePainter extends CustomPainter {
  const _DayTimelinePainter({
    required this.totalDays,
    required this.currentDay,
    required this.inkColor,
  });

  final int totalDays;
  final int currentDay;
  final Color inkColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (totalDays <= 0) return;
    const gap = 3.0;
    final totalGaps = (totalDays - 1) * gap;
    final segmentWidth = math.max(2.0, (size.width - totalGaps) / totalDays);
    final paint = Paint()..style = PaintingStyle.fill;

    for (var day = 1; day <= totalDays; day++) {
      final left = (day - 1) * (segmentWidth + gap);
      final isCurrent = day == currentDay;
      final isPast = day < currentDay;
      final barHeight = isCurrent ? 16.0 : 9.0;
      final top = (size.height - barHeight) / 2;

      paint.color = isCurrent
          ? inkColor
          : isPast
              ? inkColor.withValues(alpha: 0.42)
              : inkColor.withValues(alpha: 0.16);

      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(left, top, segmentWidth, barHeight),
          const Radius.circular(999),
        ),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _DayTimelinePainter oldDelegate) =>
      oldDelegate.totalDays != totalDays ||
      oldDelegate.currentDay != currentDay ||
      oldDelegate.inkColor != inkColor;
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
