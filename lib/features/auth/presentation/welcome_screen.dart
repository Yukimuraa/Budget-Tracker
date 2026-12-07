import 'package:flutter/material.dart';

import '../../../app/app_preferences.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_button.dart';
import '../models/auth_controller.dart';
import 'login_screen.dart';
import 'register_screen.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({
    super.key,
    required this.auth,
    required this.preferences,
  });

  final AuthController auth;
  final AppPreferencesController preferences;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: AppSpacing.pagePadding,
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: Material(
                  color: colors.surface,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadii.button),
                    side: BorderSide(color: colors.border),
                  ),
                  child: IconButton(
                    onPressed: preferences.toggleLightDark,
                    tooltip: isDark
                        ? 'Switch to light theme'
                        : 'Switch to dark theme',
                    constraints: const BoxConstraints(
                      minWidth: AppSizes.minTouchTarget,
                      minHeight: AppSizes.minTouchTarget,
                    ),
                    icon: Icon(
                      isDark
                          ? Icons.light_mode_outlined
                          : Icons.dark_mode_outlined,
                      size: AppSizes.iconMd,
                      color: colors.primaryText,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 420),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 56,
                            height: 56,
                            decoration: BoxDecoration(
                              color: colors.accentSoft,
                              borderRadius:
                                  BorderRadius.circular(AppRadii.input),
                              border: Border.all(color: colors.border),
                            ),
                            child: Icon(
                              Icons.account_balance_wallet_outlined,
                              size: 28,
                              color: colors.primaryAccent,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          Text(
                            'Budget Tracker',
                            style: textTheme.headlineMedium,
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            'A calm, private personal finance notebook for everyday tracking.',
                            style: textTheme.titleMedium?.copyWith(
                              color: colors.secondaryText,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          Container(
                            padding: AppSpacing.cardPadding,
                            decoration: BoxDecoration(
                              color: colors.surface,
                              borderRadius:
                                  BorderRadius.circular(AppRadii.card),
                              border: Border.all(color: colors.border),
                            ),
                            child: Column(
                              children: const [
                                _WelcomePoint(
                                  icon: Icons.swap_horiz_outlined,
                                  text:
                                      'Track income and expenses in PHP and USD separately',
                                ),
                                SizedBox(height: AppSpacing.sm),
                                _WelcomePoint(
                                  icon: Icons.pie_chart_outline,
                                  text:
                                      'Plan monthly category budgets with clear progress',
                                ),
                                SizedBox(height: AppSpacing.sm),
                                _WelcomePoint(
                                  icon: Icons.receipt_long_outlined,
                                  text:
                                      'Keep a simple Utang List for personal debts & repayments',
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  children: [
                    AppPrimaryButton(
                      label: 'Create Account',
                      icon: Icons.person_add_outlined,
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => RegisterScreen(
                              auth: auth,
                              preferences: preferences,
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    AppSecondaryButton(
                      label: 'Login',
                      icon: Icons.login_outlined,
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => LoginScreen(
                              auth: auth,
                              preferences: preferences,
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WelcomePoint extends StatelessWidget {
  const _WelcomePoint({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: colors.primaryAccent),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(
            text,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: colors.primaryText,
            ),
          ),
        ),
      ],
    );
  }
}
