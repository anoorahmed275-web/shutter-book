import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/reminder_provider.dart';
import '../../providers/settings_provider.dart';
import '../../theme/app_colors.dart';
import '../../utils/format.dart';
import '../../widgets/common/app_empty_state.dart';

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reminders = ref.watch(remindersProvider);
    final today = ref.watch(todaysOrdersProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Notifications')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Daily reminder banner.
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                const CircleAvatar(
                  backgroundColor: AppColors.white,
                  child: Icon(Icons.today, color: AppColors.primary),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text("Today's Orders",
                          style: TextStyle(
                              color: AppColors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 16)),
                      Text(
                        today.isEmpty
                            ? 'No bookings scheduled today.'
                            : '${today.length} booking${today.length == 1 ? '' : 's'} scheduled today.',
                        style: const TextStyle(color: AppColors.primaryLight),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Text('Alerts & Reminders', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          if (reminders.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 40),
              child: AppEmptyState(
                icon: Icons.notifications_none,
                title: 'You are all caught up',
                message:
                    'Daily shoot reminders and 3 & 6-month customer follow-ups will appear here.',
              ),
            )
          else
            ...reminders.map((r) => Card(
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: r.kind == ReminderKind.upcoming
                          ? AppColors.info.withValues(alpha: 0.15)
                          : AppColors.warning.withValues(alpha: 0.15),
                      child: Icon(
                        r.kind == ReminderKind.upcoming
                            ? Icons.camera_alt_outlined
                            : Icons.history,
                        color: r.kind == ReminderKind.upcoming
                            ? AppColors.info
                            : AppColors.warning,
                        size: 20,
                      ),
                    ),
                    title: Text(r.title),
                    subtitle: Text(r.subtitle),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(Fmt.dayMonth.format(r.when),
                            style: theme.textTheme.bodySmall),
                        IconButton(
                          tooltip: 'Dismiss',
                          visualDensity: VisualDensity.compact,
                          icon: const Icon(Icons.close, size: 18),
                          onPressed: () => ref
                              .read(dismissedRemindersProvider.notifier)
                              .dismiss(r.id),
                        ),
                      ],
                    ),
                  ),
                )),
        ],
      ),
    );
  }
}
