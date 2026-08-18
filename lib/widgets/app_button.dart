import 'package:flutter/material.dart';
import 'package:gap/gap.dart';

import '../theme/app_tokens.dart';

enum AppButtonVariant { primary, secondary, text }

/// The one button shape the app uses — 52pt tall, radius
/// [AppRadius.button]. Three variants: [AppButtonVariant.primary] (filled,
/// brand colour), [AppButtonVariant.secondary] (outlined), and
/// [AppButtonVariant.text] (no chrome).
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.icon,
    this.expand = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final IconData? icon;

  /// Fills the available width, matching the app's existing full-width
  /// primary-action convention. Set false for an inline button.
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final child = icon == null
        ? Text(label)
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 18),
              const Gap(AppSpacing.sm),
              Text(label),
            ],
          );

    final button = switch (variant) {
      AppButtonVariant.primary => ElevatedButton(onPressed: onPressed, child: child),
      AppButtonVariant.secondary => OutlinedButton(onPressed: onPressed, child: child),
      AppButtonVariant.text => TextButton(
          onPressed: onPressed,
          style: TextButton.styleFrom(minimumSize: const Size(0, 52)),
          child: child,
        ),
    };

    return expand ? SizedBox(width: double.infinity, child: button) : button;
  }
}
