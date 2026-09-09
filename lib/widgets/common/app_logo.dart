import 'dart:typed_data';
import 'package:flutter/material.dart';

/// Renders the global app logo: the backend-provided image ([bytes]) when
/// available, otherwise the bundled asset as a fallback. Used on the splash and
/// login screens so the app identity is driven by the backend.
class AppLogo extends StatelessWidget {
  final List<int>? bytes;
  final double size;
  final BorderRadius borderRadius;

  const AppLogo({
    super.key,
    required this.bytes,
    this.size = 140,
    this.borderRadius = const BorderRadius.all(Radius.circular(24)),
  });

  @override
  Widget build(BuildContext context) {
    final data = bytes;
    final Widget image = (data != null && data.isNotEmpty)
        ? Image.memory(
            data is Uint8List ? data : Uint8List.fromList(data),
            width: size,
            height: size,
            fit: BoxFit.cover,
            // Fall back to the asset if the bytes fail to decode.
            errorBuilder: (_, __, ___) => _asset(),
          )
        : _asset();
    return ClipRRect(borderRadius: borderRadius, child: image);
  }

  Widget _asset() => Image.asset(
        'assets/images/app_logo.jpg',
        width: size,
        height: size,
        fit: BoxFit.cover,
      );
}
