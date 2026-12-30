import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

enum CategoryTone { neutral, accent, warm, positive, negative }

/// Shared icon renderer used by category chips, transaction lists, and
/// budget summaries.
///
/// Renders [svgAssetPath] via `flutter_svg` tinted dynamically to [color]
/// (preserving duotone alpha depth across Light, Dark, AMOLED, and custom
/// accent themes). Falls back to [fallbackIcon] with a `debugPrint` diagnostic
/// if the SVG asset is missing or invalid.
class CategorySvgIcon extends StatelessWidget {
  const CategorySvgIcon({
    super.key,
    required this.fallbackIcon,
    required this.color,
    this.svgAssetPath,
    this.size = 18,
  });

  final IconData fallbackIcon;
  final Color color;
  final String? svgAssetPath;
  final double size;

  @override
  Widget build(BuildContext context) {
    final path = svgAssetPath;
    if (path == null || path.isEmpty) {
      return Icon(fallbackIcon, size: size, color: color);
    }

    return SvgPicture.asset(
      path,
      width: size,
      height: size,
      fit: BoxFit.contain,
      colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
      placeholderBuilder: (_) => Icon(fallbackIcon, size: size, color: color),
      errorBuilder: (ctx, error, stack) {
        debugPrint('Missing or invalid category SVG asset: $path ($error)');
        return Icon(fallbackIcon, size: size, color: color);
      },
    );
  }
}

class CategoryIconBadge extends StatelessWidget {
  const CategoryIconBadge({
    super.key,
    required this.icon,
    this.svgAssetPath,
    this.tone = CategoryTone.neutral,
    this.size = 44,
  });

  final IconData icon;
  final String? svgAssetPath;
  final CategoryTone tone;
  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final (bg, fg) = switch (tone) {
      CategoryTone.neutral => (colors.secondarySurface, colors.primaryText),
      CategoryTone.accent => (colors.accentSoft, colors.primaryAccent),
      CategoryTone.warm => (colors.sand, colors.secondaryAccent),
      CategoryTone.positive => (colors.positiveSoft, colors.positive),
      CategoryTone.negative => (colors.negativeSoft, colors.negative),
    };

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadii.chip),
      ),
      alignment: Alignment.center,
      child: CategorySvgIcon(
        fallbackIcon: icon,
        svgAssetPath: svgAssetPath,
        color: fg,
        size: size * 0.48,
      ),
    );
  }
}
