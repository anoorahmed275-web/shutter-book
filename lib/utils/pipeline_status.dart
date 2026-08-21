import 'package:flutter/material.dart';
import '../models/order.dart';
import '../theme/app_colors.dart';

/// Single place mapping pipeline stages to their human label + colour, reused
/// by the Pipeline board, Orders cards and status badges.
extension PipelineStatusLabel on PipelineStatus {
  String get label {
    switch (this) {
      case PipelineStatus.booked:
        return 'Booked';
      case PipelineStatus.shootDone:
        return 'Shoot Done';
      case PipelineStatus.editing:
        return 'Editing';
      case PipelineStatus.ready:
        return 'Ready';
      case PipelineStatus.delivered:
        return 'Delivered';
    }
  }

  Color get color {
    switch (this) {
      case PipelineStatus.booked:
        return AppColors.info;
      case PipelineStatus.shootDone:
        return AppColors.primary;
      case PipelineStatus.editing:
        return AppColors.warning;
      case PipelineStatus.ready:
        return const Color(0xFF9C5FC9);
      case PipelineStatus.delivered:
        return AppColors.success;
    }
  }
}
