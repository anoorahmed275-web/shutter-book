import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:skeletonizer/skeletonizer.dart';

import '../theme/app_tokens.dart';
import 'app_card.dart';
import 'app_empty_state.dart';

/// The one shared widget every screen uses to render an [AsyncValue]'s
/// loading / data / empty / error states.
///
/// Loading renders a skeletonizer shimmer over [skeleton] (or a generic
/// stack of card-shaped bones if the caller doesn't supply one) instead of
/// a bare spinner. Error renders [AppEmptyState] with a retry action
/// instead of plain text. Restyling this one file (Phase 3) upgrades
/// every screen's loading/error state at once — no screen needed to
/// change to get it.
class AsyncValueView<T> extends StatelessWidget {
  const AsyncValueView({
    super.key,
    required this.value,
    required this.data,
    this.isEmpty,
    this.emptyMessage = 'Nothing here yet.',
    this.emptyIcon = Icons.inbox_outlined,
    this.onRetry,
    this.skeleton,
  });

  final AsyncValue<T> value;
  final Widget Function(BuildContext context, T data) data;

  /// When provided and returns true for the loaded data, [emptyMessage] is
  /// shown instead of [data]'s builder.
  final bool Function(T data)? isEmpty;
  final String emptyMessage;
  final IconData emptyIcon;

  /// Called when the user taps "Retry" on the error state. Screens
  /// typically pass `() => ref.invalidate(someProvider)`.
  final VoidCallback? onRetry;

  /// Placeholder content shaped like the real result, shown shimmering
  /// while loading. Falls back to a generic set of card-shaped bones when
  /// omitted — still an upgrade over a bare spinner with zero extra work
  /// from the caller.
  final WidgetBuilder? skeleton;

  @override
  Widget build(BuildContext context) {
    return value.when(
      data: (loaded) {
        if (isEmpty != null && isEmpty!(loaded)) {
          return AppEmptyState(icon: emptyIcon, message: emptyMessage);
        }
        return data(context, loaded);
      },
      loading: () => Skeletonizer(
        enabled: true,
        child: skeleton?.call(context) ?? _defaultSkeleton(),
      ),
      error: (error, stackTrace) => AppEmptyState(
        icon: Icons.error_outline,
        message: 'Something went wrong.',
        actionLabel: onRetry != null ? 'Retry' : null,
        onAction: onRetry,
      ),
    );
  }

  Widget _defaultSkeleton() {
    return ListView.builder(
      padding: const EdgeInsets.all(AppSpacing.lg),
      itemCount: 4,
      itemBuilder: (context, index) => Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.md),
        child: AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 140,
                height: 16,
                decoration: BoxDecoration(
                  color: Colors.black,
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Container(
                width: 90,
                height: 12,
                decoration: BoxDecoration(
                  color: Colors.black,
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
