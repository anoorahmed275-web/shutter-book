import 'package:flutter/material.dart';
import '../../theme/app_spacing.dart';

/// Small section header label used above form groups / list sections.
class AppSectionTitle extends StatelessWidget {
  final String text;
  final EdgeInsetsGeometry padding;

  const AppSectionTitle(
    this.text, {
    super.key,
    this.padding = const EdgeInsets.only(bottom: AppSpacing.sm),
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Text(text, style: Theme.of(context).textTheme.labelLarge),
    );
  }
}
