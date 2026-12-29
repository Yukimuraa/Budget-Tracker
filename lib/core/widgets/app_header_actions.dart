import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// Shared top-bar action buttons for main application screens.
///
/// Preserves the Hide/Reveal Amounts toggle and pairs it with a Settings
/// gear button. Theme switching lives inside the Settings screen.
class AppHeaderActions extends StatelessWidget {
  const AppHeaderActions({
    super.key,
    required this.hideAmounts,
    required this.onToggleHideAmounts,
    this.onOpenSettings,
  });

  final bool hideAmounts;
  final VoidCallback onToggleHideAmounts;
  final VoidCallback? onOpenSettings;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _HeaderActionButton(
          icon: hideAmounts
              ? Icons.visibility_outlined
              : Icons.visibility_off_outlined,
          tooltip: hideAmounts ? 'Reveal amounts' : 'Hide amounts',
          onPressed: onToggleHideAmounts,
        ),
        if (onOpenSettings != null) ...[
          const SizedBox(width: AppSpacing.xs),
          _HeaderActionButton(
            icon: Icons.settings_outlined,
            tooltip: 'Open settings',
            onPressed: onOpenSettings!,
          ),
        ],
      ],
    );
  }
}

class _HeaderActionButton extends StatelessWidget {
  const _HeaderActionButton({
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
      borderRadius: BorderRadius.circular(AppRadii.chip),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(AppRadii.chip),
        child: Tooltip(
          message: tooltip,
          child: Container(
            width: AppSizes.minTouchTarget,
            height: AppSizes.minTouchTarget,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadii.chip),
              border: Border.all(
                color: colors.border,
                width: AppSizes.borderWidth,
              ),
            ),
            child: Icon(
              icon,
              size: AppSizes.iconMd,
              color: colors.primaryText,
            ),
          ),
        ),
      ),
    );
  }
}
