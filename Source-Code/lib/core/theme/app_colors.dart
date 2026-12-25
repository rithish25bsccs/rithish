import 'package:flutter/material.dart';

/// Construction-inspired professional palette for SiteSupervisor.
/// Neutral slate surfaces + blueprint accent + safety/status colors.
class AppColors {
  const AppColors._();

  // Brand / accent (blueprint steel blue)
  static const Color primary = Color(0xFF1F5F8B);
  static const Color primaryContainer = Color(0xFFD6E8F5);
  static const Color onPrimary = Color(0xFFFFFFFF);
  static const Color onPrimaryContainer = Color(0xFF0D2F47);

  static const Color secondary = Color(0xFF4E6A7D);
  static const Color secondaryContainer = Color(0xFFDCE8EF);
  static const Color onSecondary = Color(0xFFFFFFFF);
  static const Color onSecondaryContainer = Color(0xFF1A2E3A);

  static const Color tertiary = Color(0xFFB86A1B); // construction amber
  static const Color tertiaryContainer = Color(0xFFFBE8D3);
  static const Color onTertiary = Color(0xFFFFFFFF);
  static const Color onTertiaryContainer = Color(0xFF4A2805);

  // Light surfaces (clean, readable)
  static const Color lightBackground = Color(0xFFF6F8FA);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceDim = Color(0xFFF0F3F6);
  static const Color lightSurfaceContainer = Color(0xFFF3F5F7);
  static const Color lightSurfaceContainerHigh = Color(0xFFEAEDEF);
  static const Color lightOutline = Color(0xFFD4DCE2);
  static const Color lightOutlineVariant = Color(0xFFE3E8EC);
  static const Color lightText = Color(0xFF17222B);
  static const Color lightTextMuted = Color(0xFF5E6D78);
  static const Color lightInverseSurface = Color(0xFF24323D);

  // Dark surfaces (slate, not pure black)
  static const Color darkBackground = Color(0xFF10161B);
  static const Color darkSurface = Color(0xFF171F26);
  static const Color darkSurfaceDim = Color(0xFF121A20);
  static const Color darkSurfaceContainer = Color(0xFF1D2730);
  static const Color darkSurfaceContainerHigh = Color(0xFF26323C);
  static const Color darkOutline = Color(0xFF3A4752);
  static const Color darkOutlineVariant = Color(0xFF2D3943);
  static const Color darkText = Color(0xFFE8EDF1);
  static const Color darkTextMuted = Color(0xFFA7B4BF);
  static const Color darkInverseSurface = Color(0xFFE6EBEF);

  static const Color darkPrimary = Color(0xFF8FC3EA);
  static const Color darkPrimaryContainer = Color(0xFF164A6D);
  static const Color darkOnPrimary = Color(0xFF08283D);
  static const Color darkOnPrimaryContainer = Color(0xFFD6EAF8);

  static const Color darkSecondary = Color(0xFFB7CAD6);
  static const Color darkSecondaryContainer = Color(0xFF364B59);
  static const Color darkOnSecondary = Color(0xFF1A2F3B);
  static const Color darkOnSecondaryContainer = Color(0xFFDCEAF2);

  static const Color darkTertiary = Color(0xFFF2BF7A);
  static const Color darkTertiaryContainer = Color(0xFF6A3D10);
  static const Color darkOnTertiary = Color(0xFF3D2103);
  static const Color darkOnTertiaryContainer = Color(0xFFFBE8D3);

  // Semantic / status
  static const Color success = Color(0xFF2E7D5B);
  static const Color successContainer = Color(0xFFE2F3EC);
  static const Color warning = Color(0xFFCC8A1A);
  static const Color warningContainer = Color(0xFFFDF3DD);
  static const Color error = Color(0xFFC94A4A);
  static const Color errorContainer = Color(0xFFFBEAEA);
  static const Color info = Color(0xFF2F7EB8);
  static const Color infoContainer = Color(0xFFE6F2FA);

  static const Color darkSuccessContainer = Color(0xFF1E4A39);
  static const Color darkWarningContainer = Color(0xFF5A3F10);
  static const Color darkErrorContainer = Color(0xFF5A2525);
  static const Color darkInfoContainer = Color(0xFF1D415C);

  // Chart / accents (limited, professional)
  static const Color steel = Color(0xFF6B7C8A);
  static const Color concrete = Color(0xFF9AA6B0);
}
