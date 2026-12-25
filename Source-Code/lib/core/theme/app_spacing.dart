import 'package:flutter/material.dart';

/// Consistent spacing, radii and sizing tokens for SiteSupervisor.
class AppSpacing {
  const AppSpacing._();

  // Spacing scale
  static const double xxs = 2;
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
  static const double xxxl = 40;

  // Screen padding
  static const double pageHorizontal = 20;
  static const double pageVertical = 20;
  static const EdgeInsets pagePadding = EdgeInsets.symmetric(
    horizontal: pageHorizontal,
    vertical: pageVertical,
  );

  // Radii
  static const double radiusXs = 6;
  static const double radiusSm = 8;
  static const double radiusMd = 12;
  static const double radiusLg = 16;
  static const double radiusXl = 20;
  static const double radiusPill = 999;

  static const BorderRadius borderRadiusSm = BorderRadius.all(Radius.circular(radiusSm));
  static const BorderRadius borderRadiusMd = BorderRadius.all(Radius.circular(radiusMd));
  static const BorderRadius borderRadiusLg = BorderRadius.all(Radius.circular(radiusLg));
  static const BorderRadius borderRadiusXl = BorderRadius.all(Radius.circular(radiusXl));

  // Sizes
  static const double buttonHeight = 48;
  static const double buttonHeightSmall = 40;
  static const double inputHeight = 52;
  static const double iconSize = 20;
  static const double iconSizeLg = 24;
  static const double cardElevation = 0;
  static const double borderWidth = 1;

  // Layout constraints
  static const double maxContentWidth = 1200;
  static const double maxFormWidth = 720;
  static const double compactBreakpoint = 600;
  static const double mediumBreakpoint = 900;
  static const double expandedBreakpoint = 1200;
}
