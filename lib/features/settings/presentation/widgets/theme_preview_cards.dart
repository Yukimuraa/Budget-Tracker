import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/appearance_settings.dart';

class _HorizontalScrollBehavior extends MaterialScrollBehavior {
  const _HorizontalScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => {
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
        PointerDeviceKind.trackpad,
        PointerDeviceKind.stylus,
        PointerDeviceKind.unknown,
      };
}

/// Horizontal scrollable row of miniature theme mockup cards constructed
/// purely from native Flutter widgets.
class ThemePreviewCards extends StatefulWidget {
  const ThemePreviewCards({
    super.key,
    required this.selected,
    required this.accentColor,
    required this.onChanged,
  });

  final AppThemeMode selected;
  final Color accentColor;
  final ValueChanged<AppThemeMode> onChanged;

  @override
  State<ThemePreviewCards> createState() => _ThemePreviewCardsState();
}

class _ThemePreviewCardsState extends State<ThemePreviewCards> {
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const items = [
      (AppThemeMode.system, 'System', 'Follows device'),
      (AppThemeMode.light, 'Light', 'Warm daylight'),
      (AppThemeMode.dark, 'Dark', 'Forest charcoal'),
      (AppThemeMode.amoled, 'AMOLED', 'Pure black'),
    ];

    return ScrollConfiguration(
      behavior: const _HorizontalScrollBehavior(),
      child: Scrollbar(
        controller: _scrollController,
        thumbVisibility: false,
        interactive: true,
        child: SingleChildScrollView(
          key: const ValueKey('theme_preview_scroll'),
          controller: _scrollController,
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.only(
            right: AppSpacing.sm,
            bottom: AppSpacing.xs,
          ),
          child: Row(
            children: [
              for (var i = 0; i < items.length; i++) ...[
                if (i > 0) const SizedBox(width: AppSpacing.sm),
                _ThemePreviewCard(
                  mode: items[i].$1,
                  title: items[i].$2,
                  subtitle: items[i].$3,
                  accentColor: widget.accentColor,
                  isSelected: items[i].$1 == widget.selected,
                  onTap: () => widget.onChanged(items[i].$1),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ThemePreviewCard extends StatelessWidget {
  const _ThemePreviewCard({
    required this.mode,
    required this.title,
    required this.subtitle,
    required this.accentColor,
    required this.isSelected,
    required this.onTap,
  });

  final AppThemeMode mode;
  final String title;
  final String subtitle;
  final Color accentColor;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;
    final outlineColor = isSelected ? colors.primaryAccent : colors.border;

    return Semantics(
      label: '$title theme — $subtitle',
      selected: isSelected,
      button: true,
      child: InkWell(
        key: ValueKey('theme_card_${mode.storageValue}'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadii.cardCompact),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          width: 136,
          padding: const EdgeInsets.all(AppSpacing.xs),
          decoration: BoxDecoration(
            color: colors.secondarySurface,
            borderRadius: BorderRadius.circular(AppRadii.cardCompact),
            border: Border.all(
              color: outlineColor,
              width: isSelected ? 2 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              // Miniature Interface Mockup
              ClipRRect(
                borderRadius: BorderRadius.circular(AppRadii.chip),
                child: SizedBox(
                  height: 86,
                  width: double.infinity,
                  child: mode == AppThemeMode.system
                      ? Row(
                          children: [
                            Expanded(
                              child: _MiniPhoneUi(
                                palette: AppColors.light,
                                accentColor: accentColor,
                                halfSide: _HalfSide.left,
                              ),
                            ),
                            Expanded(
                              child: _MiniPhoneUi(
                                palette: AppColors.dark,
                                accentColor: accentColor,
                                halfSide: _HalfSide.right,
                              ),
                            ),
                          ],
                        )
                      : _MiniPhoneUi(
                          palette: switch (mode) {
                            AppThemeMode.light => AppColors.light,
                            AppThemeMode.dark => AppColors.dark,
                            AppThemeMode.amoled => AppColors.amoled,
                            AppThemeMode.system => AppColors.light,
                          },
                          accentColor: accentColor,
                        ),
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.titleSmall,
                        ),
                        Text(
                          subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.labelSmall?.copyWith(fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 4),
                  if (isSelected)
                    Icon(
                      Icons.check_circle,
                      key: ValueKey('theme_check_${mode.storageValue}'),
                      size: 18,
                      color: colors.primaryAccent,
                    )
                  else
                    Icon(
                      Icons.radio_button_unchecked,
                      size: 18,
                      color: colors.border,
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

enum _HalfSide { full, left, right }

class _MiniPhoneUi extends StatelessWidget {
  const _MiniPhoneUi({
    required this.palette,
    required this.accentColor,
    this.halfSide = _HalfSide.full,
  });

  final AppColors palette;
  final Color accentColor;
  final _HalfSide halfSide;

  @override
  Widget build(BuildContext context) {
    final onAccent = AppColorUtils.accessibleForegroundFor(accentColor);
    final isSplit = halfSide != _HalfSide.full;

    return Container(
      key: ValueKey('mini_bg_${palette.background.toARGB32()}_${halfSide.name}'),
      color: palette.background,
      padding: EdgeInsets.fromLTRB(
        halfSide == _HalfSide.right ? 3 : 6,
        6,
        halfSide == _HalfSide.left ? 3 : 6,
        5,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Mini header bar
          Container(
            height: 6,
            width: isSplit ? 26 : 44,
            decoration: BoxDecoration(
              color: palette.primaryText.withValues(alpha: 0.72),
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(height: 6),
          // Mini hero card colored with active accentColor
          Container(
            height: 24,
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 5),
            decoration: BoxDecoration(
              color: accentColor,
              borderRadius: BorderRadius.circular(6),
            ),
            alignment: Alignment.centerLeft,
            child: Container(
              height: 5,
              width: isSplit ? 20 : 38,
              decoration: BoxDecoration(
                color: onAccent.withValues(alpha: 0.85),
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
          const SizedBox(height: 6),
          // Mini list row 1
          Container(
            height: 11,
            width: double.infinity,
            decoration: BoxDecoration(
              color: palette.surface,
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: palette.border, width: 0.6),
            ),
          ),
          const SizedBox(height: 4),
          // Mini list row 2
          Container(
            height: 11,
            width: double.infinity,
            decoration: BoxDecoration(
              color: palette.surface,
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: palette.border, width: 0.6),
            ),
          ),
          const Spacer(),
          // Mini bottom nav bar with active accent dot
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              Container(
                width: isSplit ? 8 : 14,
                height: 4,
                decoration: BoxDecoration(
                  color: accentColor,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              Container(
                width: 6,
                height: 4,
                decoration: BoxDecoration(
                  color: palette.secondaryText.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              if (!isSplit)
                Container(
                  width: 6,
                  height: 4,
                  decoration: BoxDecoration(
                    color: palette.secondaryText.withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
