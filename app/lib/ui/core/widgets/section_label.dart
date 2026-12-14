import 'package:flutter/material.dart';

import '../../../core/config/app_theme.dart';

class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key, this.color});

  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      style: AppTextStyles.label(color: color ?? AppColors.textSecondary),
    );
  }
}
