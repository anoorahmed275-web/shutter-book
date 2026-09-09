import 'package:flutter/material.dart';
import '../../theme/app_colors.dart';

/// The four bookable services, in the order shown in the HTML `SERVICES` list.
const List<String> kServices = [
  'Videography',
  'Photography',
  'Drone',
  'LED Screen',
];

/// Maps a service name to its icon (mirrors the HTML svcIcon() lookup).
IconData serviceIcon(String service) {
  switch (service) {
    case 'Videography':
      return Icons.videocam_outlined;
    case 'Photography':
      return Icons.photo_camera_outlined;
    case 'Drone':
      return Icons.flight_outlined;
    case 'LED Screen':
      return Icons.tv_outlined;
    default:
      return Icons.local_offer_outlined;
  }
}

/// A small pill showing a service's icon + name — the `.svc-tag` component.
class ServiceTag extends StatelessWidget {
  final String service;

  const ServiceTag(this.service, {super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.primaryLight
            .withValues(alpha: theme.brightness == Brightness.dark ? 0.18 : 1),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(serviceIcon(service), size: 13, color: AppColors.primary),
          const SizedBox(width: 4),
          Text(
            service,
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.brightness == Brightness.dark
                  ? AppColors.primaryLight
                  : AppColors.primaryDark,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
