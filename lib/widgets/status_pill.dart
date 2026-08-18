import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';

/// Tonal pill for pipeline stage and payment status — a light tint of
/// [color] behind, [color] itself for the text, never a saturated block.
/// The tint is derived from [color] at render time (not a second
/// hardcoded hex), so a status still has exactly one colour value.
class StatusPill extends StatelessWidget {
  const StatusPill({super.key, required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.xs),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.22 : 0.12),
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: color,
              fontSize: 12,
            ),
      ),
    );
  }
}
