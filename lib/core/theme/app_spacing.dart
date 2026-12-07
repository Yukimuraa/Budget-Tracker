import 'package:flutter/widgets.dart';

/// Consistent 4 px spacing scale, corner radii, and layout dimensions.
abstract final class AppSpacing {
  static const double xxs = 4.0;
  static const double xs = 8.0;
  static const double sm = 12.0;
  static const double md = 16.0;
  static const double lg = 20.0;
  static const double xl = 24.0;
  static const double xxl = 32.0;
  static const double xxxl = 40.0;

  static const EdgeInsets pagePadding = EdgeInsets.symmetric(
    horizontal: lg,
    vertical: md,
  );
  static const EdgeInsets cardPadding = EdgeInsets.all(lg);
  static const EdgeInsets compactCardPadding = EdgeInsets.all(md);
}

abstract final class AppRadii {
  static const double card = 22.0;
  static const double cardCompact = 20.0;
  static const double button = 15.0;
  static const double input = 15.0;
  static const double chip = 12.0;
  static const double pill = 999.0;
}

abstract final class AppSizes {
  static const double inputHeight = 54.0;
  static const double buttonHeight = 52.0;
  static const double minTouchTarget = 48.0;
  static const double borderWidth = 1.0;
  static const double iconSm = 18.0;
  static const double iconMd = 22.0;
  static const double iconLg = 26.0;
}
