import 'dart:io';
import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';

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
      final file = File(p);
      if (file.existsSync()) {
        child = Image.file(file, width: width, height: height, fit: fit,
            errorBuilder: (_, __, ___) => _placeholder());
      } else {
        child = _placeholder();
      }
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
