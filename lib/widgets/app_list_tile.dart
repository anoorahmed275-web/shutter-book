import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';

/// The standard row for list screens — leading/title/subtitle/trailing,
/// spaced with tokens instead of a `Divider` between rows. Deliberately
/// plain, no card chrome of its own (callers place it inside [AppCard] or
/// a flat list); wrap it in `package:flutter_slidable`'s `Slidable` for
/// swipe actions — this widget doesn't assume one shape of action, so it
/// stays a normal, unwrapped row when no swipe action is needed.
class AppListTile extends StatelessWidget {
  const AppListTile({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.trailing,
    this.onTap,
  });

  final Widget title;
  final Widget? subtitle;
  final Widget? leading;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.sm),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: Row(
          children: [
            if (leading != null) ...[leading!, const SizedBox(width: AppSpacing.md)],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DefaultTextStyle.merge(
                    style: Theme.of(context).textTheme.titleMedium,
                    child: title,
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: AppSpacing.xs),
                    DefaultTextStyle.merge(
                      style: Theme.of(context).textTheme.bodySmall,
                      child: subtitle!,
                    ),
                  ],
                ],
              ),
            ),
            if (trailing != null) ...[const SizedBox(width: AppSpacing.md), trailing!],
          ],
        ),
      ),
    );
  }
}
