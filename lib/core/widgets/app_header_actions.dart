import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// Shared top-bar action area for main application screens.
///
/// Displays only the Settings gear button. Amount visibility remains
/// persisted in preferences and editable inside Settings.
class AppHeaderActions extends StatelessWidget {
  const AppHeaderActions({
    super.key,
    this.hideAmounts,
    this.onToggleHideAmounts,
    this.onOpenSettings,
  });

  /// Kept optional for caller compatibility; no header eye button is rendered.
  final bool? hideAmounts;

  /// Kept optional for caller compatibility; no header eye button is rendered.
  final VoidCallback? onToggleHideAmounts;

  final VoidCallback? onOpenSettings;

  @override
  Widget build(BuildContext context) {
    if (onOpenSettings == null) return const SizedBox.shrink();
    return _HeaderActionButton(
      icon: Icons.settings_outlined,
      tooltip: 'Open settings',
      onPressed: onOpenSettings!,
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
