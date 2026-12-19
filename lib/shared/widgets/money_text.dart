import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/currency.dart';

class MoneyText extends StatelessWidget {
  final num value;
  final TextStyle? style;
  final Color? color;
  const MoneyText(this.value, {super.key, this.style, this.color});

  @override
  Widget build(BuildContext context) {
    return Text(
      Currency.format(value),
      style: (style ?? const TextStyle(fontWeight: FontWeight.w700)).copyWith(
        color: color ?? AppColors.gold,
      ),
    );
  }
}
