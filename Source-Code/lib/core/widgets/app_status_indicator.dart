import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

enum AppStatusType { success, warning, error, info, neutral, primary }

/// Status metadata for consistent semantic coloring.
class AppStatus {
  const AppStatus._({
    required this.label,
    required this.type,
    this.customForeground,
  });

  final String label;
  final AppStatusType type;
  final Color? customForeground;

  factory AppStatus.success(String label) => AppStatus._(label: label, type: AppStatusType.success);
  factory AppStatus.warning(String label) => AppStatus._(label: label, type: AppStatusType.warning);
  factory AppStatus.error(String label) => AppStatus._(label: label, type: AppStatusType.error);
  factory AppStatus.info(String label) => AppStatus._(label: label, type: AppStatusType.info);
  factory AppStatus.neutral(String label) => AppStatus._(label: label, type: AppStatusType.neutral);
  factory AppStatus.primary(String label) => AppStatus._(label: label, type: AppStatusType.primary);
  const factory AppStatus.colored(String label, Color color) = _ColoredAppStatus;

  Color foreground(BuildContext context) {
    if (customForeground != null) return customForeground!;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return switch (type) {
      AppStatusType.success => isDark ? const Color(0xFF7DD3B0) : AppColors.success,
      AppStatusType.warning => isDark ? const Color(0xFFF2C76B) : const Color(0xFF9A6408),
      AppStatusType.error => isDark ? const Color(0xFFF2A0A0) : AppColors.error,
      AppStatusType.info => isDark ? const Color(0xFF8FC3EA) : AppColors.info,
      AppStatusType.neutral => Theme.of(context).colorScheme.onSurfaceVariant,
      AppStatusType.primary => Theme.of(context).colorScheme.primary,
    };
  }

  Color background(BuildContext context) {
    if (customForeground != null) {
      return customForeground!.withValues(alpha: 0.12);
    }
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return switch (type) {
      AppStatusType.success => isDark ? AppColors.darkSuccessContainer : AppColors.successContainer,
      AppStatusType.warning => isDark ? AppColors.darkWarningContainer : AppColors.warningContainer,
      AppStatusType.error => isDark ? AppColors.darkErrorContainer : AppColors.errorContainer,
      AppStatusType.info => isDark ? AppColors.darkInfoContainer : AppColors.infoContainer,
      AppStatusType.neutral => Theme.of(context).colorScheme.surfaceContainerHigh,
      AppStatusType.primary => Theme.of(context).colorScheme.primaryContainer,
    };
  }
}

class _ColoredAppStatus extends AppStatus {
  const _ColoredAppStatus(String label, Color color)
      : super._(label: label, type: AppStatusType.primary, customForeground: color);
}

/// Compact status badge/pill.
class AppStatusBadge extends StatelessWidget {
  const AppStatusBadge({
    super.key,
    required this.status,
    this.icon,
    this.compact = false,
  });

  /// Badge with an explicit semantic color (for dynamically computed status colors).
  AppStatusBadge.colored({
    super.key,
    required String label,
    required Color color,
    this.icon,
    this.compact = false,
  }) : status = _ColoredAppStatus(label, color);

  final AppStatus status;
  final IconData? icon;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final fg = status.foreground(context);
    final bg = status.background(context);
    final textStyle = Theme.of(context).textTheme.labelSmall?.copyWith(
          color: fg,
          fontWeight: FontWeight.w600,
        );

    return Semantics(
      label: 'Status: ${status.label}',
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? AppSpacing.sm : AppSpacing.md,
          vertical: compact ? AppSpacing.xxs : AppSpacing.xs,
        ),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
          border: Border.all(color: fg.withValues(alpha: 0.18)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(color: fg, shape: BoxShape.circle),
            ),
            const SizedBox(width: 6),
            if (icon != null) ...[
              Icon(icon, size: 12, color: fg),
              const SizedBox(width: 4),
            ],
            Text(status.label, style: textStyle),
          ],
        ),
      ),
    );
  }
}

/// Small labeled dot indicator for compact lists.
class AppStatusDot extends StatelessWidget {
  const AppStatusDot({
    super.key,
    required this.status,
    this.showLabel = true,
  });

  final AppStatus status;
  final bool showLabel;

  @override
  Widget build(BuildContext context) {
    final fg = status.foreground(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: fg, shape: BoxShape.circle),
        ),
        if (showLabel) ...[
          const SizedBox(width: AppSpacing.sm),
          Text(
            status.label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: fg,
                  fontWeight: FontWeight.w500,
                ),
          ),
        ],
      ],
    );
  }
}
