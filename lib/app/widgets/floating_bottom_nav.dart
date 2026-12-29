import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';

/// Extra bottom padding applied to scrollable screens when the floating
/// mobile bottom navigation bar is visible.
const double kFloatingNavScrollClearance = 104.0;

class FloatingNavItem {
  const FloatingNavItem({
    required this.index,
    required this.label,
    required this.assetPath,
    this.fallbackIcon,
  });

  final int index;
  final String label;
  final String assetPath;
  final IconData? fallbackIcon;
}

class FloatingAddMenuAction {
  const FloatingAddMenuAction({
    required this.label,
    required this.assetPath,
    required this.onTap,
    this.subtitle,
    this.fallbackIcon,
  });

  final String label;
  final String? subtitle;
  final String assetPath;
  final VoidCallback onTap;
  final IconData? fallbackIcon;
}

/// Renders a duotone PNG icon tinted to [color] while preserving alpha depth.
///
/// Logs an explicit diagnostic message and displays [fallbackIcon] instead of
/// a broken-image X if the asset cannot be loaded.
class _TintedAssetIcon extends StatelessWidget {
  const _TintedAssetIcon({
    required this.assetPath,
    required this.color,
    required this.size,
    this.fallbackIcon,
  });

  final String assetPath;
  final Color color;
  final double size;
  final IconData? fallbackIcon;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      assetPath,
      width: size,
      height: size,
      color: color,
      colorBlendMode: BlendMode.srcIn,
      filterQuality: FilterQuality.medium,
      semanticLabel: '',
      excludeFromSemantics: true,
      errorBuilder: (context, error, stackTrace) {
        debugPrint('Missing or unreadable icon asset: $assetPath ($error)');
        return Icon(
          fallbackIcon ?? Icons.help_outline,
          size: size,
          color: color,
        );
      },
    );
  }
}

/// Floating pill bottom navigation bar with:
/// Home, Transactions, Budget, Debt, and `+` (Add) at the far right.
class FloatingBottomNavBar extends StatelessWidget {
  const FloatingBottomNavBar({
    super.key,
    required this.currentIndex,
    required this.items,
    required this.isMenuOpen,
    required this.onSelected,
    required this.onToggleMenu,
  });

  final int currentIndex;
  final List<FloatingNavItem> items;
  final bool isMenuOpen;
  final ValueChanged<int> onSelected;
  final VoidCallback onToggleMenu;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          0,
          AppSpacing.md,
          AppSpacing.sm,
        ),
        child: Center(
          heightFactor: 1.0,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Container(
              height: 68,
              padding: const EdgeInsets.only(
                left: AppSpacing.xs,
                right: AppSpacing.xs,
              ),
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: BorderRadius.circular(34),
                border: Border.all(
                  color: colors.border,
                  width: AppSizes.borderWidth,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: isDark ? 0.36 : 0.08),
                    blurRadius: isDark ? 20 : 18,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Row(
                children: [
                  for (final item in items)
                    Expanded(
                      child: _FloatingNavTab(
                        item: item,
                        isSelected: currentIndex == item.index,
                        onTap: () => onSelected(item.index),
                      ),
                    ),
                  const SizedBox(width: AppSpacing.xxs),
                  Semantics(
                    button: true,
                    label: isMenuOpen ? 'Close add menu' : 'Add actions',
                    child: Tooltip(
                      message: isMenuOpen ? 'Close add menu' : 'Add actions',
                      child: Material(
                        color: colors.primaryAccent,
                        shape: const CircleBorder(),
                        child: InkWell(
                          onTap: onToggleMenu,
                          customBorder: const CircleBorder(),
                          child: SizedBox(
                            width: 52,
                            height: 52,
                            child: Center(
                              child: AnimatedRotation(
                                turns: isMenuOpen ? 0.125 : 0.0,
                                duration: disableAnimations
                                    ? Duration.zero
                                    : const Duration(milliseconds: 200),
                                curve: Curves.easeOutCubic,
                                child: Icon(
                                  Icons.add,
                                  size: 28,
                                  color: colors.onPrimaryAccent,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FloatingNavTab extends StatelessWidget {
  const _FloatingNavTab({
    required this.item,
    required this.isSelected,
    required this.onTap,
  });

  final FloatingNavItem item;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;
    final fg = isSelected ? colors.primaryAccent : colors.secondaryText;

    return Semantics(
      selected: isSelected,
      button: true,
      label: item.label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: AppSizes.minTouchTarget,
            minWidth: AppSizes.minTouchTarget,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 4,
              vertical: 6,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Opacity(
                  opacity: isSelected ? 1.0 : 0.72,
                  child: _TintedAssetIcon(
                    assetPath: item.assetPath,
                    color: fg,
                    size: 22,
                    fallbackIcon: item.fallbackIcon,
                  ),
                ),
                const SizedBox(height: 3),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    item.label,
                    maxLines: 1,
                    style: textTheme.labelSmall?.copyWith(
                      fontSize: 11,
                      color: fg,
                      fontWeight:
                          isSelected ? FontWeight.w600 : FontWeight.w500,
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

/// Animated floating popover menu displayed above the far-right `+` button.
class FloatingAddMenuOverlay extends StatefulWidget {
  const FloatingAddMenuOverlay({
    super.key,
    required this.isOpen,
    required this.actions,
    required this.onDismiss,
  });

  final bool isOpen;
  final List<FloatingAddMenuAction> actions;
  final VoidCallback onDismiss;

  @override
  State<FloatingAddMenuOverlay> createState() => _FloatingAddMenuOverlayState();
}

class _FloatingAddMenuOverlayState extends State<FloatingAddMenuOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fade;
  late final Animation<double> _scale;
  late final Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
    );
    final curved = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    _fade = curved;
    _scale = Tween<double>(begin: 0.92, end: 1.0).animate(curved);
    _slide = Tween<Offset>(
      begin: const Offset(0, 0.08),
      end: Offset.zero,
    ).animate(curved);

    if (widget.isOpen) {
      _controller.value = 1.0;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    _controller.duration = disableAnimations
        ? Duration.zero
        : const Duration(milliseconds: 220);
  }

  @override
  void didUpdateWidget(covariant FloatingAddMenuOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isOpen == oldWidget.isOpen) return;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    if (widget.isOpen) {
      if (disableAnimations) {
        _controller.value = 1.0;
      } else {
        _controller.forward();
      }
    } else {
      if (disableAnimations) {
        _controller.value = 0.0;
      } else {
        _controller.reverse();
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        if (_controller.isDismissed && !widget.isOpen) {
          return const SizedBox.shrink();
        }
        return Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: widget.onDismiss,
                child: ColoredBox(
                  color: Colors.black.withValues(
                    alpha: (isDark ? 0.56 : 0.28) * _fade.value,
                  ),
                ),
              ),
            ),
            Positioned(
              left: AppSpacing.md,
              right: AppSpacing.md,
              bottom: 92 + MediaQuery.paddingOf(context).bottom,
              child: Align(
                alignment: Alignment.bottomRight,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 280),
                  child: FadeTransition(
                    opacity: _fade,
                    child: SlideTransition(
                      position: _slide,
                      child: ScaleTransition(
                        scale: _scale,
                        alignment: Alignment.bottomRight,
                        child: Material(
                          color: Colors.transparent,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              vertical: AppSpacing.xs,
                              horizontal: AppSpacing.xs,
                            ),
                            decoration: BoxDecoration(
                              color: colors.surface,
                              borderRadius:
                                  BorderRadius.circular(AppRadii.card),
                              border: Border.all(
                                color: colors.border,
                                width: AppSizes.borderWidth,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(
                                    alpha: isDark ? 0.48 : 0.12,
                                  ),
                                  blurRadius: 24,
                                  offset: const Offset(0, 10),
                                ),
                              ],
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                for (int i = 0; i < widget.actions.length; i++) ...[
                                  _PopoverActionTile(
                                    action: widget.actions[i],
                                    colors: colors,
                                    textTheme: textTheme,
                                  ),
                                  if (i < widget.actions.length - 1)
                                    Divider(
                                      height: 1,
                                      indent: 52,
                                      endIndent: AppSpacing.xs,
                                      color: colors.border,
                                    ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _PopoverActionTile extends StatelessWidget {
  const _PopoverActionTile({
    required this.action,
    required this.colors,
    required this.textTheme,
  });

  final FloatingAddMenuAction action;
  final AppColors colors;
  final TextTheme textTheme;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: action.onTap,
      borderRadius: BorderRadius.circular(AppRadii.button),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSizes.minTouchTarget),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.xs,
          ),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: colors.accentSoft,
                  borderRadius: BorderRadius.circular(AppRadii.chip),
                ),
                child: Center(
                  child: _TintedAssetIcon(
                    assetPath: action.assetPath,
                    color: colors.primaryAccent,
                    size: AppSizes.iconSm,
                    fallbackIcon: action.fallbackIcon,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      action.label,
                      style: textTheme.titleSmall?.copyWith(
                        color: colors.primaryText,
                      ),
                    ),
                    if (action.subtitle != null) ...[
                      const SizedBox(height: 1),
                      Text(
                        action.subtitle!,
                        style: textTheme.labelSmall?.copyWith(
                          color: colors.secondaryText,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_outlined,
                size: AppSizes.iconSm,
                color: colors.secondaryText,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
