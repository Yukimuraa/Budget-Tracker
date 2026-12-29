import 'package:flutter/material.dart';

import '../../../app/app_preferences.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_selectors.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../auth/models/auth_controller.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({
    super.key,
    required this.auth,
    required this.preferences,
  });

  final AuthController auth;
  final AppPreferencesController preferences;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  static const int _totalSteps = 5;
  int _step = 0;
  final _profileFormKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl = TextEditingController(
    text: widget.preferences.displayName,
  );
  bool _hasAvatarPhoto = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _next() async {
    if (_step == 0) {
      if (!(_profileFormKey.currentState?.validate() ?? false)) return;
      widget.preferences.updateProfile(
        displayName: _nameCtrl.text,
        email: widget.preferences.email,
      );
    }
    if (_step < _totalSteps - 1) {
      setState(() => _step++);
    } else {
      await widget.auth.completeOnboarding(widget.preferences);
    }
  }

  void _back() {
    if (_step > 0) setState(() => _step--);
  }

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'BT';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;

    return AnimatedBuilder(
      animation: widget.preferences,
      builder: (context, _) {
        return Scaffold(
          appBar: AppBar(
            title: Text('Step ${_step + 1} of $_totalSteps'),
            leading: _step > 0
                ? IconButton(
                    onPressed: _back,
                    tooltip: 'Back',
                    icon: const Icon(Icons.arrow_back_outlined),
                  )
                : null,
          ),
          body: SafeArea(
            child: Padding(
              padding: AppSpacing.pagePadding,
              child: Column(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadii.pill),
                    child: LinearProgressIndicator(
                      value: (_step + 1) / _totalSteps,
                      minHeight: 6,
                      backgroundColor: colors.secondarySurface,
                      valueColor:
                          AlwaysStoppedAnimation<Color>(colors.primaryAccent),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Expanded(
                    child: SingleChildScrollView(
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 420),
                          child: _buildStepBody(context, colors, textTheme),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: AppPrimaryButton(
                      label: _step == _totalSteps - 1
                          ? 'Finish Setup'
                          : 'Continue',
                      icon: _step == _totalSteps - 1
                          ? Icons.check_outlined
                          : Icons.arrow_forward_outlined,
                      onPressed: _next,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildStepBody(
    BuildContext context,
    AppColors colors,
    TextTheme textTheme,
  ) {
    switch (_step) {
      case 0:
        return Form(
          key: _profileFormKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Your profile', style: textTheme.headlineMedium),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Personalize how Budget Tracker greets you.',
                style: textTheme.bodyMedium,
              ),
              const SizedBox(height: AppSpacing.lg),
              Center(
                child: Column(
                  children: [
                    CircleAvatar(
                      radius: 36,
                      backgroundColor:
                          _hasAvatarPhoto ? colors.sand : colors.accentSoft,
                      child: _hasAvatarPhoto
                          ? Icon(
                              Icons.person_outline,
                              size: 32,
                              color: colors.secondaryAccent,
                            )
                          : Text(
                              _initials(_nameCtrl.text),
                              style: textTheme.titleLarge?.copyWith(
                                color: colors.primaryAccent,
                              ),
                            ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    TextButton.icon(
                      onPressed: () =>
                          setState(() => _hasAvatarPhoto = !_hasAvatarPhoto),
                      icon: const Icon(Icons.photo_camera_outlined, size: 16),
                      label: Text(
                        _hasAvatarPhoto
                            ? 'Use initials avatar'
                            : 'Select photo placeholder',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              AppTextField(
                controller: _nameCtrl,
                label: 'Full Name',
                hintText: 'Alex Rivera',
                prefixIcon: Icons.person_outline,
                onChanged: (_) => setState(() {}),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return 'Please enter your name';
                  }
                  return null;
                },
              ),
            ],
          ),
        );
      case 1:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Default currency', style: textTheme.headlineMedium),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Choose your primary currency for new entries and reports.',
              style: textTheme.bodyMedium,
            ),
            const SizedBox(height: AppSpacing.lg),
            AppCurrencySelector(
              label: 'Preferred Currency',
              selected: widget.preferences.defaultCurrency,
              onChanged: widget.preferences.setDefaultCurrency,
            ),
            const SizedBox(height: AppSpacing.md),
            Container(
              padding: AppSpacing.cardPadding,
              decoration: BoxDecoration(
                color: colors.secondarySurface,
                borderRadius: BorderRadius.circular(AppRadii.card),
                border: Border.all(color: colors.border),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.info_outline,
                    size: 18,
                    color: colors.primaryAccent,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      'PHP and USD are always tracked separately. Budget Tracker never converts or mixes your PHP and USD totals.',
                      style: textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      case 2:
        final options = const [
          (ThemeMode.light, 'Light', 'Warm cream paper surface', Icons.light_mode_outlined),
          (ThemeMode.dark, 'Dark', 'Calm deep forest charcoal', Icons.dark_mode_outlined),
          (ThemeMode.system, 'System', 'Follow your device setting', Icons.brightness_auto_outlined),
        ];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Choose appearance', style: textTheme.headlineMedium),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Pick the theme that feels most comfortable for everyday tracking.',
              style: textTheme.bodyMedium,
            ),
            const SizedBox(height: AppSpacing.lg),
            for (final opt in options) ...[
              InkWell(
                onTap: () => widget.preferences.setThemeMode(opt.$1),
                borderRadius: BorderRadius.circular(AppRadii.card),
                child: Container(
                  padding: AppSpacing.cardPadding,
                  decoration: BoxDecoration(
                    color: widget.preferences.themeMode == opt.$1
                        ? colors.accentSoft
                        : colors.surface,
                    borderRadius: BorderRadius.circular(AppRadii.card),
                    border: Border.all(
                      color: widget.preferences.themeMode == opt.$1
                          ? colors.primaryAccent
                          : colors.border,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        opt.$4,
                        color: widget.preferences.themeMode == opt.$1
                            ? colors.primaryAccent
                            : colors.secondaryText,
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(opt.$2, style: textTheme.titleMedium),
                            Text(opt.$3, style: textTheme.bodySmall),
                          ],
                        ),
                      ),
                      if (widget.preferences.themeMode == opt.$1)
                        Icon(
                          Icons.check_circle_outline,
                          color: colors.primaryAccent,
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
          ],
        );
      case 3:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Financial preferences', style: textTheme.headlineMedium),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Set your privacy and reminder defaults. You can change these anytime in Settings.',
              style: textTheme.bodyMedium,
            ),
            const SizedBox(height: AppSpacing.lg),
            Container(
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
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      'Hide financial amounts by default',
                      style: textTheme.titleSmall,
                    ),
                    subtitle: Text(
                      'Mask balances until you tap to reveal',
                      style: textTheme.bodySmall,
                    ),
                    value: widget.preferences.hideAmounts,
                    onChanged: widget.preferences.setHideAmounts,
                  ),
                  Divider(color: colors.border, height: 1),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      'Payment & budget reminders',
                      style: textTheme.titleSmall,
                    ),
                    subtitle: Text(
                      'Optional reminders for upcoming due dates',
                      style: textTheme.bodySmall,
                    ),
                    value: widget.preferences.notificationsEnabled,
                    onChanged: widget.preferences.setNotificationsEnabled,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'No bank credentials, card numbers, or account logins are required.',
              style: textTheme.labelSmall,
            ),
          ],
        );
      default:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: colors.positiveSoft,
                borderRadius: BorderRadius.circular(AppRadii.input),
              ),
              child: Icon(
                Icons.check_circle_outline,
                size: 28,
                color: colors.positive,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              'You’re all set, ${widget.preferences.displayName}',
              style: textTheme.headlineMedium,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Your personal Budget Tracker workspace is ready.',
              style: textTheme.bodyMedium,
            ),
            const SizedBox(height: AppSpacing.lg),
            Container(
              padding: AppSpacing.cardPadding,
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: BorderRadius.circular(AppRadii.card),
                border: Border.all(color: colors.border),
              ),
              child: Column(
                children: [
                  _SummaryItem(
                    label: 'Default Currency',
                    value: widget.preferences.defaultCurrency.code,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  _SummaryItem(
                    label: 'Appearance',
                    value: widget.preferences.themeMode.name[0].toUpperCase() +
                        widget.preferences.themeMode.name.substring(1),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  _SummaryItem(
                    label: 'Privacy Masking',
                    value: widget.preferences.hideAmounts ? 'Hidden' : 'Visible',
                  ),
                ],
              ),
            ),
          ],
        );
    }
  }
}

class _SummaryItem extends StatelessWidget {
  const _SummaryItem({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.bodyMedium,
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Flexible(
          child: Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.end,
            style: textTheme.titleSmall,
          ),
        ),
      ],
    );
  }
}
