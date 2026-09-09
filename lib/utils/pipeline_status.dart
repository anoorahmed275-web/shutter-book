import 'package:flutter/material.dart';
import '../models/order.dart';
import '../theme/app_colors.dart';

/// Single place mapping pipeline stages to their human label + colour, reused
/// by the Pipeline board, Orders cards and status badges.
extension PipelineStatusLabel on PipelineStatus {
  String get label {
    switch (this) {
      case PipelineStatus.booked:
        return 'Booking';
      case PipelineStatus.ready:
        return 'In Progress';
      case PipelineStatus.delivered:
        return 'Completed';
    }
  }

  Color get color {
    switch (this) {
      case PipelineStatus.booked:
        return AppColors.info; // #4285D4
      case PipelineStatus.ready:
        return const Color(0xFF9C5FC9);
      case PipelineStatus.delivered:
        return AppColors.success; // #2EAF62
    }
  }
}
