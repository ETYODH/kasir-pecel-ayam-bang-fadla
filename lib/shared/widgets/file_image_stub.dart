import 'package:flutter/material.dart';

Widget fileImage(String path, {double? width, double? height, BoxFit fit = BoxFit.cover, Widget? error}) {
  // Web fallback: treat as network/blob URL.
  return Image.network(
    path,
    width: width,
    height: height,
    fit: fit,
    errorBuilder: (_, __, ___) => error ?? const SizedBox.shrink(),
  );
}