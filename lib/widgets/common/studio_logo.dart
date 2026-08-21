import 'dart:io';
import 'package:flutter/material.dart';
import '../../theme/app_colors.dart';

/// Studio logo avatar. Shows the saved logo image if [logoPath] points to an
/// existing file; otherwise a purple circle with the business initial (or a
/// camera icon when no name is available). Keeps branding consistent in the
/// header, login, splash and profile without any image-picker dependency.
class StudioLogo extends StatelessWidget {
  final String? logoPath;
  final String? businessName;
  final double size;

  const StudioLogo({
    super.key,
    this.logoPath,
    this.businessName,
    this.size = 36,
  });

  @override
  Widget build(BuildContext context) {
    final path = logoPath;
    if (path != null && path.isNotEmpty && File(path).existsSync()) {
      return ClipOval(
        child: Image.file(File(path),
            width: size, height: size, fit: BoxFit.cover),
      );
    }

    final initial = (businessName != null && businessName!.trim().isNotEmpty)
        ? businessName!.trim().characters.first.toUpperCase()
        : null;

    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        color: AppColors.primary,
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: initial != null
          ? Text(
              initial,
              style: TextStyle(
                color: AppColors.white,
                fontWeight: FontWeight.w700,
                fontSize: size * 0.44,
              ),
            )
          : Icon(Icons.camera_alt_rounded,
              color: AppColors.white, size: size * 0.5),
    );
  }
}
