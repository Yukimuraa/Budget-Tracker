import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/appearance_settings.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_dialogs.dart';
import '../../../../core/widgets/app_text_field.dart';

/// Inline accent-color preset section embedded inside the existing Settings
/// Preferences card.
class AccentColorSection extends StatelessWidget {
  const AccentColorSection({
    super.key,
    required this.selectedHex,
    required this.onSelected,
  });

  final String selectedHex;
  final ValueChanged<String> onSelected;

  String _labelFor(String hex) {
    final normalized = AppColorUtils.normalizeHex(hex);
    for (final preset in AppColorUtils.presetAccents) {
      if (preset.hex == normalized) return '${preset.name} • ${preset.hex}';
    }
    return 'Custom • $normalized';
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;
    final normalizedSelected = AppColorUtils.normalizeHex(selectedHex);
    final isDefault = normalizedSelected == AppColorUtils.defaultLimeHex;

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
                    'App Accent Color',
                    style: textTheme.labelMedium?.copyWith(
                      color: colors.primaryText,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _labelFor(normalizedSelected),
                    style: textTheme.labelSmall,
                  ),
                ],
              ),
            ),
            if (!isDefault)
              TextButton(
                onPressed: () => onSelected(AppColorUtils.defaultLimeHex),
                child: const Text('Reset'),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          children: AppColorUtils.presetAccents.map((preset) {
            final isSelected = preset.hex == normalizedSelected;
            final color = AppColorUtils.fromHex(preset.hex);
            final iconColor = AppColorUtils.accessibleForegroundFor(color);

            return Semantics(
              label: '${preset.name} accent color',
              selected: isSelected,
              button: true,
              child: Tooltip(
                message: '${preset.name} (${preset.hex})',
                child: InkWell(
                  onTap: () => onSelected(preset.hex),
                  borderRadius: BorderRadius.circular(AppRadii.pill),
                  child: Container(
                    width: AppSizes.minTouchTarget,
                    height: AppSizes.minTouchTarget,
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isSelected
                            ? colors.primaryText
                            : Colors.transparent,
                        width: 2,
                      ),
                    ),
                    child: Container(
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: colors.border,
                          width: 1,
                        ),
                      ),
                      child: isSelected
                          ? Icon(
                              Icons.check_outlined,
                              size: 18,
                              color: iconColor,
                            )
                          : null,
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: AppSpacing.sm),
        AppSecondaryButton(
          label: 'Custom Color',
          icon: Icons.colorize_outlined,
          onPressed: () async {
            final chosen = await AccentColorPickerSheet.show(
              context,
              initialHex: normalizedSelected,
            );
            if (chosen != null) {
              onSelected(chosen);
            }
          },
        ),
      ],
    );
  }
}

/// Modal bottom sheet with HEX input, RGB sliders, live preview, and Reset.
class AccentColorPickerSheet extends StatefulWidget {
  const AccentColorPickerSheet({
    super.key,
    required this.initialHex,
  });

  final String initialHex;

  static Future<String?> show(
    BuildContext context, {
    required String initialHex,
    String title = 'Custom Accent Color',
  }) {
    return AppBottomSheet.show<String>(
      context,
      title: title,
      child: AccentColorPickerSheet(initialHex: initialHex),
    );
  }

  @override
  State<AccentColorPickerSheet> createState() => _AccentColorPickerSheetState();
}

class _AccentColorPickerSheetState extends State<AccentColorPickerSheet> {
  late final TextEditingController _hexCtrl;
  late Color _previewColor;
  String? _hexError;

  @override
  void initState() {
    super.initState();
    final normalized = AppColorUtils.normalizeHex(widget.initialHex);
    _previewColor = AppColorUtils.fromHex(normalized);
    _hexCtrl = TextEditingController(text: normalized);
  }

  @override
  void dispose() {
    _hexCtrl.dispose();
    super.dispose();
  }

  void _onHexChanged(String raw) {
    final trimmed = raw.trim();
    if (!AppColorUtils.isValidHex(trimmed)) {
      setState(() {
        _hexError = 'Enter a valid 6-digit HEX color (e.g. #39966B).';
      });
      return;
    }
    setState(() {
      _hexError = null;
      _previewColor = AppColorUtils.fromHex(trimmed);
    });
  }

  void _onRgbChanged({int? r, int? g, int? b}) {
    final currentR = (_previewColor.r * 255).round();
    final currentG = (_previewColor.g * 255).round();
    final currentB = (_previewColor.b * 255).round();
    final next = Color.fromARGB(
      255,
      (r ?? currentR).clamp(0, 255),
      (g ?? currentG).clamp(0, 255),
      (b ?? currentB).clamp(0, 255),
    );
    final hex = AppColorUtils.toHex(next);
    setState(() {
      _previewColor = next;
      _hexError = null;
      _hexCtrl.text = hex;
      _hexCtrl.selection = TextSelection.collapsed(offset: hex.length);
    });
  }

  void _resetToLime() {
    const limeHex = AppColorUtils.defaultLimeHex;
    setState(() {
      _previewColor = AppColorUtils.defaultLimeColor;
      _hexError = null;
      _hexCtrl.text = limeHex;
      _hexCtrl.selection = TextSelection.collapsed(offset: limeHex.length);
    });
  }

  void _apply() {
    if (!AppColorUtils.isValidHex(_hexCtrl.text)) {
      setState(() {
        _hexError = 'Enter a valid 6-digit HEX color (e.g. #39966B).';
      });
      return;
    }
    final normalized = AppColorUtils.normalizeHex(_hexCtrl.text);
    Navigator.of(context).pop(normalized);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final brightness = Theme.of(context).brightness;
    final textTheme = Theme.of(context).textTheme;
    final onPreview = AppColorUtils.accessibleForegroundFor(_previewColor);
    final softPreview = AppColorUtils.softTintFor(
      _previewColor,
      brightness,
      baseColor: colors.background,
    );

    final r = (_previewColor.r * 255).round();
    final g = (_previewColor.g * 255).round();
    final b = (_previewColor.b * 255).round();

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Live Preview Box
          Container(
            width: double.infinity,
            padding: AppSpacing.compactCardPadding,
            decoration: BoxDecoration(
              color: colors.secondarySurface,
              borderRadius: BorderRadius.circular(AppRadii.cardCompact),
              border: Border.all(color: colors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text('Live Preview', style: textTheme.labelMedium),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.xs,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: softPreview,
                        borderRadius: BorderRadius.circular(AppRadii.pill),
                        border: Border.all(color: _previewColor),
                      ),
                      child: Text(
                        AppColorUtils.toHex(_previewColor),
                        style: textTheme.labelSmall?.copyWith(
                          color: colors.primaryText,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Red: $r  •  Green: $g  •  Blue: $b',
                  style: textTheme.labelSmall?.copyWith(
                    color: colors.secondaryText,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                // Preview button & nav indicator pill
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        height: 40,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: _previewColor,
                          borderRadius:
                              BorderRadius.circular(AppRadii.button),
                        ),
                        child: Text(
                          'Primary Button',
                          style: textTheme.labelLarge?.copyWith(
                            fontSize: 13,
                            color: onPreview,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Container(
                      height: 40,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: softPreview,
                        borderRadius: BorderRadius.circular(AppRadii.pill),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.home,
                            size: 16,
                            color: colors.primaryText,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'Home',
                            style: textTheme.labelSmall?.copyWith(
                              color: colors.primaryText,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadii.pill),
                  child: LinearProgressIndicator(
                    value: 0.65,
                    minHeight: 7,
                    backgroundColor: colors.surface,
                    valueColor: AlwaysStoppedAnimation<Color>(_previewColor),
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Row(
                  children: [
                    Icon(
                      Icons.check_circle_outline,
                      size: 16,
                      color: colors.primaryText,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Selected control',
                      style: textTheme.labelSmall?.copyWith(
                        color: colors.primaryText,
                      ),
                    ),
                    const Spacer(),
                    Container(
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        color: _previewColor,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.check,
                        size: 14,
                        color: onPreview,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),

          // HEX Input
          AppTextField(
            controller: _hexCtrl,
            label: 'HEX Color (#RRGGBB)',
            hintText: '#39966B',
            prefixIcon: Icons.tag_outlined,
            onChanged: _onHexChanged,
          ),
          if (_hexError != null) ...[
            const SizedBox(height: 6),
            Text(
              _hexError!,
              style: textTheme.labelSmall?.copyWith(color: colors.negative),
            ),
          ],
          const SizedBox(height: AppSpacing.md),

          // RGB Channel Gradient Sliders
          _RgbSliderRow(
            sliderKey: const ValueKey('rgb_slider_red'),
            trackKey: const ValueKey('rgb_track_red'),
            label: 'Red (R)',
            value: r,
            channelColor: const Color(0xFFFF0000),
            onChanged: (v) => _onRgbChanged(r: v),
          ),
          const SizedBox(height: AppSpacing.sm),
          _RgbSliderRow(
            sliderKey: const ValueKey('rgb_slider_green'),
            trackKey: const ValueKey('rgb_track_green'),
            label: 'Green (G)',
            value: g,
            channelColor: const Color(0xFF00FF00),
            onChanged: (v) => _onRgbChanged(g: v),
          ),
          const SizedBox(height: AppSpacing.sm),
          _RgbSliderRow(
            sliderKey: const ValueKey('rgb_slider_blue'),
            trackKey: const ValueKey('rgb_track_blue'),
            label: 'Blue (B)',
            value: b,
            channelColor: const Color(0xFF0000FF),
            onChanged: (v) => _onRgbChanged(b: v),
          ),
          const SizedBox(height: AppSpacing.md),

          Row(
            children: [
              Expanded(
                child: AppSecondaryButton(
                  label: 'Reset Lime',
                  onPressed: _resetToLime,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: AppPrimaryButton(
                  label: 'Apply Color',
                  icon: Icons.check_outlined,
                  onPressed: _hexError == null ? _apply : null,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RgbSliderRow extends StatelessWidget {
  const _RgbSliderRow({
    required this.sliderKey,
    required this.trackKey,
    required this.label,
    required this.value,
    required this.channelColor,
    required this.onChanged,
  });

  final Key sliderKey;
  final Key trackKey;
  final String label;
  final int value;
  final Color channelColor;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.labelMedium?.copyWith(
                  color: colors.primaryText,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            Text(
              '$value / 255',
              style: textTheme.labelSmall?.copyWith(
                color: colors.secondaryText,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        SizedBox(
          height: 36,
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Dynamic black-to-channel gradient track
              Container(
                key: trackKey,
                height: 12,
                width: double.infinity,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppRadii.pill),
                  border: Border.all(color: colors.border, width: 1),
                  gradient: LinearGradient(
                    colors: [
                      const Color(0xFF000000),
                      channelColor,
                    ],
                  ),
                ),
              ),
              SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  trackHeight: 12,
                  activeTrackColor: Colors.transparent,
                  inactiveTrackColor: Colors.transparent,
                  overlayColor: channelColor.withValues(alpha: 0.16),
                  thumbColor: colors.surface,
                  thumbShape: const RoundSliderThumbShape(
                    enabledThumbRadius: 10,
                    elevation: 2,
                  ),
                  trackShape: const RectangularSliderTrackShape(),
                ),
                child: Slider(
                  key: sliderKey,
                  value: value.toDouble(),
                  min: 0,
                  max: 255,
                  divisions: 255,
                  semanticFormatterCallback: (v) => '${v.round()} of 255',
                  onChanged: (v) => onChanged(v.round()),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
