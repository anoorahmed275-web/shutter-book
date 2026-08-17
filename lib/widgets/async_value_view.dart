import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The one shared widget every screen uses to render an [AsyncValue]'s
/// loading / data / empty / error states. Deliberately plain — a bare
/// [CircularProgressIndicator], a plain [Text] for empty, a plain [Text]
/// plus a retry button for error. No illustrations, no custom typography,
/// no spacing or colour decisions. Phase 3 restyles this one file; every
/// screen that uses it gets restyled for free.
class AsyncValueView<T> extends StatelessWidget {
  const AsyncValueView({
    super.key,
    required this.value,
    required this.data,
    this.isEmpty,
    this.emptyMessage = 'Nothing here yet.',
    this.onRetry,
  });

  final AsyncValue<T> value;
  final Widget Function(BuildContext context, T data) data;

  /// When provided and returns true for the loaded data, [emptyMessage] is
  /// shown instead of [data]'s builder.
  final bool Function(T data)? isEmpty;
  final String emptyMessage;

  /// Called when the user taps "Retry" on the error state. Screens
  /// typically pass `() => ref.invalidate(someProvider)`.
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return value.when(
      data: (loaded) {
        if (isEmpty != null && isEmpty!(loaded)) {
          return Center(child: Text(emptyMessage));
        }
        return data(context, loaded);
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stackTrace) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Something went wrong.'),
            if (onRetry != null)
              TextButton(onPressed: onRetry, child: const Text('Retry')),
          ],
        ),
      ),
    );
  }
}
