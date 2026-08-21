import 'package:flutter/material.dart';
import '../../theme/app_radius.dart';

/// Search field + optional filter button, matching the reference layout:
/// `[ Search keywords...            ] [Filter]`
class AppSearchBar extends StatelessWidget {
  final String hint;
  final ValueChanged<String> onChanged;
  final VoidCallback? onFilterTap;
  final bool filterActive;

  const AppSearchBar({
    super.key,
    required this.onChanged,
    this.hint = 'Search keywords...',
    this.onFilterTap,
    this.filterActive = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Expanded(
          child: TextField(
            onChanged: onChanged,
            decoration: InputDecoration(
              hintText: hint,
              prefixIcon: const Icon(Icons.search, size: 20),
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(vertical: 12),
            ),
          ),
        ),
        if (onFilterTap != null) ...[
          const SizedBox(width: 10),
          Material(
            color: filterActive
                ? theme.colorScheme.primary
                : theme.colorScheme.primaryContainer,
            borderRadius: AppRadius.mdAll,
            child: InkWell(
              borderRadius: AppRadius.mdAll,
              onTap: onFilterTap,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Icon(
                  Icons.tune,
                  size: 22,
                  color: filterActive
                      ? theme.colorScheme.onPrimary
                      : theme.colorScheme.primary,
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
