import 'package:flutter/material.dart';

import '../../../app/app_preferences.dart';
import '../../../app/widgets/floating_bottom_nav.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/appearance_settings.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_dialogs.dart';
import '../../../core/widgets/app_selectors.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../auth/models/auth_controller.dart';
import 'widgets/accent_color_picker_sheet.dart';
import 'widgets/theme_preview_cards.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    super.key,
    required this.preferences,
    this.auth,
    this.onLogout,
  });

  final AppPreferencesController preferences;
  final AuthController? auth;
  final VoidCallback? onLogout;

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'BT';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  Future<void> _openEditProfile(BuildContext context) async {
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController(text: preferences.displayName);
    final emailCtrl = TextEditingController(text: preferences.email);

    await AppBottomSheet.show<void>(
      context,
      title: 'Edit Profile',
      child: Form(
        key: formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppTextField(
                controller: nameCtrl,
                label: 'Display Name',
                prefixIcon: Icons.person_outline,
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return 'Please enter your display name';
                  }
                  return null;
                },
              ),
              const SizedBox(height: AppSpacing.md),
              AppTextField(
                controller: emailCtrl,
                label: 'Email Address',
                prefixIcon: Icons.mail_outline,
                keyboardType: TextInputType.emailAddress,
                validator: (val) {
                  final text = (val ?? '').trim();
                  if (text.isEmpty || !text.contains('@')) {
                    return 'Please enter a valid email address';
                  }
                  return null;
                },
              ),
              const SizedBox(height: AppSpacing.lg),
              AppPrimaryButton(
                label: 'Save Profile',
                icon: Icons.check_outlined,
                onPressed: () {
                  if (!(formKey.currentState?.validate() ?? false)) return;
                  preferences.updateProfile(
                    displayName: nameCtrl.text,
                    email: emailCtrl.text,
                  );
                  Navigator.of(context).pop();
                  AppNotifications.showSuccess(context, 'Profile updated');
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openSwitchProfileSheet(BuildContext context) async {
    final authController = auth;
    if (authController == null) return;
    final profiles = await authController.listLocalProfiles();
    if (!context.mounted) return;

    await AppBottomSheet.show<void>(
      context,
      title: 'Switch Local Profile',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final profile in profiles) ...[
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(
                backgroundColor: context.appColors.accentSoft,
                child: Text(
                  _initials(profile.displayName),
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: context.appColors.primaryAccent,
                  ),
                ),
              ),
              title: Text(profile.displayName),
              subtitle: Text(profile.email),
              trailing: profile.id == authController.activeUserId
                  ? Icon(
                      Icons.check_circle_outline,
                      color: context.appColors.primaryAccent,
                    )
                  : null,
              onTap: () async {
                Navigator.of(context).pop();
                if (profile.id != authController.activeUserId) {
                  await authController.switchProfile(
                    targetUserId: profile.id,
                    preferences: preferences,
                  );
                }
              },
            ),
            const Divider(height: 1),
          ],
        ],
      ),
    );
  }

  Future<void> _openInfoSheet(
    BuildContext context, {
    required String title,
    required String body,
  }) {
    return AppBottomSheet.show<void>(
      context,
      title: title,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(body, style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: AppSpacing.lg),
          AppSecondaryButton(
            label: 'Close',
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: preferences,
      builder: (context, _) {
        final colors = context.appColors;
        final textTheme = Theme.of(context).textTheme;

        return Scaffold(
          body: SafeArea(
            child: CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: AppSpacing.pagePadding,
                  sliver: SliverList(
                    delegate: SliverChildListDelegate([
                      Text('Settings', style: textTheme.headlineMedium),
                      const SizedBox(height: 2),
                      Text(
                        'Personal account, appearance, and privacy preferences',
                        style: textTheme.bodySmall,
                      ),
                      const SizedBox(height: AppSpacing.lg),

                      // Profile Card
                      Container(
                        padding: AppSpacing.cardPadding,
                        decoration: BoxDecoration(
                          color: colors.surface,
                          borderRadius: BorderRadius.circular(AppRadii.card),
                          border: Border.all(color: colors.border),
                        ),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 26,
                              backgroundColor: colors.accentSoft,
                              child: Text(
                                _initials(preferences.displayName),
                                style: textTheme.titleMedium?.copyWith(
                                  color: colors.primaryAccent,
                                ),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    preferences.displayName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: textTheme.titleMedium,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    preferences.email,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              onPressed: () => _openEditProfile(context),
                              tooltip: 'Edit profile',
                              constraints: const BoxConstraints(
                                minWidth: AppSizes.minTouchTarget,
                                minHeight: AppSizes.minTouchTarget,
                              ),
                              icon: Icon(
                                Icons.edit_outlined,
                                size: AppSizes.iconMd,
                                color: colors.primaryAccent,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xl),

                      // Preferences Section
                      Text('Preferences', style: textTheme.titleLarge),
                      const SizedBox(height: AppSpacing.sm),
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
                            AppCurrencySelector(
                              label: 'Default Currency (PHP & USD supported)',
                              selected: preferences.defaultCurrency,
                              onChanged: (c) {
                                preferences.setDefaultCurrency(c);
                                AppNotifications.showSuccess(
                                  context,
                                  'Default currency set to ${c.code}',
                                );
                              },
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              'Changing default currency does not convert existing records.',
                              style: textTheme.labelSmall,
                            ),
                            const SizedBox(height: AppSpacing.md),
                            Divider(color: colors.border, height: 1),
                            const SizedBox(height: AppSpacing.md),
                            Text(
                              'Appearance',
                              style: textTheme.labelMedium?.copyWith(
                                color: colors.primaryText,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            ThemePreviewCards(
                              selected: preferences.appThemeMode,
                              accentColor: preferences.appearance.accentColor,
                              onChanged: preferences.setAppThemeMode,
                            ),
                            const SizedBox(height: AppSpacing.md),
                            Divider(color: colors.border, height: 1),
                            const SizedBox(height: AppSpacing.md),
                            AccentColorSection(
                              selectedHex:
                                  preferences.appearance.accentColorHex,
                              onSelected: (hex) {
                                preferences.setAccentColorHex(hex);
                                AppNotifications.showSuccess(
                                  context,
                                  'Accent color updated to $hex',
                                );
                              },
                            ),
                            const SizedBox(height: AppSpacing.md),
                            Divider(color: colors.border, height: 1),
                            const SizedBox(height: AppSpacing.md),
                            _SafeToSpendColorSection(
                              appearance: preferences.appearance,
                              onModeChanged:
                                  preferences.setSafeToSpendColorMode,
                              onCustomHexChanged: (hex) {
                                preferences.setCustomSafeToSpendColorHex(hex);
                                AppNotifications.showSuccess(
                                  context,
                                  hex == null
                                      ? 'Custom card color reset to Lime'
                                      : 'Card color updated to $hex',
                                );
                              },
                            ),
                            const SizedBox(height: AppSpacing.md),
                            Divider(color: colors.border, height: 1),
                            SwitchListTile.adaptive(
                              contentPadding: EdgeInsets.zero,
                              title: Text(
                                'Payment & Budget Reminders',
                                style: textTheme.titleSmall,
                              ),
                              subtitle: Text(
                                'Notification preference placeholder',
                                style: textTheme.bodySmall,
                              ),
                              value: preferences.notificationsEnabled,
                              onChanged: preferences.setNotificationsEnabled,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xl),

                      // Privacy & Security Section
                      Text('Privacy & Security', style: textTheme.titleLarge),
                      const SizedBox(height: AppSpacing.sm),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.lg,
                          vertical: AppSpacing.xs,
                        ),
                        decoration: BoxDecoration(
                          color: colors.surface,
                          borderRadius: BorderRadius.circular(AppRadii.card),
                          border: Border.all(color: colors.border),
                        ),
                        child: Column(
                          children: [
                            SwitchListTile.adaptive(
                              contentPadding: EdgeInsets.zero,
                              title: Text(
                                'Hide Financial Amounts',
                                style: textTheme.titleSmall,
                              ),
                              subtitle: Text(
                                'Mask balances across all screens',
                                style: textTheme.bodySmall,
                              ),
                              value: preferences.hideAmounts,
                              onChanged: preferences.setHideAmounts,
                            ),
                            Divider(color: colors.border, height: 1),
                            _SettingsRowTile(
                              icon: Icons.shield_outlined,
                              title: 'Privacy Information',
                              subtitle: 'Individual-only private records',
                              onTap: () => _openInfoSheet(
                                context,
                                title: 'Privacy Information',
                                body:
                                    'Budget Tracker is designed as a private, individual-account personal finance notebook. Your records are never shared with family accounts or third parties in Phase 0.',
                              ),
                            ),
                            Divider(color: colors.border, height: 1),
                            _SettingsRowTile(
                              icon: Icons.lock_outline,
                              title: 'Account Security',
                              subtitle: 'Password & session controls (Phase 1)',
                              onTap: () => _openInfoSheet(
                                context,
                                title: 'Account Security',
                                body:
                                    'Password updates, email verification, and session security controls will be connected during Phase 1 authentication implementation.',
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xl),

                      // Application Section
                      Text('Application', style: textTheme.titleLarge),
                      const SizedBox(height: AppSpacing.sm),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.lg,
                          vertical: AppSpacing.xs,
                        ),
                        decoration: BoxDecoration(
                          color: colors.surface,
                          borderRadius: BorderRadius.circular(AppRadii.card),
                          border: Border.all(color: colors.border),
                        ),
                        child: Column(
                          children: [
                            _SettingsRowTile(
                              icon: Icons.info_outline,
                              title: 'About Budget Tracker',
                              subtitle: 'Warm Minimalist personal finance',
                              onTap: () => _openInfoSheet(
                                context,
                                title: 'About Budget Tracker',
                                body:
                                    'Budget Tracker (temporary internal project name) helps individuals track income, expenses, monthly budgets, and personal debts in PHP and USD.',
                              ),
                            ),
                            Divider(color: colors.border, height: 1),
                            const _SettingsRowTile(
                              icon: Icons.tag_outlined,
                              title: 'App Version',
                              subtitle: '1.0.0 (Phase 0 UI/UX)',
                            ),
                            Divider(color: colors.border, height: 1),
                            _SettingsRowTile(
                              icon: Icons.policy_outlined,
                              title: 'Privacy Policy',
                              subtitle: 'Placeholder document',
                              onTap: () => _openInfoSheet(
                                context,
                                title: 'Privacy Policy',
                                body:
                                    'Privacy Policy placeholder for Phase 0 review. Final legal text will be added before production release.',
                              ),
                            ),
                            Divider(color: colors.border, height: 1),
                            _SettingsRowTile(
                              icon: Icons.description_outlined,
                              title: 'Terms & Conditions',
                              subtitle: 'Placeholder document',
                              onTap: () => _openInfoSheet(
                                context,
                                title: 'Terms & Conditions',
                                body:
                                    'Terms and Conditions placeholder for Phase 0 review. Final terms will be added before production release.',
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xl),

                      // Account Section
                      Text('Account', style: textTheme.titleLarge),
                      const SizedBox(height: AppSpacing.sm),
                      if (auth != null) ...[
                        AppSecondaryButton(
                          label: 'Switch Local Profile',
                          icon: Icons.switch_account_outlined,
                          onPressed: () => _openSwitchProfileSheet(context),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                      ],
                      AppSecondaryButton(
                        label: 'Sign Out',
                        icon: Icons.logout_outlined,
                        onPressed: () async {
                          final confirmed = await AppConfirmDialog.show(
                            context,
                            title: 'Sign out?',
                            message:
                                'In Phase 0 prototype mode, signing out previews the confirmation flow without clearing demo data.',
                            confirmLabel: 'Sign Out',
                          );
                          if (confirmed && context.mounted) {
                            if (onLogout != null) {
                              onLogout!();
                            } else {
                              AppNotifications.showSuccess(
                                context,
                                'Sign out confirmed (Phase 0 preview)',
                              );
                            }
                          }
                        },
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      AppSecondaryButton(
                        label: 'Delete Account',
                        icon: Icons.delete_outline,
                        onPressed: () async {
                          final confirmed = await AppConfirmDialog.show(
                            context,
                            title: 'Delete account?',
                            message:
                                'Account deletion is a placeholder in Phase 0 and will not remove prototype data.',
                            confirmLabel: 'Confirm',
                            isDestructive: true,
                          );
                          if (confirmed && context.mounted) {
                            AppNotifications.showSuccess(
                              context,
                              'Account deletion placeholder acknowledged',
                            );
                          }
                        },
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      if (MediaQuery.sizeOf(context).width < 720)
                        const SizedBox(height: kFloatingNavScrollClearance),
                    ]),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _SafeToSpendColorSection extends StatelessWidget {
  const _SafeToSpendColorSection({
    required this.appearance,
    required this.onModeChanged,
    required this.onCustomHexChanged,
  });

  final AppearanceSettings appearance;
  final ValueChanged<SafeToSpendColorMode> onModeChanged;
  final ValueChanged<String?> onCustomHexChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;
    final resolved = appearance.resolvedSafeToSpendColor;
    final resolvedHex = AppColorUtils.toHex(resolved);

    const options = [
      (SafeToSpendColorMode.followAppColor, 'Follow App Color'),
      (SafeToSpendColorMode.originalLime, 'Original Lime'),
      (SafeToSpendColorMode.custom, 'Custom Card Color'),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Safe to Spend Card Color',
                    style: textTheme.labelMedium?.copyWith(
                      color: colors.primaryText,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    resolvedHex,
                    style: textTheme.labelSmall,
                  ),
                ],
              ),
            ),
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: resolved,
                shape: BoxShape.circle,
                border: Border.all(color: colors.border),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        for (final opt in options) ...[
          InkWell(
            onTap: () => onModeChanged(opt.$1),
            borderRadius: BorderRadius.circular(AppRadii.chip),
            child: ConstrainedBox(
              constraints:
                  const BoxConstraints(minHeight: AppSizes.minTouchTarget),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
                child: Row(
                  children: [
                    Icon(
                      appearance.safeToSpendColorMode == opt.$1
                          ? Icons.radio_button_checked
                          : Icons.radio_button_unchecked,
                      size: 18,
                      color: appearance.safeToSpendColorMode == opt.$1
                          ? colors.primaryAccent
                          : colors.secondaryText,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        opt.$2,
                        style: textTheme.bodyMedium?.copyWith(
                          color: colors.primaryText,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
        if (appearance.safeToSpendColorMode == SafeToSpendColorMode.custom) ...[
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: AppSecondaryButton(
                  label: 'Pick Card Color',
                  icon: Icons.colorize_outlined,
                  onPressed: () async {
                    final chosen = await AccentColorPickerSheet.show(
                      context,
                      title: 'Custom Card Color',
                      initialHex: appearance.customSafeToSpendColorHex ??
                          AppColorUtils.defaultLimeHex,
                    );
                    if (chosen != null) {
                      onCustomHexChanged(chosen);
                    }
                  },
                ),
              ),
              if (appearance.customSafeToSpendColorHex != null) ...[
                const SizedBox(width: AppSpacing.xs),
                TextButton(
                  onPressed: () => onCustomHexChanged(null),
                  child: const Text('Reset'),
                ),
              ],
            ],
          ),
        ],
      ],
    );
  }
}

class _SettingsRowTile extends StatelessWidget {
  const _SettingsRowTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSizes.minTouchTarget),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
          child: Row(
          children: [
            Icon(icon, size: AppSizes.iconMd, color: colors.secondaryText),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: textTheme.titleSmall),
                  const SizedBox(height: 2),
                  Text(subtitle, style: textTheme.bodySmall),
                ],
              ),
            ),
            if (onTap != null)
              Icon(
                Icons.chevron_right_outlined,
                size: AppSizes.iconMd,
                color: colors.secondaryText,
              ),
          ],
        ),
        ),
      ),
    );
  }
}
