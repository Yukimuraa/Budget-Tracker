import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

enum CategoryTone { neutral, accent, warm, positive, negative }

class CategoryIconBadge extends StatelessWidget {
  const CategoryIconBadge({
    super.key,
    required this.icon,
    this.tone = CategoryTone.neutral,
    this.size = 44,
  });

  final IconData icon;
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
      child: Icon(
        icon,
        size: size * 0.48,
        color: fg,
      ),
    );
  }
}
