import 'dart:io';
import 'package:flutter/material.dart';

Widget fileImage(String path, {double? width, double? height, BoxFit fit = BoxFit.cover, Widget? error}) {
  final file = File(path);
  if (file.existsSync()) {
    return Image.file(
      file,
      width: width,
      height: height,
      fit: fit,
      errorBuilder: (_, __, ___) => error ?? const SizedBox.shrink(),
    );
  }
  return error ?? const SizedBox.shrink();
}