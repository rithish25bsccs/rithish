import 'package:flutter/material.dart';

import '../theme/app_spacing.dart';

/// Responsive breakpoints and layout helpers.
class ResponsiveLayout {
  const ResponsiveLayout._();

  static bool isCompact(BuildContext context) =>
      MediaQuery.sizeOf(context).width < AppSpacing.compactBreakpoint;

  static bool isMedium(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    return width >= AppSpacing.compactBreakpoint && width < AppSpacing.expandedBreakpoint;
  }

  static bool isExpanded(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= AppSpacing.expandedBreakpoint;

  static double contentMaxWidth(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    if (width >= AppSpacing.expandedBreakpoint) return AppSpacing.maxContentWidth;
    if (width >= AppSpacing.mediumBreakpoint) return 920;
    return width;
  }

  static int gridColumns(
    BuildContext context, {
    int compact = 1,
    int medium = 2,
    int expanded = 4,
  }) {
    if (isExpanded(context)) return expanded;
    if (isMedium(context)) return medium;
    return compact;
  }

  static EdgeInsets pagePadding(BuildContext context) {
    if (isExpanded(context)) {
      return const EdgeInsets.symmetric(horizontal: 32, vertical: 24);
    }
    if (isMedium(context)) {
      return const EdgeInsets.symmetric(horizontal: 24, vertical: 20);
    }
    return AppSpacing.pagePadding;
  }
}

/// Constrains content width for large screens while remaining responsive.
class ResponsiveContent extends StatelessWidget {
  const ResponsiveContent({
    super.key,
    required this.child,
    this.maxWidth = AppSpacing.maxContentWidth,
    this.padding,
  });

  final Widget child;
  final double maxWidth;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: Padding(
        padding: padding ?? ResponsiveLayout.pagePadding(context),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: child,
        ),
      ),
    );
  }
}

/// Simple breakpoint builder for adaptive screen composition.
class ResponsiveBuilder extends StatelessWidget {
  const ResponsiveBuilder({
    super.key,
    required this.compact,
    this.medium,
    this.expanded,
  });

  final WidgetBuilder compact;
  final WidgetBuilder? medium;
  final WidgetBuilder? expanded;

  @override
  Widget build(BuildContext context) {
    if (ResponsiveLayout.isExpanded(context)) {
      return (expanded ?? medium ?? compact)(context);
    }
    if (ResponsiveLayout.isMedium(context)) {
      return (medium ?? compact)(context);
    }
    return compact(context);
  }
}
