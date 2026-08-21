import 'package:flutter/material.dart';
import '../../theme/app_radius.dart';

/// Small pill badge (used for pipeline status, payment status, category tags).
class AppStatusBadge extends StatelessWidget {
  final String label;
  final Color color;
  final bool filled;

  const AppStatusBadge({
    super.key,
    required this.label,
    required this.color,
    this.filled = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: filled ? color : color.withValues(alpha: 0.14),
        borderRadius: AppRadius.smAll,
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: filled ? Colors.white : color,
        ),
      ),
    );
  }
}
