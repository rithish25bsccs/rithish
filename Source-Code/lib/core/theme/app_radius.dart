import 'package:flutter/material.dart';

import 'app_spacing.dart';

/// Named radius helpers for consistent rounding.
class AppRadius {
  const AppRadius._();

  static const Radius xs = Radius.circular(AppSpacing.radiusXs);
  static const Radius sm = Radius.circular(AppSpacing.radiusSm);
  static const Radius md = Radius.circular(AppSpacing.radiusMd);
  static const Radius lg = Radius.circular(AppSpacing.radiusLg);
  static const Radius xl = Radius.circular(AppSpacing.radiusXl);

  static const BorderRadius card = AppSpacing.borderRadiusLg;
  static const BorderRadius input = AppSpacing.borderRadiusMd;
  static const BorderRadius button = AppSpacing.borderRadiusMd;
  static const BorderRadius chip = BorderRadius.all(Radius.circular(AppSpacing.radiusPill));
}
