import 'package:flutter/material.dart';

import '../theme/app_spacing.dart';

enum AppButtonVariant { primary, secondary, outline, text, danger }

/// Reusable button with consistent sizing and variants.
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.icon,
    this.isLoading = false,
    this.expand = false,
    this.semanticLabel,
  });

  final String label;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final IconData? icon;
  final bool isLoading;
  final bool expand;
  final String? semanticLabel;

  bool get _enabled => onPressed != null && !isLoading;

  @override
  Widget build(BuildContext context) {
    final child = _buildChild(context);
    final button = switch (variant) {
      AppButtonVariant.primary => FilledButton(
          onPressed: _enabled ? onPressed : null,
          child: child,
        ),
      AppButtonVariant.secondary => FilledButton.tonal(
          onPressed: _enabled ? onPressed : null,
          child: child,
        ),
      AppButtonVariant.outline => OutlinedButton(
          onPressed: _enabled ? onPressed : null,
          child: child,
        ),
      AppButtonVariant.text => TextButton(
          onPressed: _enabled ? onPressed : null,
          child: child,
        ),
      AppButtonVariant.danger => FilledButton(
          onPressed: _enabled ? onPressed : null,
          style: FilledButton.styleFrom(
            backgroundColor: Theme.of(context).colorScheme.error,
            foregroundColor: Theme.of(context).colorScheme.onError,
          ),
          child: child,
        ),
    };

    final wrapped = Semantics(
      button: true,
      label: semanticLabel ?? label,
      enabled: _enabled,
      child: button,
    );

    if (expand) {
      return SizedBox(width: double.infinity, child: wrapped);
    }
    return wrapped;
  }

  Widget _buildChild(BuildContext context) {
    if (isLoading) {
      return SizedBox(
        width: 20,
        height: 20,
        child: CircularProgressIndicator(
          strokeWidth: 2,
          color: _spinnerColor(context),
        ),
      );
    }

    if (icon == null) return Text(label);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: AppSpacing.iconSize),
        const SizedBox(width: AppSpacing.sm),
        Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
      ],
    );
  }

  Color _spinnerColor(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return switch (variant) {
      AppButtonVariant.primary => scheme.onPrimary,
      AppButtonVariant.secondary => scheme.onSecondaryContainer,
      AppButtonVariant.outline => scheme.primary,
      AppButtonVariant.text => scheme.primary,
      AppButtonVariant.danger => scheme.onError,
    };
  }
}
