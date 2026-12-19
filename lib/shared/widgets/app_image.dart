import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import 'file_image_stub.dart' if (dart.library.io) 'file_image_io.dart';

class AppImage extends StatelessWidget {
  final String? path;
  final double? width;
  final double? height;
  final BoxFit fit;
  final BorderRadius? borderRadius;

  const AppImage({
    super.key,
    required this.path,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.borderRadius,
  });

  @override
  Widget build(BuildContext context) {
    final radius = borderRadius ?? BorderRadius.circular(10);
    Widget child;
    final p = path;
    if (p == null || p.isEmpty) {
      child = _placeholder();
    } else if (p.startsWith('assets/')) {
      child = Image.asset(
        p,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (_, __, ___) => _placeholder(),
      );
    } else {
      child = fileImage(p, width: width, height: height, fit: fit, error: _placeholder());
    }
    return ClipRRect(borderRadius: radius, child: child);
  }

  Widget _placeholder() {
    return Container(
      width: width,
      height: height,
      color: AppColors.surface3,
      alignment: Alignment.center,
      child: const Icon(Icons.restaurant, color: AppColors.textMuted, size: 32),
    );
  }
}